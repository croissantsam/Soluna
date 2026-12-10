import CoreGraphics
import Foundation

/// Calculates where the panel goes.
///
/// The notch is a physical display feature; macOS offers no API to put a window
/// inside it. On a display with a notch, Soluna hangs the panel from the top
/// edge: its top touches the bottom of the notch and it is centred on the notch,
/// so it reads as one piece with the camera housing. On every other display the
/// panel sits just below the menu bar. Either way it never covers the camera or
/// the menu-bar items.
enum NotchGeometry {
    /// Distance between the menu bar and the panel on a display without a notch.
    static let gap: CGFloat = 6

    /// - Parameters:
    ///   - size: Size of the panel, notch band included when `notch` is not empty.
    ///   - screenFrame: Full frame of the target display, in screen coordinates.
    ///   - visibleFrame: Area of that display that macOS leaves free to apps.
    ///   - notch: Notch footprint on that display, or `.zero` when it has none.
    static func anchorFrame(
        for size: CGSize,
        screenFrame: CGRect,
        visibleFrame: CGRect,
        notch: CGRect = .zero
    ) -> CGRect {
        let width = min(size.width, screenFrame.width)
        let height = min(size.height, screenFrame.height)
        let hasNotch = notch.height > 0 && notch.width > 0

        // Docked to the notch: the window starts at the top edge and holds the
        // notch band. Otherwise: just below the menu bar.
        let top = hasNotch
            ? screenFrame.maxY
            : min(visibleFrame.maxY, screenFrame.maxY) - gap
        var y = top - height
        if y < screenFrame.minY {
            y = screenFrame.minY
        }

        let centre = hasNotch ? notch.midX : screenFrame.midX
        var x = centre - width / 2
        if x < screenFrame.minX {
            x = screenFrame.minX
        }
        if x + width > screenFrame.maxX {
            x = screenFrame.maxX - width
        }
        return CGRect(x: x, y: y, width: width, height: height)
    }

    /// Frame for the collapsed panel. It starts at the left edge of the notch and
    /// reaches past the notch, so the pointer opens the panel from anywhere on the
    /// camera housing. Its invisible part covers only the notch itself.
    static func collapsedFrame(
        for size: CGSize,
        notch: CGRect,
        screenFrame: CGRect
    ) -> CGRect {
        let height = min(size.height, notch.height)
        let y = notch.maxY - height
        var x = notch.minX
        if x + size.width > screenFrame.maxX {
            x = screenFrame.maxX - size.width
        }
        return CGRect(x: x, y: y, width: min(size.width, screenFrame.width), height: height)
    }
}
