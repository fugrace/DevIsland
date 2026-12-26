import SwiftUI

enum UsageLevel {
  case normal, high, critical
  static func cpu(_ percent: Double) -> Self {
    percent >= 95 ? .critical : percent >= 80 ? .high : .normal
  }
  static func pressure(_ value: Int32) -> Self {
    value == 4 ? .critical : value == 2 ? .high : .normal
  }
  static func memory(_ bytes: Double) -> Self {
    let fraction = bytes / capacity
    return fraction >= 0.4 ? .critical : fraction >= 0.2 ? .high : .normal
  }
  var title: String {
    switch self {
    case .high: return L("Yüksek", "High")
    case .critical: return L("Kritik", "Critical")
    case .normal: return L("Normal", "Normal")
    }
  }
  func color(_ fallback: Color) -> Color {
    switch self {
    case .normal: return fallback
    case .high:
      return light ? Color(red: 0.54, green: 0.35, blue: 0) : Color(red: 1, green: 0.82, blue: 0.22)
    case .critical:
      return light
        ? Color(red: 0.77, green: 0.1, blue: 0.14) : Color(red: 1, green: 0.43, blue: 0.43)
    }
  }
}

struct ProcessGroup: View {
  let entry: Entry
  let sortRAM: Bool
  let query: String
  @Binding var expanded: Bool
  private var pidMatch: Bool { !query.isEmpty && query.allSatisfy(\.isNumber) }
  private var showing: Bool { expanded || pidMatch }
  @State private var hovering = false
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  private var grouped: Bool { entry.processes.count > 1 }
  private var label: String {
    PanelTab.processes.title + " · "
      + entry.processes.count.formatted(.number.locale(Language.locale))
  }
  private func readings(_ cpu: Double?, _ ram: Double) -> some View {
    Group {
      Text(cpu.map { percent($0, digits: 1) } ?? "—").foregroundStyle(
        UsageLevel.cpu(cpu ?? 0).color(mint)
      )
      .accessibilityLabel("CPU").accessibilityValue(
        cpu.map { percent($0, digits: 1) + " " + UsageLevel.cpu($0).title } ?? "—"
      ).frame(
        width: 78, alignment: .trailing)
      Text(bytes(ram)).accessibilityLabel("RAM").accessibilityValue(
        bytes(ram) + " " + UsageLevel.memory(ram).title
      ).foregroundStyle(UsageLevel.memory(ram).color(lilac)).frame(
        width: 86, alignment: .trailing)
    }.monospacedDigit()
  }
  private var row: some View {
    HStack(spacing: 6) {
      Image(systemName: showing ? "chevron.down" : "chevron.forward").font(
        .system(size: 10, weight: .bold)
      ).foregroundStyle(subdued).frame(width: 10).opacity(grouped ? 1 : 0).accessibilityHidden(true)
      if let icon = entry.icon {
        Image(nsImage: icon).resizable().frame(width: 20, height: 20)
      } else {
        Image(systemName: "gearshape.2").frame(width: 20).foregroundStyle(subdued)
      }
      Text(entry.name).lineLimit(1).truncationMode(.middle).help(entry.name)
      if grouped {
        Text(label).font(.system(size: 10, weight: .medium)).foregroundStyle(
          showing ? mint : subdued
        ).lineLimit(1).padding(.horizontal, 6).padding(.vertical, 2).background(
          showing ? mint.opacity(0.14) : subdued.opacity(0.12), in: Capsule()
        ).layoutPriority(1)
      }
      Spacer(minLength: 0)
      if !grouped, let pid = entry.processes.first?.id {
        Text("PID " + String(pid)).font(.system(size: 10, design: .monospaced)).foregroundStyle(
          pidMatch ? mint : subdued
        ).fixedSize()
      }
      readings(entry.cpu, entry.ram)
    }.padding(.horizontal, 6).frame(height: 31).background(
      grouped && (hovering || expanded) ? tile : .clear, in: RoundedRectangle(cornerRadius: 7)
    ).contentShape(Rectangle())
  }
  var body: some View {
    VStack(spacing: 0) {
      if grouped {
        Button {
          if !pidMatch { expanded.toggle() }
        } label: {
          row
        }
        .onHover { hovering = $0 }
        .accessibilityValue(showing ? L("Genişletildi", "Expanded") : L("Daraltıldı", "Collapsed"))
        if showing {
          ForEach(
            entry.processes.filter { !pidMatch || String($0.id) == query }.sorted { a, b in
              let x = sortRAM ? a.ram : (a.cpu ?? -1)
              let y = sortRAM ? b.ram : (b.cpu ?? -1)
              return x == y ? a.id < b.id : x > y
            }
          ) { part in
            HStack(spacing: 6) {
              Rectangle().fill(subdued.opacity(0.28)).frame(width: 1).padding(.leading, 25)
              Text(part.name).lineLimit(1).truncationMode(.middle).help(part.name)
              Spacer(minLength: 0)
              Text("PID " + String(part.id)).foregroundStyle(pidMatch ? mint : subdued).font(
                .system(size: 10)
              ).fixedSize()
              readings(part.cpu, part.ram)
            }.padding(.horizontal, 6).font(.system(size: 11)).foregroundStyle(subdued).frame(
              height: 25)
          }
        }
      } else {
        row
      }
    }.animation(reduceMotion ? nil : .easeOut(duration: 0.14), value: expanded)
  }
}
