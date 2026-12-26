import Darwin
import Foundation

struct Traffic: Equatable, Sendable {
  let received, sent: UInt64
}

struct NetworkSampler {
  private var previous: [UInt32: Traffic]?
  private var last = 0.0

  static func read() -> [UInt32: Traffic]? {
    var records = Array(repeating: InterfaceBytes(), count: 256)
    let n = readInterfaces(&records, records.count)
    guard n >= 0 else { return nil }
    var totals = [UInt32: Traffic]()
    for row in records.prefix(Int(n)) {
      totals[row.index] = Traffic(received: row.received, sent: row.sent)
    }
    return totals
  }

  mutating func rates(_ current: [UInt32: Traffic]?, at now: Double) -> (Double?, Double?) {
    defer {
      previous = current
      last = now
    }
    let elapsed = now - last
    guard let current, let previous, elapsed > 0 else { return (nil, nil) }
    var download = 0.0
    var upload = 0.0
    var matched = false
    for (key, value) in current {
      guard let old = previous[key], value.received >= old.received, value.sent >= old.sent
      else { continue }
      matched = true
      download += Double(value.received - old.received)
      upload += Double(value.sent - old.sent)
    }
    return matched ? (download / elapsed, upload / elapsed) : (nil, nil)
  }
}

struct Reading: Equatable {
  let time: Double
  let value: Double
}

struct ProcessSample: Identifiable, Sendable {
  let id: Int32
  let name: String
  let cpu: Double?
  let ram: Double
}

struct ProcessBatch: Sendable {
  let groups: [String: [ProcessSample]]
  let unavailable: Bool
}

actor ProcessSampler {
  private static let nanosPerTick: Double = {
    var info = mach_timebase_info_data_t()
    mach_timebase_info(&info)
    return Double(info.numer) / Double(info.denom)
  }()
  static func usage(
    _ current: TaskReading, after old: TaskReading?, elapsed: Double,
    scale: Double = nanosPerTick
  ) -> Double? {
    guard let old, old.start == current.start, current.start != 0,
      current.time >= old.time, elapsed > 0
    else { return nil }
    // A fully occupied core is 100%. Multithreaded processes may exceed it.
    return Double(current.time - old.time) * scale / (elapsed * 10_000_000)
  }

  private var tasks = [Int32: TaskReading]()
  private var last = 0.0
  private var generation = -1

  func scan(roots: Set<String>, generation: Int) -> ProcessBatch? {
    guard !Task.isCancelled else { return nil }
    let now = ProcessInfo.processInfo.systemUptime
    if self.generation != generation || now - last > 10 { tasks.removeAll() }
    self.generation = generation
    let size = max(1024, Int(proc_listallpids(nil, 0)) + 128)
    var pids = [Int32](repeating: 0, count: size)
    let n = pids.withUnsafeMutableBytes { proc_listallpids($0.baseAddress, Int32($0.count)) }
    guard n > 0 else {
      tasks.removeAll()
      return ProcessBatch(groups: [:], unavailable: true)
    }
    var groups = [String: [ProcessSample]]()
    var fresh = [Int32: TaskReading]()
    var buffer = [CChar](repeating: 0, count: 4096)
    for pid in pids.prefix(Int(n)) where pid > 0 {
      if Task.isCancelled { return nil }
      let item = taskReading(pid)
      guard item.start != 0, proc_pidpath(pid, &buffer, 4096) > 0 else { continue }
      let path = buffer.withUnsafeBufferPointer { String(cString: $0.baseAddress!) }
      let root = path.range(of: ".app/").map { String(path[..<$0.lowerBound]) + ".app" }
      let key = root.flatMap { roots.contains($0) ? $0 : nil } ?? path
      let cpu = Self.usage(item, after: tasks[pid], elapsed: now - last)
      fresh[pid] = item
      groups[key, default: []].append(
        ProcessSample(
          id: pid,
          name: (path as NSString).lastPathComponent, cpu: cpu, ram: Double(item.memory)))
    }
    tasks = fresh
    last = now
    return ProcessBatch(groups: groups, unavailable: groups.isEmpty)
  }
}
