import AppKit

#if !DISTRIBUTION
  if CommandLine.arguments.contains("--check-shortcuts") {
    checkModels()
    exit(0)
  }
#endif
let app = NSApplication.shared
let delegate = Delegate()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
