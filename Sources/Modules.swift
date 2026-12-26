import AppKit
import SwiftUI
import UserNotifications

enum Module: Int, CaseIterable, Identifiable {
  case focus = 0
  case shelf = 1
  case media = 2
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
    navigate(.media)
  }
  func switchModule(_ mod: Module) {
    let was = mod.enabled
    UserDefaults.standard.set(was, forKey: "off.\(mod.id)")
    if was {
      if section == mod { navigate(.tools) }
      if mod == .focus { resetClock() }
      if mod == .media {
        media.disconnect()
        if tab == .media { navigate(.system) }
      }

    }
    appearanceVersion += 1
    preferencesChanged()
  }
  func refreshAlerts() {
    guard UserDefaults.standard.bool(forKey: "alerts") else { return }
    UNUserNotificationCenter.current().getNotificationSettings { settings in
      let status = settings.authorizationStatus
      if status == .denied || status == .notDetermined {
        DispatchQueue.main.async { UserDefaults.standard.set(false, forKey: "alerts") }
      }
    }
  }
  func alert(_ text: String) {
    #if !DISTRIBUTION
      if CommandLine.arguments.contains("--test")
        || CommandLine.arguments.contains("--check-shortcuts")
      {
        return
      }
    #endif
    banner = text
    bannerReset?.invalidate()
    bannerReset = Timer.scheduledTimer(withTimeInterval: 6, repeats: false) { [weak self] _ in
      MainActor.assumeIsolated { self?.banner = "" }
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
  func setPomodoro(_ enabled: Bool) {
    if !pomodoro { normalMinutes = minutes }
    pomodoro = enabled
    minutes = enabled ? 25 : normalMinutes
    resetClock()
  }
  func resetClock() {
    clock?.invalidate()
    clock = nil
    deadline = nil
    resting = false
    rounds = 0
    if pomodoro { minutes = 25 }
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
        alert(resting ? L("Mola zamanı", "Break time") : L("Odak zamanı", "Focus time"))
        // A late wake should not silently consume the next session.
        if now.timeIntervalSince(end) < 60 { startPause(at: now) }
      } else {
        alert(L("Süre doldu", "Time is up"))
      }
    }
  }
  func startPause(at now: Date = Date()) {
    if deadline != nil {
      tick(now)
      clock?.invalidate()
      clock = nil
      deadline = nil
      return
    }
    if remaining == 0 { resetClock() }
    deadline = now.addingTimeInterval(Double(remaining))
    let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
      MainActor.assumeIsolated { self?.tick() }
    }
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
    navigate(.tools, to: .shelf)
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
