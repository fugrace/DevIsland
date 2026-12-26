import SwiftUI

enum IslandTheme: Int, CaseIterable {
  case black = 0
  case glass = 1
  case white = 2
  static var current: Self {
    Self(rawValue: UserDefaults.standard.integer(forKey: "theme")) ?? .black
  }
  var title: String { [L("Siyah", "Black"), L("Cam", "Glass"), L("Beyaz", "White")][rawValue] }
}
var light: Bool { IslandTheme.current == .white }
var glass: Bool {
  IslandTheme.current == .glass && !NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency
    && !NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast
}
var ink: Color { light ? Color(white: 0.11) : .white }
var mint: Color {
  light ? Color(red: 0, green: 0.39, blue: 0.30) : Color(red: 0.33, green: 0.94, blue: 0.76)
}
var lilac: Color {
  light ? Color(red: 0.36, green: 0.22, blue: 0.73) : Color(red: 0.70, green: 0.62, blue: 1)
}
var subdued: Color {
  if NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast { return ink }
  return light ? Color(white: 0.34) : Color(white: glass ? 0.85 : 0.71)
}
var tile: Color {
  light
    ? Color(red: 0.946, green: 0.954, blue: 0.967)
    : glass ? Color.white.opacity(0.13) : Color(red: 0.087, green: 0.096, blue: 0.114)
}
var base: Color { light ? .white : glass ? Color.black.opacity(0.58) : .black }
var selected: Color { light ? .white : glass ? Color.white.opacity(0.22) : Color(white: 0.22) }
struct Wing: View {
  let m: Monitor

  static let closeCenter: CGFloat = 21
  var click: () -> Void
  var body: some View {
    let _ = m.preferencesVersion
    GeometryReader { geo in
      let startWidth = m.centered ? m.notchWidth + 148 : 140
      let expansion = max(
        0, min(1, (geo.size.width - startWidth) / (m.centered ? max(1, 452 - startWidth) : 68)))
      let first = 35 + (m.centered ? 312 : 68) * expansion
      ZStack {
        Button(action: click) { base.contentShape(Rectangle()) }.buttonStyle(.plain)
          .accessibilityLabel("DevIsland").accessibilityValue(
            m.open ? L("Genişletildi", "Expanded") : L("Daraltıldı", "Collapsed"))
        HStack(spacing: 0) {
          Button(action: m.close) {
            Circle().fill(Color(red: 1, green: 0.373, blue: 0.341))
              .frame(width: 13, height: 13)
              .overlay {
                if m.overClose {
                  Path { path in
                    path.move(to: CGPoint(x: 3.75, y: 3.75))
                    path.addLine(to: CGPoint(x: 9.25, y: 9.25))
                    path.move(to: CGPoint(x: 9.25, y: 3.75))
                    path.addLine(to: CGPoint(x: 3.75, y: 9.25))
                  }.stroke(
                    Color(red: 0.54, green: 0.09, blue: 0.08),
                    style: StrokeStyle(lineWidth: 1.75, lineCap: .round)
                  ).frame(width: 13, height: 13).allowsHitTesting(false)
                }
              }
              .frame(width: 30, height: 28).contentShape(Rectangle())

          }.help(L("Kapat", "Close")).accessibilityLabel(L("Kapat", "Close"))
          Button(action: m.settings) {
            Image(systemName: "gearshape").frame(width: 30, height: 28).contentShape(Rectangle())
          }.help(L("Ayarlar", "Settings")).accessibilityLabel(L("Ayarlar", "Settings"))
        }.font(.system(size: 14, weight: .medium)).buttonStyle(.plain)
          .position(x: Self.closeCenter + 15, y: geo.size.height / 2).opacity(expansion)
          .allowsHitTesting(m.open)
        if !m.banner.isEmpty && !m.open {
          HStack(spacing: 3) {
            Image(systemName: "timer").foregroundStyle(mint)
            Text(m.banner).lineLimit(1).minimumScaleFactor(0.6)
          }.frame(width: 68).position(
            x: first, y: geo.size.height / 2
          ).allowsHitTesting(false)
        } else if m.deadline != nil && !m.open && UserDefaults.standard.bool(forKey: "showTimer") {
          Text(m.timeLabel).foregroundStyle(mint).position(x: first, y: geo.size.height / 2)
            .allowsHitTesting(false)
        } else {
          Readout(m: m, index: 0).position(x: first, y: geo.size.height / 2).allowsHitTesting(false)
        }
        Readout(m: m, index: 1).position(x: geo.size.width - 35, y: geo.size.height / 2)
          .allowsHitTesting(false)
      }.font(.system(size: 12, weight: .semibold, design: .rounded)).monospacedDigit()
        .foregroundStyle(ink).environment(\.colorScheme, light ? .light : .dark)
    }.dropDestination(
      for: URL.self, action: { urls, _ in m.addFiles(urls) },
      isTargeted: {
        if $0 && NSPasteboard(name: .drag).types?.contains(.fileURL) == true { m.dragEntered() }
      })
  }
}
struct Dashboard: View {
  let m: Monitor
  @Environment(\.accessibilityReduceMotion) var reduceMotion

  var body: some View {
    if m.open || m.closing { content }
  }
  @ViewBuilder private var content: some View {
    let _ = m.preferencesVersion
    Group {
      if m.editingBar {
        BarSettings(m: m).frame(maxWidth: 480, maxHeight: .infinity)
      } else if m.editingHome && m.wide {
        HomeEditor(m: m)
      } else {
        VStack(spacing: 14) {
          navigation
          Group {
            if m.wide && m.tab == .system {
              homeCards
            } else if m.tab == .media {
              MediaPane(session: m.media, wide: m.wide)
            } else if m.wide {
              HStack(spacing: 16) {
                page.frame(width: 548)
                if m.tab == .processes || m.tab == .shortcuts {
                  miniSystem.frame(maxWidth: .infinity)
                } else {
                  QuickAccess(m: m, library: m.library, preview: true).panelCard()
                }
              }
            } else {
              page
            }
          }.frame(height: 248)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.14), value: m.tab)
        }
      }
    }
    .padding(.horizontal, 20).padding(.top, 10).padding(.bottom, 16)
    .frame(width: m.panelWidth, height: Monitor.panelHeight)
    .font(.system(size: 13, weight: .medium)).buttonStyle(.plain)
    .foregroundStyle(ink).background(base)
    .overlay(alignment: .bottom) {
      if !m.banner.isEmpty {
        Label(m.banner, systemImage: "timer").font(.callout).padding(10)
          .foregroundStyle(ink).background(tile, in: Capsule()).allowsHitTesting(false)
      }
    }
    .id(m.appearanceVersion)
    .environment(\.layoutDirection, Language.rtl ? .rightToLeft : .leftToRight)
    .environment(\.colorScheme, light ? .light : .dark)
    .environment(\.locale, Language.locale)
  }

  @ViewBuilder var page: some View {
    switch m.tab {
    case .system: SystemCard(m: m)
    case .processes: ProcessList(model: m.processes)
    case .shortcuts: QuickAccess(m: m, library: m.library)
    case .tools: Tools(m: m)
    case .media: MediaPane(session: m.media)
    }
  }
}

struct SystemCard: View {
  let m: Monitor
  private func stat(_ icon: String, _ label: String, _ value: String, _ color: Color = ink)
    -> some View
  {
    HStack(spacing: 5) {
      Image(systemName: icon).frame(width: 15).foregroundStyle(subdued)
      Text(label).foregroundStyle(subdued)
      Spacer(minLength: 2)
      Text(value).monospacedDigit().foregroundStyle(color)
    }.font(.system(size: 12, weight: .medium)).lineLimit(1).minimumScaleFactor(0.78)
      .accessibilityElement(children: .combine)
  }
  var body: some View {
    VStack(spacing: 12) {
      HStack(spacing: 10) {
        Graph(
          title: Indicator.cpu.name, value: Indicator.cpu.value(m), icon: "cpu",
          color: Indicator.cpu.level(m).color(mint), points: m.cpuHistory)
        Graph(
          title: Indicator.ram.name,
          value: m.ram.map { fmt($0 / gb) + " / " + whole(capacity / gb) + " GB" } ?? "—",
          icon: "memorychip", color: Indicator.ram.level(m).color(lilac), points: m.ramHistory)
      }
      VStack(spacing: 10) {
        HStack(spacing: 18) {
          stat("display", "GPU", Indicator.gpu.value(m), Indicator.gpu.level(m).color(ink))
          stat(
            "gauge.with.dots.needle.50percent", L("Bellek baskısı", "Pressure"),
            m.pressure == 0 ? "—" : UsageLevel.pressure(m.pressure).title,
            UsageLevel.pressure(m.pressure).color(mint))
        }
        HStack(spacing: 18) {
          stat("internaldrive", Indicator.disk.name, Indicator.disk.value(m))
          stat("arrow.left.arrow.right", Indicator.swap.name, Indicator.swap.value(m))
        }
        Divider()
        HStack(spacing: 18) {
          stat("arrow.down", Indicator.down.name, Indicator.down.value(m), mint)
          stat("arrow.up", Indicator.up.name, Indicator.up.value(m), lilac)
        }
      }.padding(.horizontal, 13).frame(maxHeight: .infinity).background(
        tile, in: RoundedRectangle(cornerRadius: 16))
    }.frame(height: 248)
  }
}

private struct ProcessList: View {
  @Bindable var model: ProcessListModel
  var body: some View {
    let query = model.query.trimmingCharacters(in: .whitespacesAndNewlines)
    let results = Entry.ordered(model.entries.filter { $0.matches(query) }, byRAM: model.sortRAM)
    VStack(spacing: 6) {
      HStack(spacing: 6) {
        ProcessSearch(text: $model.query).frame(height: 24)
        ForEach([false, true], id: \.self) { ram in
          Button {
            model.sortRAM = ram
          } label: {
            Text((ram ? "RAM" : "CPU") + (model.sortRAM == ram ? " ↓" : ""))
              .frame(width: ram ? 86 : 78, alignment: .trailing).contentShape(Rectangle())
          }.foregroundStyle(model.sortRAM == ram ? (ram ? lilac : mint) : subdued)
            .accessibilityAddTraits(model.sortRAM == ram ? .isSelected : [])
        }
      }.padding(.horizontal, 6).font(.caption)
      ScrollView {
        LazyVStack(spacing: 0) {
          ForEach(results) { entry in
            ProcessGroup(
              entry: entry, sortRAM: model.sortRAM, query: query,
              expanded: Binding(
                get: { model.expanded.contains(entry.id) },
                set: { value in
                  if value {
                    model.expanded.insert(entry.id)
                  } else {
                    model.expanded.remove(entry.id)
                  }
                }))
          }
        }
      }.id(query).frame(height: 186)
        .overlay {
          if results.isEmpty {
            if model.unavailable {
              Text(L("Veri alınamadı", "Data unavailable")).foregroundStyle(subdued)
            } else if model.entries.isEmpty {
              ProgressView().controlSize(.small)
            } else {
              Text(L("Sonuç bulunamadı", "No results")).foregroundStyle(subdued)
            }
          }
        }
      HStack {
        Text(
          PanelTab.processes.title + " · "
            + results.reduce(0) { $0 + $1.processes.count }.formatted(
              .number.locale(Language.locale))
        ).foregroundStyle(subdued)
        Spacer()
        Button {
          NSWorkspace.shared.open(
            URL(fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app"))
        } label: {
          Label(L("Etkinlik Monitörü", "Activity Monitor"), systemImage: "waveform.path.ecg")
            .foregroundStyle(mint)
        }
      }.font(.caption)
    }
  }
}

private struct ProcessSearch: NSViewRepresentable {
  @Binding var text: String
  func makeCoordinator() -> Coordinator { Coordinator($text) }
  func makeNSView(context: Context) -> NSSearchField {
    let field = NSSearchField()
    field.delegate = context.coordinator
    field.placeholderString = L("Uygulama veya PID ara", "Search apps or PID")
    field.setAccessibilityLabel(field.placeholderString)
    field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    return field
  }
  func updateNSView(_ field: NSSearchField, context: Context) {
    if field.stringValue != text { field.stringValue = text }
  }
  final class Coordinator: NSObject, NSSearchFieldDelegate {
    let text: Binding<String>
    init(_ text: Binding<String>) { self.text = text }
    func controlTextDidChange(_ notification: Notification) {
      if let field = notification.object as? NSSearchField { text.wrappedValue = field.stringValue }
    }
  }
}
