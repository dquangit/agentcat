import CoreGraphics

/// Everything needed to draw one frame of the cat, in a 220 x 200 space with y pointing down.
/// Plain numbers only, so any two poses can be blended.
struct CatPose {
    static let canvas = CGSize(width: 220, height: 200)
    static let ground: CGFloat = 178

    // Body, standing on `bodyBottom`
    var bodyX: CGFloat = 100, bodyBottom: CGFloat = ground
    var bodyW: CGFloat = 78, bodyH: CGFloat = 88, taper: CGFloat = 0.42
    var belly: CGFloat = 1, feet: CGFloat = 1

    // Head
    var head = CGPoint(x: 100, y: 84)
    var headTilt: CGFloat = 0 // degrees
    var earL: CGFloat = 0, earR: CGFloat = 0 // degrees, positive folds outward
    var eyes: CGFloat = 1 // 0 closed, 1 open
    var smile: CGFloat = 0 // closed eyes curve down (asleep) or up (happy)
    var look = CGPoint.zero // -1...1
    var mouth: CGFloat = 0 // 0 closed, 1 yawning

    // Arms
    var shoulderL = CGPoint(x: 80, y: 128), shoulderR = CGPoint(x: 120, y: 128)
    var pawL = CGPoint(x: 86, y: 171), pawR = CGPoint(x: 114, y: 171)

    // Tail, as a cubic curve
    var tail0 = CGPoint(x: 130, y: 166), tail1 = CGPoint(x: 168, y: 176)
    var tail2 = CGPoint(x: 176, y: 140), tail3 = CGPoint(x: 160, y: 116)
    var tailFront: CGFloat = 0

    // Props, as opacities and positions
    var laptop: CGFloat = 0, flask: CGFloat = 0, goggles: CGFloat = 0
    var thought: CGFloat = 0, zzz: CGFloat = 0

    static func mix(_ a: CatPose, _ b: CatPose, _ t: CGFloat) -> CatPose {
        if t >= 1 { return b }
        var r = a
        func num(_ k: WritableKeyPath<CatPose, CGFloat>) { r[keyPath: k] += (b[keyPath: k] - a[keyPath: k]) * t }
        func point(_ k: WritableKeyPath<CatPose, CGPoint>) { num(k.appending(path: \.x)); num(k.appending(path: \.y)) }
        for k in [\CatPose.bodyX, \.bodyBottom, \.bodyW, \.bodyH, \.taper, \.belly, \.feet, \.headTilt, \.earL, \.earR,
                  \.eyes, \.smile, \.mouth, \.tailFront, \.laptop, \.flask, \.goggles, \.thought, \.zzz] { num(k) }
        for k in [\CatPose.head, \.look, \.shoulderL, \.shoulderR, \.pawL, \.pawR, \.tail0, \.tail1, \.tail2, \.tail3] { point(k) }
        return r
    }
}

func + (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x + b.x, y: a.y + b.y) }
