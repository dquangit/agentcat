import AppKit
import SwiftUI

/// The app icon: one face, half calico and half tuxedo, drawn with the same code as the cats themselves.
@MainActor
enum AppIcon {
    /// Writes the sizes for an `.iconset`, for `scripts/make-icon.sh`. Not 16 or 32: macOS doesn't recognise the tile
    /// in pictures that small and puts them on a grey one, but shrinks the bigger sizes well.
    static func write(toFolder folder: String) {
        for points in [128, 256, 512] {
            for scale in [1, 2] {
                let side = CGFloat(points * scale)
                let icon = Canvas { c, _ in draw(side: side, c) }.frame(width: side, height: side)
                guard let image = ImageRenderer(content: icon).cgImage else { continue }
                let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
                try? NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])?
                    .write(to: URL(fileURLWithPath: folder).appendingPathComponent(name))
            }
        }
    }

    private static func draw(side: CGFloat, _ outer: GraphicsContext) {
        var c = outer
        c.scaleBy(x: side / 1024, y: side / 1024)
        // Apple's grid for macOS icons: an 824 point tile in a 1024 point square
        let tile = Path(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824), cornerRadius: 185, style: .continuous)
        var shaded = c
        shaded.addFilter(.shadow(color: .black.opacity(0.3), radius: 10, y: 10))
        shaded.fill(tile, with: .linearGradient(Gradient(colors: [Color(red: 0.62, green: 0.88, blue: 0.87), Color(red: 0.27, green: 0.66, blue: 0.70)]),
                                                startPoint: CGPoint(x: 512, y: 100), endPoint: CGPoint(x: 512, y: 924)))

        var pose = CatPose()
        pose.head = .zero
        c.clip(to: tile)
        c.translateBy(x: 512, y: 580)
        c.scaleBy(x: 6.5, y: 6.5)
        for (coat, x) in [(Coat.calico, CGFloat(-80)), (.tuxedo, 0)] {
            var half = c
            half.clip(to: Path(CGRect(x: x, y: -90, width: 80, height: 180)))
            CatRig.head(pose, coat, nil, half)
        }
    }
}
