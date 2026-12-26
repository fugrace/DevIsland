import SwiftUI

enum HomeCard: String, CaseIterable, Identifiable {
  case system, shortcuts, tools, network, media
  var id: String { rawValue }
  var title: String {
    switch self {
    case .system: return L("Sistem", "System")
    case .shortcuts: return L("Kısayollar", "Shortcuts")
    case .tools: return L("Araçlar", "Tools")
    case .network: return L("Ağ", "Network")
    case .media: return Module.media.title
    }
  }
  var icon: String {
    switch self {
    case .system: return "waveform.path.ecg"
    case .shortcuts: return "square.grid.2x2.fill"
    case .tools: return "timer"
    case .network: return "network"
    case .media: return "music.note"
    }
  }
  var available: Bool {
    switch self {
    case .media: return Module.media.enabled
    case .tools: return Module.shelf.enabled || Module.focus.enabled
    default: return true
    }
  }
}
struct HomeLayout {
  private(set) var cards: [HomeCard] = [.system, .shortcuts, .tools]
  init(saved: [String]? = nil) {
    let decoded = (saved ?? []).compactMap(HomeCard.init(rawValue:))
    if decoded.count == 3 && Set(decoded).count == 3 && decoded.contains(.system) {
      cards = decoded
    }
  }
  var visible: [HomeCard] {
    var result = cards
    for i in cards.indices where !cards[i].available {
      if let other = HomeCard.allCases.first(where: { $0.available && !result.contains($0) }) {
        result[i] = other
      }
    }
    return result
  }
  mutating func move(_ from: Int, _ to: Int) {
    guard cards.indices.contains(from), cards.indices.contains(to) else { return }
    cards = visible
    cards.swapAt(from, to)
  }
  mutating func assign(_ value: HomeCard, to index: Int) {
    guard cards.indices.contains(index), visible[index] != .system, value != .system,
      value.available
    else { return }
    cards = visible
    if let current = cards.firstIndex(of: value) {
      cards.swapAt(index, current)
    } else {
      cards[index] = value
    }
  }
}
extension Dashboard {
  var homeCards: some View {
    HStack(spacing: 14) {
      ForEach(m.layout.visible) { card in
        if card == .system {
          SystemCard(m: m).frame(width: 404)
        } else {
          Group {
            switch card {
            case .tools: UtilityPreview(m: m)
            case .network: NetworkPreview(m: m)
            case .shortcuts: QuickAccess(m: m, library: m.library, preview: true)
            case .media: HomeMedia(m: m, session: m.media)
            case .system: EmptyView()
            }
          }.panelCard().frame(width: 186)
        }
      }
    }.frame(height: 248)
  }
}
struct HomeMedia: View {
  let m: Monitor
  @ObservedObject var session: MediaSession
  var body: some View {
    let track = session.track
    let accent = session.player?.accent ?? lilac
    VStack(spacing: 4) {
      Button {
        m.openMedia()
      } label: {
        HStack {
          Label(
            session.player?.rawValue ?? Module.media.title,
            systemImage: track.playing ? "waveform" : "music.note"
          )
          .font(.system(size: 12, weight: .semibold)).foregroundStyle(accent)
          Spacer()
          Image(systemName: "chevron.forward").font(.caption2).foregroundStyle(subdued)
        }.frame(height: 20).contentShape(Rectangle())
      }
      Spacer(minLength: 0)
      Button {
        m.openMedia()
      } label: {
        VStack(spacing: 4) {
          if session.player == nil {
            RecordSleeve(size: 90, tint: accent)
          } else {
            NowPlayingCover(session: session, size: 84)
          }
          Text(
            track.name.isEmpty
              ? (session.player == nil
                ? "Spotify · Apple Music" : L("Çalan parça yok", "Nothing playing")) : track.name
          )
          .font(.system(size: 13, weight: .semibold)).help(track.name)
          if !track.artist.isEmpty { Text(track.artist).font(.caption).foregroundStyle(subdued) }
        }.frame(maxWidth: .infinity)
      }
      if session.player != nil {
        if track.seekable {
          Playhead(
            track: track, color: accent, seek: { session.seek($0, in: track) }, miniature: true
          )
          .padding(.horizontal, 6).zIndex(1)
        }
        HStack(spacing: 15) {
          Button {
            session.refresh(.previous)
          } label: {
            Image(systemName: "backward.end.fill").frame(width: 28, height: 30)
          }.accessibilityLabel(L("Önceki", "Previous"))
          Button {
            session.refresh(.toggle)
          } label: {
            Image(systemName: track.playing ? "pause.fill" : "play.fill").frame(
              width: 32, height: 32
            )
            .background(accent, in: Circle()).foregroundStyle(light ? Color.white : Color.black)
          }.accessibilityLabel(track.playing ? L("Duraklat", "Pause") : L("Oynat", "Play"))
          Button {
            session.refresh(.next)
          } label: {
            Image(systemName: "forward.end.fill").frame(width: 28, height: 30)
          }.accessibilityLabel(L("Sonraki", "Next"))
        }.environment(\.layoutDirection, .leftToRight)
      } else {
        Spacer(minLength: 0)
        Button {
          m.openMedia()
        } label: {
          Text(L("Bağlan", "Connect")).padding(.horizontal, 18).frame(height: 30)
            .background(accent.opacity(0.14), in: Capsule()).foregroundStyle(accent)
        }
      }
      Spacer(minLength: 0)
    }.lineLimit(1).minimumScaleFactor(0.78)
  }
}
