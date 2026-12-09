import SwiftUI

/// Card container used by both the dashboard window and the expanded panel.
struct PanelCard<Content: View>: View {
    let title: String
    let systemImage: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Palette.secondaryText)
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(0.6)
                    .textCase(.uppercase)
                    .foregroundStyle(Palette.secondaryText)
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)

            content
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Palette.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Palette.separator, lineWidth: 0.5)
        )
    }
}

/// A label / value pair. The caller supplies an honest value, never a guess.
struct InfoRow: View {
    let label: String
    let value: String
    var emphasised: Bool = false

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(Palette.secondaryText)
            Spacer(minLength: 8)
            Text(value)
                .font(.system(size: emphasised ? 13 : 12, weight: emphasised ? .semibold : .regular))
                .foregroundStyle(Palette.primaryText)
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }
}
