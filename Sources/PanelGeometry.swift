import AppKit
import SwiftUI

extension Delegate {
  func place(_ next: Placement) {
    guard placement != next else { return }
    placement = next
    m.centered = next.centered
    if transition == nil { resize(progress) }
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
    guard !scanning else { return }
    scanning = true
    let token = scanID
    let pid = activePID
    let height = barHeight
    DispatchQueue.global(qos: .utility).async { [weak self] in
      let frames = Placement.obstacles(pid: pid, height: height)
      DispatchQueue.main.async { [weak self] in
        guard let self else { return }
        self.scanning = false
        guard self.scanID == token else {
          self.checkSide(force: true)
          return
        }
        self.place(
          Placement.resolve(
            left: self.leftEdge, right: self.rightEdge, y: y, height: height, frames: frames))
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
    activePID = a.processIdentifier
  }
  func layout() {
    guard
      let screen = NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 })
        ?? NSScreen.screens.first
    else { return }
    screenBounds = screen.frame
    let l = screen.auxiliaryTopLeftArea?.maxX ?? screen.frame.midX
    let r = screen.auxiliaryTopRightArea?.minX ?? screen.frame.midX
    let h = max(24, screen.safeAreaInsets.top)

    m.wide = !prefs.bool(forKey: "compactPanel") && screen.frame.width >= 880
    if !m.wide && m.editingHome { m.editor = nil }
    m.syncMedia()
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
    view.exit = { [weak self] in self?.monitorHover() }
    view.enter = { [weak self] in self?.onHover() }
    view.options = { [weak self] in self?.menu() }
    sensor?.removeFromSuperview()
    sensor = view
    view.sizingOptions = []
    surface.addSubview(view)
    ceiling = screen.frame.maxY
    barHeight = h
    compact = 140
    stopAnimation()
    checkSide(force: true)
    resize(m.open && !m.picking ? 1 : 0)
    if !m.picking { top.orderFrontRegardless() }
  }
  func resize(_ fraction: CGFloat) {
    if fraction == 0 { m.closing = false }
    progress = fraction
    let centered = placement.centered
    let cutout = placement == .below ? 0 : rightEdge - leftEdge
    let startWidth = cutout + 148
    let width =
      centered
      ? (startWidth + (452 - startWidth) * fraction).rounded() : (compact + 68 * fraction).rounded()
    let x =
      centered ? floor((leftEdge + rightEdge - width) / 2) : (right ? rightEdge : leftEdge - width)
    if m.notchWidth != cutout { m.notchWidth = cutout }
    let extra = (Monitor.panelHeight * fraction).rounded()
    let edge = ceiling - barHeight * (placement == .below ? 2 : 1)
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
      let preferredX =
        m.wide
        ? floor((leftEdge + rightEdge - panelWidth) / 2)
          + (centered ? 0 : (top.frame.midX - (leftEdge + rightEdge) / 2) * (1 - fraction))
          .rounded() : (right ? top.frame.maxX - panelWidth : top.frame.minX)
      let panelX = max(screenBounds.minX, min(preferredX, screenBounds.maxX - panelWidth))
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
        x: (panelWidth - m.panelWidth) / 2, y: extra - Monitor.panelHeight + 12 * (1 - fraction),
        width: m.panelWidth, height: Monitor.panelHeight)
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
  func stopAnimation() {
    transition?.invalidate()
    transition = nil
  }
  func animate(_ target: CGFloat) {
    stopAnimation()
    if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion || progress == target {
      resize(target)
      return
    }
    animation = (progress, target, CACurrentMediaTime())
    let link = top.displayLink(target: self, selector: #selector(step(_:)))
    transition = link
    link.add(to: .main, forMode: .common)
  }
  @objc func step(_ link: CADisplayLink) {
    guard transition === link else { return }
    let (from, to, start) = animation
    let duration = to == 1 ? 0.32 : 0.21
    let t = min(1, max(0, (link.targetTimestamp - start) / duration))
    let eased = to == 1 ? 1 - pow(1 - t, 4) * (1 + 4 * t) : t * t * (3 - 2 * t)
    resize(from + (to - from) * eased)
    if t >= 1 { stopAnimation() }
  }
  func applicationDidChangeScreenParameters(_ notification: Notification) { layout() }
}
