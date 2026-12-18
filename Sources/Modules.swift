import AppKit
import SwiftUI
import UserNotifications

enum Module: Int, CaseIterable, Identifiable {
  case focus, shelf, media
  var id: Int { rawValue }
  var title: String {
    [L("Odak", "Focus"), L("Dosya rafı", "File shelf"), L("Medya", "Media")][id]
  }
  var symbol: String { ["timer", "tray.full", "music.note"][id] }
  var color: Color { [mint, lilac, sky][id] }
  var enabled: Bool { !UserDefaults.standard.bool(forKey: "off.\(id)") }
}
extension Monitor {
  func openMedia() {
    guard Module.media.enabled else { return }
    editingBar = false
    section = nil
    tab = 4
  }
  func switchModule(_ mod: Module) {
    let was = mod.enabled
    UserDefaults.standard.set(was, forKey: "off.\(mod.id)")
    if was {
      if section == mod { section = nil }
      if mod == .focus { resetClock() }
      if mod == .media {
        media.disconnect()
        if tab == 4 { tab = 0 }
      }

    }
    objectWillChange.send()
  }
  func alert(_ text: String) {
    banner = text
    bannerReset?.invalidate()
    bannerReset = Timer.scheduledTimer(withTimeInterval: 6, repeats: false) { [weak self] _ in
      self?.banner = ""
    }
    if UserDefaults.standard.bool(forKey: "alerts") {
      let content = UNMutableNotificationContent()
      content.title = "DevIsland"
      content.body = text
      content.sound = .default
      UNUserNotificationCenter.current().add(
        UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
    }
  }
  func resetClock() {
    clock?.invalidate()
    clock = nil
    deadline = nil
    if pomodoro {
      resting = false
      rounds = 0
      minutes = 25
    }
    remaining = minutes * 60
  }
  func tick(_ now: Date = Date()) {
    guard let end = deadline else { return }
    remaining = max(0, Int(ceil(end.timeIntervalSince(now))))
    if remaining == 0 {
      clock?.invalidate()
      clock = nil
      deadline = nil
      if pomodoro {
        if !resting { rounds += 1 }
        resting.toggle()
        minutes = resting ? (rounds % 4 == 0 ? 15 : 5) : 25
        remaining = minutes * 60
        if !CommandLine.arguments.contains("--test") {
          alert(resting ? L("Mola zamanı", "Break time") : L("Odak zamanı", "Focus time"))
        }
        startPause()
      } else if !CommandLine.arguments.contains("--test") {
        alert(L("Süre doldu", "Time is up"))
      }
    }
  }
  func startPause() {
    if deadline != nil {
      tick()
      clock?.invalidate()
      clock = nil
      deadline = nil
      return
    }
    if remaining == 0 { resetClock() }
    deadline = Date().addingTimeInterval(Double(remaining))
    let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.tick() }
    RunLoop.main.add(t, forMode: .common)
    clock = t
  }
  var timeLabel: String { String(format: "%02d:%02d", remaining / 60, remaining % 60) }
  func addFiles(_ urls: [URL]) -> Bool {
    guard Module.shelf.enabled else { return false }
    let valid = urls.filter { $0.isFileURL && FileManager.default.fileExists(atPath: $0.path) }
    guard !valid.isEmpty else { return false }
    for url in valid where !files.contains(url) { files.append(url) }
    dropAccepted()
    tab = 3
    section = .shelf
    reveal()
    return true
  }
  func pickFiles() {
    picking = true
    defer {
      picking = false
      pinned = true
    }
    let p = NSOpenPanel()
    p.canChooseFiles = true
    p.canChooseDirectories = true
    p.allowsMultipleSelection = true
    NSApp.activate(ignoringOtherApps: true)
    if p.runModal() == .OK { _ = addFiles(p.urls) }
  }
}
