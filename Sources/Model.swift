import AppKit
import IOKit
import SwiftUI

let gb = 1073741824.0
let capacity = Double(ProcessInfo.processInfo.physicalMemory)
let home = FileManager.default.homeDirectoryForCurrentUser.path
func fmt(_ v: Double) -> String {
  String(format: "%.1f", v).replacingOccurrences(of: ".", with: L(",", "."))
}
func bytes(_ v: Double) -> String { v >= gb ? fmt(v / gb) + " GB" : "\(Int(v/1_048_576)) MB" }
func rate(_ v: Double) -> String {
  v > 1_048_576
    ? fmt(v / 1_048_576) + L(" MB/sn", " MB/s") : "\(Int(v/1024))" + L(" KB/sn", " KB/s")
}

struct ProcessSample: Identifiable {
  let id: Int32
  let name: String
  let cpu: Double
  let ram: Double
}
struct Entry: Identifiable {
  let id: String
  let name: String
  let icon: NSImage?
  var cpu: Double = 0
  var ram: Double = 0
  var processes = [ProcessSample]()
  func matches(_ query: String) -> Bool {
    query.isEmpty || name.localizedStandardContains(query) || processes.contains {
      $0.name.localizedStandardContains(query) || String($0.id) == query
    }
  }
  mutating func add(_ sample: ProcessSample) {
    processes.append(sample)
    cpu += sample.cpu
    ram += sample.ram
  }
}
func graphics() -> Double? {
  let device = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOAccelerator"))
  guard device != 0 else { return nil }
  defer { IOObjectRelease(device) }
  let stats =
    IORegistryEntryCreateCFProperty(
      device, "PerformanceStatistics" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
    as? [String: Any]
  return stats?["Device Utilization %"] as? Double
}
class Monitor: ObservableObject {
  @Published var editingHome = false
  @Published var layout = HomeLayout(
    saved: UserDefaults.standard.array(forKey: "homeCards") as? [String])
  {
    didSet { UserDefaults.standard.set(layout.cards.map { $0.rawValue }, forKey: "homeCards") }
  }
  @Published var wide = false
  var panelWidth: CGFloat { wide ? 844 : 452 }
  @Published var editingBar = false
  var reschedule: () -> Void = {}
  @Published var section: Module?
  @Published var files = [URL]()
  var shelfOpen: Bool { open && !editingBar && tab == 3 && section == .shelf }

  var dropAccepted: () -> Void = {}
  var dragEntered: () -> Void = {}
  @Published var dragPreview = false
  @Published var banner = ""
  var bannerReset: Timer?
  var reveal: () -> Void = {}
  @Published var remaining = 1500
  @Published var pomodoro = false
  @Published var resting = false
  @Published var rounds = 0
  @Published var minutes = 25
  @Published var deadline: Date?
  var clock: Timer?
  @Published var centered = true
  var notchWidth: CGFloat = 0
  @Published var overClose = false
  @Published var open = false
  @Published var pinned = false
  @Published var tab = 0
  @Published var sortRAM = true
  @Published var cpu = 0.0
  @Published var ram = 0.0
  @Published var gpu: Double?
  @Published var swap = 0.0
  @Published var pressure: Int32 = 0
  @Published var down = 0.0
  @Published var up = 0.0
  @Published var disk = 0.0

  @Published var message = ""
  @Published var processQuery = ""
  @Published var entries = [Entry]()
  @Published var cpuHistory = [Double]()
  @Published var ramHistory = [Double]()
  var previous = measure(), last = ProcessInfo.processInfo.systemUptime
  var tasks = [Int32: TaskReading](), taskTime = 0.0

  let media = MediaSession()
  let library = Shortcuts()
  var picking = false
  var close: () -> Void = {}
  var settings: () -> Void = {}
  var reset: Timer?
  func notify(_ text: String) {
    message = text
    reset?.invalidate()
    reset = Timer.scheduledTimer(withTimeInterval: 5, repeats: false) { [weak self] _ in
      self?.message = ""
    }
  }
  func update() {
    let s = measure()
    let now = ProcessInfo.processInfo.systemUptime
    let dt = max(0.01, now - last)
    if s.total > previous.total && s.busy >= previous.busy {
      cpu = min(100, 100 * Double(s.busy - previous.busy) / Double(s.total - previous.total))
    }
    ram = s.ram
    swap = s.swap
    pressure = s.pressure
    down = max(0, Double(s.down) - Double(previous.down)) / dt
    up = max(0, Double(s.up) - Double(previous.up)) / dt
    previous = s
    last = now
    cpuHistory = Array((cpuHistory + [cpu]).suffix(45))
    ramHistory = Array((ramHistory + [100 * ram / capacity]).suffix(45))

    let visible = [Indicator.slot(0), Indicator.slot(1)]
    if open || visible.contains(.gpu) { gpu = graphics() }
    if open || visible.contains(.disk) {
      if let stat = try? FileManager.default.attributesOfFileSystem(forPath: home) {
        disk = (stat[.systemFreeSize] as? NSNumber)?.doubleValue ?? 0
      }
    }
    if open && !editingBar && tab == 1 { sampleApps(now) }
  }
  func sampleApps(_ now: Double) {
    var groups = [String: Entry]()
    var fresh = [Int32: TaskReading]()
    let elapsed = now - taskTime
    let apps = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular }
    var roots = [String: NSRunningApplication]()
    for a in apps { if let path = a.bundleURL?.path { roots[path] = a } }
    var pids = [Int32](repeating: 0, count: 8192)
    let count = pids.withUnsafeMutableBytes { proc_listallpids($0.baseAddress, Int32($0.count)) }
    for pid in pids.prefix(max(0, Int(count))) where pid > 0 {
      let item = taskReading(pid)
      guard item.start != 0 else { continue }
      var buffer = [CChar](repeating: 0, count: 4096)
      guard proc_pidpath(pid, &buffer, 4096) > 0 else { continue }
      let path = String(cString: buffer)
      let root = path.range(of: ".app/").map { String(path[..<$0.lowerBound]) + ".app" }
      let app = root.flatMap { roots[$0] }
      let key = app?.bundleURL?.path ?? path
      if groups[key] == nil {
        groups[key] = Entry(
          id: key, name: app?.localizedName ?? (path as NSString).lastPathComponent, icon: app?.icon
        )
      }
      fresh[pid] = item
      var cpuUsage = 0.0
      if let old = tasks[pid], old.start == item.start, item.time >= old.time, elapsed > 0 {
        cpuUsage = Double(item.time - old.time) / 1e7 / elapsed
      }
      groups[key]?.add(
        ProcessSample(
          id: pid, name: (path as NSString).lastPathComponent, cpu: cpuUsage,
          ram: Double(item.memory)))
    }
    entries = Array(groups.values)
    tasks = fresh
    taskTime = now
  }
}
