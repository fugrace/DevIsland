import SwiftUI

struct PlaybackSlider: View {
  let label: String
  let value: Double
  let maximum: Double
  let step: Double
  let color: Color
  let format: (Double) -> String
  let commit: (Double) -> Void

  @GestureState private var drag: Double?
  @State private var hover: Double?
  @FocusState private var focused: Bool

  static func scale(x: CGFloat, width: CGFloat, maximum: Double) -> Double {
    guard width > 0, maximum > 0, x.isFinite else { return 0 }
    return min(1, max(0, x / width)) * maximum
  }
  private func change(_ direction: Double) {
    commit(min(maximum, max(0, value + step * direction)))
  }
  var body: some View {
    GeometryReader { geo in
      let width = geo.size.width
      let progress = min(1, max(0, (drag ?? value) / max(0.001, maximum)))
      let x = width * progress
      let diameter: CGFloat = drag != nil || hover != nil || focused ? 12 : 9
      ZStack(alignment: .leading) {
        Capsule().fill(ink.opacity(0.17)).frame(height: 5)
        Capsule().fill(color).frame(width: x, height: 5)
        Circle().fill(color).frame(width: diameter, height: diameter)
          .shadow(color: .black.opacity(0.2), radius: 1, y: 1).offset(x: x - diameter / 2)
        if let position = drag ?? hover {
          let point = width * position / max(0.001, maximum)
          Text(format(position)).font(.caption.monospacedDigit().weight(.medium))
            .foregroundStyle(ink).padding(.vertical, 4).frame(width: 64)
            .background(light ? Color.white : Color(white: 0.1), in: Capsule())
            .overlay(Capsule().strokeBorder(ink.opacity(0.15)))
            .shadow(color: .black.opacity(0.16), radius: 5, y: 2)
            .offset(x: max(0, min(width - 64, point - 32)), y: -22).allowsHitTesting(false)
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
      .contentShape(Rectangle())
      .onContinuousHover { phase in
        if case .active(let p) = phase {
          hover = Self.scale(x: p.x, width: width, maximum: maximum)
        } else {
          hover = nil
        }
      }
      .gesture(
        DragGesture(minimumDistance: 0, coordinateSpace: .local)
          .updating($drag) { state, draft, _ in
            draft = Self.scale(x: state.location.x, width: width, maximum: maximum)
          }
          .onEnded { state in
            commit(Self.scale(x: state.location.x, width: width, maximum: maximum))
          })
    }.frame(height: 24)
      .environment(\.layoutDirection, .leftToRight)
      .focusable().focused($focused)
      .onMoveCommand { direction in
        switch direction {
        case .left, .down: change(-1)
        case .right, .up: change(1)
        default: break
        }
      }
      .accessibilityElement(children: .ignore).accessibilityLabel(label)
      .accessibilityValue(format(value))
      .accessibilityAdjustableAction { direction in change(direction == .increment ? 1 : -1) }
  }
}

struct Playhead: View {
  let track: Track
  let color: Color
  let seek: (Double) -> Void
  var miniature = false
  @State private var remaining = false

  var body: some View {
    TimelineView(.animation(minimumInterval: miniature ? 1 : 0.25, paused: !track.playing)) { _ in
      let elapsed = track.elapsed()
      HStack(spacing: 12) {
        if !miniature { Text(Track.stamp(elapsed)).foregroundStyle(ink) }
        PlaybackSlider(
          label: L("Parça konumu", "Playback position"), value: elapsed, maximum: track.duration,
          step: 5, color: color, format: Track.stamp, commit: seek)
        if !miniature {
          Button {
            remaining.toggle()
          } label: {
            Text(
              remaining ? "−" + Track.stamp(track.duration - elapsed) : Track.stamp(track.duration)
            )
            .foregroundStyle(subdued).frame(height: 24)
          }.help(remaining ? L("Toplam süre", "Duration") : L("Kalan süre", "Time remaining"))
        }
      }.font(.system(size: 12, weight: .medium).monospacedDigit()).environment(
        \.layoutDirection, .leftToRight)
    }.id(track.identity)
  }
}
