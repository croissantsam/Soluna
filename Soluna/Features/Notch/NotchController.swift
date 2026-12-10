import AppKit
import SwiftUI

/// Owns the notch panel: creates it, sizes it, positions it and keeps it out of
/// the way. All other code talks to this controller, not to the window.
@MainActor
final class NotchController {
    static let compactSize = CGSize(width: 56, height: 38)
    /// Content height of the open card: the state line, the rise and set line, and
    /// the progress bar. The Sun and the Moon cards share it.
    static let expandedSize = CGSize(width: 400, height: 122)
    /// Content height of the short card that asks for a location. It is measured
    /// from its own text and buttons, so the open card has no empty space below.
    static let locationCardHeight: CGFloat = 132
    /// Width of the Sun or Moon symbol shown beside the notch when collapsed.
    static let symbolSize = CGSize(width: 30, height: 0)
    /// Space between the notch and that symbol.
    static let symbolGap: CGFloat = 6

    private let state: AppState
    private var panel: NotchPanel?
    private var hostingView: PanelHostingView?
    private var isExpanded: Bool { state.isPanelExpanded }
    private(set) var isVisible = false
    private var screenObserver: NSObjectProtocol?
    private var collapseCheck: Task<Void, Never>?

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
        collapseCheck?.cancel()
        setExpanded(false)
        panel?.orderOut(nil)
        isVisible = false
        state.setPanelVisible(false)
    }

    /// Hover comes from the hosting view's tracking area. A window that resizes
    /// can report one false exit, so a collapse waits a moment and then checks
    /// where the pointer really is.
    private func handleHover(_ inside: Bool) {
        guard isVisible else { return }
        guard !inside else {
            collapseCheck?.cancel()
            setExpanded(true)
            return
        }
        guard state.isPanelExpanded else { return }
        collapseCheck?.cancel()
        collapseCheck = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(250))
            guard !Task.isCancelled, let self, let frame = self.panel?.frame else { return }
            guard !frame.contains(NSEvent.mouseLocation) else { return }
            self.setExpanded(false)
        }
    }

    func setExpanded(_ expanded: Bool) {
        guard expanded != state.isPanelExpanded else { return }
        state.isPanelExpanded = expanded
        reposition(animated: true)
    }

    func reposition(animated: Bool) {
        guard let panel, let screen = targetScreen() else { return }
        panel.setFrame(currentFrame(on: screen), display: true, animate: animated && !state.settings.pauseAnimations)
    }

    // MARK: - Internals

    /// Size of the whole window. On a notched display the window starts at the
    /// top edge and holds the notch band, so the card below hangs from the notch.
    private func currentSize(on screen: NSScreen) -> CGSize {
        let notch = notchRect(on: screen)
        guard notch.height > 0, notch.width > 0 else {
            return isExpanded ? Self.expandedSize : Self.compactSize
        }
        guard isExpanded else {
            return CGSize(
                width: notch.width + Self.symbolGap + Self.symbolSize.width,
                height: notch.height
            )
        }
        let contentHeight = state.needsLocationConsent
            ? Self.locationCardHeight
            : Self.expandedSize.height
        return CGSize(
            width: max(Self.expandedSize.width, notch.width),
            height: notch.height + contentHeight
        )
    }

    private func currentFrame(on screen: NSScreen) -> CGRect {
        let notch = notchRect(on: screen)
        let size = currentSize(on: screen)
        if notch.height > 0, notch.width > 0, !isExpanded {
            return NotchGeometry.collapsedFrame(
                for: size,
                notch: notch,
                screenFrame: screen.frame
            )
        }
        return NotchGeometry.anchorFrame(
            for: size,
            screenFrame: screen.frame,
            visibleFrame: screen.visibleFrame,
            notch: notch
        )
    }

    /// Footprint of the camera housing, in screen coordinates. Empty on displays
    /// without a notch and on macOS versions that report no auxiliary areas.
    private func notchRect(on screen: NSScreen?) -> CGRect {
        guard let screen, screen.safeAreaInsets.top > 0,
              let left = screen.auxiliaryTopLeftArea,
              let right = screen.auxiliaryTopRightArea,
              right.minX > left.maxX
        else { return .zero }
        let height = screen.safeAreaInsets.top
        return CGRect(
            x: left.maxX,
            y: screen.frame.maxY - height,
            width: right.minX - left.maxX,
            height: height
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
        let hosting = PanelHostingView(rootView: makeContent())
        hosting.onHoverChange = { [weak self] inside in
            MainActor.assumeIsolated { self?.handleHover(inside) }
        }
        hosting.frame = CGRect(origin: .zero, size: currentSize(on: screen))
        hosting.autoresizingMask = [.width, .height]
        panel.contentView = hosting
        self.panel = panel
        self.hostingView = hosting
        return panel
    }

    private func makeContent() -> AnyView {
        AnyView(
            NotchView(
                state: state,
                notchSize: notchRect(on: targetScreen()).size,
                onExpand: { [weak self] in self?.setExpanded(true) }
            )
            .environment(state)
            .preferredColorScheme(.dark)
        )
    }
}
