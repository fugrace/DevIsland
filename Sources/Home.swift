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
    VStack(spacing: 12) {
      Button {
        m.openMedia()
      } label: {
        VStack(spacing: 10) {
          HStack {
            Text(Module.media.title).font(.headline)
            Spacer()
            Image(systemName: "chevron.forward").font(.caption)
          }
          Spacer(minLength: 0)
          NowPlayingCover(session: session, size: 64)
          Text(
            session.track.name.isEmpty
              ? session.player?.rawValue ?? "Spotify · Apple Music" : session.track.name
          ).font(.system(size: 13, weight: .semibold)).lineLimit(2)
          if !session.track.artist.isEmpty {
            Text(session.track.artist).font(.caption).foregroundStyle(subdued).lineLimit(1)
          }
        }.contentShape(Rectangle())
      }
      if session.player != nil {
        HStack(spacing: 18) {
          Button {
            session.refresh(.previous)
          } label: {
            Image(systemName: "backward.end.fill")
          }.help(L("Önceki", "Previous")).accessibilityLabel(L("Önceki", "Previous"))
          Button {
            session.refresh(.toggle)
          } label: {
            Image(systemName: session.track.playing ? "pause.fill" : "play.fill").frame(
              width: 34, height: 34
            ).background(lilac, in: Circle()).foregroundStyle(light ? Color.white : Color.black)
          }.help(session.track.playing ? L("Duraklat", "Pause") : L("Başlat", "Start"))
            .accessibilityLabel(
              session.track.playing ? L("Duraklat", "Pause") : L("Başlat", "Start"))
          Button {
            session.refresh(.next)
          } label: {
            Image(systemName: "forward.end.fill")
          }.help(L("Sonraki", "Next")).accessibilityLabel(L("Sonraki", "Next"))
        }.disabled(session.busy)
      } else {
        Button {
          m.openMedia()
        } label: {
          Text(L("Bağlan", "Connect")).padding(.horizontal, 18).frame(height: 30).background(
            tile, in: Capsule())
        }
      }
      Spacer(minLength: 0)
    }
  }
}
