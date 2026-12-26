import SwiftUI

enum Indicator: Int, CaseIterable {
  case cpu = 0
  case ram = 1
  case gpu = 2
  case down = 3
  case up = 4
  case disk = 5
  case swap = 6
  case off = 7
  var name: String {
    [
      L("İşlemci", "CPU"), L("Bellek", "Memory"), "GPU", L("İndirme", "Download"),
      L("Yükleme", "Upload"), L("Boş alan", "Free space"), L("Takas", "Swap"), L("Kapalı", "Off"),
    ][rawValue]
  }
  var symbol: String {
    [
      "cpu", "memorychip", "display", "arrow.down", "arrow.up", "internaldrive",
      "arrow.left.arrow.right", "",
    ][rawValue]
  }
  @MainActor func level(_ m: Monitor) -> UsageLevel {
    switch self {
    case .cpu: return .cpu(m.cpu ?? 0)
    case .gpu: return .cpu(m.gpu ?? 0)
    case .ram: return .pressure(m.pressure)
    default: return .normal
    }
  }
  @MainActor func value(_ m: Monitor) -> String {
    switch self {
    case .cpu: return m.cpu.map { percent($0) } ?? "—"
    case .ram:
      guard let ram = m.ram else { return "—" }
      switch UserDefaults.standard.integer(forKey: "ramUnit") {
      case 1: return whole(ram / 1_048_576) + " MB"
      case 2: return fmt(ram / gb) + " GB"
      default: return percent(100 * ram / capacity)
      }
    case .gpu: return m.gpu.map { percent($0) } ?? "—"
    case .down: return m.down.map(rate) ?? "—"
    case .up: return m.up.map(rate) ?? "—"
    case .disk: return m.disk.map(bytes) ?? "—"
    case .swap: return m.swap.map(bytes) ?? "—"
    case .off: return ""
    }
  }
  static func slot(_ index: Int) -> Self {
    Self(rawValue: UserDefaults.standard.integer(forKey: "slot\(index)")) ?? .off
  }
}
struct Readout: View {
  let m: Monitor
  let index: Int
  var body: some View {
    let _ = m.preferencesVersion
    let metric = Indicator.slot(index)
    let value = metric.value(m)
    let level = metric.level(m)
    HStack(spacing: 3) {
      if metric != .off {
        if index == 1 { Text(value) }
        Image(systemName: metric.symbol).foregroundStyle(level.color(index == 0 ? mint : lilac))
        if index == 0 { Text(value) }
      } else if Indicator.slot(1 - index) == .off && index == 1 {
        Image(systemName: "chevron.down").foregroundStyle(subdued)
      }
    }.foregroundStyle(level.color(ink)).lineLimit(1).minimumScaleFactor(0.65).frame(width: 66).help(
      metric.name + " " + value
    )
    .accessibilityElement(children: .ignore).accessibilityLabel(metric.name).accessibilityValue(
      value + " " + level.title)
  }
}
extension Monitor {
  var interval: TimeInterval {
    switch UserDefaults.standard.integer(forKey: "refresh") {
    case 1: return 1
    case 2: return 2
    case 3: return 5
    default: return open ? 1 : 3
    }
  }
  func select(_ indicator: Indicator, at index: Int) {
    let old = Indicator.slot(index)
    let prefs = UserDefaults.standard
    if indicator != .off && Indicator.slot(1 - index) == indicator {
      prefs.set(old.rawValue, forKey: "slot\(1-index)")
    }
    prefs.set(indicator.rawValue, forKey: "slot\(index)")
    preferencesChanged()
  }
}
struct BarSettings: View {
  let m: Monitor
  @AppStorage("ramUnit") var unit = 0
  @AppStorage("refresh") var refresh = 0
  @AppStorage("showTimer") var showTimer = true
  @State var index = 0
  func setting(_ name: String, _ options: [String], _ selection: Binding<Int>) -> some View {
    HStack {
      Text(name).foregroundStyle(subdued)
      Spacer()
      HStack(spacing: 2) {
        ForEach(options.indices, id: \.self) { i in
          Button {
            selection.wrappedValue = i
            m.preferencesChanged()
          } label: {
            Text(options[i]).font(.system(size: 12, weight: .semibold)).padding(.horizontal, 4)
              .frame(maxWidth: .infinity)
              .frame(height: 24).background(
                selection.wrappedValue == i ? selected : .clear, in: Capsule()
              ).contentShape(Capsule())
          }.accessibilityAddTraits(selection.wrappedValue == i ? .isSelected : [])
        }
      }.padding(3).frame(width: 238).background(tile, in: Capsule())
    }
  }
  var body: some View {
    let _ = m.preferencesVersion
    VStack(spacing: 10) {
      HStack {
        Button {
          m.editor = nil
        } label: {
          Label(L("Geri", "Back"), systemImage: "chevron.backward")
        }.foregroundStyle(subdued)
        Spacer()
        Text(L("Üst çubuk", "Top bar")).font(.headline)
        Spacer()
        Button(L("Sıfırla", "Reset")) {
          m.select(.cpu, at: 0)
          m.select(.ram, at: 1)
          unit = 0
          refresh = 0
          showTimer = true
          index = 0
        }.foregroundStyle(mint).help(L("Üst çubuğu sıfırla", "Reset top bar"))
      }.frame(height: 24)
      HStack(spacing: 8) {
        ForEach(0...1, id: \.self) { i in
          Button {
            index = i
          } label: {
            HStack {
              Text(
                i == 0
                  ? L("Birinci gösterge", "First indicator")
                  : L("İkinci gösterge", "Second indicator")
              ).font(.caption)
              Spacer()
              Readout(m: m, index: i)
            }.padding(.horizontal, 10).frame(height: 36).background(
              tile, in: RoundedRectangle(cornerRadius: 10)
            ).overlay(
              RoundedRectangle(cornerRadius: 10).stroke(
                index == i ? (i == 0 ? mint : lilac) : .clear, lineWidth: 1.5))
          }
        }
      }.environment(\.layoutDirection, .leftToRight)
      LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 4), spacing: 5)
      {
        ForEach(Indicator.allCases, id: \.rawValue) { metric in
          let active = Indicator.slot(index) == metric
          let tint = index == 0 ? mint : lilac
          Button {
            m.select(metric, at: index)
          } label: {
            HStack(spacing: 4) {
              Image(systemName: metric == .off ? "minus.circle" : metric.symbol)
              Text(metric.name)
            }.font(.system(size: 11, weight: .medium)).frame(maxWidth: .infinity).frame(height: 32)
              .foregroundStyle(active ? tint : ink).background(
                active ? tint.opacity(0.16) : tile, in: RoundedRectangle(cornerRadius: 8)
              ).contentShape(Rectangle())
          }.accessibilityAddTraits(active ? .isSelected : [])
        }
      }
      Divider()
      setting(L("Bellek birimi", "Memory unit"), ["%", "MB", "GB"], $unit)
      setting(
        L("Yenileme aralığı", "Refresh interval"), [L("Otomatik", "Auto"), "1 s", "2 s", "5 s"],
        $refresh)
      if Module.focus.enabled {
        HStack {
          Text(L("Odak sayacını göster", "Show focus timer")).foregroundStyle(subdued)
          Spacer()
          Toggle(L("Odak sayacını göster", "Show focus timer"), isOn: $showTimer).labelsHidden()
            .toggleStyle(.switch).controlSize(.small).tint(mint).accessibilityIdentifier(
              "focusTimerSwitch"
            )
            #if !DISTRIBUTION
              .background(FocusBounds())
            #endif
        }
      }
      Spacer(minLength: 0)
    }.lineLimit(1).minimumScaleFactor(0.65).onChange(of: refresh) { m.reschedule() }
  }
}
