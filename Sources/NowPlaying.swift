import SwiftUI

struct NowPlaying: View {
  @ObservedObject var session: MediaSession
  let source: Player
  let wide: Bool
  let open: () -> Void
  @Environment(\.accessibilityReduceMotion) var reduced
  private var track: Track { session.track }
  private var tint: Color { session.tint ?? source.accent }

  var body: some View {
    HStack(spacing: 26) {
      if wide { cover(208) }
      VStack(spacing: 0) {
        header
        Spacer(minLength: 4)
        HStack(spacing: 14) {
          if !wide { cover(78) }
          metadata
        }
        Spacer(minLength: 4)
        if track.seekable {
          Playhead(track: track, color: source.accent, seek: { session.seek($0, in: track) })
            .padding(.horizontal, 2).zIndex(1)
        } else if session.busy && track.name.isEmpty {
          ProgressView().controlSize(.small).frame(height: 24)
        }
        Spacer(minLength: 5)
        transport
      }
    }
    .padding(.horizontal, wide ? 20 : 16).padding(.vertical, wide ? 20 : 12)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background {
      ZStack {
        tile
        LinearGradient(
          colors: [tint.opacity(light ? 0.26 : 0.41), tint.opacity(0.06), .clear],
          startPoint: .topLeading, endPoint: .bottomTrailing)
        RadialGradient(
          colors: [source.accent.opacity(0.09), .clear], center: .bottomTrailing,
          startRadius: 0, endRadius: 260)
      }.clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
    .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(ink.opacity(0.08)))
  }

  private func cover(_ size: CGFloat) -> some View {
    Button(action: open) {
      Group {
        if session.cover != nil {
          NowPlayingCover(session: session, size: size)
        } else {
          RecordSleeve(size: size * 0.88, tint: source.accent)
        }
      }.frame(width: size, height: size).shadow(color: .black.opacity(0.22), radius: 9, y: 5)
    }.help(L("Uygulamayı aç", "Open app")).accessibilityLabel(source.rawValue)
  }

  private var header: some View {
    HStack(spacing: 8) {
      if source == .spotify, let logo = Player.spotifyLogo {
        Image(nsImage: logo).resizable().scaledToFit().frame(width: 19, height: 19)
      } else {
        Image(systemName: "music.note").foregroundStyle(source.accent)
      }
      Text(source.rawValue).font(.system(size: 13, weight: .semibold))
      if track.playing {
        Image(systemName: "waveform").foregroundStyle(source.accent)
          .symbolEffect(.variableColor.iterative, options: .repeating, isActive: !reduced)
          .accessibilityLabel(L("Çalıyor", "Playing"))
      }
      Spacer(minLength: 2)
      if let volume = track.volume {
        Button {
          session.mute()
        } label: {
          Image(
            systemName: volume == 0
              ? "speaker.slash.fill" : volume < 40 ? "speaker.wave.1.fill" : "speaker.wave.2.fill"
          )
          .frame(width: 24, height: 28).contentShape(Rectangle())
        }.help(volume == 0 ? L("Sesi aç", "Unmute") : L("Sessize al", "Mute"))
          .accessibilityLabel(volume == 0 ? L("Sesi aç", "Unmute") : L("Sessize al", "Mute"))
        PlaybackSlider(
          label: L("Ses düzeyi", "Volume"), value: Double(volume), maximum: 100, step: 5,
          color: ink, format: { percent($0) },
          commit: { session.refresh(.volume(Int($0.rounded()))) }
        )
        .frame(width: wide ? 90 : 68).padding(.trailing, 8)
        Divider().frame(height: 15)
      }
      Button(action: open) {
        Image(systemName: "arrow.up.right.square").frame(width: 26, height: 28).contentShape(
          Rectangle())
      }.help(L("Uygulamayı aç", "Open app")).accessibilityLabel(L("Uygulamayı aç", "Open app"))
      Button {
        session.disconnect()
      } label: {
        Image(systemName: "eject.fill").frame(width: 26, height: 28).contentShape(Rectangle())
      }.help(L("Bağlantıyı kes", "Disconnect")).accessibilityLabel(
        L("Bağlantıyı kes", "Disconnect"))
    }.font(.system(size: 14, weight: .medium)).frame(height: 28)
      .lineLimit(1).minimumScaleFactor(0.8).zIndex(2)
  }

  private var metadata: some View {
    VStack(alignment: .leading, spacing: 4) {
      Text(track.name.isEmpty ? L("Çalan parça yok", "Nothing playing") : track.name)
        .font(.system(size: wide ? 26 : 18, weight: .bold, design: .rounded))
        .foregroundStyle(ink).help(track.name)
      if !track.artist.isEmpty {
        Text(track.artist).font(.system(size: wide ? 16 : 14, weight: .medium)).help(track.artist)
      }
      if session.commandFailed {
        Text(L("Oynatıcı komutu reddetti.", "Player rejected this control.")).font(.caption)
          .foregroundStyle(light ? .red : .orange)
      } else if !track.album.isEmpty {
        Text(track.album).font(.system(size: wide ? 13 : 12)).foregroundStyle(subdued).help(
          track.album)
      }
    }.lineLimit(1).truncationMode(.tail).frame(maxWidth: .infinity, alignment: .leading)
  }

  private func control(
    _ icon: String, _ label: String, active: Bool? = nil, size: CGFloat = 18,
    action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      Image(systemName: icon).font(.system(size: size, weight: .semibold))
        .foregroundStyle(active == true ? source.accent : active == false ? subdued : ink)
        .frame(width: wide ? 40 : 34, height: 40).contentShape(Rectangle())
        .overlay(alignment: .bottom) {
          if active == true { Circle().fill(source.accent).frame(width: 4, height: 4) }
        }
    }.buttonStyle(WidgetButton()).help(label).accessibilityLabel(label)
      .accessibilityAddTraits(active == true ? .isSelected : [])
  }

  private var transport: some View {
    HStack(spacing: wide ? 18 : 12) {
      if let shuffled = track.shuffled {
        control("shuffle", L("Karıştır", "Shuffle"), active: shuffled, size: 16) {
          session.refresh(.shuffle(!shuffled))
        }
      }
      if track.seekable {
        control("gobackward.15", L("15 saniye geri", "Back 15 seconds")) { session.skip(-15) }
      }
      control("backward.end.fill", L("Önceki", "Previous"), size: 20) { session.refresh(.previous) }
      Button {
        session.refresh(.toggle)
      } label: {
        Image(systemName: track.playing ? "pause.fill" : "play.fill")
          .font(.system(size: 21, weight: .bold)).offset(x: track.playing ? 0 : 1)
          .frame(width: 48, height: 48).background(source.accent, in: Circle())
          .foregroundStyle(light ? Color.white : Color.black)
      }.buttonStyle(WidgetButton()).help(
        track.playing ? L("Duraklat", "Pause") : L("Oynat", "Play")
      )
      .accessibilityLabel(track.playing ? L("Duraklat", "Pause") : L("Oynat", "Play"))
      .keyboardShortcut(.space, modifiers: [])
      control("forward.end.fill", L("Sonraki", "Next"), size: 20) { session.refresh(.next) }
      if track.seekable {
        control("goforward.15", L("15 saniye ileri", "Forward 15 seconds")) { session.skip(15) }
      }
      if let mode = track.repeating {
        control(
          mode == .one ? "repeat.1" : "repeat",
          mode == .one ? L("Parçayı tekrarla", "Repeat one") : L("Tekrarla", "Repeat"),
          active: mode != .off, size: 16
        ) {
          session.refresh(.repeatMode(mode.next(for: source)))
        }
      }
    }.frame(maxWidth: .infinity).environment(\.layoutDirection, .leftToRight)
  }
}
