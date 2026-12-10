import AppKit

/// A borderless, non-activating panel used for the compact and expanded
/// presentation. It never takes key focus and never joins the window cycle.
final class NotchPanel: NSPanel {
    init(contentRect: CGRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isFloatingPanel = true
        // One step above the menu bar. macOS 26 draws the menu bar with its own
        // full-width window at `.statusBar`; a panel at the same level sits below
        // it and never receives the mouse. A higher level keeps hover working.
        level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
        // Hover on the collapsed symbol must reach the panel while another app is
        // active, so mouse-moved events are accepted.
        acceptsMouseMovedEvents = true
        // Join every Space, but do not appear over full-screen apps: without
        // `.fullScreenAuxiliary` macOS keeps the panel out of full-screen Spaces.
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        backgroundColor = .clear
        isOpaque = false
        // No shadow and no outline: the black card must meet the screen edge and
        // the notch without a visible border.
        hasShadow = false
        hidesOnDeactivate = false
        isMovableByWindowBackground = false
        becomesKeyOnlyIfNeeded = true
        animationBehavior = .utilityWindow
        isReleasedWhenClosed = false
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}
