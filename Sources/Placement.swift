import AppKit
import ApplicationServices

enum Placement: Int {
  case automatic = 0
  case left = 1
  case right = 2
  case center = 3
  case below = 4
  var centered: Bool { self == .center || self == .below }

  static func resolve(left: CGFloat, right: CGFloat, y: CGFloat, height: CGFloat, frames: [CGRect])
    -> Placement
  {
    func free(_ x: CGFloat, _ width: CGFloat) -> Bool {
      let area = CGRect(x: x - 3, y: y, width: width + 6, height: height)
      return !frames.contains { $0.intersects(area) }
    }
    let wing = max(74, ceil((452 - (right - left)) / 2))
    if free(left - wing, wing) && free(right, wing) { return .center }
    if free(left - 208, 208) { return .left }
    if free(right, 208) { return .right }
    return .below
  }

  static func obstacles(pid: pid_t, height: CGFloat) -> [CGRect] {
    let rows =
      CGWindowListCopyWindowInfo(
        [.optionOnScreenOnly, .excludeDesktopElements],
        kCGNullWindowID) as? [[String: Any]] ?? []
    let layer = Int(CGWindowLevelForKey(.statusWindow))
    let frames = rows.compactMap { row -> CGRect? in
      guard (row[kCGWindowLayer as String] as? Int) == layer,
        (row[kCGWindowOwnerPID as String] as? Int32) != getpid(),
        let bounds = row[kCGWindowBounds as String] as? [String: Any],
        let rect = CGRect(dictionaryRepresentation: bounds as CFDictionary),
        rect.width < 600, rect.height <= height + 10
      else { return nil }
      return rect
    }
    return frames + menuFrames(pid: pid)
  }
  // Read only menu element frames, never their labels.
  private static func menuFrames(pid: pid_t) -> [CGRect] {
    guard pid > 0, AXIsProcessTrusted() else { return [] }
    let app = AXUIElementCreateApplication(pid)
    AXUIElementSetMessagingTimeout(app, 0.12)
    func attribute(_ element: AXUIElement, _ key: String) -> CFTypeRef? {
      var result: CFTypeRef?
      guard AXUIElementCopyAttributeValue(element, key as CFString, &result) == .success else {
        return nil
      }
      return result
    }
    guard let bar = attribute(app, kAXMenuBarAttribute), CFGetTypeID(bar) == AXUIElementGetTypeID(),
      let items = attribute(bar as! AXUIElement, kAXChildrenAttribute) as? [AXUIElement]
    else { return [] }
    var frames = [CGRect]()
    let start = ProcessInfo.processInfo.systemUptime
    for item in items {
      if ProcessInfo.processInfo.systemUptime - start > 0.3 { break }
      guard let pos = attribute(item, kAXPositionAttribute),
        let size = attribute(item, kAXSizeAttribute), CFGetTypeID(pos) == AXValueGetTypeID(),
        CFGetTypeID(size) == AXValueGetTypeID()
      else { continue }
      var p = CGPoint.zero
      var s = CGSize.zero
      guard AXValueGetValue(pos as! AXValue, .cgPoint, &p),
        AXValueGetValue(size as! AXValue, .cgSize, &s), s.width > 0
      else { continue }
      frames.append(CGRect(origin: p, size: s))
    }
    return frames
  }
}

// A concave fillet connects the physical notch to the panel on its exposed side.
final class NotchFillet: NSView {
  var mirror = false { didSet { if oldValue != mirror { needsDisplay = true } } }
  override func draw(_ dirtyRect: NSRect) {
    let r = bounds.height
    let w = bounds.width
    func p(_ x: CGFloat, _ y: CGFloat) -> NSPoint { NSPoint(x: mirror ? w - x : x, y: y) }
    let path = NSBezierPath()
    path.move(to: p(0, 0))
    path.curve(to: p(r, r), controlPoint1: p(0.552285 * r, 0), controlPoint2: p(r, 0.447715 * r))
    path.line(to: p(w, r))
    path.line(to: p(w, 0))
    path.close()
    NSColor.black.setFill()
    path.fill()
  }
}

// Keep the two curved joins transparent to clicks on adjacent menu items.
@MainActor final class PanelShoulder {
  let panel = window()
  private let material = NSVisualEffectView()
  private let mask = CAShapeLayer()
  private let tint = CALayer()
  private let left: Bool
  init(left: Bool) {
    self.left = left
    panel.ignoresMouseEvents = true
    material.wantsLayer = true
    material.material = .hudWindow
    material.blendingMode = .behindWindow
    material.state = .active
    material.appearance = NSAppearance(named: .darkAqua)
    panel.contentView = material
    material.layer?.mask = mask
    material.layer?.addSublayer(tint)
    applyTheme()
  }
  func applyTheme() {
    tint.backgroundColor =
      (light ? NSColor.white : NSColor.black.withAlphaComponent(glass ? 0.47 : 1)).cgColor
  }
  func place(edge: CGFloat, y: CGFloat, radius: CGFloat) {
    let r = floor(radius)
    guard r >= 1 else {
      panel.orderOut(nil)
      return
    }
    let frame = NSRect(x: left ? edge - r : edge, y: y, width: r, height: r)
    if panel.frame != frame || !panel.isVisible {
      panel.setFrame(frame, display: false)
      let path = CGMutablePath()
      func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
        CGPoint(x: left ? x : r - x, y: material.isFlipped ? r - y : y)
      }
      path.move(to: point(0, 0))
      path.addCurve(
        to: point(r, r), control1: point(0.552285 * r, 0), control2: point(r, 0.447715 * r))
      path.addLine(to: point(r, 0))
      path.closeSubpath()
      mask.frame = material.bounds
      mask.path = path
      tint.frame = material.bounds
      if !panel.isVisible { panel.orderFrontRegardless() }
    }
  }
}
