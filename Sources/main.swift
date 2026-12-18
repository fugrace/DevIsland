import AppKit
import ServiceManagement
import SwiftUI
import UserNotifications

final class Content: NSHostingView<Dashboard> {
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
final class Sensor: NSHostingView<Wing> {
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  var enter: () -> Void = {}

  var options: () -> Void = {}
  override func updateTrackingAreas() {
    super.updateTrackingAreas()
    for a in trackingAreas where a.owner as? Sensor === self { removeTrackingArea(a) }
    addTrackingArea(
      NSTrackingArea(
        rect: .zero, options: [.activeAlways, .mouseEnteredAndExited, .mouseMoved, .inVisibleRect],
        owner: self,
        userInfo: nil))
  }
  func trackClose(_ point: NSPoint) {
    let m = rootView.m
    let over =
      m.open && bounds.contains(point) && abs(point.x - Wing.closeCenter) <= 10
      && abs(point.y - bounds.midY) <= 10
    if over != m.overClose { m.overClose = over }
  }
  override func mouseEntered(with event: NSEvent) {
    enter()
    trackClose(convert(event.locationInWindow, from: nil))
  }
  override func mouseMoved(with event: NSEvent) {
    trackClose(convert(event.locationInWindow, from: nil))
    super.mouseMoved(with: event)
  }
  override func mouseExited(with event: NSEvent) { trackClose(NSPoint(x: -1, y: -1)) }

  override func rightMouseDown(with event: NSEvent) { options() }
}
final class DashboardPanel: NSPanel {
  override var canBecomeKey: Bool { true }
}
func window(interactive: Bool = false) -> NSPanel {
  let type: NSPanel.Type = interactive ? DashboardPanel.self : NSPanel.self
  let panel = type.init(
    contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
    defer: false)
  panel.level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
  panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
  panel.acceptsMouseMovedEvents = true
  panel.hidesOnDeactivate = false
  panel.isOpaque = false
  panel.backgroundColor = .clear
  panel.isReleasedWhenClosed = false
  panel.hasShadow = false
  panel.animationBehavior = .none
  return panel
}
class Delegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
  func userNotificationCenter(
    _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) { completionHandler([.banner, .sound]) }
  let m = Monitor(), top = window()
  let surface = NSView(), bodyPanel = window(interactive: true), bodyView = NSView(), bodyBlur = NSVisualEffectView()
  let blur = NSVisualEffectView()
  let notchFill = NSView()
  let leftShoulder = PanelShoulder(left: true), rightShoulder = PanelShoulder(left: false)
  let joinPanel = window(), fillet = NotchFillet()
  lazy var dashboard = Content(rootView: Dashboard(m: m))
  var sensor: Sensor?
  var transition: Timer?
  var progress: CGFloat = 0, ceiling: CGFloat = 0, barHeight: CGFloat = 0,
    compact: CGFloat = 0
  var blockHoverUntil = 0.0
  var timer: Timer?, watch: Timer?, hover: Timer?
  var dragMonitor: Any?, dragTimer: Timer?
  var prior: (open: Bool, tab: Int, section: Module?)?
  var menuOpen = false
  let prefs = UserDefaults.standard
  var activeID = ""

  var placement = Placement.center
  var right: Bool { placement == .right }
  var leftEdge: CGFloat = 0, rightEdge: CGFloat = 0

  var lastScan = -100.0
  let sideKey = "placement"
  var activePID: pid_t = 0
  var menuHit: Bool?
  var scanID = 0
  func place(_ next: Placement) {
    guard placement != next else { return }
    placement = next
    m.centered = next == .center
    if transition?.isValid != true { resize(progress) }
  }
  func checkSide(force: Bool = false) {
    let now = ProcessInfo.processInfo.systemUptime
    if !force && now - lastScan < 3 { return }
    lastScan = now
    scanID += 1
    let choice = prefs.integer(forKey: sideKey)
    if choice != 0 {
      place(Placement(rawValue: choice) ?? .center)
      return
    }
    let y = (NSScreen.screens.first?.frame.maxY ?? ceiling) - ceiling
    let allowance = max(74, ceil((452 - (rightEdge - leftEdge)) / 2)) + 3
    let leftZone = CGRect(x: leftEdge - allowance, y: y, width: allowance, height: barHeight)
    let rightZone = CGRect(x: rightEdge, y: y, width: allowance, height: barHeight)
    let rows =
      CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
      as? [[String: Any]] ?? []
    let frames = rows.compactMap { row -> CGRect? in
      guard (row[kCGWindowLayer as String] as? Int) == Int(CGWindowLevelForKey(.statusWindow)),
        let bounds = row[kCGWindowBounds as String] as? [String: Any],
        let r = CGRect(dictionaryRepresentation: bounds as CFDictionary), r.width < 600,
        r.height <= barHeight + 10
      else { return nil }
      return r
    }
    let rightBusy = frames.contains { $0.intersects(rightZone) }
    let leftBusy = frames.contains { $0.intersects(leftZone) }
    let trusted = AXIsProcessTrusted()
    if !trusted { menuHit = nil }
    place(
      Placement.resolve(0, leftBusy: leftBusy || (menuHit ?? false), rightBusy: rightBusy))
    let token = scanID
    let pid = activePID
    guard trusted else { return }
    DispatchQueue.global(qos: .utility).async { [weak self] in
      let hit = Placement.overlapsMenu(pid: pid, zone: leftZone)
      DispatchQueue.main.async { [weak self] in
        guard let self, self.scanID == token else { return }
        self.menuHit = hit
        self.place(
          Placement.resolve(0, leftBusy: leftBusy || (hit ?? false), rightBusy: rightBusy))
      }
    }
  }
  @objc func enableMenuReading() {
    let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
    _ = AXIsProcessTrustedWithOptions(options)
  }
  @objc func setSide(_ sender: NSMenuItem) {
    prefs.set(sender.tag, forKey: sideKey)
    checkSide(force: true)
  }
  @objc func activated(_ note: Notification) {
    guard let a = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else {
      return
    }
    remember(a)
    checkSide(force: true)
  }
  func remember(_ a: NSRunningApplication) {
    guard let id = a.bundleIdentifier, id != Bundle.main.bundleIdentifier,
      a.activationPolicy == .regular
    else { return }
    if activeID != id || activePID != a.processIdentifier { menuHit = nil }
    activePID = a.processIdentifier
    activeID = id

  }
  func applicationDidFinishLaunching(_ note: Notification) {
    if let app = NSWorkspace.shared.frontmostApplication { remember(app) }
    NSWorkspace.shared.notificationCenter.addObserver(
      self, selector: #selector(activated(_:)),
      name: NSWorkspace.didActivateApplicationNotification, object: nil)
    prefs.register(defaults: ["hover": true, "slot1": 1, "showTimer": true])

    UNUserNotificationCenter.current().delegate = self
    configureFileDrag()
    m.reschedule = { [weak self] in self?.schedule() }
    m.reveal = { [weak self] in self?.show() }
    m.close = { [weak self] in self?.hide() }
    m.settings = { [weak self] in self?.menu() }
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
    m.update()
    layout()
    schedule()
    if CommandLine.arguments.contains("--test") { test() }
    if CommandLine.arguments.contains("--bar") { editBar() }
    if CommandLine.arguments.contains("--media") && Module.media.enabled {
      m.openMedia()
    }
    if CommandLine.arguments.contains("--tools") { m.tab = 3 }
    if CommandLine.arguments.contains("--processes") { m.tab = 1 }
    if CommandLine.arguments.contains("--quick") { m.tab = 2 }
    if CommandLine.arguments.contains("--show") {
      m.pinned = true
      show()
    }
  }
  func layout() {
    guard
      let screen = NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 })
        ?? NSScreen.screens.first
    else { return }
    let l = screen.auxiliaryTopLeftArea?.maxX ?? screen.frame.midX
    let r = screen.auxiliaryTopRightArea?.minX ?? screen.frame.midX
    let h = max(24, screen.safeAreaInsets.top)

    m.editingHome = false
    m.wide = !prefs.bool(forKey: "compactPanel") && screen.frame.width >= 880
    leftEdge = l
    rightEdge = r
    let view = Sensor(
      rootView: Wing(
        m: m,
        click: { [weak self] in
          guard let self else { return }
          if self.m.pinned {
            self.hide()
          } else {
            self.m.pinned = true
            self.show()
          }
        }))
    view.enter = { [weak self] in self?.onHover() }
    view.options = { [weak self] in self?.menu() }
    sensor?.removeFromSuperview()
    sensor = view
    view.sizingOptions = []
    surface.addSubview(view)
    ceiling = screen.frame.maxY
    barHeight = h
    compact = 140
    transition?.invalidate()
    checkSide(force: true)
    resize(m.open ? 1 : 0)
    top.orderFrontRegardless()
  }
  func resize(_ fraction: CGFloat) {
    progress = fraction
    let centered = placement == .center
    let startWidth = rightEdge - leftEdge + 148
    let width =
      centered
      ? (startWidth + (452 - startWidth) * fraction).rounded() : (compact + 68 * fraction).rounded()
    let x =
      centered ? floor((leftEdge + rightEdge - width) / 2) : (right ? rightEdge : leftEdge - width)
    m.notchWidth = rightEdge - leftEdge
    let extra = (310 * fraction).rounded()
    let edge = ceiling - barHeight
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    // The safe area includes padding beyond the physical camera cutout.
    // Extend only the backdrop inward, keeping the controls on usable pixels.
    let overlap = centered ? 0 : min(32, max(0, floor((rightEdge - leftEdge) / 2)))
    let controls = NSRect(x: right ? overlap : 0, y: 0, width: width, height: barHeight)
    top.setFrame(
      NSRect(x: x - controls.minX, y: edge, width: width + overlap, height: barHeight),
      display: false)
    notchFill.frame = NSRect(x: right ? 0 : width, y: 0, width: overlap, height: barHeight)
    blur.frame = controls
    surface.layer?.cornerRadius = extra == 0 ? 12 : 0
    surface.layer?.maskedCorners =
      centered
      ? [.layerMinXMinYCorner, .layerMaxXMinYCorner]
      : right ? [.layerMaxXMinYCorner] : [.layerMinXMinYCorner]
    sensor?.frame = controls
    dashboard.isHidden = extra == 0
    if extra > 0 {
      // Expand below the menu bar without widening the controls over menu items.
      let panelWidth =
        centered && !m.wide ? width : (width + (m.panelWidth - width) * fraction).rounded()
      let panelX =
        m.wide
        ? floor((leftEdge + rightEdge - panelWidth) / 2)
          + (centered ? 0 : (top.frame.midX - (leftEdge + rightEdge) / 2) * (1 - fraction))
          .rounded() : (right ? top.frame.maxX - panelWidth : top.frame.minX)
      let outerRadius = 12 + (m.wide ? 21 : 12) * fraction
      let leftGap = top.frame.minX - panelX
      let rightGap = panelX + panelWidth - top.frame.maxX
      let roundTop = m.wide && min(leftGap, rightGap) >= outerRadius + 18
      bodyView.layer?.maskedCorners =
        roundTop
        ? [.layerMinXMinYCorner, .layerMaxXMinYCorner, .layerMinXMaxYCorner, .layerMaxXMaxYCorner]
        : [.layerMinXMinYCorner, .layerMaxXMinYCorner]
      let curve = min(18, barHeight * 0.68) * fraction
      leftShoulder.place(
        edge: top.frame.minX, y: edge, radius: centered || !right ? min(curve, leftGap) : 0)
      rightShoulder.place(
        edge: top.frame.maxX, y: edge, radius: centered || right ? min(curve, rightGap) : 0)
      bodyPanel.setFrame(
        NSRect(x: panelX, y: top.frame.minY - extra, width: panelWidth, height: extra),
        display: false)
      let radius = min(13, barHeight / 2)
      let span = radius + overlap
      let joinX = right ? leftEdge - radius : rightEdge - overlap
      let clearance = right ? joinX - panelX : panelX + panelWidth - joinX - span
      if !centered && overlap > 0 && clearance >= 0 {
        fillet.mirror = !right
        joinPanel.setFrame(NSRect(x: joinX, y: edge, width: span, height: radius), display: true)
        joinPanel.alphaValue = min(1, clearance / 12)
        if !joinPanel.isVisible { joinPanel.orderFrontRegardless() }
      } else {
        joinPanel.orderOut(nil)
      }
      bodyBlur.frame = bodyView.bounds
      bodyView.layer?.cornerRadius = outerRadius
      dashboard.frame = NSRect(
        x: (panelWidth - m.panelWidth) / 2, y: extra - 310 + 12 * (1 - fraction),
        width: m.panelWidth, height: 310)
      dashboard.alphaValue = max(0, min(1, (fraction - 0.18) / 0.82))
      if !bodyPanel.isVisible { bodyPanel.orderFrontRegardless() }
    } else {
      joinPanel.orderOut(nil)
      leftShoulder.panel.orderOut(nil)
      rightShoulder.panel.orderOut(nil)
      bodyPanel.orderOut(nil)
    }
    CATransaction.commit()
  }
  func animate(_ target: CGFloat) {
    transition?.invalidate()
    if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion || progress == target {
      resize(target)
      return
    }
    let start = CACurrentMediaTime()
    let from = progress
    let duration = target == 1 ? 0.32 : 0.21
    let tick = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] timer in
      guard let self else {
        timer.invalidate()
        return
      }
      let t = min(1, (CACurrentMediaTime() - start) / duration)
      let eased = target == 1 ? 1 - pow(1 - t, 4) * (1 + 4 * t) : t * t * (3 - 2 * t)
      self.resize(from + (target - from) * eased)
      if t >= 1 { timer.invalidate() }
    }
    transition = tick
    RunLoop.main.add(tick, forMode: .common)
  }
  func applicationDidChangeScreenParameters(_ notification: Notification) { layout() }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    m.pinned = true
    show()
    return true
  }
  func schedule() {
    timer?.invalidate()
    let t = Timer(
      timeInterval: m.interval, repeats: true
    ) { [weak self] _ in
      self?.m.update()
      self?.checkSide()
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
      if let self, self.top.frame.contains(NSEvent.mouseLocation) { self.show() }
    }
  }
  var mouseMonitors: [Any] = []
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
        if !CommandLine.arguments.contains("--test") { self?.outsideClick(NSEvent.mouseLocation) }
      })
    {
      mouseMonitors.append(global)
    }
    if let local = NSEvent.addLocalMonitorForEvents(
      matching: events,
      handler: { [weak self] event in
        if let self, !CommandLine.arguments.contains("--test"), event.window !== self.top,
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
    m.open = true
    m.media.visible(true)
    m.update()
    schedule()
    watchClicks()
    animate(1)
    var misses = 0
    watch = Timer.scheduledTimer(withTimeInterval: 0.12, repeats: true) { [weak self] _ in
      guard let self else { return }
      let p = NSEvent.mouseLocation
      if let sensor = self.sensor, !CommandLine.arguments.contains("--test") {
        sensor.trackClose(sensor.convert(self.top.convertPoint(fromScreen: p), from: nil))
      }
      if self.m.editingHome || self.m.editingBar || self.m.shelfOpen || self.m.picking
        || self.menuOpen || self.m.pinned || (self.bodyPanel.firstResponder as? NSTextView)?.isFieldEditor == true
        || self.bodyPanel.frame.insetBy(dx: -5, dy: -5).contains(p)
        || self.top.frame.insetBy(dx: -5, dy: -5).contains(p)
      {
        misses = 0
      } else {
        misses += 1
        if misses >= 3 { self.hide() }
      }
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
    if immediate {
      transition?.invalidate()
      resize(0)
    } else {
      animate(0)
    }
    if m.shelfOpen { m.section = nil }
    m.editingHome = false
    m.editingBar = false
    m.overClose = false
    m.pinned = false
    m.open = false
    m.media.visible(false)
    m.tasks.removeAll()
    m.processQuery = ""
    m.entries = []
    schedule()
  }
  @objc func editBar() {
    show()
    m.editingHome = false
    m.editingBar = true
  }
  @objc func editHome() {
    m.editingBar = false
    m.tab = 0
    m.editingHome = true
    show()
  }
  func menu() {
    let menu = NSMenu()
    func item(_ label: String, _ selector: Selector, _ checked: Bool = false) {
      let i = menu.addItem(withTitle: label, action: selector, keyEquivalent: "")
      i.target = self
      i.state = checked ? .on : .off
    }
    if m.wide { item(L("Ana ekranı düzenle", "Edit home") + "…", #selector(editHome)) }
    item(L("Üst çubuk", "Top bar") + "…", #selector(editBar))
    menu.addItem(.separator())
    let languages = NSMenu()
    for lang in Language.allCases {
      let i = languages.addItem(
        withTitle: lang.title, action: #selector(language(_:)), keyEquivalent: "")
      i.tag = lang.rawValue
      i.target = self
      i.state = Language.current == lang ? .on : .off
    }
    menu.addItem(withTitle: L("Dil", "Language"), action: nil, keyEquivalent: "").submenu =
      languages
    let sides = NSMenu()
    for (n, title) in [
      L("Otomatik", "Auto"), L("Sol", "Left"), L("Sağ", "Right"), L("Orta", "Center"),
    ].enumerated() {
      let i = sides.addItem(withTitle: title, action: #selector(setSide(_:)), keyEquivalent: "")
      i.target = self
      i.tag = n
      i.state = prefs.integer(forKey: sideKey) == n ? .on : .off
    }
    menu.addItem(
      withTitle: L("Konum", "Position"), action: nil, keyEquivalent: ""
    ).submenu = sides
    if !AXIsProcessTrusted() {
      item(
        L("Sol menüyü ölçmek için izin ver…", "Allow left menu measurement…"),
        #selector(enableMenuReading))
    }
    item(
      L("Kompakt panel", "Compact panel"), #selector(togglePanel),
      prefs.bool(forKey: "compactPanel"))
    let themes = NSMenu()
    for theme in IslandTheme.allCases {
      let i = themes.addItem(
        withTitle: theme.title, action: #selector(setTheme(_:)), keyEquivalent: "")
      i.tag = theme.rawValue
      i.target = self
      i.state = IslandTheme.current == theme ? .on : .off
    }
    menu.addItem(withTitle: L("Tema", "Theme"), action: nil, keyEquivalent: "").submenu = themes
    let modules = NSMenu()
    for mod in Module.allCases {
      let it = modules.addItem(
        withTitle: mod.title, action: #selector(moduleSelected(_:)), keyEquivalent: "")
      it.target = self
      it.tag = mod.id
      it.state = mod.enabled ? .on : .off
    }
    let manage = menu.addItem(withTitle: L("Modüller", "Modules"), action: nil, keyEquivalent: "")
    manage.submenu = modules
    menu.addItem(.separator())
    item(
      L("Üzerine gelince aç", "Open on hover"), #selector(toggleHover), prefs.bool(forKey: "hover"))
    item(
      L("Oturum açıldığında başlat", "Launch at login"), #selector(login),
      SMAppService.mainApp.status == .enabled)
    menu.addItem(.separator())
    item(L("DevIsland’dan çık", "Quit DevIsland"), #selector(quit))
    menuOpen = true
    menu.popUp(positioning: nil, at: NSEvent.mouseLocation, in: nil)
    menuOpen = false
  }
  func applyTheme() {
    leftShoulder.applyTheme()
    rightShoulder.applyTheme()
    bodyBlur.isHidden = !glass
    bodyView.layer?.backgroundColor =
      (glass ? NSColor.clear : light ? NSColor.white : NSColor.black).cgColor
    blur.isHidden = !glass
    surface.layer?.backgroundColor =
      (glass ? NSColor.clear : light ? NSColor.white : NSColor.black).cgColor
    m.objectWillChange.send()
  }
  @objc func setTheme(_ item: NSMenuItem) {
    prefs.set(item.tag, forKey: "theme")
    applyTheme()
  }
  @objc func language(_ sender: NSMenuItem) {
    prefs.set(sender.tag, forKey: "language")
    m.message = ""

    m.objectWillChange.send()
  }
  @objc func moduleSelected(_ item: NSMenuItem) {
    if let mod = Module(rawValue: item.tag) {
      m.switchModule(mod)
      configureFileDrag()
    }
  }
  @objc func togglePanel() {
    prefs.set(!prefs.bool(forKey: "compactPanel"), forKey: "compactPanel")
    layout()
  }
  @objc func toggleHover() { prefs.set(!prefs.bool(forKey: "hover"), forKey: "hover") }

  @objc func login() {
    do {
      let s = SMAppService.mainApp
      if s.status == .enabled {
        try s.unregister()
      } else {
        try s.register()
        if s.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
      }
    } catch { NSAlert(error: error).runModal() }
  }
  @objc func quit() { NSApp.terminate(nil) }
  func test() {
    m.pinned = true
    show()
    editBar()
    precondition(m.editingBar && m.open)
    for metric in Indicator.allCases where metric != .off { precondition(!metric.value(m).isEmpty) }
    let ramLabel = Indicator.ram.value(m)
    switch prefs.integer(forKey: "ramUnit") {
    case 1: precondition(ramLabel.hasSuffix(" MB"))
    case 2: precondition(ramLabel.hasSuffix(" GB"))
    default: precondition(ramLabel.contains("%"))
    }
    print("Top bar checks passed")
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) { self.m.editingBar = false }
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) {

      self.m.tab = 1
      self.m.sampleApps(ProcessInfo.processInfo.systemUptime)
      precondition(!self.m.entries.isEmpty)
      for entry in self.m.entries {
        precondition(entry.processes.reduce(0) { $0 + $1.ram } == entry.ram)
        precondition(entry.processes.reduce(0) { $0 + $1.cpu } == entry.cpu)
      }
      precondition(
        UsageLevel.cpu(79) == .normal && UsageLevel.cpu(80) == .high
          && UsageLevel.cpu(95) == .critical)
      precondition(
        UsageLevel.memory(capacity * 0.2) == .high && UsageLevel.memory(capacity * 0.4) == .critical
      )
      print("Process totals and thresholds passed")
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
      func searchField(_ view: NSView) -> NSSearchField? {
        if let field = view as? NSSearchField { return field }
        return view.subviews.compactMap(searchField).first
      }
      guard let field = searchField(self.dashboard) else { fatalError("Missing process search") }
      precondition(self.bodyPanel.canBecomeKey && self.bodyPanel.makeFirstResponder(field))
      guard let editor = field.currentEditor() else { fatalError("Search cannot accept input") }
      editor.insertText("DevIsland")
      precondition(self.m.processQuery == "DevIsland")
      self.bodyPanel.makeFirstResponder(nil)
      print("Process search input passed")
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) {

      self.m.tab = 2
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + 3) {

      self.sensor?.trackClose(NSPoint(x: Wing.closeCenter, y: self.barHeight / 2))
      precondition(self.m.overClose)
      self.m.tab = 3
      self.m.section = nil
      func testPage(_ i: Int) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
          precondition(self.m.open)

          if i == 0 {
            self.sensor?.trackClose(NSPoint(x: 67, y: self.barHeight / 2))
            precondition(!self.m.overClose)
          }
          if i < Module.allCases.count {
            if Module(rawValue: i) == .media {
              self.m.openMedia()
            } else {
              self.m.section = Module(rawValue: i)
            }
            testPage(i + 1)
            return
          }
          self.m.tab = 3
          self.m.section = nil
          self.m.startPause()
          self.m.tick(Date().addingTimeInterval(1600))
          precondition(self.m.remaining == 0 && self.m.clock == nil)
          self.m.pomodoro = true
          self.m.resetClock()
          self.m.startPause()
          self.m.tick(Date().addingTimeInterval(1501))
          precondition(self.m.resting && self.m.minutes == 5 && self.m.deadline != nil)
          self.m.pomodoro = false
          self.m.resetClock()
          let url = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
          if Module.shelf.enabled {
            self.m.section = nil
            self.previewShelf()
            precondition(self.m.dragPreview && self.m.shelfOpen)
            self.cancelPreview()
            precondition(!self.m.dragPreview && self.m.section == nil)
            self.previewShelf()
            precondition(self.m.addFiles([url, url]) && self.m.files.count == 1)
          }
          precondition(!self.m.dragPreview)
          self.m.files.removeAll()
          if self.m.shelfOpen {
            self.outsideClick(.zero)
            precondition(self.m.open)
            self.m.section = nil
            print("Shelf retained")
          }
          for onRight in [false, true] {
            self.place(onRight ? .right : .left)
            for phase in [0.1, 0.25, 0.5, 0.75, 1, 0.7, 0.3] {
              self.resize(CGFloat(phase))
              let upper = self.top.frame
              let lower = self.bodyPanel.frame
              precondition(upper.minY == lower.maxY)
              if self.m.wide {
                precondition(lower.minX <= upper.minX + 1 && lower.maxX >= upper.maxX - 1)
              } else {
                precondition(onRight ? upper.maxX == lower.maxX : upper.minX == lower.minX)
              }
            }
          }
          print("14 edge alignment checks passed")
          self.place(.left)
          self.resize(1)
          let inset = min(32, max(0, floor((self.rightEdge - self.leftEdge) / 2)))
          precondition(self.top.frame.maxX == self.leftEdge + inset)
          precondition(self.top.frame.minX + self.sensor!.frame.maxX == self.leftEdge)
          precondition(self.notchFill.frame.minX == self.sensor!.frame.maxX)
          if inset > 0 {
            precondition(
              self.joinPanel.isVisible && self.fillet.mirror
                && self.joinPanel.frame.minY == self.bodyPanel.frame.maxY)
            self.fillet.display()
          }
          self.place(.right)
          self.resize(1)
          precondition(self.top.frame.minX == self.rightEdge - inset)
          precondition(self.top.frame.minX + self.sensor!.frame.minX == self.rightEdge)
          precondition(self.notchFill.frame.maxX == self.sensor!.frame.minX)
          if inset > 0 {
            precondition(
              self.joinPanel.isVisible && !self.fillet.mirror
                && self.joinPanel.frame.minY == self.bodyPanel.frame.maxY)
            precondition(self.joinPanel.ignoresMouseEvents)
          }
          print("Both sides verified")
          precondition(Placement.resolve(0, leftBusy: false, rightBusy: false) == .center)
          precondition(Placement.resolve(0, leftBusy: true, rightBusy: false) == .right)
          precondition(Placement.resolve(0, leftBusy: false, rightBusy: true) == .left)
          self.place(.center)
          for phase in [0.0, 0.3, 0.7, 1.0] {
            self.resize(CGFloat(phase))
            precondition(abs(self.top.frame.midX - (self.leftEdge + self.rightEdge) / 2) <= 0.5)
            if phase > 0 {
              precondition(abs(self.top.frame.midX - self.bodyPanel.frame.midX) <= 1)
              if phase == 1 { precondition(self.bodyPanel.frame.width == self.m.panelWidth) }
            }
          }
          precondition(!self.joinPanel.isVisible)
          if self.m.wide {
            let l = self.leftShoulder.panel
            let r = self.rightShoulder.panel
            precondition(l.isVisible && r.isVisible && l.ignoresMouseEvents && r.ignoresMouseEvents)
            precondition(l.frame.maxX == self.top.frame.minX && r.frame.minX == self.top.frame.maxX)
            precondition(l.frame.minY == self.bodyPanel.frame.maxY && r.frame.minY == l.frame.minY)
          }
          print("Center and collision rules passed")
          self.finishTest()
        }
      }
      testPage(0)
    }
  }
  func finishTest() {
    precondition(self.mouseMonitors.count == 2)
    self.outsideClick(NSPoint(x: self.top.frame.midX, y: self.top.frame.midY))
    precondition(self.m.open)
    self.outsideClick(NSPoint(x: self.top.frame.minX - 10, y: self.top.frame.midY))
    precondition(
      !self.m.open && self.top.frame.height == self.barHeight && self.mouseMonitors.isEmpty)
    precondition(self.m.processQuery.isEmpty)
    print("Outside click check passed")
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
      precondition(self.top.frame.height == self.barHeight && self.dashboard.isHidden)
      precondition(!self.leftShoulder.panel.isVisible && !self.rightShoulder.panel.isVisible)
      print("Collapsed")
      self.quit()
    }
  }
}
if CommandLine.arguments.contains("--check-shortcuts") {
  var item = Entry(id: "test", name: "Safari", icon: nil)
  item.add(ProcessSample(id: 423, name: "Web Content", cpu: 5, ram: 123))
  precondition(item.matches("sAF") && item.matches("content") && item.matches("423"))
  precondition(item.matches("") && !item.matches("42") && !item.matches("other"))
  precondition(Language.table.values.allSatisfy { $0.count == 11 })
  precondition(Language.detect(["xx", "tr-TR"]) == .turkish && Language.detect(["zz"]) == .english)
  for lang in Language.allCases.dropFirst() {
    precondition(Language.detect([Language.codes[lang.rawValue]]) == lang)
  }
  let domain = "DevIsland.Tests." + UUID().uuidString
  let defaults = UserDefaults(suiteName: domain)!
  precondition(Language.preference(defaults) == .system)
  precondition(Language.detect(["en-US", "tr-TR"]) == .english)
  precondition(Language.detect(["tr-TR", "en-US"]) == .turkish)
  defaults.set(Language.french.rawValue, forKey: "language")
  precondition(Language.preference(defaults) == .french)
  defaults.removeObject(forKey: "language")
  precondition(Language.preference(defaults) == .system)
  for source in Player.allCases {
    PlayerEvents(player: source, pid: 0).validateSelectors()
    precondition(source.web.scheme == "https")
    precondition(Track.duration(source == .spotify ? 125000 : 125, for: source) == 125)
  }
  precondition(Track.stamp(125) == "2:05")
  precondition(Artwork.spotifyURL("https://i.scdn.co/image/sample") != nil)
  precondition(Artwork.spotifyURL("https://cdn.spotifycdn.com/image/sample") != nil)
  precondition(Artwork.spotifyURL("file:///example") == nil)
  precondition(Artwork.spotifyURL("https://i.scdn.co.example.com/image/sample") == nil)
  precondition(Artwork.thumbnail(Player.spotifyLogo!.tiffRepresentation!) != nil)
  precondition(Player.spotifyLogo?.isValid == true, "Missing Spotify logo")
  print("System language and media checks passed")
  var layout = HomeLayout()
  precondition(layout.cards == [.system, .shortcuts, .tools])
  layout.move(0, 2)
  precondition(layout.cards[2] == .system)
  layout.assign(.network, to: 0)
  precondition(layout.cards[0] == .network)
  layout.assign(.network, to: 1)
  precondition(layout.cards[1] == .network && Set(layout.cards).count == 3)
  precondition(HomeLayout(saved: layout.cards.map { $0.rawValue }).cards == layout.cards)
  precondition(HomeLayout(saved: ["system", "system", "network"]).cards == HomeLayout().cards)
  print("Home layout checks passed")
  let list = Shortcuts(defaults)
  precondition(list.items.isEmpty)
  let urls = [
    "com.apple.TextEdit", "com.apple.Preview", "com.apple.calculator", "com.apple.Terminal",
  ].compactMap { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) }
  precondition(urls.count >= 2)
  for entry in list.items { list.remove(entry.id) }
  precondition(Shortcuts(defaults).items.isEmpty)
  list.add([urls[0], urls[0], urls[1]])
  precondition(list.items.count == 2)
  let first = list.items[0].id
  list.move(first, 1)
  precondition(Shortcuts(defaults).items[1].id == first)
  list.remove(first)
  precondition(
    Shortcuts(defaults).items.count == 1 && FileManager.default.fileExists(atPath: urls[0].path))
  defaults.removePersistentDomain(forName: domain)
  print("Shortcut tests passed")
  exit(0)
}
let app = NSApplication.shared
let delegate = Delegate()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
