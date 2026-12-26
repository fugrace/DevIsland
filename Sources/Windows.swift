import AppKit
import ServiceManagement
import SwiftUI
import UserNotifications

final class Content: NSHostingView<Dashboard> {
  var exit: () -> Void = {}
  private var tracking: NSTrackingArea?
  override func updateTrackingAreas() {
    super.updateTrackingAreas()
    if let tracking { removeTrackingArea(tracking) }
    let area = NSTrackingArea(
      rect: .zero, options: [.activeAlways, .mouseEnteredAndExited, .inVisibleRect], owner: self)
    addTrackingArea(area)
    tracking = area
  }
  override func mouseExited(with event: NSEvent) { exit() }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
final class Sensor: NSHostingView<Wing> {
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  var enter: () -> Void = {}
  var exit: () -> Void = {}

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
  override func mouseExited(with event: NSEvent) {
    trackClose(NSPoint(x: -1, y: -1))
    exit()
  }

  override func rightMouseDown(with event: NSEvent) { options() }
}
final class DashboardPanel: NSPanel {
  var escape: () -> Void = {}
  override func cancelOperation(_ sender: Any?) { escape() }
  override var canBecomeKey: Bool { true }
}
@MainActor func window(interactive: Bool = false) -> NSPanel {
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
