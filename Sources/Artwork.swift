import AppKit
import ImageIO
import SwiftUI

enum Artwork {
  static func spotifyURL(_ string: String) -> URL? {
    guard let url = URL(string: string), url.scheme == "https", let host = url.host?.lowercased(),
      url.user == nil, url.password == nil, url.port == nil,
      host == "i.scdn.co" || host.hasSuffix(".scdn.co") || host.hasSuffix(".spotifycdn.com")
        || host.hasSuffix(".spotifycdn.net")
    else { return nil }
    return url
  }
  static func thumbnail(_ data: Data) -> CGImage? {
    guard data.count <= 12 * 1024 * 1024,
      let source = CGImageSourceCreateWithData(data as CFData, nil)
    else { return nil }
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 256,
      kCGImageSourceCreateThumbnailWithTransform: true,
    ]
    return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
  }
  static let session: URLSession = {
    let config = URLSessionConfiguration.ephemeral
    config.urlCache = nil
    config.httpCookieStorage = nil
    config.timeoutIntervalForRequest = 8
    return URLSession(configuration: config)
  }()
  static func fetch(_ url: URL) async -> CGImage? {
    guard let (data, response) = try? await session.data(from: url),
      let http = response as? HTTPURLResponse, http.statusCode == 200,
      let final = http.url, spotifyURL(final.absoluteString) != nil,
      !Task.isCancelled
    else { return nil }
    return thumbnail(data)
  }
}

struct NowPlayingCover: View {
  @ObservedObject var session: MediaSession
  let size: CGFloat
  var body: some View {
    if let cover = session.cover {
      Image(decorative: cover, scale: 1).resizable().interpolation(.high).scaledToFit()
        .frame(width: size, height: size).clipShape(
          RoundedRectangle(cornerRadius: 10, style: .continuous)
        )
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(.white.opacity(0.12)))
    } else {
      PlayerIcons(size: size, active: session.player)
    }
  }
}
