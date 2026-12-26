import AppKit

struct PlayerEvents {
  private let deadline = ProcessInfo.processInfo.systemUptime + 4
  typealias Descriptor = NSAppleEventDescriptor
  let player: Player
  let pid: pid_t
  var transport: ((Descriptor) throws -> Descriptor)?

  private func code(_ s: String) -> UInt32 { s.utf8.reduce(0) { ($0 << 8) | UInt32($1) } }
  private func property(_ key: String, inside container: Descriptor = .null()) -> Descriptor {
    let record = Descriptor.record()
    record.setDescriptor(Descriptor(typeCode: code("prop")), forKeyword: code("want"))
    record.setDescriptor(Descriptor(enumCode: code("prop")), forKeyword: code("form"))
    record.setDescriptor(Descriptor(typeCode: code(key)), forKeyword: code("seld"))
    record.setDescriptor(container, forKeyword: code("from"))
    return record.coerce(toDescriptorType: code("obj "))!
  }
  private func firstArtwork(_ track: Descriptor) -> Descriptor? {
    let record = Descriptor.record()
    record.setDescriptor(Descriptor(typeCode: code("cArt")), forKeyword: code("want"))
    record.setDescriptor(Descriptor(enumCode: code("indx")), forKeyword: code("form"))
    record.setDescriptor(Descriptor(int32: 1), forKeyword: code("seld"))
    record.setDescriptor(track, forKeyword: code("from"))
    return record.coerce(toDescriptorType: code("obj "))
  }
  func validateSelectors() {
    precondition(firstArtwork(property("pTrk")) != nil)
    precondition(property("pnam", inside: property("pTrk")).descriptorType == code("obj "))
    precondition(code("PlPs") == 0x506c_5073)
  }
  private func send(
    _ suite: String, _ id: String, _ object: Descriptor? = nil, value: Descriptor? = nil
  ) throws -> Descriptor {
    try Task.checkCancellation()
    let request = Descriptor(
      eventClass: code(suite), eventID: code(id),
      targetDescriptor: Descriptor(processIdentifier: pid), returnID: -1, transactionID: 0)
    if let object { request.setParam(object, forKeyword: code("----")) }
    if let value { request.setParam(value, forKeyword: code("data")) }
    if let transport { return try transport(request) }
    let remaining = deadline - ProcessInfo.processInfo.systemUptime
    guard remaining > 0 else { throw MediaFailure.timeout }
    let reply = try request.sendEvent(
      options: [.waitForReply, .neverInteract], timeout: min(3, remaining))
    let error = reply.paramDescriptor(forKeyword: code("errn"))?.int32Value ?? 0
    if error != 0 { throw NSError(domain: NSOSStatusErrorDomain, code: Int(error)) }
    return reply.paramDescriptor(forKeyword: code("----")) ?? .null()
  }
  private func get(_ key: String, in object: Descriptor = .null()) throws -> Descriptor? {
    do {
      let value = try send("core", "getd", property(key, inside: object))
      guard value.descriptorType != code("null"),
        !(value.descriptorType == code("type") && value.typeCodeValue == code("msng"))
      else { return nil }
      return value
    } catch {
      let failure = error as? MediaFailure ?? MediaFailure(error)
      if failure == .unavailable { return nil }
      throw failure
    }
  }

  private func set(_ key: String, _ value: Descriptor) throws {
    _ = try send("core", "setd", property(key), value: value)
  }
  private var idKey: String { player == .spotify ? "ID  " : "pPIS" }
  private var shuffleKey: String { player == .spotify ? "pShu" : "pShE" }

  private func apply(_ action: PlaybackCommand, previous: Track) throws {
    let suite = player == .spotify ? "spfy" : "hook"
    switch action {
    case .toggle: _ = try send(suite, "PlPs")
    case .next: _ = try send(suite, "Next")
    case .previous: _ = try send(suite, "Prev")
    case .volume(let level):
      guard previous.volume != nil else { return }
      try set("pVol", Descriptor(int32: Int32(max(0, min(100, level)))))
    case .shuffle(let enabled):
      guard previous.shuffled != nil else { return }
      try set(shuffleKey, Descriptor(boolean: enabled))
    case .repeatMode(let mode):
      guard previous.repeating != nil else { return }
      if player == .spotify {
        try set("pRep", Descriptor(boolean: mode != .off))
      } else {
        try set("pRpt", Descriptor(enumCode: code(mode.rawValue)))
      }
    case .seek(let seconds, let identity):
      guard previous.identity == identity, let target = previous.target(seconds) else { return }
      // A song may have changed since the user grabbed the playhead.
      let track = property("pTrk")
      if !previous.identifier.isEmpty {
        guard try get(idKey, in: track)?.stringValue == previous.identifier else { return }
      } else {
        let metadata = try ["pnam", "pArt", "pAlb"].map {
          try get($0, in: track)?.stringValue ?? ""
        }
        guard metadata == identity else { return }
      }
      try set("pPos", Descriptor(double: target))
    }
  }

  func read(_ action: PlaybackCommand?, previous: Track) throws -> Track {
    if let action { try apply(action, previous: previous) }
    let status = try send("core", "getd", property("pPlS"))
    var result = Track()
    result.playing = status.enumCodeValue == code("kPSP")
    if let volume = try get("pVol")?.int32Value, (0...100).contains(volume) {
      result.volume = Int(volume)
    }
    result.shuffled = try get(shuffleKey)?.booleanValue
    if player == .spotify {
      if let enabled = try get("pRep")?.booleanValue { result.repeating = enabled ? .all : .off }
    } else if let value = try get("pRpt")?.enumCodeValue {
      result.repeating = [RepeatMode.off, .all, .one].first { code($0.rawValue) == value }
    }
    let track = property("pTrk")
    guard let name = try get("pnam", in: track)?.stringValue, !name.isEmpty else { return result }
    result.name = name
    result.identifier = try get(idKey, in: track)?.stringValue ?? ""
    result.artist = try get("pArt", in: track)?.stringValue ?? ""
    result.album = try get("pAlb", in: track)?.stringValue ?? ""
    if player == .spotify {
      if let raw = try get("aUrl", in: track)?.stringValue {
        result.artworkURL = Artwork.spotifyURL(raw)
      }
    } else if previous.identity == result.identity, let cover = previous.localCover {
      result.localCover = cover
    } else if let artwork = firstArtwork(track), let raw = try get("pRaw", in: artwork) {
      result.localCover = Artwork.thumbnail(raw.data)
    }
    result.duration = Track.duration(try get("pDur", in: track)?.doubleValue ?? 0, for: player)
    if let time = try get("pPos")?.doubleValue, time.isFinite, time >= 0 { result.position = time }
    result.sampledAt = ProcessInfo.processInfo.systemUptime
    return result
  }
}
