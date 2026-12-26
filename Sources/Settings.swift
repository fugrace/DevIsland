import AppKit
import ServiceManagement
import SwiftUI

extension Delegate {
  @objc func editBar() {
    show()
    m.editor = .bar
  }
  @objc func editHome() {
    m.navigate(.system)
    m.editor = .home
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
    item("DevIsland    ⌃⇧D", #selector(toggleShortcut), shortcut.enabled)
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
    m.appearanceVersion += 1
    m.preferencesChanged()
  }
  @objc func setTheme(_ item: NSMenuItem) {
    prefs.set(item.tag, forKey: "theme")
    applyTheme()
  }
  @objc func language(_ sender: NSMenuItem) {
    prefs.set(sender.tag, forKey: "language")
    m.message = ""

    m.appearanceVersion += 1
    m.preferencesChanged()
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
}
