import SwiftUI

/// Draws the Moon's illuminated shape from the calculated fraction.
///
/// The lit region is bounded by the limb and by the terminator, an ellipse
/// through both poles whose half-width at the equator is |1 − 2k| · r. No emoji
/// is used, so the shape is correct for every phase.
struct MoonDiscView: View {
    let illumination: Double
    let isWaxing: Bool
    var showsGlow: Bool = true

    var body: some View {
        Canvas { context, size in
            let diameter = min(size.width, size.height)
            guard diameter > 0 else { return }
            let rect = CGRect(
                x: (size.width - diameter) / 2,
                y: (size.height - diameter) / 2,
                width: diameter,
                height: diameter
            )
            let center = CGPoint(x: rect.midX, y: rect.midY)
            let radius = diameter / 2
            let fraction = min(max(illumination, 0), 1)

            context.fill(Path(ellipseIn: rect), with: .color(Palette.moonDark))

            if fraction > 0.002 {
                let lit = litPath(center: center, radius: radius, fraction: fraction, waxing: isWaxing)
                context.fill(
                    lit,
                    with: .linearGradient(
                        Gradient(colors: [Color(red: 1.0, green: 0.97, blue: 0.90), Palette.silver]),
                        startPoint: CGPoint(x: rect.minX, y: rect.minY),
                        endPoint: CGPoint(x: rect.maxX, y: rect.maxY)
                    )
                )
                if showsGlow {
                    context.blendMode = .plusLighter
                    context.fill(lit, with: .radialGradient(
                        Gradient(colors: [Palette.silver.opacity(0.22), .clear]),
                        center: center,
                        startRadius: radius * 0.2,
                        endRadius: radius * 1.1
                    ))
                    context.blendMode = .normal
                }
            }

            context.stroke(
                Path(ellipseIn: rect.insetBy(dx: 0.5, dy: 0.5)),
                with: .color(Color.white.opacity(0.12)),
                lineWidth: 0.6
            )
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private func litPath(center: CGPoint, radius: CGFloat, fraction: Double, waxing: Bool) -> Path {
        let steps = 48
        var points: [CGPoint] = []
        let side: CGFloat = waxing ? 1 : -1

        // Limb: from the top pole down the lit side to the bottom pole.
        for index in 0...steps {
            let angle = -Double.pi / 2 + (Double(index) / Double(steps)) * Double.pi
            points.append(
                CGPoint(
                    x: center.x + side * CGFloat(cos(angle)) * radius,
                    y: center.y + CGFloat(sin(angle)) * radius
                )
            )
        }

        // Terminator: an ellipse through the poles, half-width |1 − 2k| · r at
        // the equator, offset toward the lit side by sign(1 − 2k).
        let terminatorX = CGFloat(1 - 2 * fraction) * radius * side
        for index in 0...steps {
            let angle = Double.pi / 2 - (Double(index) / Double(steps)) * Double.pi
            points.append(
                CGPoint(
                    x: center.x + terminatorX * CGFloat(cos(angle)),
                    y: center.y + radius * CGFloat(sin(angle))
                )
            )
        }

        var path = Path()
        path.addLines(points)
        path.closeSubpath()
        return path
    }
}

#if DEBUG
#Preview("Moon disc") {
    HStack(spacing: 16) {
        ForEach([0.05, 0.25, 0.5, 0.75, 0.98], id: \.self) { value in
            MoonDiscView(illumination: value, isWaxing: true)
                .frame(width: 60, height: 60)
        }
    }
    .padding()
    .background(Palette.backgroundBottom)
}
#endif
