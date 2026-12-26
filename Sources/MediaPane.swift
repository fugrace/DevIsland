import SwiftUI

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
  var wide = false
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
  private func option<Icon: View>(
    _ title: String, action: String, tint: Color, web: Bool = false,
    @ViewBuilder icon: () -> Icon
  ) -> some View {
    HStack(spacing: 12) {
      icon().frame(width: 42, height: 42).accessibilityHidden(true)
      Text(title).font(.system(size: 14, weight: .semibold)).lineLimit(1)
      Spacer(minLength: 4)
      HStack(spacing: 6) {
        Text(action).font(.system(size: 12, weight: .semibold)).lineLimit(1)
        Image(systemName: web ? "arrow.up.right" : "chevron.forward").font(.caption2.weight(.bold))
      }.padding(.horizontal, 12).frame(height: 30)
        .foregroundStyle(tint).background(tint.opacity(0.12), in: Capsule())
    }.minimumScaleFactor(0.75).padding(.horizontal, 12)
      .frame(height: 60).background(tile, in: RoundedRectangle(cornerRadius: 15))
      .contentShape(Rectangle())
  }

  private var choices: some View {
    VStack(spacing: 8) {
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
          option(source.rawValue, action: status, tint: source.accent, web: !installed) {
            logo(source, 42)
          }
        }.accessibilityLabel(source.rawValue + ", " + status)
      }
      Button {
        launchError = !NSWorkspace.shared.open(URL(string: "https://music.youtube.com/")!)
      } label: {
        option(
          "YouTube Music", action: L("Tarayıcıda aç", "Open in browser"), tint: light ? .red : ink,
          web: true
        ) {
          ZStack {
            Circle().fill(Color.red.gradient)
            Circle().stroke(Color.white, lineWidth: 1.2).padding(7)
            Image(systemName: "play.fill").font(.system(size: 12)).foregroundStyle(.white).offset(
              x: 1)
          }.frame(width: 35, height: 35)
        }
      }
    }
  }
  @ViewBuilder private var note: some View {
    if let failure = session.failed {
      Text(failure.message).foregroundStyle(light ? .red : .orange)
    } else if launchError {
      Text(L("Uygulama açılamadı", "Could not launch app"))
    } else {
      Text(
        L(
          "Bağlanınca parça bilgileri okunur ve oynatma denetlenir.",
          "Connect to read track details and control playback.")
      ).foregroundStyle(subdued)
    }
  }

  var body: some View {
    Group {
      if let player = session.player {
        NowPlaying(session: session, source: player, wide: wide, open: { open(player) })
      } else if wide {
        HStack(spacing: 24) {
          VStack(spacing: 10) {
            RecordSleeve(size: 112, tint: mint)
            Text(L("Oynatıcı seç", "Choose a player")).font(.system(size: 18, weight: .semibold))
            note.font(.callout).multilineTextAlignment(.center).lineLimit(3).frame(height: 48)
          }.frame(width: 268).padding(.horizontal, 18).frame(maxHeight: .infinity)
            .background(
              LinearGradient(
                colors: [mint.opacity(0.15), tile], startPoint: .topLeading,
                endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 20))
          choices
        }
      } else {
        VStack(spacing: 10) {
          choices
          note.font(.caption).multilineTextAlignment(.center).lineLimit(2).frame(height: 32)
        }
      }
    }.onAppear { update() }
      .onReceive(
        NSWorkspace.shared.notificationCenter.publisher(
          for: NSWorkspace.didLaunchApplicationNotification)
      ) { _ in update() }
      .onReceive(
        NSWorkspace.shared.notificationCenter.publisher(
          for: NSWorkspace.didTerminateApplicationNotification)
      ) { _ in update() }
  }
}

struct RecordSleeve: View {
  let size: CGFloat
  let tint: Color
  var body: some View {
    ZStack {
      Circle().fill(
        AngularGradient(
          colors: [.black, Color(white: 0.23), .black, Color(white: 0.24), .black],
          center: .center))
      ForEach(0..<9, id: \.self) { i in
        Circle().stroke(Color.white.opacity(0.09), lineWidth: 0.6).padding(
          size * (0.05 + Double(i) * 0.03))
      }
      Circle().fill(tint.gradient).frame(width: size * 0.41, height: size * 0.41)
      Circle().fill(.black).frame(width: size * 0.085, height: size * 0.085)
      Circle().strokeBorder(.white.opacity(0.14))
    }.frame(width: size, height: size).shadow(color: .black.opacity(0.24), radius: 7, y: 4)
      .accessibilityHidden(true)
  }
}
