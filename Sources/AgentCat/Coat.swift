import SwiftUI

/// A cat's colours and markings.
enum Coat: String, CaseIterable {
    case orange = "Orange", tuxedo = "Tuxedo"

    var fur: Color { self == .orange ? Color(red: 0.96, green: 0.65, blue: 0.32) : Color(red: 0.25, green: 0.26, blue: 0.33) }
    /// Belly, muzzle, paws and tail tip.
    var light: Color { self == .orange ? Color(red: 1.0, green: 0.95, blue: 0.87) : Color(red: 0.98, green: 0.98, blue: 1.0) }
    var line: Color { self == .orange ? Palette.line : Color(red: 0.09, green: 0.09, blue: 0.14) }
    /// Tabby stripes, if it has any.
    var stripe: Color? { self == .orange ? Color(red: 0.85, green: 0.49, blue: 0.19) : nil }
    /// Coloured irises, needed where dark eyes would vanish into dark fur.
    var iris: Color? { self == .orange ? nil : Color(red: 0.80, green: 0.88, blue: 0.36) }
    /// Closed eyelids, which sit on fur.
    var lid: Color { self == .orange ? Palette.line : Color(red: 0.86, green: 0.87, blue: 0.93) }
    var whisker: Color { self == .orange ? Palette.line.opacity(0.55) : Color(red: 0.62, green: 0.63, blue: 0.70) }
    /// A white blaze running up between the eyes.
    var hasBlaze: Bool { self == .tuxedo }
}
