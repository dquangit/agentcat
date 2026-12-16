import SwiftUI

struct CatView: View {
    let animator: CatAnimator
    let scale: CGFloat

    var body: some View {
        TimelineView(.animation(minimumInterval: animator.frameInterval)) { timeline in
            Canvas { context, _ in
                context.scaleBy(x: scale, y: scale)
                CatRig.draw(animator.pose(at: timeline.date), at: animator.elapsed(at: timeline.date), in: context)
            }
        }
        .frame(width: CatPose.canvas.width * scale, height: CatPose.canvas.height * scale)
    }
}
