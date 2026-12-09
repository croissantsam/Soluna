import CoreGraphics
import Foundation

/// Calculates where the panel goes.
///
/// The notch is a physical display feature; macOS offers no API to put a window
/// inside it. Soluna therefore anchors the panel just below the menu bar, centred
/// on the display, and never over the camera or the menu-bar items. This is the
/// documented fallback: it works on notched and non-notched Macs, on external
/// displays, and on every scaling setting.
enum NotchGeometry {
    /// Distance between the bottom of the menu bar and the top of the panel.
    static let gap: CGFloat = 6

    static func anchorFrame(
        for size: CGSize,
        screenFrame: CGRect,
        visibleFrame: CGRect
    ) -> CGRect {
        let width = min(size.width, screenFrame.width)
        let top = min(visibleFrame.maxY, screenFrame.maxY) - gap
        var y = top - size.height
        if y < screenFrame.minY {
            y = screenFrame.minY
        }
        var x = screenFrame.midX - width / 2
        if x < screenFrame.minX {
            x = screenFrame.minX
        }
        if x + width > screenFrame.maxX {
            x = screenFrame.maxX - width
        }
        return CGRect(x: x, y: y, width: width, height: size.height)
    }
}
