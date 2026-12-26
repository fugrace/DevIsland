import SwiftUI

struct HomeEditor: View {
  let m: Monitor
  @AppStorage("graphBars") var bars = false
  @Environment(\.accessibilityReduceMotion) var reduceMotion
  @State private var selectedIndex = 0
  @State private var hovered: HomeCard?
  private var selection: HomeCard { m.layout.visible[selectedIndex] }
  private var motion: Animation? { reduceMotion ? nil : .easeInOut(duration: 0.2) }

  var body: some View {
    VStack(spacing: 13) {
      HStack(spacing: 14) {
        Label(L("Ana ekranı düzenle", "Edit home"), systemImage: "slider.horizontal.3").font(
          .headline)
        Spacer()
        Button {
          withAnimation(motion) {
            m.layout = HomeLayout()
            bars = false
            selectedIndex = 0
          }
        } label: {
          Label(L("Sıfırla", "Reset"), systemImage: "arrow.counterclockwise").font(.callout)
        }.foregroundStyle(subdued)
        Button {
          m.editor = nil
        } label: {
          Label(L("Bitti", "Done"), systemImage: "checkmark").font(
            .system(size: 12, weight: .semibold)
          ).padding(.horizontal, 15).frame(height: 29)
            .background(mint, in: Capsule()).foregroundStyle(light ? Color.white : Color.black)
        }.buttonStyle(WidgetButton())
      }
      HStack(spacing: 10) {
        ForEach(m.layout.visible) { card in
          let i = m.layout.visible.firstIndex(of: card) ?? 0
          tilePreview(card, i)
        }
      }.frame(height: 173)
      HStack(spacing: 6) {
        Label(selection.title, systemImage: selection.icon).font(
          .system(size: 12, weight: .semibold)
        ).foregroundStyle(subdued)
        Divider().frame(height: 18).padding(.horizontal, 8)
        if selection == .system {
          ForEach([false, true], id: \.self) { style in
            choice(
              style ? L("Sütun", "Bars") : L("Çizgi", "Line"),
              style ? "chart.bar.fill" : "chart.xyaxis.line", bars == style
            ) { bars = style }
          }
        } else {
          ForEach(HomeCard.allCases.filter { $0 != .system && $0.available }) { option in
            choice(option.title, option.icon, selection == option) {
              m.layout.assign(option, to: selectedIndex)
            }
          }
        }
        Spacer(minLength: 0)
      }.padding(.horizontal, 14).frame(height: 48).background(
        tile, in: RoundedRectangle(cornerRadius: 15))
    }.lineLimit(1).minimumScaleFactor(0.73)
  }
  private func choice(
    _ name: String, _ symbol: String, _ active: Bool, action: @escaping () -> Void
  ) -> some View {
    Button {
      withAnimation(motion, action)
    } label: {
      HStack(spacing: 6) {
        Image(systemName: symbol)
        Text(name)
        if active { Image(systemName: "checkmark").font(.caption2) }
      }.font(.system(size: 12, weight: .semibold)).padding(.horizontal, 12).frame(height: 30)
        .foregroundStyle(active ? mint : ink).background(
          active ? mint.opacity(0.14) : .clear, in: Capsule()
        ).contentShape(Capsule())
    }.buttonStyle(WidgetButton()).accessibilityAddTraits(active ? .isSelected : [])
  }
  private func tilePreview(_ card: HomeCard, _ i: Int) -> some View {
    let active = i == selectedIndex
    return ZStack(alignment: .topTrailing) {
      Button {
        withAnimation(motion) { selectedIndex = i }
      } label: {
        VStack(spacing: 8) {
          HStack(spacing: 6) {
            Image(systemName: active ? "checkmark.circle.fill" : "circle").foregroundStyle(
              active ? mint : subdued)
            Text(card.title).font(.system(size: 13, weight: .semibold))
            Spacer(minLength: 60)
          }.frame(height: 24)
          preview(card).frame(maxWidth: .infinity, maxHeight: .infinity).allowsHitTesting(false)
            .accessibilityHidden(true)
        }.padding(11).frame(height: 173)
          .background(
            active ? mint.opacity(light ? 0.06 : 0.07) : tile,
            in: RoundedRectangle(cornerRadius: 18)
          )
          .overlay(
            RoundedRectangle(cornerRadius: 18).strokeBorder(
              active ? mint : subdued.opacity(hovered == card ? 0.5 : 0.13),
              lineWidth: active ? 1.5 : 1)
          )
          .contentShape(RoundedRectangle(cornerRadius: 18))
      }.accessibilityAddTraits(active ? .isSelected : []).onHover { hovered = $0 ? card : nil }
      HStack(spacing: 4) {
        moveButton(i, -1)
        moveButton(i, 1)
      }.padding(11)
    }.frame(width: card == .system ? 362 : 211)
  }
  private func moveButton(_ i: Int, _ offset: Int) -> some View {
    let valid = m.layout.visible.indices.contains(i + offset)
    return Button {
      withAnimation(motion) {
        m.layout.move(i, i + offset)
        selectedIndex = i + offset
      }
    } label: {
      Image(systemName: offset < 0 ? "chevron.backward" : "chevron.forward").font(
        .system(size: 11, weight: .bold)
      ).frame(width: 24, height: 24).background(selected, in: Circle())
    }.buttonStyle(WidgetButton()).disabled(!valid).opacity(valid ? 1 : 0.27)
      .help(offset < 0 ? L("Öne taşı", "Move earlier") : L("Sona doğru taşı", "Move later"))
      .accessibilityLabel(
        offset < 0 ? L("Öne taşı", "Move earlier") : L("Sona doğru taşı", "Move later"))
  }
  @ViewBuilder private func preview(_ card: HomeCard) -> some View {
    switch card {
    case .system:
      HStack(spacing: 8) {
        Graph(
          title: L("İşlemci", "CPU"), value: Indicator.cpu.value(m), icon: "cpu",
          color: Indicator.cpu.level(m).color(mint), points: m.cpuHistory)
        Graph(
          title: L("Bellek", "Memory"), value: Indicator.ram.value(m), icon: "memorychip",
          color: Indicator.ram.level(m).color(lilac), points: m.ramHistory)
      }
    case .shortcuts:
      let items = m.library.items.isEmpty ? QuickAccess.suggestions : m.library.items
      LazyVGrid(columns: Array(repeating: GridItem(.fixed(46)), count: 3), spacing: 5) {
        ForEach(items.prefix(6)) { item in
          Image(nsImage: item.image).resizable().frame(width: 44, height: 44)
        }
      }
    case .tools:
      VStack(spacing: 10) {
        if Module.focus.enabled {
          Label(Module.focus.title, systemImage: "timer").foregroundStyle(sky).font(.caption)
          Text(m.timeLabel).font(.system(size: 31, weight: .semibold, design: .rounded))
            .monospacedDigit()
        }
        if Module.shelf.enabled {
          Label(Module.shelf.title, systemImage: "tray.full.fill").font(.callout).foregroundStyle(
            lilac
          ).padding(.horizontal, 14).frame(height: 28).background(
            lilac.opacity(0.12), in: Capsule())
        }
      }
    case .media:
      VStack(spacing: 8) {
        NowPlayingCover(session: m.media, size: 54)
        Text(m.media.track.name.isEmpty ? "Spotify · Apple Music" : m.media.track.name).font(
          .callout)
      }
    case .network:
      VStack(spacing: 12) {
        ForEach([Indicator.down, .up], id: \.rawValue) { metric in
          Label(metric.value(m), systemImage: metric.symbol).font(.headline.monospacedDigit())
            .foregroundStyle(metric == .down ? mint : lilac)
        }
      }
    }
  }
}
