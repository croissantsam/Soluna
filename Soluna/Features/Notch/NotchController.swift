import AppKit
import SwiftUI

/// Owns the notch panel: creates it, sizes it, positions it and keeps it out of
/// the way. All other code talks to this controller, not to the window.
@MainActor
final class NotchController {
    static let compactSize = CGSize(width: 244, height: 38)
    static let expandedSize = CGSize(width: 400, height: 588)

    private let state: AppState
    private var panel: NotchPanel?
    private var hostingView: NSHostingView<AnyView>?
    private(set) var isExpanded = false
    private(set) var isVisible = false
    private var screenObserver: NSObjectProtocol?

    init(state: AppState) {
        self.state = state
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.reposition(animated: false)
            }
        }
    }

    deinit {
        if let screenObserver {
            NotificationCenter.default.removeObserver(screenObserver)
        }
    }

    // MARK: - Visibility

    func syncVisibility() {
        if state.settings.showNotchPanel {
            show()
        } else {
            hide()
        }
    }

    func show() {
        guard let screen = targetScreen() else { return }
        let panel = panel ?? makePanel()
        panel.setFrame(currentFrame(on: screen), display: true)
        panel.orderFrontRegardless()
        isVisible = true
        state.setPanelVisible(true)
    }

    func hide() {
        setExpanded(false)
        panel?.orderOut(nil)
        isVisible = false
        state.setPanelVisible(false)
    }

    func setExpanded(_ expanded: Bool) {
        guard expanded != isExpanded else { return }
        isExpanded = expanded
        rebuildContent()
        reposition(animated: true)
    }

    func reposition(animated: Bool) {
        guard let panel, let screen = targetScreen() else { return }
        panel.setFrame(currentFrame(on: screen), display: true, animate: animated && !state.settings.pauseAnimations)
    }

    // MARK: - Internals

    private var currentSize: CGSize {
        isExpanded ? Self.expandedSize : Self.compactSize
    }

    private func currentFrame(on screen: NSScreen) -> CGRect {
        NotchGeometry.anchorFrame(
            for: currentSize,
            screenFrame: screen.frame,
            visibleFrame: screen.visibleFrame
        )
    }

    /// Prefer the built-in display when it has a notch; otherwise use the main
    /// display. Never assume the main display is the built-in one.
    private func targetScreen() -> NSScreen? {
        if let notched = NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 }) {
            return notched
        }
        return NSScreen.main ?? NSScreen.screens.first
    }

    private func makePanel() -> NotchPanel {
        guard let screen = targetScreen() else {
            return NotchPanel(contentRect: CGRect(origin: .zero, size: Self.compactSize))
        }
        let panel = NotchPanel(contentRect: currentFrame(on: screen))
        let hosting = NSHostingView(rootView: makeContent())
        hosting.frame = CGRect(origin: .zero, size: currentSize)
        hosting.autoresizingMask = [.width, .height]
        panel.contentView = hosting
        self.panel = panel
        self.hostingView = hosting
        return panel
    }

    private func rebuildContent() {
        hostingView?.rootView = makeContent()
    }

    private func makeContent() -> AnyView {
        AnyView(
            NotchView(
                state: state,
                isExpanded: isExpanded,
                onExpand: { [weak self] in self?.setExpanded(true) },
                onCollapse: { [weak self] in self?.setExpanded(false) }
            )
            .environment(state)
            .preferredColorScheme(.dark)
        )
    }
}
