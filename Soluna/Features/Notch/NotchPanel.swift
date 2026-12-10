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
        level = .statusBar
        // Hover on the collapsed symbol must reach the panel while another app is
        // active, so mouse-moved events are accepted.
        acceptsMouseMovedEvents = true
        // Join every Space, but do not appear over full-screen apps: without
        // `.fullScreenAuxiliary` macOS keeps the panel out of full-screen Spaces.
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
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
