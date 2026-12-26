import AppKit
import Observation

struct Entry: Identifiable {
  let id: String
  let name: String
  let icon: NSImage?
  let processes: [ProcessSample]
  let cpu: Double?
  let ram: Double
  init(id: String, name: String, icon: NSImage?, processes: [ProcessSample]) {
    self.id = id
    self.name = name
    self.icon = icon
    self.processes = processes
    ram = processes.reduce(0) { $0 + $1.ram }
    cpu =
      !processes.isEmpty && processes.allSatisfy({ $0.cpu != nil })
      ? processes.reduce(0) { $0 + ($1.cpu ?? 0) } : nil
  }

  func matches(_ query: String) -> Bool {
    if query.isEmpty { return true }
    if query.allSatisfy(\.isNumber) { return processes.contains { String($0.id) == query } }
    return name.localizedStandardContains(query)
      || processes.contains {
        $0.name.localizedStandardContains(query)
      }
  }

  static func ordered(_ entries: [Entry], byRAM: Bool) -> [Entry] {
    entries.sorted { a, b in
      let x = byRAM ? a.ram : (a.cpu ?? -1)
      let y = byRAM ? b.ram : (b.cpu ?? -1)
      if x != y { return x > y }
      if a.name != b.name { return a.name < b.name }
      return a.id < b.id
    }
  }
}

@MainActor @Observable
final class ProcessListModel {
  private let sampler = ProcessSampler()
  private var generation = 0
  private var lastRefresh = -Double.infinity
  private var pending: Task<Void, Never>?
  var entries = [Entry]()
  var query = ""
  var sortRAM = true
  var unavailable = false
  var expanded = Set<String>()

  func stop(clearSearch: Bool = false) {
    generation += 1
    pending?.cancel()
    pending = nil
    lastRefresh = -Double.infinity
    entries = []
    unavailable = false
    if clearSearch {
      query = ""
      expanded.removeAll()
    }
  }

  func refresh() {
    let now = ProcessInfo.processInfo.systemUptime
    guard pending == nil, now - lastRefresh > 0.25 else { return }
    lastRefresh = now
    let token = generation
    var apps = [String: NSRunningApplication]()
    for app in NSWorkspace.shared.runningApplications where app.activationPolicy == .regular {
      if let path = app.bundleURL?.path { apps[path] = app }
    }
    let roots = Set(apps.keys)
    pending = Task { [weak self, sampler] in
      let result = await sampler.scan(roots: roots, generation: token)
      guard let self, self.generation == token else { return }
      self.pending = nil
      guard let result else { return }
      self.unavailable = result.unavailable
      self.entries = result.groups.map { path, samples in
        let app = apps[path]
        return Entry(
          id: path, name: app?.localizedName ?? (path as NSString).lastPathComponent,
          icon: app?.icon, processes: samples)
      }
      self.expanded.formIntersection(result.groups.keys)
    }
  }
}
