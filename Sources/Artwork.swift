import AppKit
import ImageIO
import SwiftUI

private final class ArtworkRedirects: NSObject, URLSessionTaskDelegate {
  func urlSession(
    _ session: URLSession, task: URLSessionTask,
    willPerformHTTPRedirection response: HTTPURLResponse,
    newRequest request: URLRequest
  ) async -> URLRequest? {
    guard let url = request.url, Artwork.spotifyURL(url.absoluteString) != nil else { return nil }
    return request
  }
}

enum Artwork {
  static let limit = 12 * 1024 * 1024
  static func spotifyURL(_ string: String) -> URL? {
    guard let url = URL(string: string), url.scheme == "https", let host = url.host?.lowercased(),
      url.user == nil, url.password == nil, url.port == nil,
      host == "i.scdn.co" || host.hasSuffix(".scdn.co") || host.hasSuffix(".spotifycdn.com")
        || host.hasSuffix(".spotifycdn.net")
    else { return nil }
    return url
  }
  static func thumbnail(_ data: Data) -> CGImage? {
    guard data.count <= limit,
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
    config.timeoutIntervalForResource = 15
    return URLSession(configuration: config, delegate: ArtworkRedirects(), delegateQueue: nil)
  }()
  static func fetch(_ url: URL) async -> CGImage? {
    guard spotifyURL(url.absoluteString) != nil else { return nil }
    do {
      let (bytes, response) = try await session.bytes(from: url)
      guard let http = response as? HTTPURLResponse, http.statusCode == 200,
        let final = http.url, spotifyURL(final.absoluteString) != nil,
        response.expectedContentLength <= limit
      else {
        bytes.task.cancel()
        return nil
      }
      var data = Data()
      for try await byte in bytes {
        guard data.count < limit, !Task.isCancelled else {
          bytes.task.cancel()
          return nil
        }
        data.append(byte)
      }
      return Task.isCancelled ? nil : thumbnail(data)
    } catch { return nil }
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

// Downsample once per cover. Only the background uses this tint so the text
// and controls keep their theme contrast even with a very light sleeve.
extension Artwork {
  static func tint(_ image: CGImage?) -> Color? {
    guard let image else { return nil }
    let size = 12
    var rgba = [UInt8](repeating: 0, count: size * size * 4)
    let drawn = rgba.withUnsafeMutableBytes { bytes in
      guard
        let context = CGContext(
          data: bytes.baseAddress, width: size, height: size, bitsPerComponent: 8,
          bytesPerRow: size * 4, space: CGColorSpaceCreateDeviceRGB(),
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
      else { return false }
      context.interpolationQuality = .medium
      context.draw(image, in: CGRect(x: 0, y: 0, width: size, height: size))
      return true
    }
    guard drawn else { return nil }
    var rgb = SIMD3<Double>(repeating: 0)
    var weight = 0.0
    for i in stride(from: 0, to: rgba.count, by: 4) where rgba[i + 3] > 160 {
      let pixel = SIMD3(Double(rgba[i]), Double(rgba[i + 1]), Double(rgba[i + 2])) / 255
      let saturation = pixel.max() - pixel.min()
      let w = saturation * saturation
      rgb += pixel * w
      weight += w
    }
    guard weight > 1 else { return nil }
    rgb /= weight
    return Color(red: rgb.x, green: rgb.y, blue: rgb.z)
  }
}
