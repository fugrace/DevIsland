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
extension Dashboard {
  var navigation: some View {
    HStack(spacing: 4) {
      ForEach(labels.indices, id: \.self) { i in
        let active = m.tab == i && !m.editingBar
        Button {
          m.editingBar = false
          if m.tab == 3 && (i == 3 || m.shelfOpen) { m.section = nil }
          m.tab = i
          if i == 1 { m.sampleApps(ProcessInfo.processInfo.systemUptime) }
        } label: {
          HStack(spacing: 6) {
            if i == 4 {
              PlayerIcons(size: 20)
            } else {
              Image(
                systemName: [
                  "waveform.path.ecg", "list.bullet.rectangle", "square.grid.2x2.fill",
                  "wrench.and.screwdriver.fill",
                ][i]
              )
              .foregroundStyle(active ? mint : subdued)
            }
            Text(labels[i])
          }.font(.system(size: 12, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.75)
            .foregroundStyle(active ? ink : subdued).padding(.horizontal, 8).frame(height: 30)
            .background(active ? tile : .clear, in: Capsule()).contentShape(Capsule())
        }.buttonStyle(WidgetButton()).accessibilityAddTraits(active ? .isSelected : [])
      }
    }
    .padding(.horizontal, 174)
    .frame(maxWidth: .infinity, alignment: .center)
    .overlay(alignment: .leading) {
      HStack(spacing: 6) {
        if m.tab == 0 && !m.editingBar {
          Button {
            m.editingHome = true
          } label: {
            Image(systemName: "slider.horizontal.3").frame(width: 28, height: 28).background(
              tile, in: Circle())
          }.buttonStyle(WidgetButton()).help(L("Ana ekranı düzenle", "Edit home"))
            .accessibilityLabel(L("Ana ekranı düzenle", "Edit home"))
        }

      }.frame(width: 164, alignment: .leading)
    }
    .overlay(alignment: .trailing) {
      TimelineView(.everyMinute) { context in
        HStack(spacing: 8) {
          Image(systemName: "calendar").foregroundStyle(lilac)
          Text(context.date, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated))
          Text(context.date, style: .time).monospacedDigit().foregroundStyle(ink).fixedSize()
        }.environment(\.locale, Locale(identifier: Language.codes[Language.resolved.rawValue]))
          .font(.system(size: 12, weight: .medium)).foregroundStyle(subdued).lineLimit(1)
          .minimumScaleFactor(0.75)
      }.frame(width: 164, alignment: .trailing)
    }
  }
  var miniSystem: some View {
    Button {
      m.editingBar = false
      m.tab = 0
    } label: {
      VStack(spacing: 12) {
        Graph(
          title: L("İşlemci", "CPU"), value: Indicator.cpu.value(m), icon: "cpu",
          color: Indicator.cpu.level(m).color(mint), points: m.cpuHistory)
        Graph(
          title: L("Bellek", "Memory"), value: Indicator.ram.value(m), icon: "memorychip",
          color: Indicator.ram.level(m).color(lilac), points: m.ramHistory)
      }
    }.buttonStyle(WidgetButton()).help(L("Sistem", "System"))
  }
  var overview: some View {
    VStack(spacing: 13) {
      if m.editingHome {
        HomeEditor(m: m)
      } else {
        navigation
        if m.tab == 0 && !m.editingBar {
          homeCards
        } else {
          HStack(spacing: 18) {
            Group {
              if m.editingBar {
                BarSettings(m: m)
              } else if m.tab == 0 {
                system
              } else if m.tab == 1 {
                apps
              } else if m.tab == 4 {
                MediaPane(session: m.media)
              } else if m.tab == 2 {
                QuickAccess(m: m, library: m.library)
              } else {
                Tools(m: m)
              }
            }.frame(width: 414, height: 242, alignment: .top)
              .id("main-\(m.tab)-\(m.editingBar)-\(m.section?.rawValue ?? -1)").transition(.opacity)
            Divider()
            Group {
              if m.tab == 2 || m.tab == 3 || m.editingBar {
                miniSystem
              } else {
                QuickAccess(m: m, library: m.library, preview: true)
              }
            }.frame(width: 160, height: 230)
            Divider()
            Group {
              if m.tab == 3 && !m.editingBar {
                QuickAccess(m: m, library: m.library, preview: true)
              } else if Module.focus.enabled || Module.shelf.enabled {
                UtilityPreview(m: m)
              } else {
                NetworkPreview(m: m)
              }
            }.frame(maxWidth: .infinity).frame(height: 230)
          }.frame(height: 242)
        }
      }
    }
  }
}
struct NetworkPreview: View {
  @ObservedObject var m: Monitor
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
  @ObservedObject var m: Monitor
  @Environment(\.accessibilityReduceMotion) var reduced
  func open(_ tool: Module) {
    m.editingBar = false
    m.tab = 3
    m.section = tool
  }
  var body: some View {
    VStack(spacing: 12) {
      if Module.focus.enabled {
        Button {
          open(.focus)
        } label: {
          HStack(spacing: 6) {
            Image(systemName: m.resting ? "cup.and.saucer.fill" : "timer").foregroundStyle(sky)
            Text(m.resting ? L("Mola", "Break") : Module.focus.title).font(.headline)
            Spacer()
            Image(systemName: "chevron.forward").font(.caption2).foregroundStyle(subdued)
          }.frame(height: 24).contentShape(Rectangle())
        }
        Spacer(minLength: 0)
        Button {
          open(.focus)
        } label: {
          VStack(spacing: 10) {
            Text(m.timeLabel).font(.system(size: 43, weight: .semibold, design: .rounded))
              .monospacedDigit().foregroundStyle(sky).contentTransition(
                reduced ? .identity : .numericText(countsDown: true)
              ).animation(reduced ? nil : .easeOut(duration: 0.2), value: m.remaining)
            ProgressView(value: Double(m.remaining), total: Double(m.minutes * 60)).tint(sky)
          }.contentShape(Rectangle())
        }
        HStack(spacing: 18) {
          Button {
            m.resetClock()
          } label: {
            Image(systemName: "arrow.counterclockwise").frame(width: 30, height: 30).background(
              tile, in: Circle())
          }.help(L("Sıfırla", "Reset"))
          Button {
            m.startPause()
          } label: {
            Image(systemName: m.deadline == nil ? "play.fill" : "pause.fill").font(.headline)
              .foregroundStyle(light ? Color.white : Color.black).frame(width: 40, height: 40)
              .background(sky, in: Circle()).contentTransition(
                reduced ? .identity : .symbolEffect(.replace))
          }.help(m.deadline == nil ? L("Başlat", "Start") : L("Duraklat", "Pause"))
          Button {
            open(.focus)
          } label: {
            Image(systemName: "slider.horizontal.3").frame(width: 30, height: 30).background(
              tile, in: Circle())
          }.help(L("Ayarlar", "Settings"))
        }.buttonStyle(WidgetButton())
        Spacer(minLength: 0)
      }
      if Module.shelf.enabled {
        Button {
          open(.shelf)
        } label: {
          HStack(spacing: 7) {
            Image(systemName: "tray.full.fill").foregroundStyle(lilac)
            Text(Module.shelf.title).font(.system(size: 12, weight: .semibold))
            Spacer(minLength: 1)
            if !m.files.isEmpty {
              Text("\(m.files.count)").foregroundStyle(lilac)
            } else {
              Image(systemName: "chevron.forward").font(.caption2).foregroundStyle(subdued)
            }
          }.padding(.horizontal, 11).frame(height: 40).background(
            lilac.opacity(0.12), in: RoundedRectangle(cornerRadius: 12)
          ).contentShape(Rectangle())
        }.buttonStyle(WidgetButton()).dropDestination(
          for: URL.self, action: { urls, _ in m.addFiles(urls) }, isTargeted: { _ in })
      }
    }.lineLimit(1).minimumScaleFactor(0.7)
  }
}
