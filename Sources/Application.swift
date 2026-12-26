import AppKit
import SwiftUI
import UserNotifications

@MainActor final class Delegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
  nonisolated func userNotificationCenter(
    _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) { completionHandler([.banner, .sound]) }
  let m = Monitor(), top = window()
  let surface = NSView(), bodyPanel = window(interactive: true), bodyView = NSView(),
    bodyBlur = NSVisualEffectView()
  let blur = NSVisualEffectView()
  let notchFill = NSView()
  let leftShoulder = PanelShoulder(left: true), rightShoulder = PanelShoulder(left: false)
  let joinPanel = window(), fillet = NotchFillet()
  lazy var dashboard = Content(rootView: Dashboard(m: m))
  var sensor: Sensor?
  var transition: CADisplayLink?
  var animation = (from: CGFloat.zero, to: CGFloat.zero, start: 0.0)
  var screenBounds = CGRect.zero
  let shortcut = PanelShortcut()
  var progress: CGFloat = 0, ceiling: CGFloat = 0, barHeight: CGFloat = 0,
    compact: CGFloat = 0
  var blockHoverUntil = 0.0
  var timer: Timer?, watch: Timer?, hover: Timer?
  var dragMisses = 0
  var dragMonitor: Any?, dragTimer: Timer?
  var prior: (open: Bool, tab: PanelTab, section: Module?)?
  var menuOpen = false
  let prefs = UserDefaults.standard

  var placement = Placement.center
  var right: Bool { placement == .right }
  var leftEdge: CGFloat = 0, rightEdge: CGFloat = 0

  var lastScan = -100.0
  let sideKey = "placement"
  var activePID: pid_t = 0
  var scanning = false
  var scanID = 0
  func applicationDidFinishLaunching(_ note: Notification) {
    if let app = NSWorkspace.shared.frontmostApplication { remember(app) }
    NSWorkspace.shared.notificationCenter.addObserver(
      self, selector: #selector(activated(_:)),
      name: NSWorkspace.didActivateApplicationNotification, object: nil)
    prefs.register(defaults: ["hover": true, "slot1": 1, "showTimer": true])

    UNUserNotificationCenter.current().delegate = self
    configureFileDrag()
    if prefs.bool(forKey: "panelShortcut") { enableShortcut() }
    m.reschedule = { [weak self] in self?.schedule() }
    m.reveal = { [weak self] in self?.show() }
    m.close = { [weak self] in self?.hide() }
    m.settings = { [weak self] in self?.menu() }
    m.pickerVisibility = { [weak self] showing in
      guard let self else { return }
      self.stopAnimation()
      self.resize(showing || !self.m.open ? 0 : 1)
      if showing { self.top.orderOut(nil) } else { self.top.orderFrontRegardless() }
    }
    surface.wantsLayer = true
    blur.material = .hudWindow
    blur.blendingMode = .behindWindow
    blur.state = .active
    blur.appearance = NSAppearance(named: .darkAqua)
    surface.addSubview(blur)
    notchFill.wantsLayer = true
    notchFill.layer?.backgroundColor = NSColor.black.cgColor
    surface.addSubview(notchFill)
    bodyView.wantsLayer = true
    bodyView.layer?.masksToBounds = true
    bodyView.layer?.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
    bodyView.layer?.cornerCurve = .continuous
    bodyBlur.material = .hudWindow
    bodyBlur.blendingMode = .behindWindow
    bodyBlur.state = .active
    bodyBlur.appearance = NSAppearance(named: .darkAqua)
    bodyView.addSubview(bodyBlur)
    bodyPanel.becomesKeyOnlyIfNeeded = true
    bodyPanel.contentView = bodyView
    applyTheme()
    surface.layer?.masksToBounds = true
    surface.layer?.maskedCorners =
      surface.isFlipped
      ? [.layerMinXMaxYCorner, .layerMaxXMaxYCorner] : [.layerMinXMinYCorner, .layerMaxXMinYCorner]
    surface.layer?.cornerCurve = .continuous
    joinPanel.ignoresMouseEvents = true
    joinPanel.contentView = fillet
    top.contentView = surface
    dashboard.sizingOptions = []
    bodyView.addSubview(dashboard)
    dashboard.exit = { [weak self] in self?.monitorHover() }
    (bodyPanel as? DashboardPanel)?.escape = { [weak self] in self?.back() }
    NSWorkspace.shared.notificationCenter.addObserver(
      self, selector: #selector(refreshAppearance),
      name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
    NSWorkspace.shared.notificationCenter.addObserver(
      self, selector: #selector(wake), name: NSWorkspace.didWakeNotification, object: nil)
    m.update()
    layout()
    schedule()
    #if !DISTRIBUTION
      if CommandLine.arguments.contains("--test") { test() }
    #endif
    if CommandLine.arguments.contains("--bar") { editBar() }
    if CommandLine.arguments.contains("--media") && Module.media.enabled {
      m.openMedia()
    }
    if CommandLine.arguments.contains("--tools") { m.navigate(.tools) }
    if CommandLine.arguments.contains("--processes") { m.navigate(.processes) }
    if CommandLine.arguments.contains("--quick") { m.navigate(.shortcuts) }
    if CommandLine.arguments.contains("--show") {
      m.pinned = true
      show()
    }
  }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    m.pinned = true
    show()
    return true
  }
  @objc func refreshAppearance() { applyTheme() }
  @objc func wake() {
    m.tick()
    m.refreshAlerts()
    m.update()
    layout()
  }
  func back() {
    if !m.processes.query.isEmpty && m.tab == .processes && m.editor == nil {
      m.processes.query = ""
    } else if m.editor != nil {
      m.editor = nil
    } else if m.section != nil {
      m.navigate(.tools)
    } else {
      hide()
    }
  }
  func schedule() {
    timer?.invalidate()
    let t = Timer(
      timeInterval: m.interval, repeats: true
    ) { [weak self] _ in
      MainActor.assumeIsolated {
        self?.m.update()
        self?.checkSide()
      }
    }
    t.tolerance = 0.15
    RunLoop.main.add(t, forMode: .common)
    timer = t
  }
  func onHover() {
    guard CACurrentMediaTime() > blockHoverUntil, !m.open, prefs.bool(forKey: "hover") else {
      return
    }
    hover?.invalidate()
    hover = Timer.scheduledTimer(withTimeInterval: 0.22, repeats: false) { [weak self] _ in
      MainActor.assumeIsolated {
        if let self, self.top.frame.contains(NSEvent.mouseLocation) { self.show() }
      }
    }
  }
  var mouseMonitors: [Any] = []
  var checkingPanel: Bool {
    #if !DISTRIBUTION
      return CommandLine.arguments.contains("--test")
    #else
      return false
    #endif
  }
  func outsideClick(_ point: NSPoint) {
    guard m.open, !m.shelfOpen, !m.picking, !menuOpen, !top.frame.contains(point),
      !bodyPanel.frame.contains(point)
    else { return }
    hide(immediate: true)
  }
  func watchClicks() {
    let events: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
    if let global = NSEvent.addGlobalMonitorForEvents(
      matching: events,
      handler: { [weak self] _ in
        if self?.checkingPanel == false { self?.outsideClick(NSEvent.mouseLocation) }
      })
    {
      mouseMonitors.append(global)
    }
    if let local = NSEvent.addLocalMonitorForEvents(
      matching: events,
      handler: { [weak self] event in
        if let self, !self.checkingPanel, event.window !== self.top,
          event.window !== self.bodyPanel
        {
          self.outsideClick(
            event.window?.convertPoint(toScreen: event.locationInWindow) ?? NSEvent.mouseLocation)
        }
        return event
      })
    {
      mouseMonitors.append(local)
    }
  }
  func show() {
    guard !m.open else { return }
    if let app = NSWorkspace.shared.frontmostApplication { remember(app) }
    checkSide(force: true)
    m.closing = false
    m.open = true
    m.syncMedia()
    m.refreshAlerts()
    m.update()
    schedule()
    watchClicks()
    animate(1)
    if !m.pinned { monitorHover() }
  }
  func monitorHover() {
    watch?.invalidate()
    watch = Timer.scheduledTimer(withTimeInterval: 0.36, repeats: false) { [weak self] _ in
      MainActor.assumeIsolated { self?.closeIfOutside() }
    }
  }
  func closeIfOutside() {
    guard m.open, !m.pinned, m.editor == nil, !m.shelfOpen, !m.picking, !menuOpen,
      (bodyPanel.firstResponder as? NSTextView)?.isFieldEditor != true
    else { return }
    let p = NSEvent.mouseLocation
    if !bodyPanel.frame.insetBy(dx: -5, dy: -5).contains(p)
      && !top.frame.insetBy(dx: -5, dy: -5).contains(p)
    {
      hide()
    }
  }
  func hide(immediate: Bool = false) {
    bodyPanel.makeFirstResponder(nil)
    finishPreview()
    for observer in mouseMonitors { NSEvent.removeMonitor(observer) }
    mouseMonitors.removeAll()
    hover?.invalidate()
    watch?.invalidate()
    blockHoverUntil = CACurrentMediaTime() + 0.4
    m.closing = !immediate
    if immediate {
      stopAnimation()
      resize(0)
    } else {
      animate(0)
    }
    m.endSession()
    m.overClose = false
    m.pinned = false
    schedule()
  }
}
