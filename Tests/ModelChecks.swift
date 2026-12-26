#if !DISTRIBUTION
  import AppKit
  import SwiftUI
  @MainActor func checkModels() {
    let item = Entry(
      id: "test", name: "Safari", icon: nil,
      processes: [ProcessSample(id: 423, name: "Web Content", cpu: 5, ram: 123)])
    precondition(item.matches("sAF") && item.matches("content") && item.matches("423"))
    precondition(item.matches("") && !item.matches("42") && !item.matches("other"))
    let other = Entry(id: "a", name: "Safari", icon: nil, processes: item.processes)
    let cold = Entry(
      id: "c", name: "Test", icon: nil,
      processes: [ProcessSample(id: 2, name: "cold", cpu: nil, ram: 0)])
    for byRAM in [true, false] {
      precondition(
        Entry.ordered([item, cold, other], byRAM: byRAM).map(\.id) == ["a", "test", "c"])
    }
    checkPlacement()
    checkTimer()
    checkPlayback()
    precondition(Language.table.values.allSatisfy { $0.count == 11 })
    precondition(
      Language.detect(["xx", "tr-TR"]) == .turkish && Language.detect(["zz"]) == .english)
    for lang in Language.allCases.dropFirst() {
      precondition(Language.detect([Language.codes[lang.rawValue]]) == lang)
    }
    let domain = "DevIsland.Tests." + UUID().uuidString
    let defaults = UserDefaults(suiteName: domain)!
    precondition(Language.preference(defaults) == .system)
    precondition(Language.detect(["en-US", "tr-TR"]) == .english)
    precondition(Language.detect(["tr-TR", "en-US"]) == .turkish)
    defaults.set(Language.french.rawValue, forKey: "language")
    precondition(Language.preference(defaults) == .french)
    defaults.removeObject(forKey: "language")
    precondition(Language.preference(defaults) == .system)
    for source in Player.allCases {
      PlayerEvents(player: source, pid: 0).validateSelectors()
      precondition(source.web.scheme == "https")
      precondition(Track.duration(source == .spotify ? 125000 : 125, for: source) == 125)
    }
    precondition(Track.stamp(125) == "2:05")
    precondition(Artwork.spotifyURL("https://i.scdn.co/image/sample") != nil)
    precondition(Artwork.spotifyURL("https://cdn.spotifycdn.com/image/sample") != nil)
    precondition(Artwork.spotifyURL("file:///example") == nil)
    precondition(Artwork.spotifyURL("https://i.scdn.co.example.com/image/sample") == nil)
    for url in [
      "http://i.scdn.co/image", "https://user@i.scdn.co/image", "https://i.scdn.co:444/image",
    ] {
      precondition(Artwork.spotifyURL(url) == nil)
    }
    precondition(Artwork.thumbnail(Data(count: Artwork.limit + 1)) == nil)
    for (code, reason) in [
      (-1743, MediaFailure.denied), (-1712, .timeout), (-600, .stopped), (-50, .unavailable),
    ] {
      precondition(MediaFailure(NSError(domain: NSOSStatusErrorDomain, code: code)) == reason)
    }
    precondition(Artwork.thumbnail(Player.spotifyLogo!.tiffRepresentation!) != nil)
    precondition(Player.spotifyLogo?.isValid == true, "Missing Spotify logo")
    print("System language and media checks passed")
    var layout = HomeLayout()
    precondition(layout.cards == [.system, .shortcuts, .tools])
    layout.move(0, 2)
    precondition(layout.cards[2] == .system)
    layout.assign(.network, to: 0)
    precondition(layout.cards[0] == .network)
    layout.assign(.network, to: 1)
    precondition(layout.cards[1] == .network && Set(layout.cards).count == 3)
    precondition(HomeLayout(saved: layout.cards.map { $0.rawValue }).cards == layout.cards)
    precondition(HomeLayout(saved: ["system", "system", "network"]).cards == HomeLayout().cards)
    print("Home layout checks passed")
    let list = Shortcuts(defaults)
    precondition(list.items.isEmpty)
    let urls = [
      "com.apple.TextEdit", "com.apple.Preview", "com.apple.calculator", "com.apple.Terminal",
    ].compactMap { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) }
    precondition(urls.count >= 2)
    for entry in list.items { list.remove(entry.id) }
    precondition(Shortcuts(defaults).items.isEmpty)
    list.add([urls[0], urls[0], urls[1]])
    precondition(list.items.count == 2)
    let first = list.items[0].id
    list.move(first, 1)
    precondition(Shortcuts(defaults).items[1].id == first)
    list.remove(first)
    precondition(
      Shortcuts(defaults).items.count == 1 && FileManager.default.fileExists(atPath: urls[0].path))
    defaults.removePersistentDomain(forName: domain)
    print("Shortcut tests passed")

  }

  private func checkPlacement() {
    func pick(_ frames: [CGRect]) -> Placement {
      Placement.resolve(left: 600, right: 800, y: 0, height: 32, frames: frames)
    }
    let left = CGRect(x: 490, y: 0, width: 20, height: 30)
    let right = CGRect(x: 915, y: 0, width: 20, height: 30)
    precondition(pick([]) == .center)
    precondition(pick([left]) == .right && pick([right]) == .left)
    precondition(pick([left, right]) == .below)
    precondition(pick([left, right.offsetBy(dx: 75, dy: 0)]) == .below)
    precondition(pick([left.offsetBy(dx: 0, dy: 100)]) == .center)
    print("Menu collision checks passed")
  }

  @MainActor private func checkTimer() {
    let m = Monitor()
    m.minutes = 15
    m.setPomodoro(true)
    m.startPause()
    for round in 1...4 {
      m.tick(m.deadline!.addingTimeInterval(0.1))
      precondition(m.resting && m.rounds == round && m.minutes == (round == 4 ? 15 : 5))
      if round < 4 {
        m.tick(m.deadline!)
        precondition(!m.resting && m.minutes == 25)
      }
    }
    m.startPause(at: m.deadline!.addingTimeInterval(-15))
    precondition(m.deadline == nil && m.remaining == 15)
    m.setPomodoro(false)
    precondition(!m.resting && m.rounds == 0 && m.minutes == 15 && m.remaining == 900)
    m.setPomodoro(true)
    m.startPause()
    m.tick(m.deadline!.addingTimeInterval(3600))
    precondition(m.deadline == nil && m.resting && m.minutes == 5)
    m.setPomodoro(false)
    precondition(!m.resting && m.remaining == 900)
    print("Pomodoro breaks, pause, wake and mode transitions passed")
  }
#endif
