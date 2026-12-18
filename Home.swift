import SwiftUI

enum HomeCard: String, CaseIterable, Identifiable {
  case system, shortcuts, tools, network, media
  var id: String { rawValue }
  var title: String {
    switch self {
    case .system: return L("Sistem", "System")
    case .shortcuts: return L("Hızlı Erişim", "Shortcuts")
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
    HStack(spacing: 18) {
      ForEach(m.layout.visible) { card in
        if card != m.layout.visible.first { Divider() }
        Group {
          switch card {
          case .system: system
          case .tools: UtilityPreview(m: m)
          case .network: NetworkPreview(m: m).frame(maxHeight: .infinity)
          case .shortcuts: QuickAccess(m: m, library: m.library, preview: true)
          case .media: HomeMedia(m: m, session: m.media)
          }
        }.frame(
          width: card == .system ? 414 : 159, height: card == .system ? 242 : 230, alignment: .top)
      }
    }.frame(height: 242)
  }
}
struct HomeMedia: View {
  @ObservedObject var m: Monitor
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
          PlayerIcons(size: 64, active: session.player)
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
          }.help(L("Önceki", "Previous"))
          Button {
            session.refresh(.toggle)
          } label: {
            Image(systemName: session.track.playing ? "pause.fill" : "play.fill").frame(
              width: 34, height: 34
            ).background(lilac, in: Circle()).foregroundStyle(light ? Color.white : Color.black)
          }.help(session.track.playing ? L("Duraklat", "Pause") : L("Başlat", "Start"))
          Button {
            session.refresh(.next)
          } label: {
            Image(systemName: "forward.end.fill")
          }.help(L("Sonraki", "Next"))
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
struct HomeEditor: View {
  @ObservedObject var m: Monitor
  @AppStorage("graphBars") var bars = false
  @Environment(\.accessibilityReduceMotion) var reduceMotion
  var body: some View {
    VStack(spacing: 15) {
      HStack {
        Label(L("Ana ekranı düzenle", "Edit home"), systemImage: "slider.horizontal.3").font(
          .headline)
        Spacer()
        Button(L("Sıfırla", "Reset")) {
          m.layout = HomeLayout()
          bars = false
        }.foregroundStyle(subdued)
        Button {
          m.editingHome = false
        } label: {
          Text(L("Bitti", "Done")).padding(.horizontal, 16).frame(height: 28).background(
            mint, in: Capsule()
          ).foregroundStyle(light ? Color.white : Color.black)
        }
      }
      HStack(spacing: 12) {
        ForEach(m.layout.visible) { card in
          let index = m.layout.visible.firstIndex(of: card) ?? 0
          VStack(spacing: 12) {
            HStack {
              Button {
                m.layout.move(index, index - 1)
              } label: {
                Image(systemName: "chevron.backward").frame(width: 26, height: 26).background(
                  selected, in: Circle())
              }.disabled(index == 0).help(L("Öne taşı", "Move earlier"))
              Spacer()
              Label(card.title, systemImage: card.icon).font(.headline).foregroundStyle(mint)
              Spacer()
              Button {
                m.layout.move(index, index + 1)
              } label: {
                Image(systemName: "chevron.forward").frame(width: 26, height: 26).background(
                  selected, in: Circle())
              }.disabled(index == 2).help(L("Sona doğru taşı", "Move later"))
            }
            if card == .system {
              HStack {
                ForEach([false, true], id: \.self) { useBars in
                  Button {
                    bars = useBars
                  } label: {
                    VStack(spacing: 10) {
                      Image(systemName: useBars ? "chart.bar.fill" : "chart.xyaxis.line").font(
                        .title)
                      Text(useBars ? L("Sütun", "Bars") : L("Çizgi", "Line"))
                    }.frame(maxWidth: .infinity).frame(height: 124).background(
                      bars == useBars ? mint.opacity(0.12) : selected,
                      in: RoundedRectangle(cornerRadius: 12)
                    ).foregroundStyle(bars == useBars ? mint : subdued)
                  }
                }
              }
            } else {
              VStack(spacing: 4) {
                ForEach(HomeCard.allCases.filter { $0 != .system && $0.available }) { option in
                  Button {
                    m.layout.assign(option, to: index)
                  } label: {
                    HStack {
                      Image(systemName: option.icon).frame(width: 18)
                      Text(option.title)
                      Spacer()
                      if card == option { Image(systemName: "checkmark") }
                    }.padding(.horizontal, 10).frame(height: 28).background(
                      card == option ? mint.opacity(0.13) : .clear,
                      in: RoundedRectangle(cornerRadius: 8)
                    ).foregroundStyle(card == option ? mint : ink).contentShape(Rectangle())
                  }
                }
              }.frame(height: 124, alignment: .top)
            }
          }.padding(12).frame(maxWidth: .infinity).background(
            tile, in: RoundedRectangle(cornerRadius: 17))
        }
      }.animation(reduceMotion ? nil : .easeInOut(duration: 0.18), value: m.layout.visible)
      Text(
        L(
          "Kartları oklarla sırala. Değişiklikler otomatik kaydedilir.",
          "Use the arrows to reorder cards. Changes are saved automatically.")
      ).font(.caption).foregroundStyle(subdued)
    }.lineLimit(1).minimumScaleFactor(0.75)
  }
}
