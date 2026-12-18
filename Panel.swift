import SwiftUI

func percent(_ s: String) -> String { L("%" + s, s + "%") }
enum IslandTheme: Int, CaseIterable {
  case black, glass, white
  static var current: Self {
    Self(rawValue: UserDefaults.standard.integer(forKey: "theme")) ?? .black
  }
  var title: String { [L("Siyah", "Black"), L("Cam", "Glass"), L("Beyaz", "White")][rawValue] }
}
var light: Bool { IslandTheme.current == .white }
var glass: Bool { IslandTheme.current == .glass }
var ink: Color { light ? Color(white: 0.11) : .white }
var mint: Color {
  light ? Color(red: 0, green: 0.39, blue: 0.30) : Color(red: 0.33, green: 0.94, blue: 0.76)
}
var lilac: Color {
  light ? Color(red: 0.36, green: 0.22, blue: 0.73) : Color(red: 0.70, green: 0.62, blue: 1)
}
var subdued: Color { light ? Color(white: 0.36) : Color(white: glass ? 0.83 : 0.69) }
var tile: Color {
  light ? Color(white: 0.93) : glass ? Color.white.opacity(0.13) : Color(white: 0.095)
}
var base: Color { light ? .white : glass ? Color.black.opacity(0.47) : .black }
var selected: Color { light ? .white : glass ? Color.white.opacity(0.22) : Color(white: 0.22) }
struct Wing: View {
  @ObservedObject var m: Monitor

  static let closeCenter: CGFloat = 21
  var click: () -> Void
  var body: some View {
    GeometryReader { geo in
      let startWidth = m.centered ? m.notchWidth + 148 : 140
      let expansion = max(
        0, min(1, (geo.size.width - startWidth) / (m.centered ? max(1, 452 - startWidth) : 68)))
      let first = 35 + (m.centered ? 312 : 68) * expansion
      ZStack {
        base.contentShape(Rectangle()).onTapGesture(perform: click)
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
struct Graph: View {
  let title: String, value: String, icon: String, color: Color, points: [Double]
  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      Label(title, systemImage: icon).font(.system(size: 12, weight: .medium)).foregroundStyle(
        color)
      Text(value).font(.system(size: 23, weight: .semibold, design: .rounded)).monospacedDigit()
      Canvas { ctx, size in
        var line = Path()
        for (i, p) in points.enumerated() {
          let x = size.width * CGFloat(i) / CGFloat(max(points.count - 1, 1))
          let pt = CGPoint(x: x, y: max(1, size.height * (1 - p / 100) - 1))
          if i == 0 { line.move(to: pt) } else { line.addLine(to: pt) }
        }
        ctx.stroke(line, with: .color(color), lineWidth: 1.8)
        line.addLine(to: CGPoint(x: size.width, y: size.height))
        line.addLine(to: CGPoint(x: 0, y: size.height))
        line.closeSubpath()
        ctx.fill(
          line,
          with: .linearGradient(
            Gradient(colors: [color.opacity(0.45), color.opacity(0.02)]), startPoint: .zero,
            endPoint: CGPoint(x: 0, y: size.height)))
      }.frame(height: 44)
    }.padding(13).frame(maxWidth: .infinity, alignment: .leading).background(
      tile, in: RoundedRectangle(cornerRadius: 15))
  }
}
struct Dashboard: View {
  @ObservedObject var m: Monitor
  var labels: [String] {
    [
      L("Sistem", "System"), L("Uygulamalar", "Processes"), L("Hızlı Erişim", "Shortcuts"),
      L("Araçlar", "Tools"),
    ]
  }
  var body: some View {
    Group {
      if m.editingBar {
        BarSettings(m: m)
      } else {
        VStack(spacing: 14) {
          HStack(spacing: 3) {
            ForEach(0..<4, id: \.self) { i in
              Button {
                if m.tab == 3 && (i == 3 || m.shelfOpen) { m.section = nil }
                m.tab = i
                if i == 1 { m.sampleApps(ProcessInfo.processInfo.systemUptime) }
              } label: {
                Text(labels[i]).lineLimit(1).minimumScaleFactor(0.7).font(
                  .system(size: 12, weight: .semibold)
                ).foregroundStyle(
                  m.tab == i ? ink : subdued
                )
                .frame(maxWidth: .infinity).frame(height: 27).background(
                  m.tab == i ? selected : .clear, in: Capsule()
                ).contentShape(Capsule())
              }
            }
          }.padding(3).background(tile, in: Capsule())
          Group {
            if m.tab == 0 {
              system
            } else if m.tab == 1 {
              apps
            } else if m.tab == 3 {
              Tools(m: m)
            } else {
              QuickAccess(m: m, library: m.library)
            }
          }.frame(
            height: 242, alignment: .top
          ).id("tab-\(m.tab)-\(m.section?.rawValue ?? -1)").transition(
            .opacity.combined(with: .offset(y: 5)))
        }
      }
    }.padding(.horizontal, 19).padding(.top, 6).padding(.bottom, 15).frame(width: 452, height: 310)
      .foregroundStyle(ink).font(.system(size: 13, weight: .medium)).buttonStyle(.plain)
      .animation(
        NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? nil : .easeOut(duration: 0.16),
        value: m.tab
      )
      .animation(
        NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? nil : .easeOut(duration: 0.16),
        value: m.section
      )
      .background(base)
      .overlay(alignment: .bottom) {
        if !m.banner.isEmpty {
          Label(m.banner, systemImage: "timer").padding(7).background(
            light ? Color.white : Color.black, in: Capsule()
          )
          .foregroundStyle(mint)
          .allowsHitTesting(false)
        }
      }

      .id(Language.resolved.rawValue).environment(
        \.layoutDirection, Language.rtl ? .rightToLeft : .leftToRight
      )
      .environment(\.colorScheme, light ? .light : .dark)
  }
  func pair(_ key: String, _ val: String, _ tint: Color = ink) -> some View {
    HStack {
      Text(key).foregroundStyle(subdued)
      Spacer()
      Text(val).monospacedDigit().foregroundStyle(tint)
    }.frame(maxWidth: .infinity)
  }
  var system: some View {
    VStack(spacing: 15) {
      HStack(spacing: 10) {
        Graph(
          title: L("İşlemci", "CPU"), value: percent(String(Int(m.cpu.rounded()))), icon: "cpu",
          color: mint,
          points: m.cpuHistory)
        Graph(
          title: L("Bellek", "Memory"), value: fmt(m.ram / gb) + " / \(Int(capacity/gb)) GB",
          icon: "memorychip",
          color: lilac, points: m.ramHistory)
      }
      HStack(spacing: 28) {
        pair("GPU", m.gpu.map { percent(String(Int($0))) } ?? "—")
        pair(L("Takas", "Swap"), bytes(m.swap))
      }
      HStack(spacing: 28) {
        pair(L("Boş alan", "Free space"), bytes(m.disk))
        pair(
          L("Bellek baskısı", "Pressure"),
          m.pressure == 1
            ? L("Normal", "Normal")
            : m.pressure == 2
              ? L("Yüksek", "High") : m.pressure == 4 ? L("Kritik", "Critical") : "—",
          m.pressure == 1 ? mint : .orange)
      }
      Divider()
      HStack {
        Image(systemName: "arrow.down").foregroundStyle(mint)
        Text(rate(m.down))
        Spacer()
        Image(systemName: "arrow.up").foregroundStyle(lilac)
        Text(rate(m.up))

      }.monospacedDigit()
    }.padding(.top, 2)
  }
  var apps: some View {
    VStack(spacing: 10) {
      HStack {
        Text(L("Uygulama / işlem", "App / process")).foregroundStyle(subdued)
        Spacer()
        Button("CPU" + (!m.sortRAM ? " ↓" : "")) { m.sortRAM = false }.foregroundStyle(
          m.sortRAM ? subdued : mint
        ).frame(width: 78, alignment: .trailing)
        Button("RAM" + (m.sortRAM ? " ↓" : "")) { m.sortRAM = true }.foregroundStyle(
          m.sortRAM ? lilac : subdued
        ).frame(width: 86, alignment: .trailing)
      }.font(.caption)
      ScrollView {
        LazyVStack(spacing: 0) {
          ForEach(m.entries.sorted { m.sortRAM ? $0.ram > $1.ram : $0.cpu > $1.cpu }) { e in
            HStack {
              if let icon = e.icon {
                Image(nsImage: icon).resizable().frame(width: 20, height: 20)
              } else {
                Image(systemName: "gearshape.2").frame(width: 20).foregroundStyle(subdued)
              }
              Text(e.name).lineLimit(1).truncationMode(.middle)
              if e.count > 1 { Text("×\(e.count)").font(.caption).foregroundStyle(subdued) }
              Spacer()
              Text(percent(fmt(e.cpu))).frame(width: 78, alignment: .trailing).foregroundStyle(mint)
              Text(bytes(e.ram)).frame(width: 86, alignment: .trailing).foregroundStyle(lilac)
            }.monospacedDigit().frame(height: 31)
          }
        }
      }.frame(height: 186).scrollIndicators(.hidden)
      HStack {
        Text(L("1 çekirdek = %100", "1 core = 100%")).foregroundStyle(subdued)
        Spacer()
        Button(L("Etkinlik Monitörü ↗", "Activity Monitor ↗")) {
          NSWorkspace.shared.open(
            URL(fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app"))
        }.foregroundStyle(mint)
      }.font(.caption)
    }
  }
}
