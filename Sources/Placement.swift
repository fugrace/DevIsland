import AppKit
import ApplicationServices

enum Placement: Int {
  case automatic, left, right, center
  static func resolve(_ choice: Int, leftBusy: Bool, rightBusy: Bool) -> Placement {
    if let fixed = Placement(rawValue: choice), fixed != .automatic { return fixed }
    if rightBusy { return .left }
    if leftBusy { return .right }
    return .center
  }
  // Read only menu element frames, never their labels.
  static func overlapsMenu(pid: pid_t, zone: CGRect) -> Bool? {
    guard pid > 0, AXIsProcessTrusted() else { return nil }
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
    else { return nil }
    var measured = false
    for item in items {
      guard let pos = attribute(item, kAXPositionAttribute),
        let size = attribute(item, kAXSizeAttribute), CFGetTypeID(pos) == AXValueGetTypeID(),
        CFGetTypeID(size) == AXValueGetTypeID()
      else { continue }
      var p = CGPoint.zero
      var s = CGSize.zero
      guard AXValueGetValue(pos as! AXValue, .cgPoint, &p),
        AXValueGetValue(size as! AXValue, .cgSize, &s), s.width > 0
      else { continue }
      measured = true
      if zone.intersects(CGRect(origin: p, size: s)) { return true }
    }
    return measured ? false : nil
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
final class PanelShoulder {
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
