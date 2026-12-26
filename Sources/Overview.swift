import SwiftUI

var sky: Color {
  light ? Color(red: 0.01, green: 0.36, blue: 0.8) : Color(red: 0.27, green: 0.71, blue: 1)
}
struct WidgetButton: ButtonStyle {
  @Environment(\.accessibilityReduceMotion) var reduced
  @State private var over = false
  func makeBody(configuration: Configuration) -> some View {
    configuration.label.brightness(over ? 0.045 : 0)
      .scaleEffect(reduced ? 1 : configuration.isPressed ? 0.94 : over ? 1.04 : 1)
      .onHover { over = $0 }
      .animation(reduced ? nil : .easeOut(duration: 0.14), value: over)
      .animation(reduced ? nil : .easeOut(duration: 0.08), value: configuration.isPressed)
  }
}
extension View {
  func panelCard() -> some View {
    self.padding(13).frame(maxWidth: .infinity, maxHeight: .infinity)
      .background(tile, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
      .overlay(
        RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(ink.opacity(0.055)))
  }
}

extension PanelTab {
  var title: String {
    switch self {
    case .system: return L("Sistem", "System")
    case .processes: return L("İşlemler", "Processes")
    case .shortcuts: return L("Kısayollar", "Shortcuts")
    case .tools: return L("Araçlar", "Tools")
    case .media: return L("Medya", "Media")
    }
  }
  var symbol: String {
    switch self {
    case .system: return "waveform.path.ecg"
    case .processes: return "list.bullet.rectangle"
    case .shortcuts: return "square.grid.2x2.fill"
    case .tools: return "wrench.and.screwdriver"
    case .media: return "music.note"
    }
  }
}

extension Dashboard {
  func tabs(icons: Bool) -> some View {
    HStack(spacing: m.wide ? 5 : 2) {
      ForEach(PanelTab.allCases.filter { $0 != .media || Module.media.enabled }) { tab in
        let active = tab == m.tab
        Button {
          m.navigate(tab)
        } label: {
          HStack(spacing: 5) {
            if icons { Image(systemName: tab.symbol).font(.system(size: 12, weight: .medium)) }
            Text(tab.title).font(.system(size: 12, weight: .semibold)).lineLimit(1)
              .minimumScaleFactor(0.76)
          }.padding(.horizontal, m.wide ? 11 : 6).frame(height: 30)
            .foregroundStyle(active ? mint : subdued)
            .background(active ? mint.opacity(light ? 0.11 : 0.15) : Color.clear, in: Capsule())
            .contentShape(Capsule())
        }.buttonStyle(WidgetButton()).accessibilityAddTraits(active ? .isSelected : [])
      }
    }
  }
  var navigation: some View {
    let sideWidth: CGFloat = 120
    return HStack(spacing: 10) {
      if m.wide {
        Button {
          if m.tab == .system { m.editor = .home } else { m.settings() }
        } label: {
          Image(systemName: m.tab == .system ? "slider.horizontal.3" : "gearshape")
            .frame(width: 30, height: 30).background(tile, in: Circle())
        }.help(m.tab == .system ? L("Ana ekranı düzenle", "Edit home") : L("Ayarlar", "Settings"))
          .accessibilityLabel(
            m.tab == .system ? L("Ana ekranı düzenle", "Edit home") : L("Ayarlar", "Settings"))
          .frame(width: sideWidth, alignment: .leading)
        Spacer(minLength: 0)
      }
      ViewThatFits(in: .horizontal) {
        if m.wide { tabs(icons: true).fixedSize() }
        tabs(icons: false).fixedSize()
        tabs(icons: false)
      }
      if m.wide {
        Spacer(minLength: 0)
        TimelineView(.everyMinute) { ctx in
          HStack(spacing: 7) {
            Text(ctx.date, format: .dateTime.weekday(.abbreviated).day()).foregroundStyle(subdued)
            Text(ctx.date, style: .time).monospacedDigit().foregroundStyle(ink)
          }.font(.system(size: 12, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.8)
        }.frame(width: sideWidth, alignment: .trailing)
      }
    }.frame(height: 32)
  }
  var miniSystem: some View {
    Button {
      m.navigate(.system)
    } label: {
      VStack(spacing: 10) {
        Graph(
          title: Indicator.cpu.name, value: Indicator.cpu.value(m), icon: "cpu",
          color: Indicator.cpu.level(m).color(mint), points: m.cpuHistory)
        Graph(
          title: Indicator.ram.name, value: Indicator.ram.value(m), icon: "memorychip",
          color: Indicator.ram.level(m).color(lilac), points: m.ramHistory)
      }
    }.help(L("Sistem", "System"))
  }
}
struct NetworkPreview: View {
  let m: Monitor
  var body: some View {
    VStack(spacing: 22) {
      ForEach([Indicator.down, .up], id: \.rawValue) { metric in
        VStack(spacing: 9) {
          Label(metric.name, systemImage: metric.symbol).foregroundStyle(
            metric == .down ? mint : lilac)
          Text(metric.value(m)).font(.title2.monospacedDigit())
        }.frame(maxWidth: .infinity)
      }
    }
  }
}
struct UtilityPreview: View {
  let m: Monitor
  @Environment(\.accessibilityReduceMotion) var reduced
  var body: some View {
    VStack(spacing: 6) {
      if Module.focus.enabled {
        Button {
          m.navigate(.tools, to: .focus)
        } label: {
          HStack(spacing: 6) {
            Image(systemName: m.resting ? "cup.and.saucer.fill" : "timer").foregroundStyle(sky)
            Text(m.resting ? L("Mola", "Break") : Module.focus.title).font(.headline)
            Spacer()
            Image(systemName: "chevron.forward").font(.caption).foregroundStyle(subdued)
          }.frame(height: 24).contentShape(Rectangle())
        }
        Spacer(minLength: 0)
        Button {
          m.navigate(.tools, to: .focus)
        } label: {
          ZStack {
            Circle().stroke(sky.opacity(0.13), lineWidth: 5)
            Circle().trim(from: 0, to: CGFloat(m.remaining) / CGFloat(max(1, m.minutes * 60)))
              .stroke(
                sky.opacity(m.deadline == nil ? 0.58 : 1),
                style: StrokeStyle(lineWidth: 5, lineCap: .round)
              )
              .rotationEffect(.degrees(-90))
            Text(m.timeLabel).font(.system(size: 24, weight: .semibold, design: .rounded))
              .monospacedDigit().foregroundStyle(ink)
              .contentTransition(reduced ? .identity : .numericText(countsDown: true))
          }.frame(width: 96, height: 96).contentShape(Circle())
        }.accessibilityLabel(Module.focus.title + " " + m.timeLabel)
        Spacer(minLength: 0)
        HStack(spacing: 10) {
          Button {
            m.resetClock()
          } label: {
            Image(systemName: "arrow.counterclockwise").frame(width: 32, height: 32)
              .background(ink.opacity(0.07), in: Circle())
          }.accessibilityLabel(L("Sıfırla", "Reset")).help(L("Sıfırla", "Reset"))
          Button {
            m.startPause()
          } label: {
            Label(
              m.deadline == nil ? L("Başlat", "Start") : L("Duraklat", "Pause"),
              systemImage: m.deadline == nil ? "play.fill" : "pause.fill"
            )
            .font(.system(size: 12, weight: .semibold)).frame(maxWidth: .infinity).frame(height: 32)
            .background(sky, in: Capsule()).foregroundStyle(light ? Color.white : .black)
          }
        }.buttonStyle(WidgetButton())
      }
      if Module.shelf.enabled {
        Button {
          m.navigate(.tools, to: .shelf)
        } label: {
          HStack(spacing: 6) {
            Image(systemName: "tray.full.fill").foregroundStyle(lilac)
            Text(Module.shelf.title).font(.system(size: 12, weight: .semibold))
            Spacer(minLength: 0)
            if !m.files.isEmpty {
              Text(String(m.files.count)).foregroundStyle(lilac)
            } else {
              Image(systemName: "chevron.forward").font(.caption2).foregroundStyle(subdued)
            }
          }.padding(.horizontal, 10).frame(height: 36)
            .background(lilac.opacity(0.12), in: RoundedRectangle(cornerRadius: 11))
        }.dropDestination(for: URL.self) { urls, _ in m.addFiles(urls) }
      }
    }.lineLimit(1).minimumScaleFactor(0.75)
  }
}
