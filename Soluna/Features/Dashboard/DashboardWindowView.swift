import SwiftUI

/// The normal macOS window: same content as the panel, with room for more text.
/// It opens only from the menu bar or the app menu, never at launch.
struct DashboardWindowView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        ScrollView {
            DashboardView()
                .frame(maxWidth: 460)
                .padding(18)
        }
        .frame(minWidth: 380, minHeight: 520)
        .background(Palette.panelBackground)
        .onAppear {
            state.setWindowVisible(true)
            Task { await state.refresh() }
        }
        .onDisappear {
            state.setWindowVisible(false)
        }
    }
}
