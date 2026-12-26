import AppKit
import Carbon.HIToolbox

// Register only the chosen key combination. No keyboard event monitor is needed.
@MainActor final class PanelShortcut {
  private var handler: EventHandlerRef?
  private var key: EventHotKeyRef?
  var enabled: Bool { key != nil }
  func register() -> OSStatus {
    if enabled { return noErr }
    if handler == nil {
      var event = EventTypeSpec(
        eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
      let status = InstallEventHandler(
        GetApplicationEventTarget(),
        { _, event, _ in
          var id = EventHotKeyID()
          guard
            GetEventParameter(
              event, EventParamName(kEventParamDirectObject),
              EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
              == noErr,
            id.signature == 0x4449_534C, id.id == 1
          else { return OSStatus(eventNotHandledErr) }
          MainActor.assumeIsolated { (NSApp.delegate as? Delegate)?.toggleFromKeyboard() }
          return noErr
        }, 1, &event, nil, &handler)
      guard status == noErr else { return status }
    }
    return RegisterEventHotKey(
      UInt32(kVK_ANSI_D), UInt32(controlKey | shiftKey),
      EventHotKeyID(signature: 0x4449_534C, id: 1), GetApplicationEventTarget(), 0, &key)
  }
  func unregister() {
    if let key { UnregisterEventHotKey(key) }
    key = nil
  }
}

extension Delegate {
  func enableShortcut() {
    let status = shortcut.register()
    prefs.set(status == noErr, forKey: "panelShortcut")
    if status != noErr {
      let alert = NSAlert()
      alert.messageText = L("⌃⇧D kullanılamıyor", "⌃⇧D unavailable")
      alert.informativeText =
        NSError(domain: NSOSStatusErrorDomain, code: Int(status)).localizedDescription
      alert.runModal()
    }
  }
  @objc func toggleShortcut() {
    if shortcut.enabled {
      shortcut.unregister()
      prefs.set(false, forKey: "panelShortcut")
    } else {
      enableShortcut()
    }
  }
  func toggleFromKeyboard() {
    guard !m.picking, !menuOpen else { return }
    if m.open && m.pinned {
      hide()
      return
    }
    m.pinned = true
    show()
    resize(1)
    stopAnimation()
    bodyPanel.makeKey()
    bodyPanel.selectNextKeyView(nil)
  }
}
