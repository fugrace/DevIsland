import SwiftUI

struct Graph: View {
  let title: String, value: String, icon: String, color: Color, points: [Double]
  @AppStorage("graphBars") var bars = false
  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      HStack(spacing: 5) {
        Image(systemName: icon).font(.system(size: 12, weight: .semibold))
        Text(title).font(.system(size: 12, weight: .semibold))
        Spacer()
        if let latest = points.last {
          ZStack {
            Circle().stroke(color.opacity(0.18), lineWidth: 2.5)
            Circle().trim(from: 0, to: max(0, min(1, latest / 100))).stroke(
              color, style: StrokeStyle(lineWidth: 2.5, lineCap: .round)
            ).rotationEffect(.degrees(-90))
          }.frame(width: 14, height: 14).accessibilityHidden(true)
        }
      }.foregroundStyle(color)
      Text(value).lineLimit(1).minimumScaleFactor(0.65).font(
        .system(size: 22, weight: .semibold, design: .rounded)
      ).monospacedDigit()
      Canvas { ctx, size in draw(&ctx, size: size)
      }.frame(height: 42)
    }.padding(13).frame(maxWidth: .infinity, alignment: .leading)
      .background(
        LinearGradient(
          colors: [color.opacity(light ? 0.105 : 0.16), tile], startPoint: .topLeading,
          endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 16, style: .continuous)
      )
      .overlay(
        RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(
          color.opacity(0.16), lineWidth: 0.7)
      )
      .accessibilityElement(children: .combine)
  }
  private func draw(_ ctx: inout GraphicsContext, size: CGSize) {
    let w = size.width
    let h = size.height
    guard w > 8, h > 8, !points.isEmpty else { return }
    for f: CGFloat in [0.25, 0.5, 0.75] {
      var guide = Path()
      guide.move(to: CGPoint(x: 0, y: h * f))
      guide.addLine(to: CGPoint(x: w, y: h * f))
      ctx.stroke(
        guide, with: .color(color.opacity(0.18)),
        style: StrokeStyle(lineWidth: 0.65, dash: [2, 3]))
    }
    let history = points.suffix(45)
    let dx: CGFloat = (w - 8) / CGFloat(max(1, history.count - 1))
    var coords: [CGPoint] = []
    for (i, sample) in history.enumerated() {
      let level: CGFloat = CGFloat(min(100.0, max(0.0, sample)) / 100.0)
      let x: CGFloat = 4 + CGFloat(i) * dx
      let y: CGFloat = 4 + (h - 8) * (1 - level)
      coords.append(CGPoint(x: x, y: y))
    }
    guard let start = coords.first, let last = coords.last else { return }
    if bars {
      let stride = w / CGFloat(history.count)
      let width = min(6, stride * 0.68)
      for (i, p) in coords.enumerated() {
        let rect = CGRect(
          x: (CGFloat(i) + 0.5) * stride - width / 2, y: p.y, width: width, height: h - p.y)
        ctx.fill(
          Path(roundedRect: rect, cornerRadius: width / 2),
          with: .linearGradient(
            Gradient(colors: [color, color.opacity(0.32)]), startPoint: p,
            endPoint: CGPoint(x: p.x, y: h)))
      }
      return
    }
    drawLine(&ctx, coords: coords, start: start, last: last, h: h)
  }
  private func drawLine(
    _ ctx: inout GraphicsContext, coords: [CGPoint], start: CGPoint, last: CGPoint, h: CGFloat
  ) {
    var curve = Path()
    curve.move(to: start)
    for (a, b) in zip(coords, coords.dropFirst()) {
      let offset = (b.x - a.x) * 0.38
      curve.addCurve(
        to: b, control1: CGPoint(x: a.x + offset, y: a.y),
        control2: CGPoint(x: b.x - offset, y: b.y))
    }
    var area = curve
    area.addLine(to: CGPoint(x: last.x, y: h))
    area.addLine(to: CGPoint(x: start.x, y: h))
    area.closeSubpath()
    ctx.fill(
      area,
      with: .linearGradient(
        Gradient(colors: [color.opacity(0.44), color.opacity(0.015)]),
        startPoint: CGPoint(x: 0, y: coords.map(\.y).min() ?? 0), endPoint: CGPoint(x: 0, y: h))
    )
    ctx.stroke(
      curve, with: .color(color),
      style: StrokeStyle(lineWidth: 1.9, lineCap: .round, lineJoin: .round))
    for r: CGFloat in [5, 2.6] {
      ctx.fill(
        Path(ellipseIn: CGRect(x: last.x - r, y: last.y - r, width: 2 * r, height: 2 * r)),
        with: .color(color.opacity(r > 3 ? 0.22 : 1)))
    }
  }
}
