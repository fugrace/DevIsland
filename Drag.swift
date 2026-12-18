import AppKit

extension Delegate {
  func configureFileDrag() {
    if let dragMonitor {
      NSEvent.removeMonitor(dragMonitor)
      self.dragMonitor = nil
    }
    m.dropAccepted = { [weak self] in self?.finishPreview() }
    m.dragEntered = { [weak self] in self?.previewShelf() }
    guard Module.shelf.enabled else {
      finishPreview()
      return
    }
    dragMonitor = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseDragged) { [weak self] _ in
      guard let self, !self.m.shelfOpen, self.nearBar(NSEvent.mouseLocation),
        NSPasteboard(name: .drag).types?.contains(.fileURL) == true
      else { return }
      self.previewShelf()
    }
  }
  func nearBar(_ p: NSPoint) -> Bool {
    p.y >= ceiling - barHeight - 45 && p.y <= ceiling && p.x >= min(leftEdge, top.frame.minX) - 20
      && p.x <= max(rightEdge, top.frame.maxX) + 20
  }
  func previewShelf() {
    guard Module.shelf.enabled, !m.shelfOpen, !m.editingHome, !m.editingBar, !menuOpen, !m.picking,
      prior == nil
    else { return }
    hover?.invalidate()
    prior = (m.open, m.tab, m.section)
    m.dragPreview = true
    m.tab = 3
    m.section = .shelf
    show()
    var misses = 0
    let t = Timer(timeInterval: 0.1, repeats: true) { [weak self] timer in
      guard let self else {
        timer.invalidate()
        return
      }
      let p = NSEvent.mouseLocation
      let inside = self.nearBar(p) || self.bodyPanel.frame.insetBy(dx: -15, dy: -15).contains(p)
      misses = inside && NSEvent.pressedMouseButtons & 1 != 0 ? 0 : misses + 1
      if misses >= 4 { self.cancelPreview() }
    }
    dragTimer = t
    RunLoop.main.add(t, forMode: .common)
  }
  func finishPreview() {
    dragTimer?.invalidate()
    dragTimer = nil
    prior = nil
    if m.dragPreview { m.dragPreview = false }
  }
  func cancelPreview() {
    guard let prior else { return }
    finishPreview()
    guard m.shelfOpen else { return }
    if !prior.open { hide() }
    m.tab = prior.tab
    m.section = prior.section
  }
}
