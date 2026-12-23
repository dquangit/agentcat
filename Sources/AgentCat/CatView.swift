import SwiftUI

struct CatView: View {
    static let labelHeight: CGFloat = 20
    static func size(scale: CGFloat) -> CGSize {
        CGSize(width: CatPose.canvas.width * scale, height: CatPose.canvas.height * scale + labelHeight)
    }

    let controller: CatController
    let scale: CGFloat

    var body: some View {
        let animator = controller.animator, coat = controller.look.coat, season = controller.look.season
        VStack(spacing: 0) {
            TimelineView(.animation(minimumInterval: animator.frameInterval, paused: controller.paused || !animator.drawsLive)) { timeline in
                Canvas { context, canvas in
                    // SwiftUI trims a canvas to what was drawn, and the picture can jump for a frame when that
                    // area changes. Too faint to show up, this keeps it constant.
                    context.fill(Path(CGRect(origin: .zero, size: canvas)), with: .color(.black.opacity(0.001)))
                    context.scaleBy(x: scale, y: scale)
                    CatRig.draw(animator.pose(at: timeline.date), coat: coat, season: season, at: animator.clock(at: timeline.date), in: context)
                }
            }
            .opacity(animator.drawsLive ? 1 : 0)
            .overlay {
                if let book = animator.flipbook {
                    SleepFlipbookView(book: book, asleepSince: animator.startedAt, clockStart: animator.born)
                }
            }
            .frame(width: CatPose.canvas.width * scale, height: CatPose.canvas.height * scale)
            .background { if let season { SeasonView(season: season, scale: scale, still: animator.still) } }
            .overlay(alignment: .topLeading) { badge }
            Color.clear.frame(height: Self.labelHeight).overlay { label } // always takes its space, so the cat stays put
        }
        .accessibilityElement()
        .accessibilityLabel("Agent cat: \(text)")
    }

    private var text: String {
        if let preview = controller.preview { return "Preview · \(preview.title)" }
        guard let session = controller.display.session else { return controller.display.mood.label }
        return session.project.isEmpty ? controller.display.mood.label : "\(session.project) · \(controller.display.mood.label)"
    }

    /// Shown only when more than one session is busy.
    @ViewBuilder private var badge: some View {
        if controller.display.activeCount > 1 {
            Text("\(controller.display.activeCount)")
                .font(.system(size: 12, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .frame(minWidth: 20, minHeight: 20)
                .background(Color(red: 0.36, green: 0.45, blue: 0.78), in: .circle)
                .overlay(Circle().stroke(.white, lineWidth: 1.5))
                .padding(4)
        }
    }

    @ViewBuilder private var label: some View {
        if controller.hovering {
            Text(text)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .lineLimit(1)
                .truncationMode(.middle)
                .foregroundStyle(.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 2)
                .background(.black.opacity(0.72), in: .capsule)
        }
    }
}
