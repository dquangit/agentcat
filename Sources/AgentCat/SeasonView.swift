import AgentCatCore
import AppKit
import SwiftUI

/// What stands and moves behind the cat in a season. Kept out of `CatRig`, so that it doesn't count
/// as the cat when clicked.
struct SeasonView: View {
    let season: Season
    let scale: CGFloat
    /// True when the user has asked macOS to reduce motion.
    let still: Bool

    var body: some View {
        switch season {
        case .christmas: SnowView(scale: scale, still: still)
        case .newYear(let year): FireworksView(year: year, scale: scale, still: still)
        case .catDay: CatDayView(scale: scale, still: still)
        case .halloween: HalloweenView(scale: scale, still: still)
        case .lunar(let festival):
            switch festival.kind {
            case .newYear: LunarNewYearView(newYear: festival, scale: scale, still: still)
            case .midAutumn: MidAutumnView(tradition: festival.tradition, scale: scale, still: still)
            }
        }
    }

    /// The parts that never move.
    static func scenery(_ season: Season, _ c: GraphicsContext) {
        switch season {
        case .christmas: SnowView.scenery(c)
        case .newYear(let year): FireworksView.sign(year, c)
        case .catDay: CatDayView.scenery(c)
        case .halloween: HalloweenView.scenery(c)
        case .lunar(let festival):
            switch festival.kind {
            case .newYear: LunarNewYearView.scenery(festival, c)
            case .midAutumn: MidAutumnView.scenery(festival.tradition, c)
            }
        }
    }

    /// A slightly crooked sign on a post at `x`. Returns the context to write on it with, where (0, 0) is
    /// the foot of the post, as it is for `board`.
    static func signpost(at x: CGFloat, board: CGRect, _ color: Color, _ outer: GraphicsContext) -> GraphicsContext {
        var c = outer
        c.translateBy(x: x, y: 180)
        c.rotate(by: .degrees(2))
        CatRig.shape(Path(CGRect(x: -3.5, y: board.maxY - 9, width: 7, height: 9 - board.maxY)), Color(red: 0.60, green: 0.40, blue: 0.26), c, line: 2.4)
        CatRig.shape(Path(roundedRect: board, cornerRadius: 6), color, c, line: 2.6)
        return c
    }
}

extension CALayer {
    /// A picture drawn once, for Core Animation to move about. `size` is in the cat's own units.
    @MainActor static func drawn(_ size: CGSize, _ scale: CGFloat, _ paint: @escaping (GraphicsContext) -> Void) -> CALayer {
        let frame = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = ImageRenderer(content: Canvas { c, _ in
            c.scaleBy(x: scale, y: scale)
            paint(c)
        }.frame(width: frame.width, height: frame.height))
        renderer.scale = 2
        let layer = CALayer()
        layer.contents = renderer.cgImage
        layer.contentsScale = 2
        layer.bounds.size = frame
        return layer
    }
}
