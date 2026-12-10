import SwiftUI

enum Palette {
    /// OLED black. The panel and the dashboard use true black, so the card blends
    /// into the camera housing and the display draws no light in the empty areas.
    static let background = Color.black
    /// Card fill. A little stronger than on a mid-grey background, because 4 %
    /// white would all but disappear next to true black.
    static let surface = Color.white.opacity(0.06)
    static let separator = Color.white.opacity(0.10)
    static let primaryText = Color(red: 0.94, green: 0.94, blue: 0.97)
    static let secondaryText = Color(red: 0.66, green: 0.69, blue: 0.78)
    static let amber = Color(red: 0.98, green: 0.74, blue: 0.38)
    static let gold = Color(red: 1.0, green: 0.86, blue: 0.56)
    static let silver = Color(red: 0.84, green: 0.89, blue: 0.98)
    static let moonDark = Color(red: 0.10, green: 0.115, blue: 0.17)

    static var panelBackground: Color { background }

    /// Colour for one solar band. Colour is never the only cue: every band also
    /// has a name and a symbol, and the timeline has a spoken description.
    static func color(for state: SolarState) -> Color {
        switch state {
        case .night: Color(red: 0.09, green: 0.10, blue: 0.20)
        case .astronomicalTwilight: Color(red: 0.13, green: 0.15, blue: 0.30)
        case .nauticalTwilight: Color(red: 0.18, green: 0.21, blue: 0.40)
        case .civilTwilight: Color(red: 0.24, green: 0.29, blue: 0.52)
        case .blueHour: Color(red: 0.33, green: 0.46, blue: 0.72)
        case .goldenHour: Color(red: 0.95, green: 0.63, blue: 0.29)
        case .daylight: Color(red: 0.98, green: 0.82, blue: 0.55)
        }
    }
}
