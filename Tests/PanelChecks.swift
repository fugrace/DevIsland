#if !DISTRIBUTION
  import AppKit
  import SwiftUI
  struct FocusBounds: NSViewRepresentable {
    @MainActor static weak var probe: NSView?
    func makeNSView(context: Context) -> NSView {
      let v = NSView()
      Self.probe = v
      return v
    }
    func updateNSView(_ view: NSView, context: Context) {}
  }

  extension Delegate {
    func test() {
      m.pinned = true
      show()
      editBar()
      precondition(m.editingBar && m.open)
      for metric in Indicator.allCases where metric != .off {
        precondition(!metric.value(m).isEmpty)
      }
      let ramLabel = Indicator.ram.value(m)
      switch prefs.integer(forKey: "ramUnit") {
      case 1: precondition(ramLabel.hasSuffix(" MB"))
      case 2: precondition(ramLabel.hasSuffix(" GB"))
      default: precondition(ramLabel == m.ram.map { percent(100 * $0 / capacity) })
      }
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.75) {
        if Module.focus.enabled {
          guard let probe = FocusBounds.probe else { fatalError("Missing timer switch") }
          let rect = probe.convert(probe.bounds, to: self.dashboard)
          precondition(rect.width > 0 && rect.height > 0 && self.dashboard.bounds.contains(rect))
        }
        self.back()
        precondition(self.m.open && self.m.editor == nil)
        print("Top bar controls fit and Escape exits the editor")
      }
      DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) {

        self.m.navigate(.processes)
      }
      DispatchQueue.main.asyncAfter(deadline: .now() + 1.85) {
        precondition(!self.m.processes.entries.isEmpty)
        for entry in self.m.processes.entries {
          precondition(entry.processes.reduce(0) { $0 + $1.ram } == entry.ram)
          precondition(
            entry.cpu == nil || entry.processes.reduce(0.0) { $0 + ($1.cpu ?? 0) } == entry.cpu)
        }
        precondition(
          UsageLevel.cpu(79) == .normal && UsageLevel.cpu(80) == .high
            && UsageLevel.cpu(95) == .critical)
        precondition(
          UsageLevel.memory(capacity * 0.2) == .high
            && UsageLevel.memory(capacity * 0.4) == .critical
        )
        print("Process totals and thresholds passed")
      }
      DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
        @MainActor func searchField(_ view: NSView) -> NSSearchField? {
          if let field = view as? NSSearchField { return field }
          return view.subviews.compactMap(searchField).first
        }
        guard let field = searchField(self.dashboard) else { fatalError("Missing process search") }
        precondition(self.bodyPanel.canBecomeKey && self.bodyPanel.makeFirstResponder(field))
        guard let editor = field.currentEditor() else { fatalError("Search cannot accept input") }
        editor.insertText("DevIsland")
        precondition(self.m.processes.query == "DevIsland")
        self.bodyPanel.makeFirstResponder(nil)
        print("Process search input passed")
      }
      DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) {

        self.m.navigate(.shortcuts)
      }
      DispatchQueue.main.asyncAfter(deadline: .now() + 3) {

        self.sensor?.trackClose(NSPoint(x: Wing.closeCenter, y: self.barHeight / 2))
        precondition(self.m.overClose)
        self.m.navigate(.tools)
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
                self.m.navigate(.tools, to: Module(rawValue: i))
              }
              testPage(i + 1)
              return
            }
            self.m.navigate(.tools)
            self.m.startPause()
            self.m.tick(Date().addingTimeInterval(1600))
            precondition(self.m.remaining == 0 && self.m.clock == nil)
            self.m.setPomodoro(true)
            self.m.resetClock()
            self.m.startPause()
            self.m.tick(Date().addingTimeInterval(1501))
            precondition(self.m.resting && self.m.minutes == 5 && self.m.deadline != nil)
            self.m.setPomodoro(false)
            self.m.resetClock()
            let url = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            if Module.shelf.enabled {
              for editor in [Editor.home, .bar] {
                self.m.editor = editor
                precondition(self.m.addFiles([url]) && self.m.shelfOpen && self.m.editor == nil)
              }
              self.m.navigate(.tools)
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
              self.m.navigate(.tools)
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
            self.place(.below)
            self.resize(1)
            precondition(self.m.centered && self.m.notchWidth == 0)
            precondition(self.top.frame.maxY == self.ceiling - self.barHeight)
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
              precondition(
                l.isVisible && r.isVisible && l.ignoresMouseEvents && r.ignoresMouseEvents)
              precondition(
                l.frame.maxX == self.top.frame.minX && r.frame.minX == self.top.frame.maxX)
              precondition(
                l.frame.minY == self.bodyPanel.frame.maxY && r.frame.minY == l.frame.minY)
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
      precondition(self.m.processes.query.isEmpty)
      print("Outside click check passed")
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
        precondition(self.top.frame.height == self.barHeight && self.dashboard.isHidden)
        precondition(!self.leftShoulder.panel.isVisible && !self.rightShoulder.panel.isVisible)
        self.toggleFromKeyboard()
        precondition(self.m.open && self.m.pinned && self.bodyPanel.isVisible)
        self.back()
        precondition(!self.m.open)
        print("Keyboard open and close passed")
        checkSliderGesture { self.quit() }
      }
    }
  }

#endif
