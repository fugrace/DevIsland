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
enum RepeatMode: String, Sendable {
  case off = "kRpO"
  case all = "kAll"
  case one = "kRp1"

  func next(for source: Player) -> Self {
    switch self {
    case .off: return .all
    case .all: return source == .music ? .one : .off
    case .one: return .off
    }
  }
}

struct Track: Sendable {
  var name = "", artist = "", album = ""
  var identifier = ""
  var artworkURL: URL?
  var localCover: CGImage?
  var identity: [String] { identifier.isEmpty ? [name, artist, album] : [identifier] }
  var playing = false
  var position: Double?
  var duration = 0.0
  var sampledAt = ProcessInfo.processInfo.systemUptime
  var volume: Int?
  var shuffled: Bool?
  var repeating: RepeatMode?
  var seekable: Bool { position != nil && duration > 0 && !name.isEmpty }

  func elapsed(at now: Double = ProcessInfo.processInfo.systemUptime) -> Double {
    guard let position, position.isFinite else { return 0 }
    let time = max(0, position + (playing ? max(0, now - sampledAt) : 0))
    return duration > 0 ? min(duration, time) : time
  }
  func target(_ seconds: Double) -> Double? {
    guard seekable, seconds.isFinite else { return nil }
    return min(duration, max(0, seconds))
  }
  static func duration(_ raw: Double, for player: Player) -> Double {
    guard raw.isFinite && raw > 0 else { return 0 }
    return player == .spotify ? raw / 1000 : raw
  }
  static func stamp(_ value: Double) -> String {
    let seconds = Int(min(999999, max(0, value.isFinite ? value : 0)))
    if seconds >= 3600 {
      return String(format: "%d:%02d:%02d", seconds / 3600, (seconds / 60) % 60, seconds % 60)
    }
    return String(format: "%d:%02d", seconds / 60, seconds % 60)
  }
}

enum PlaybackCommand: Sendable, Equatable {
  case toggle, next, previous
  case seek(Double, track: [String])
  case volume(Int)
  case shuffle(Bool)
  case repeatMode(RepeatMode)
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
@MainActor final class MediaSession: ObservableObject {
  @Published private(set) var player: Player?
  @Published private(set) var track = Track()
  @Published private(set) var busy = false
  @Published private(set) var commandFailed = false
  private var lastVolume = 50
  private var pending = [PlaybackCommand]()
  private var playerPID: pid_t?

  @Published private(set) var failed: MediaFailure?
  @Published private(set) var cover: CGImage? {
    didSet { tint = Artwork.tint(cover) }
  }
  private(set) var tint: Color?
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
      if cover !== next.localCover { cover = next.localCover }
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
      pending.removeAll()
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
    playerPID = nil
    lastVolume = 50
    commandFailed = false
    track = Track()
    updateCover(track)
    failed = nil
    busy = false
  }
  func connect(_ source: Player) {
    guard Module.media.enabled, let app = source.running else {
      failed = .stopped
      return
    }
    disconnect()
    player = source
    playerPID = app.processIdentifier
    visible(true)
  }
  func seek(_ seconds: Double, in current: Track) {
    guard track.identity == current.identity, let target = current.target(seconds) else { return }
    refresh(.seek(target, track: current.identity))
  }
  func skip(_ interval: Double) {
    seek(track.elapsed() + interval, in: track)
  }
  func mute() {
    guard let volume = track.volume else { return }
    if volume > 0 { lastVolume = volume }
    refresh(.volume(volume > 0 ? 0 : lastVolume))
  }
  func refresh(_ action: PlaybackCommand? = nil) {
    guard timer != nil, let player else { return }
    if read != nil {
      if let action {
        // Keep a drag's final value, even when the previous poll hasn't completed.
        switch (pending.last, action) {
        case (.volume?, .volume), (.seek?, .seek), (.shuffle?, .shuffle),
          (.repeatMode?, .repeatMode):
          pending.removeLast()
        default: break
        }
        if pending.count < 8 { pending.append(action) }
      }
      return
    }
    guard let app = player.running, app.processIdentifier == playerPID else {
      disconnect()
      failed = .stopped
      return
    }
    let pid = app.processIdentifier
    let token = generation
    let previous = track
    if action != nil { commandFailed = false }
    busy = action != nil || track.name.isEmpty
    let job = Task.detached(priority: .userInitiated) {
      try PlayerEvents(player: player, pid: pid).read(action, previous: previous)
    }
    read = job
    Task { [weak self] in
      let result = await job.result
      guard let self, token == self.generation else { return }
      self.read = nil
      self.busy = false
      switch result {
      case .success(let next):
        self.track = next
        if let volume = next.volume, volume > 0 { self.lastVolume = volume }
        self.updateCover(next)
      case .failure(let error):
        let reason = error as? MediaFailure ?? MediaFailure(error)
        if action != nil && reason == .unavailable {
          self.commandFailed = true
        } else {
          self.disconnect()
          self.failed = reason
          return
        }
      }
      if !self.pending.isEmpty { self.refresh(self.pending.removeFirst()) }
    }
  }
}
