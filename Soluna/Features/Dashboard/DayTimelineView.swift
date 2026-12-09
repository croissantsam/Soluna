import SwiftUI

/// Compact 24-hour band with a current-time marker.
///
/// The band is drawn from the same `DayTimeline` that the classifier built, so
/// the graphic can never disagree with the text label.
struct DayTimelineView: View {
    let timeline: DayTimeline
    let timeZone: TimeZone
    let now: Date

    private let labelHeight: CGFloat = 14

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(String(localized: "Today", comment: "Timeline title"))
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(0.6)
                    .textCase(.uppercase)
                    .foregroundStyle(Palette.secondaryText)
                Spacer()
                Text(String(localized: "Sun and twilight", comment: "Timeline subtitle"))
                    .font(.system(size: 10))
                    .foregroundStyle(Palette.secondaryText.opacity(0.85))
            }

            Canvas { context, size in
                let bandRect = CGRect(x: 0, y: 0, width: size.width, height: max(size.height - labelHeight, 8))
                let band = Path(roundedRect: bandRect, cornerRadius: 7)

                // Bands live in their own layer so the rounded clip cannot
                // affect the marker or the hour labels drawn afterwards.
                context.drawLayer { layer in
                    layer.fill(band, with: .color(Palette.color(for: .night)))
                    layer.clip(to: band)

                    for segment in timeline.segments {
                        let startX = timeline.fraction(of: segment.interval.start) * size.width
                        let endX = timeline.fraction(of: segment.interval.end) * size.width
                        let rect = CGRect(x: startX, y: 0, width: max(endX - startX, 0.5), height: bandRect.height)
                        let base = Palette.color(for: segment.state)
                        layer.fill(
                            Path(rect),
                            with: .linearGradient(
                                Gradient(colors: [base.opacity(0.95), base.opacity(0.55)]),
                                startPoint: CGPoint(x: rect.midX, y: 0),
                                endPoint: CGPoint(x: rect.midX, y: rect.maxY)
                            )
                        )
                    }

                    // Hour ticks.
                    for hour in stride(from: 0, through: 24, by: 6) {
                        let date = timeline.start.addingTimeInterval(TimeInterval(hour) * 3600)
                        if date > timeline.end { continue }
                        let x = timeline.fraction(of: date) * size.width
                        var tick = Path()
                        tick.move(to: CGPoint(x: x, y: 0))
                        tick.addLine(to: CGPoint(x: x, y: bandRect.height))
                        layer.stroke(tick, with: .color(Color.black.opacity(0.25)), lineWidth: 0.5)
                    }
                }

                // Current-time marker.
                let markerX = timeline.fraction(of: now) * size.width
                var marker = Path()
                marker.move(to: CGPoint(x: markerX, y: -1))
                marker.addLine(to: CGPoint(x: markerX, y: bandRect.height + 1))
                context.stroke(marker, with: .color(Color.white), lineWidth: 1.5)
                context.fill(
                    Path(ellipseIn: CGRect(x: markerX - 2, y: bandRect.height - 2, width: 4, height: 4)),
                    with: .color(.white)
                )

                // Hour labels. The end of the day is the next midnight, already
                // labelled 0:00 at the left edge, so do not repeat it.
                for hour in stride(from: 0, to: 24, by: 6) {
                    let date = timeline.start.addingTimeInterval(TimeInterval(hour) * 3600)
                    let x = min(timeline.fraction(of: date) * size.width, size.width)
                    let anchor: UnitPoint = hour == 0 ? .topLeading : .top
                    let text = Text(DisplayFormat.time(date, timeZone: timeZone))
                        .font(.system(size: 9))
                        .foregroundStyle(Palette.secondaryText)
                    context.draw(
                        context.resolve(text),
                        at: CGPoint(x: x, y: bandRect.height + 1),
                        anchor: anchor
                    )
                }
            }
            .frame(height: 62)
            .accessibilityElement()
            .accessibilityLabel(
                Text(timeline.accessibilityDescription(timeZone: timeZone))
            )
        }
    }
}
