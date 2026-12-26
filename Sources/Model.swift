import AppKit
import IOKit
import Observation
import SwiftUI

let gb = 1073741824.0
let capacity = Double(ProcessInfo.processInfo.physicalMemory)
let home = FileManager.default.homeDirectoryForCurrentUser.path
func percent(_ value: Double, digits: Int = 0) -> String {
  (value / 100).formatted(
    .percent.locale(Language.locale).precision(.fractionLength(digits)).grouping(.never))
}
func whole(_ value: Double) -> String {
  Int(value).formatted(.number.locale(Language.locale).grouping(.never))
}
func fmt(_ v: Double) -> String {
  v.formatted(.number.locale(Language.locale).precision(.fractionLength(1)).grouping(.never))
}
func bytes(_ v: Double) -> String { v >= gb ? fmt(v / gb) + " GB" : whole(v / 1_048_576) + " MB" }
func rate(_ v: Double) -> String {
  v >= 1_048_576
    ? fmt(v / 1_048_576) + L(" MB/sn", " MB/s") : whole(v / 1024) + L(" KB/sn", " KB/s")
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
enum PanelTab: Int, CaseIterable, Identifiable {
  case system, processes, shortcuts, tools, media
  var id: Int { rawValue }
}

enum Editor { case home, bar }

@MainActor @Observable
final class Monitor {
  var editor: Editor? { didSet { if editor != oldValue { visibilityChanged() } } }
  var editingHome: Bool { editor == .home }
  var editingBar: Bool { editor == .bar }
  var preferencesVersion = 0
  func preferencesChanged() {
    preferencesVersion += 1
    syncMedia()
  }
  var layout = HomeLayout(
    saved: UserDefaults.standard.array(forKey: "homeCards") as? [String])
  {
    didSet {
      UserDefaults.standard.set(layout.cards.map { $0.rawValue }, forKey: "homeCards")
      syncMedia()
    }
  }
  var wide = false
  static let panelHeight: CGFloat = 324
  var normalMinutes = 25
  var panelWidth: CGFloat { wide ? 844 : 452 }
  var reschedule: () -> Void = {}
  private(set) var section: Module?
  var files = [URL]()
  var shelfOpen: Bool { open && editor == nil && tab == .tools && section == .shelf }

  var dropAccepted: () -> Void = {}
  var dragEntered: () -> Void = {}
  var dragPreview = false
  var banner = ""
  var bannerReset: Timer?
  var reveal: () -> Void = {}
  var remaining = 1500
  var pomodoro = false
  var resting = false
  var rounds = 0
  var minutes = 25
  var deadline: Date?
  var clock: Timer?
  var centered = true
  var notchWidth: CGFloat = 0
  var overClose = false
  var open = false
  var closing = false
  var appearanceVersion = 0
  var pinned = false
  private(set) var tab = PanelTab.system
  let processes = ProcessListModel()
  func navigate(_ next: PanelTab, to detail: Module? = nil) {
    guard next != .media || Module.media.enabled else { return }
    section = next == .tools && detail?.enabled == true ? detail : nil
    tab = next
    if editor == nil { visibilityChanged() } else { editor = nil }
  }
  func syncMedia() {
    let usesCard = wide && tab == .system && layout.visible.contains(.media)
    media.visible(open && editor == nil && (tab == .media || usesCard))
  }
  private func visibilityChanged() {
    if tab != .processes || editor != nil { processes.stop() }
    syncMedia()
    if open { update() }
  }
  func endSession() {
    open = false
    editor = nil
    if section == .shelf { section = nil }
    processes.stop(clearSearch: true)
    media.visible(false)
  }
  var cpu: Double?
  var ram: Double?
  var gpu: Double?
  var swap: Double?
  var pressure: Int32 = 0
  var down: Double?
  var up: Double?
  var disk: Double?
  var message = ""
  var cpuHistory = [Reading]()
  var ramHistory = [Reading]()
  private var previous = measure(false, false)
  private var network = NetworkSampler()
  private var diskTime = -Double.infinity

  let media = MediaSession()
  let library = Shortcuts()
  private(set) var picking = false
  var pickerVisibility: (Bool) -> Void = { _ in }
  func withPicker(_ present: () -> Void) {
    guard !picking else { return }
    picking = true
    pinned = true
    pickerVisibility(true)
    defer {
      picking = false
      pickerVisibility(false)
    }
    present()
  }
  func choose(_ panel: NSOpenPanel) -> [URL] {
    var urls = [URL]()
    withPicker {
      NSApp.activate(ignoringOtherApps: true)
      if panel.runModal() == .OK { urls = panel.urls }
    }
    return urls
  }
  var close: () -> Void = {}
  var settings: () -> Void = {}
  var reset: Timer?
  func notify(_ text: String) {
    message = text
    reset?.invalidate()
    reset = Timer.scheduledTimer(withTimeInterval: 5, repeats: false) { [weak self] _ in
      MainActor.assumeIsolated { self?.message = "" }
    }
  }
  private var lastSample = -Double.infinity
  func update() {
    let slots = [Indicator.slot(0), Indicator.slot(1)]
    let system = open && editor == nil && tab == .system
    let networkPreview =
      open && wide && editingHome && layout.visible.contains(.network)
    let now = ProcessInfo.processInfo.systemUptime
    if open && editor == nil && tab == .processes { processes.refresh() }
    guard now - lastSample >= 0.1 else { return }
    lastSample = now
    let needSwap = system || slots.contains(.swap)
    let sample = measure(needSwap, system || slots.contains(.ram))
    if previous.total > 0 && sample.total > previous.total && sample.busy >= previous.busy {
      let usage = min(
        100, 100 * Double(sample.busy - previous.busy) / Double(sample.total - previous.total))
      cpu = usage
      cpuHistory.append(Reading(time: now, value: usage))
    } else if sample.total == 0 {
      cpu = nil
      cpuHistory.removeAll()
    }
    previous = sample
    ram = sample.ram >= 0 ? sample.ram : nil
    if let ram {
      ramHistory.append(Reading(time: now, value: 100 * ram / capacity))
    } else {
      ramHistory.removeAll()
    }
    cpuHistory.removeAll { $0.time < now - 60 }
    ramHistory.removeAll { $0.time < now - 60 }
    if needSwap { swap = sample.swap >= 0 ? sample.swap : nil }
    if pressure != sample.pressure { pressure = sample.pressure }
    let needNetwork = system || networkPreview || slots.contains(.down) || slots.contains(.up)
    let rates = network.rates(needNetwork ? NetworkSampler.read() : nil, at: now)
    if down != rates.0 { down = rates.0 }
    if up != rates.1 { up = rates.1 }
    if system || slots.contains(.gpu) { gpu = graphics() }
    if (system || slots.contains(.disk)) && now - diskTime >= 15 {
      let stat = try? FileManager.default.attributesOfFileSystem(forPath: home)
      disk = (stat?[.systemFreeSize] as? NSNumber)?.doubleValue
      diskTime = now
    }
  }
}
