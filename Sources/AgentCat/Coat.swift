import SwiftUI

/// A cat's colours and markings.
enum Coat: String, CaseIterable {
    case orange = "Orange", tuxedo = "Tuxedo", calico = "Calico"

    var fur: Color {
        switch self {
        case .orange: Color(red: 0.96, green: 0.65, blue: 0.32)
        case .tuxedo: Color(red: 0.25, green: 0.26, blue: 0.33)
        case .calico: Color(red: 0.99, green: 0.97, blue: 0.93)
        }
    }
    /// Belly, muzzle, paws and tail tip.
    var light: Color {
        switch self {
        case .orange: Color(red: 1.0, green: 0.95, blue: 0.87)
        case .tuxedo: Color(red: 0.98, green: 0.98, blue: 1.0)
        case .calico: .white
        }
    }
    var line: Color { self == .tuxedo ? Color(red: 0.09, green: 0.09, blue: 0.14) : Palette.line }
    /// Tabby stripes, if it has any.
    var stripe: Color? { self == .orange ? Color(red: 0.85, green: 0.49, blue: 0.19) : nil }
    /// Coloured irises, needed where dark eyes would vanish into dark fur.
    var iris: Color? { self == .tuxedo ? Color(red: 0.80, green: 0.88, blue: 0.36) : nil }
    /// Closed eyelids, which sit on fur.
    var lid: Color { self == .tuxedo ? Color(red: 0.86, green: 0.87, blue: 0.93) : Palette.line }
    var whisker: Color { self == .tuxedo ? Color(red: 0.62, green: 0.63, blue: 0.70) : Palette.line.opacity(0.55) }
    /// A white blaze running up between the eyes.
    var hasBlaze: Bool { self == .tuxedo }
    /// A mole on the muzzle, on the cat's right: the viewer's left.
    var hasMole: Bool { self == .tuxedo }
    /// A black patch on the white chin, just under the mouth.
    var hasGoatee: Bool { self == .tuxedo }

    /// A calico's orange and black patches over white.
    var patches: (warm: Color, dark: Color)? {
        self == .calico ? (Color(red: 0.95, green: 0.60, blue: 0.27), Color(red: 0.23, green: 0.22, blue: 0.26)) : nil
    }
    /// On a calico, the ear and front leg on the viewer's left are orange and those on the right black
    /// (the cat's own left). Paws stay white.
    func ear(left: Bool) -> Color { patches.map { left ? $0.warm : $0.dark } ?? fur }
    func frontLeg(left: Bool) -> Color { ear(left: left) }
    var tail: Color { patches?.dark ?? fur }
    var tailBands: Color? { patches?.warm ?? stripe }
}
