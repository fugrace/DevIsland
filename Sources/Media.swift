import AppKit
import SwiftUI

enum Player: String, CaseIterable {
  case spotify = "Spotify"
  case music = "Apple Music"
  var bundle: String { self == .spotify ? "com.spotify.client" : "com.apple.Music" }
  var url: URL? { NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundle) }
  var running: NSRunningApplication? {
    NSRunningApplication.runningApplications(withBundleIdentifier: bundle).first
  }
  var web: URL {
    URL(string: self == .spotify ? "https://open.spotify.com/" : "https://music.apple.com/")!
  }
  var accent: Color { self == .spotify ? mint : (light ? .red : .pink) }
  @MainActor static let spotifyLogo = Bundle.main.url(
    forResource: "Spotify_Primary_Logo_RGB_Green", withExtension: "png"
  ).flatMap { NSImage(contentsOf: $0) }
  var icon: NSImage? { url.map { NSWorkspace.shared.icon(forFile: $0.path) } }
}
struct Track {
  var name = "", artist = "", album = ""
  var artworkURL: URL?
  var localCover: CGImage?
  var identity: [String] { [name, artist, album] }
  var playing = false
  var position = 0.0, duration = 0.0
  static func duration(_ raw: Double, for player: Player) -> Double {
    guard raw.isFinite && raw > 0 else { return 0 }
    return player == .spotify ? raw / 1000 : raw
  }
  static func stamp(_ value: Double) -> String {
    let seconds = Int(min(999999, max(0, value.isFinite ? value : 0)))
    return String(format: "%d:%02d", seconds / 60, seconds % 60)
  }
}

// Track access is limited to the running player explicitly selected in the media pane.
enum PlaybackCommand: String {
  case toggle = "PlPs"
  case next = "Next"
  case previous = "Prev"
}
enum MediaFailure: Error, Equatable {
  case denied, timeout, stopped, unavailable
  init(_ error: Error) {
    switch (error as NSError).code {
    case -1743, -1744: self = .denied
    case -1712: self = .timeout
    case -600, -609: self = .stopped
    default: self = .unavailable
    }
  }
  var message: String {
    switch self {
    case .denied:
      return L(
        "Otomasyon iznini kontrol edip tekrar dene.", "Check Automation permission and try again.")
    case .timeout: return L("Oynatıcı yanıt vermedi.", "Player timed out.")
    case .stopped: return L("Oynatıcı kapandı.", "Player closed.")
    case .unavailable: return L("Veri alınamadı", "Data unavailable")
    }
  }
}
struct PlayerEvents {
  private let deadline = ProcessInfo.processInfo.systemUptime + 4
  typealias Descriptor = NSAppleEventDescriptor
  let player: Player
  let pid: pid_t
  private func code(_ s: String) -> UInt32 { s.utf8.reduce(0) { ($0 << 8) | UInt32($1) } }
  private func property(_ key: String, inside container: Descriptor = .null()) -> Descriptor {
    let record = Descriptor.record()
    record.setDescriptor(Descriptor(typeCode: code("prop")), forKeyword: code("want"))
    record.setDescriptor(Descriptor(enumCode: code("prop")), forKeyword: code("form"))
    record.setDescriptor(Descriptor(typeCode: code(key)), forKeyword: code("seld"))
    record.setDescriptor(container, forKeyword: code("from"))
    return record.coerce(toDescriptorType: code("obj "))!
  }
  private func firstArtwork(_ track: Descriptor) -> Descriptor? {
    let record = Descriptor.record()
    record.setDescriptor(Descriptor(typeCode: code("cArt")), forKeyword: code("want"))
    record.setDescriptor(Descriptor(enumCode: code("indx")), forKeyword: code("form"))
    record.setDescriptor(Descriptor(int32: 1), forKeyword: code("seld"))
    record.setDescriptor(track, forKeyword: code("from"))
    return record.coerce(toDescriptorType: code("obj "))
  }
  func validateSelectors() {
    precondition(firstArtwork(property("pTrk")) != nil)
    precondition(property("pnam", inside: property("pTrk")).descriptorType == code("obj "))
    precondition(code("PlPs") == 0x506c_5073)
  }
  private func send(_ suite: String, _ id: String, _ object: Descriptor? = nil) throws -> Descriptor
  {
    try Task.checkCancellation()
    let request = Descriptor(
      eventClass: code(suite), eventID: code(id),
      targetDescriptor: Descriptor(processIdentifier: pid), returnID: -1, transactionID: 0)
    if let object { request.setParam(object, forKeyword: code("----")) }
    let remaining = deadline - ProcessInfo.processInfo.systemUptime
    guard remaining > 0 else { throw MediaFailure.timeout }
    let reply = try request.sendEvent(
      options: [.waitForReply, .neverInteract], timeout: min(3, remaining))
    let error = reply.paramDescriptor(forKeyword: code("errn"))?.int32Value ?? 0
    if error != 0 { throw NSError(domain: NSOSStatusErrorDomain, code: Int(error)) }
    return reply.paramDescriptor(forKeyword: code("----")) ?? .null()
  }
  func read(_ action: PlaybackCommand?, previous: Track) throws -> Track {
    if let action {
      _ = try send(player == .spotify ? "spfy" : "hook", action.rawValue)
    }
    let status = try send("core", "getd", property("pPlS"))
    var result = Track()
    result.playing = status.enumCodeValue == code("kPSP")
    let track = property("pTrk")
    func get(_ key: String) throws -> Descriptor? {
      do { return try send("core", "getd", property(key, inside: track)) } catch {
        let failure = error as? MediaFailure ?? MediaFailure(error)
        if failure == .unavailable { return nil }
        throw failure
      }
    }
    guard let name = try get("pnam")?.stringValue, !name.isEmpty else { return result }
    result.name = name
    result.artist = try get("pArt")?.stringValue ?? ""
    result.album = try get("pAlb")?.stringValue ?? ""
    if player == .spotify {
      if let raw = try get("aUrl")?.stringValue { result.artworkURL = Artwork.spotifyURL(raw) }
    } else if previous.identity == result.identity, let cover = previous.localCover {
      result.localCover = cover
    } else if let artwork = firstArtwork(track),
      let raw = try? send("core", "getd", property("pRaw", inside: artwork))
    {
      result.localCover = Artwork.thumbnail(raw.data)
    }
    result.duration = Track.duration(try get("pDur")?.doubleValue ?? 0, for: player)
    result.position = (try? send("core", "getd", property("pPos")).doubleValue) ?? 0
    return result
  }
}
@MainActor final class MediaSession: ObservableObject {
  @Published private(set) var player: Player?
  @Published private(set) var track = Track()
  @Published private(set) var busy = false
  @Published private(set) var failed: MediaFailure?
  @Published private(set) var cover: CGImage?
  private var download: Task<Void, Never>?
  private var coverURL: URL?
  private var retryAfter = Date.distantPast
  private func updateCover(_ next: Track) {
    if coverURL != next.artworkURL {
      download?.cancel()
      download = nil
      coverURL = next.artworkURL
      cover = nil
      retryAfter = .distantPast
    }
    guard let url = coverURL else {
      cover = next.localCover
      return
    }
    guard cover == nil, download == nil, timer != nil, Date() >= retryAfter else { return }
    download = Task { @MainActor [weak self] in
      let image = await Artwork.fetch(url)
      guard !Task.isCancelled, let self, self.coverURL == url else { return }
      self.download = nil
      self.cover = image
      if image == nil { self.retryAfter = Date().addingTimeInterval(30) }
    }
  }
  private var generation = 0
  private var timer: Timer?
  private var read: Task<Track, Error>?
  func visible(_ value: Bool) {
    if value && timer != nil && player != nil && Module.media.enabled { return }
    timer?.invalidate()
    timer = nil
    guard value, player != nil, Module.media.enabled else {
      generation += 1
      read?.cancel()
      read = nil
      if busy { busy = false }
      download?.cancel()
      download = nil
      return
    }
    timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
      MainActor.assumeIsolated { self?.refresh() }
    }
    refresh()
  }
  func disconnect() {
    generation += 1
    visible(false)
    player = nil
    track = Track()
    updateCover(track)
    failed = nil
    busy = false
  }
  func connect(_ source: Player) {
    guard Module.media.enabled, source.running != nil else { return }
    disconnect()
    player = source
    visible(true)
  }
  func refresh(_ action: PlaybackCommand? = nil) {
    guard timer != nil, !busy, let player else { return }
    guard let app = player.running else {
      disconnect()
      failed = .stopped
      return
    }
    let events = PlayerEvents(player: player, pid: app.processIdentifier)
    let token = generation
    let previous = track
    busy = true
    let job = Task.detached(priority: .utility) { try events.read(action, previous: previous) }
    read = job
    Task { [weak self] in
      let result = await job.result
      guard let self, token == self.generation else { return }
      self.read = nil
      self.busy = false
      switch result {
      case .success(let next):
        self.track = next
        self.updateCover(next)
      case .failure(let error):
        self.disconnect()
        self.failed = error as? MediaFailure ?? MediaFailure(error)
      }
    }
  }
}

struct PlayerIcons: View {
  let size: CGFloat
  var active: Player? = nil
  @State private var installed: [Player: NSImage] = [:]
  private func reload() {
    installed = Dictionary(
      uniqueKeysWithValues: Player.allCases.compactMap { player in player.icon.map { (player, $0) }
      })
  }
  var body: some View {
    let players = Player.allCases.filter { installed[$0] != nil && (active == nil || active == $0) }
    let side = players.count > 1 ? size * 0.8 : size
    HStack(spacing: size * 0.02) {
      if players.isEmpty {
        Image(systemName: "music.note").font(.system(size: size * 0.48)).foregroundStyle(lilac)
          .frame(width: size, height: size).background(lilac.opacity(0.13), in: Circle())
      } else {
        ForEach(players, id: \.self) { player in
          if let icon = installed[player] {
            Image(nsImage: icon).resizable().scaledToFit().frame(width: side, height: side).help(
              player.rawValue)
          }
        }
      }
    }.frame(height: size).onAppear { reload() }
      .onReceive(
        NSWorkspace.shared.notificationCenter.publisher(
          for: NSWorkspace.didLaunchApplicationNotification)
      ) { _ in reload() }
      .onReceive(
        NSWorkspace.shared.notificationCenter.publisher(
          for: NSWorkspace.didTerminateApplicationNotification)
      ) { _ in reload() }
  }
}

struct MediaPane: View {
  @ObservedObject var session: MediaSession
  @State private var activePlayers = Set<Player>()
  @State private var launchError = false
  func update() { activePlayers = Set(Player.allCases.filter { $0.running != nil }) }
  func open(_ source: Player) {
    launchError = false
    guard let url = source.url else {
      launchError = !NSWorkspace.shared.open(source.web)
      return
    }
    NSWorkspace.shared.openApplication(at: url, configuration: .init()) { _, err in
      DispatchQueue.main.async {
        launchError = err != nil
        update()
      }
    }
  }
  @ViewBuilder func logo(_ source: Player, _ size: CGFloat) -> some View {
    if let icon = source.icon {
      Image(nsImage: icon).resizable().scaledToFit().frame(width: size, height: size)
    } else if source == .spotify, let logo = Player.spotifyLogo {
      Image(nsImage: logo).resizable().interpolation(.high).scaledToFit().frame(
        width: size * 0.86, height: size * 0.86)
    } else {
      Image(systemName: "waveform").font(.title).foregroundStyle(source.accent).frame(
        width: size, height: size
      ).background(source.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 10))
    }
  }
  private func service<Icon: View>(
    _ title: String, status: String, tint: Color, @ViewBuilder icon: () -> Icon
  ) -> some View {
    VStack(spacing: 12) {
      icon().frame(height: 58)
      Text(title).font(.system(size: 13, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.8)
      Text(status).font(.system(size: 10, weight: .medium)).foregroundStyle(subdued)
        .padding(.horizontal, 9).frame(height: 19).background(subdued.opacity(0.12), in: Capsule())
    }.padding(.horizontal, 7).frame(maxWidth: .infinity).frame(height: 180)
      .background(
        LinearGradient(
          colors: [tint.opacity(light ? 0.09 : 0.14), tile], startPoint: .top, endPoint: .bottom),
        in: RoundedRectangle(cornerRadius: 18)
      )
      .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(tint.opacity(0.12), lineWidth: 0.8))
      .contentShape(Rectangle())
  }
  var body: some View {
    Group {
      if let player = session.player {
        controls(player)
      } else {
        VStack(spacing: 14) {
          HStack(spacing: 10) {
            ForEach(Player.allCases, id: \.self) { source in
              let installed = source.url != nil
              let running = activePlayers.contains(source)
              let status =
                running
                ? L("Bağlan", "Connect")
                : installed ? L("Uygulamayı aç", "Open app") : L("Tarayıcıda aç", "Open in browser")
              Button {
                if running {
                  launchError = false
                  session.connect(source)
                } else {
                  open(source)
                }
              } label: {
                service(source.rawValue, status: status, tint: source.accent) {
                  logo(source, 58)
                }
              }.accessibilityLabel(source.rawValue + ", " + status)
            }
            Button {
              launchError = !NSWorkspace.shared.open(URL(string: "https://music.youtube.com/")!)
            } label: {
              service("YouTube Music", status: L("Tarayıcıda aç", "Open in browser"), tint: .red) {
                ZStack {
                  Circle().fill(Color.red.gradient)
                  Circle().stroke(Color.white, lineWidth: 1.6).padding(10)
                  Image(systemName: "play.fill").font(.system(size: 16)).foregroundStyle(.white)
                    .offset(x: 1)
                }.frame(width: 48, height: 48)
              }
            }.accessibilityLabel("YouTube Music, " + L("Tarayıcıda aç", "Open in browser"))
          }.buttonStyle(WidgetButton())
          if let failure = session.failed {
            Text(failure.message).font(.caption).foregroundStyle(.orange)
          } else if launchError {
            Text(L("Uygulama açılamadı", "Could not launch app")).font(.caption)
          } else {
            Text(
              L(
                "Bağlanınca parça bilgileri okunur ve oynatma denetlenir.",
                "Connect to read track details and control playback.")
            ).font(.caption).foregroundStyle(subdued)
          }
        }
      }
    }.lineLimit(1).minimumScaleFactor(0.72)
      .onAppear { update() }
      .onReceive(
        NSWorkspace.shared.notificationCenter.publisher(
          for: NSWorkspace.didLaunchApplicationNotification)
      ) { _ in update() }
      .onReceive(
        NSWorkspace.shared.notificationCenter.publisher(
          for: NSWorkspace.didTerminateApplicationNotification)
      ) { _ in update() }
  }
  func controls(_ source: Player) -> some View {
    let t = session.track
    return VStack(spacing: 12) {
      HStack(spacing: 12) {
        Button {
          open(source)
        } label: {
          NowPlayingCover(session: session, size: 76)
        }.help(source.rawValue)
        VStack(alignment: .leading, spacing: 4) {
          Text(t.name.isEmpty ? L("Çalan parça yok", "Nothing playing") : t.name).font(.headline)
            .lineLimit(2).help(t.name)
          Text(t.artist.isEmpty ? source.rawValue : t.artist).foregroundStyle(subdued).font(
            .caption)
          if !t.album.isEmpty {
            Text(t.album).font(.caption).foregroundStyle(subdued).lineLimit(1).help(t.album)
          }
        }
        Spacer()
        Button {
          session.disconnect()
        } label: {
          Image(systemName: "eject.fill").frame(width: 30, height: 30).background(
            tile, in: Circle())
        }.help(L("Bağlantıyı kes", "Disconnect")).accessibilityLabel(
          L("Bağlantıyı kes", "Disconnect"))
      }
      if t.duration > 0 {
        HStack {
          Text(Track.stamp(t.position))
          ProgressView(value: min(t.duration, max(0, t.position)), total: t.duration).tint(
            source.accent)
          Text(Track.stamp(t.duration))
        }.font(.caption.monospacedDigit()).foregroundStyle(subdued)
      }
      HStack(spacing: 24) {
        Button {
          session.refresh(.previous)
        } label: {
          Image(systemName: "backward.end.fill").frame(width: 32, height: 32)
        }.help(L("Önceki", "Previous")).accessibilityLabel(L("Önceki", "Previous"))
        Button {
          session.refresh(.toggle)
        } label: {
          Image(systemName: t.playing ? "pause.fill" : "play.fill").frame(width: 44, height: 44)
            .background(source.accent, in: Circle()).foregroundStyle(
              light ? Color.white : Color.black)
        }.help(t.playing ? L("Duraklat", "Pause") : L("Başlat", "Start")).accessibilityLabel(
          t.playing ? L("Duraklat", "Pause") : L("Başlat", "Start"))
        Button {
          session.refresh(.next)
        } label: {
          Image(systemName: "forward.end.fill").frame(width: 32, height: 32)
        }.help(L("Sonraki", "Next")).accessibilityLabel(L("Sonraki", "Next"))
      }.disabled(session.busy).font(.title3).buttonStyle(WidgetButton())
    }.padding(16).background(
      LinearGradient(
        colors: [source.accent.opacity(0.12), tile], startPoint: .topLeading,
        endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 18))
  }
}
