import AppKit
import SwiftUI

/// Hosting view for the notch panel.
///
/// - The panel is used while another app is active, so the first click must act on
///   the panel instead of only activating the other app.
/// - Hover is tracked here, not in SwiftUI: the panel window changes size when it
///   expands, and an AppKit tracking area follows the window bounds exactly.
final class PanelHostingView: NSHostingView<AnyView> {
    /// Called with `true` when the pointer enters the window, `false` when it
    /// leaves.
    var onHoverChange: ((Bool) -> Void)?

    private var hoverArea: NSTrackingArea?

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let hoverArea {
            removeTrackingArea(hoverArea)
        }
        let area = NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        hoverArea = area
    }

    override func mouseEntered(with event: NSEvent) {
        onHoverChange?(true)
    }

    override func mouseExited(with event: NSEvent) {
        onHoverChange?(false)
    }
}
