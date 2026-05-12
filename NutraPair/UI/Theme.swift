import UIKit

enum Theme {
    // Gradient (warm peach → background cream so it blends seamlessly)
    static let peachTop      = UIColor(red: 1.00, green: 0.83, blue: 0.70, alpha: 1.0) // #FFD4B3 saturated
    static let peachMid      = UIColor(red: 1.00, green: 0.91, blue: 0.83, alpha: 1.0) // #FFE8D3 light peach
    static let peachBottom   = UIColor(red: 0.99, green: 0.97, blue: 0.94, alpha: 1.0) // #FCF7F0 = background

    // Accents
    static let accent        = UIColor(red: 1.00, green: 0.48, blue: 0.25, alpha: 1.0) // #FF7A40
    static let accentDeep    = UIColor(red: 0.95, green: 0.36, blue: 0.13, alpha: 1.0) // #F25C21
    static let flame         = UIColor(red: 1.00, green: 0.34, blue: 0.13, alpha: 1.0) // #FF5722

    // Surfaces
    static let background    = UIColor(red: 0.99, green: 0.97, blue: 0.94, alpha: 1.0) // #FCF7F0
    static let card          = UIColor.white
    static let tileMint      = UIColor(red: 0.85, green: 0.95, blue: 0.88, alpha: 1.0)
    static let tilePeach     = UIColor(red: 1.00, green: 0.91, blue: 0.83, alpha: 1.0)
    static let tileLilac     = UIColor(red: 0.92, green: 0.89, blue: 1.00, alpha: 1.0)
    static let tileBlue      = UIColor(red: 0.85, green: 0.92, blue: 1.00, alpha: 1.0)
    static let tileYellow    = UIColor(red: 1.00, green: 0.95, blue: 0.78, alpha: 1.0)
    static let tilePink      = UIColor(red: 1.00, green: 0.87, blue: 0.92, alpha: 1.0)

    // Text
    static let textPrimary   = UIColor(red: 0.10, green: 0.10, blue: 0.13, alpha: 1.0) // near-black
    static let textSecondary = UIColor(red: 0.45, green: 0.45, blue: 0.50, alpha: 1.0)
    static let textTertiary  = UIColor(red: 0.65, green: 0.65, blue: 0.70, alpha: 1.0)
    static let destructive   = UIColor.systemRed

    // Layout
    enum Spacing {
        static let xs: CGFloat = 4
        static let s:  CGFloat = 8
        static let m:  CGFloat = 16
        static let l:  CGFloat = 24
        static let xl: CGFloat = 32
    }

    enum Radius {
        static let card: CGFloat = 20
        static let tile: CGFloat = 14
        static let pill: CGFloat = 24
        static let chip: CGFloat = 10
    }

    enum Font {
        static func rounded(size: CGFloat, weight: UIFont.Weight) -> UIFont {
            let base = UIFont.systemFont(ofSize: size, weight: weight)
            guard let descriptor = base.fontDescriptor.withDesign(.rounded) else { return base }
            return UIFont(descriptor: descriptor, size: size)
        }

        static func display()       -> UIFont { rounded(size: 34, weight: .bold) }
        static func hero()          -> UIFont { rounded(size: 56, weight: .heavy) }
        static func numberLarge()   -> UIFont { rounded(size: 44, weight: .heavy) }
        static func numberMedium()  -> UIFont { rounded(size: 28, weight: .bold) }
        static func title()         -> UIFont { rounded(size: 22, weight: .bold) }
        static func cardTitle()     -> UIFont { rounded(size: 17, weight: .semibold) }
        static func cardSubtitle()  -> UIFont { .systemFont(ofSize: 13, weight: .regular) }
        static func body()          -> UIFont { .systemFont(ofSize: 15, weight: .regular) }
        static func bodyEmphasis()  -> UIFont { .systemFont(ofSize: 15, weight: .semibold) }
        static func eyebrow()       -> UIFont { .systemFont(ofSize: 12, weight: .heavy) }
        static func caption()       -> UIFont { .systemFont(ofSize: 12, weight: .regular) }
    }
}

extension UIView {
    func applyCardStyle(radius: CGFloat = Theme.Radius.card) {
        backgroundColor = Theme.card
        layer.cornerRadius = radius
        layer.cornerCurve = .continuous
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.07
        layer.shadowRadius = 14
        layer.shadowOffset = CGSize(width: 0, height: 4)
    }

    func applyTileStyle(color: UIColor, radius: CGFloat = Theme.Radius.tile) {
        backgroundColor = color
        layer.cornerRadius = radius
        layer.cornerCurve = .continuous
    }
}

extension String {
    /// Pick a deterministic tile color for an emoji/string. Keeps colors stable per-task.
    var deterministicTileColor: UIColor {
        let palette: [UIColor] = [
            Theme.tilePeach, Theme.tileMint, Theme.tileLilac,
            Theme.tileBlue, Theme.tileYellow, Theme.tilePink
        ]
        let hash = self.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }
        return palette[abs(hash) % palette.count]
    }
}
