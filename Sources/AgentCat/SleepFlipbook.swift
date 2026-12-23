import AgentCatCore
import AppKit
import SwiftUI

/// The sleeping cat as pre-drawn frames that Core Animation replays by itself.
///
/// Drawing live keeps SwiftUI and Metal awake between frames, which costs far more than the
/// drawing. A cat sleeps most of the day, so this loop is drawn once and then costs the app nothing.
@MainActor
final class SleepFlipbook {
    struct Key: Equatable {
        var coat: Coat
        var scale: CGFloat
        var pixels: CGFloat // per point
        var season: Season?
    }

    struct Track {
        let rect: CGRect // in view points, y down
        let images: [CGImage]
        let period: Double
        /// Opacity over the night; nil means always visible.
        var opacity: [CGFloat]?
    }

    static let fps = 8.0
    let key: Key
    let cat: Track, zzz: Track, dream: Track

    private init(key: Key, cat: Track, zzz: Track, dream: Track) {
        self.key = key
        self.cat = cat
        self.zzz = zzz
        self.dream = dream
    }

    /// Draws every frame a few milliseconds at a time, so the live cat keeps moving smoothly.
    static func draw(_ key: Key) async -> SleepFlipbook? {
        func frames(_ area: CGRect, period: Double, _ paint: @escaping (Double, GraphicsContext) -> Void) async -> (CGRect, [CGImage])? {
            // Whole pixels, so the handover from the live drawing doesn't shift
            let k = key.scale * key.pixels
            let px = CGRect(x: area.minX * k, y: area.minY * k, width: area.width * k, height: area.height * k).integral
            let rect = CGRect(x: px.minX / key.pixels, y: px.minY / key.pixels, width: px.width / key.pixels, height: px.height / key.pixels)
            var images: [CGImage] = []
            for i in 0..<Int(period * fps) {
                let canvas = Canvas { c, _ in
                    c.translateBy(x: -rect.minX, y: -rect.minY)
                    c.scaleBy(x: key.scale, y: key.scale)
                    paint(Double(i) / fps, c)
                }
                let renderer = ImageRenderer(content: canvas.frame(width: rect.width, height: rect.height))
                renderer.scale = key.pixels
                guard let image = renderer.cgImage else { return nil }
                images.append(image)
                try? await Task.sleep(for: .milliseconds(15))
                if Task.isCancelled { return nil }
            }
            return (rect, images)
        }

        let length = Poses.Breath.length
        var breaths: [Poses.Breath: [CGImage]] = [:]
        var catRect = CGRect.zero
        let top: CGFloat = key.season == nil ? 82 : 60 // room for the hat
        for breath in [Poses.Breath.still, .flick, .dreamEnds, .twitch] {
            guard let (rect, images) = await frames(CGRect(x: 0, y: top, width: 200, height: 194 - top), period: length, { t, c in
                var p = breath.pose(t)
                p.zzz = 0
                p.dream = 0
                CatRig.draw(p, coat: key.coat, season: key.season, at: 0, in: c)
            }) else { return nil }
            catRect = rect
            breaths[breath] = images
        }
        breaths[.dreamBegins] = breaths[.still] // differs only in the bubble
        guard let (zzzRect, zzzImages) = await frames(CGRect(x: 96, y: 22, width: 64, height: 98), period: Props.zzzPeriod, Props.zzz),
              let (dreamRect, dreamImages) = await frames(CGRect(x: 106, y: 16, width: 114, height: 92), period: Props.dreamPeriod, Props.dream)
        else { return nil }

        let night = Poses.Breath.night
        let poses = (0..<Int(length * fps) * night.count).map { Poses.pose(for: .mood(.sleeping), at: Double($0) / fps) }
        return SleepFlipbook(
            key: key,
            cat: Track(rect: catRect, images: night.flatMap { breaths[$0]! }, period: length * Double(night.count)),
            zzz: Track(rect: zzzRect, images: zzzImages, period: Props.zzzPeriod, opacity: poses.map(\.zzz)),
            dream: Track(rect: dreamRect, images: dreamImages, period: Props.dreamPeriod, opacity: poses.map(\.dream))
        )
    }
}

/// Plays a `SleepFlipbook`, in step with where the live animation was.
struct SleepFlipbookView: NSViewRepresentable {
    let book: SleepFlipbook
    /// When the cat fell asleep, and when the animator's running clock began.
    let asleepSince: Date, clockStart: Date

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        view.wantsLayer = true
        let height = CatPose.canvas.height * book.key.scale
        let night = book.cat.period
        for track in [book.cat, book.zzz, book.dream] {
            let layer = CALayer()
            layer.frame = CGRect(x: track.rect.minX, y: height - track.rect.maxY, width: track.rect.width, height: track.rect.height)
            layer.contentsScale = book.key.pixels
            layer.contents = track.images[0]
            let start = track.opacity == nil ? asleepSince : clockStart
            layer.add(Self.loop("contents", track.images, track.period, since: start), forKey: "frames")
            if let opacity = track.opacity {
                layer.add(Self.loop("opacity", opacity, night, since: asleepSince), forKey: "opacity")
            }
            view.layer?.addSublayer(layer)
        }
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {}

    private static func loop(_ key: String, _ values: [Any], _ period: Double, since start: Date) -> CAAnimation {
        let animation = CAKeyframeAnimation(keyPath: key)
        animation.values = values
        animation.calculationMode = .discrete
        animation.duration = period
        animation.repeatCount = .infinity
        animation.beginTime = CACurrentMediaTime() - Date.now.timeIntervalSince(start)
        animation.isRemovedOnCompletion = false
        let fps = Float(SleepFlipbook.fps)
        animation.preferredFrameRateRange = CAFrameRateRange(minimum: fps, maximum: fps, preferred: fps)
        return animation
    }
}
