import Foundation

@main
struct SamplingTests {
  static func main() {
    let old = TaskReading(time: 100, memory: 0, start: 17)
    for (ticks, scale) in [(1_000_000_000, 1.0), (24_000_000, 125.0 / 3)] {
      var new = TaskReading(time: UInt64(ticks) + 100, memory: 0, start: 17)
      for (seconds, expected) in [(1.0, 100.0), (0.5, 200.0), (2.0, 50.0)] {
        let cpu = ProcessSampler.usage(new, after: old, elapsed: seconds, scale: scale)!
        precondition(abs(cpu - expected) < 0.00001)
      }
      precondition(ProcessSampler.usage(new, after: nil, elapsed: 1) == nil)
      precondition(ProcessSampler.usage(new, after: old, elapsed: 0) == nil)
      precondition(ProcessSampler.usage(old, after: new, elapsed: 1) == nil)
      new.start += 1
      precondition(ProcessSampler.usage(new, after: old, elapsed: 1) == nil)
    }

    var net = NetworkSampler()
    func counter(_ v: UInt64) -> Traffic { Traffic(received: v, sent: v / 2) }
    let boundary: UInt64 = 1 << 32
    precondition(net.rates([1: counter(boundary - 1024)], at: 0).0 == nil)
    let pair = net.rates([1: counter(boundary + 1024), 2: counter(5000)], at: 1)
    precondition(pair == (2048, 1024))
    precondition(net.rates([1: counter(10), 2: counter(5010)], at: 2) == (10, 5))
    precondition(net.rates([1: counter(30), 2: counter(5030)], at: 4) == (20, 10))
    precondition(net.rates(nil, at: 5).1 == nil)
    precondition(net.rates([1: counter(9999)], at: 6).0 == nil)
    precondition(net.rates([2: counter(5000)], at: 7).0 == nil)
    print("CPU timebase, PID reuse and interface counters passed")

    if CommandLine.arguments.contains("--live") {
      let start = clock_gettime_nsec_np(CLOCK_UPTIME_RAW)
      let previous = taskReading(getpid())
      let cpu = clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID)
      while clock_gettime_nsec_np(CLOCK_UPTIME_RAW) - start < 500_000_000 {}
      let elapsed = Double(clock_gettime_nsec_np(CLOCK_UPTIME_RAW) - start) / 1e9
      let reference = Double(clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID) - cpu) / 1e7 / elapsed
      let actual = ProcessSampler.usage(taskReading(getpid()), after: previous, elapsed: elapsed)!
      print(String(format: "Reference %.3f%%, sampler %.3f%%", reference, actual))
      precondition(abs(reference - actual) < 2)
      print("Active physical interfaces:", NetworkSampler.read()?.count ?? -1)
    }
  }
}
