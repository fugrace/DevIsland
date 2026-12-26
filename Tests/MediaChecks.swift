import AppKit
import SwiftUI

@MainActor func checkPlayback() {
  precondition(PlaybackSlider.scale(x: -1, width: 100, maximum: 220) == 0)
  precondition(PlaybackSlider.scale(x: 25, width: 100, maximum: 220) == 55)
  precondition(PlaybackSlider.scale(x: 110, width: 100, maximum: 220) == 220)
  precondition(PlaybackSlider.scale(x: 10, width: 0, maximum: 220) == 0)
  precondition(Track.stamp(3702) == "1:01:42")
  precondition(Track.stamp(.nan) == "0:00")
  precondition(RepeatMode.all.next(for: .spotify) == .off)
  precondition(RepeatMode.all.next(for: .music) == .one)
  precondition(RepeatMode.one.next(for: .music) == .off)

  for source in Player.allCases {
    let stub = TestPlayer(source)
    let events = PlayerEvents(player: source, pid: 0, transport: stub.reply)
    var track = try! events.read(nil, previous: Track())
    precondition(track.seekable && track.playing && track.duration == 200)
    precondition(track.volume == 26 && track.shuffled == false && track.repeating == .off)
    precondition(track.identity == ["sample"])
    precondition(track.target(-5) == 0 && track.target(230) == 200 && track.target(.nan) == nil)
    precondition(track.elapsed(at: track.sampledAt + 3) == 63)
    precondition(track.elapsed(at: track.sampledAt + 300) == 200)
    track.playing = false
    precondition(track.elapsed(at: track.sampledAt + 3) == 60)
    track = try! events.read(.seek(81.25, track: track.identity), previous: track)
    precondition(track.position == 81.25)
    track = try! events.read(.seek(-12, track: track.identity), previous: track)
    precondition(track.position == 0)
    track = try! events.read(.volume(134), previous: track)
    precondition(track.volume == 100)
    track = try! events.read(.shuffle(true), previous: track)
    precondition(track.shuffled == true)
    let mode: RepeatMode = source == .music ? .one : .all
    track = try! events.read(.repeatMode(mode), previous: track)
    precondition(track.repeating == mode)
    stub.changeTrack()
    track = try! events.read(.seek(44, track: track.identity), previous: track)
    precondition(track.identifier == "another" && track.position == 0)
    stub.disableSeek()
    track = try! events.read(nil, previous: track)
    precondition(!track.seekable && track.target(1) == nil)
    for command in [PlaybackCommand.previous, .toggle, .next] {
      _ = try! events.read(command, previous: track)
    }
    precondition(stub.commands == ["Prev", "PlPs", "Next"])
  }
  print("Spotify and Music event payloads, seek bounds and track changes passed")
}

// Exercise the same Apple event descriptors as the app, without opening a player.
private final class TestPlayer {
  typealias Descriptor = NSAppleEventDescriptor
  let source: Player
  var commands = [String]()
  private var values: [String: Descriptor] = [:]
  private var idKey: String { source == .spotify ? "ID  " : "pPIS" }
  private func code(_ name: String) -> UInt32 { name.utf8.reduce(0) { ($0 << 8) | UInt32($1) } }
  init(_ player: Player) {
    source = player
    values = [
      "pnam": Descriptor(string: "Sample"), idKey: Descriptor(string: "sample"),
      "pPlS": Descriptor(enumCode: code("kPSP")), "pVol": Descriptor(int32: 26),
      "pDur": Descriptor(int32: player == .spotify ? 200000 : 200),
      "pPos": Descriptor(double: 60),
      (player == .spotify ? "pShu" : "pShE"): Descriptor(boolean: false),
      (player == .spotify ? "pRep" : "pRpt"): player == .spotify
        ? Descriptor(boolean: false) : Descriptor(enumCode: code("kRpO")),
    ]
  }
  func changeTrack() { values[idKey] = Descriptor(string: "another") }
  func disableSeek() { values.removeValue(forKey: "pPos") }

  func reply(_ request: Descriptor) throws -> Descriptor {
    if request.eventClass == code(source == .spotify ? "spfy" : "hook") {
      let action = ["Prev", "PlPs", "Next"].first { code($0) == request.eventID }!
      commands.append(action)
      return .null()
    }
    precondition(request.eventClass == code("core"))
    let object = request.paramDescriptor(forKeyword: code("----"))!
    precondition(object.descriptorType == code("obj "))
    let key = object.forKeyword(code("seld"))!.typeCodeValue
    guard let name = values.keys.first(where: { code($0) == key }) else {
      precondition(request.eventID == code("getd"))
      return .null()
    }
    if request.eventID == code("setd") {
      values[name] = request.paramDescriptor(forKeyword: code("data"))!
      return .null()
    }
    precondition(request.eventID == code("getd"))
    return values[name]!
  }
}

private final class SliderHost<Content: View>: NSHostingView<Content> {
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

@MainActor func checkSliderGesture(completion: @escaping @MainActor () -> Void) {
  var commits = [Double]()
  let slider = PlaybackSlider(
    label: "Position", value: 20, maximum: 200, step: 5,
    color: .green, format: Track.stamp
  ) { commits.append($0) }
  let panel = window(interactive: true)
  let host = SliderHost(rootView: slider.frame(width: 300, height: 24))
  host.sizingOptions = []
  panel.becomesKeyOnlyIfNeeded = true
  panel.contentView = host
  panel.setFrame(NSRect(x: -5000, y: 0, width: 300, height: 24), display: true)
  panel.orderFrontRegardless()
  // SwiftUI can run its own tracking loop between mouse-down and mouse-up.
  // Post the complete gesture to the app's queue before it starts tracking.
  @MainActor func mouse(_ type: NSEvent.EventType, _ x: Double) {
    let event = NSEvent.mouseEvent(
      with: type, location: NSPoint(x: x, y: 12), modifierFlags: [],
      timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: panel.windowNumber,
      context: nil, eventNumber: 1, clickCount: 1, pressure: type == .leftMouseUp ? 0 : 1)!
    NSApp.postEvent(event, atStart: false)
  }
  DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
    host.layoutSubtreeIfNeeded()
    mouse(.leftMouseDown, 20)
    mouse(.leftMouseDragged, 105)
    mouse(.leftMouseDragged, 225)
    mouse(.leftMouseUp, 225)
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
      print("Slider drag committed", commits)
      checkPanel(commits == [150])
      mouse(.leftMouseDown, 75)
      mouse(.leftMouseUp, 75)
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
        print("Slider click committed", commits)
        checkPanel(commits == [150, 50])
        panel.orderOut(nil)
        print("Playback slider drag and click passed")
        completion()
      }
    }
  }
}
