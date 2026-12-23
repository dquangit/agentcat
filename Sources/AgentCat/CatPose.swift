import CoreGraphics

/// Everything needed to draw one frame of the cat, in a 220 x 200 space with y pointing down.
/// Plain numbers only, so any two poses can be blended.
struct CatPose {
    static let canvas = CGSize(width: 220, height: 200)
    static let ground: CGFloat = 178

    // Whole cat, moved about the point where it touches the ground
    var lift: CGFloat = 0, stretch: CGFloat = 1, lean: CGFloat = 0, shift: CGFloat = 0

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
    var brows: CGFloat = 0, frown: CGFloat = 0 // grumpy face
    var tongue: CGFloat = 0

    // Arms
    var shoulderL = CGPoint(x: 80, y: 128), shoulderR = CGPoint(x: 120, y: 128)
    var pawL = CGPoint(x: 86, y: 171), pawR = CGPoint(x: 114, y: 171)
    var armsBehind: CGFloat = 0 // above 0.5, the arms go behind the head

    // Back legs, for standing on all fours or stretching out; hidden while sitting
    var legs: CGFloat = 0
    var hipL = CGPoint(x: 136, y: 146), hipR = CGPoint(x: 150, y: 146)
    var footL = CGPoint(x: 134, y: 176), footR = CGPoint(x: 154, y: 176)
    /// 1 faces as drawn, -1 mirrors the whole cat about `bodyX`; in between it is turning round.
    var facing: CGFloat = 1

    // Tail, as a cubic curve
    var tail0 = CGPoint(x: 130, y: 166), tail1 = CGPoint(x: 168, y: 176)
    var tail2 = CGPoint(x: 176, y: 140), tail3 = CGPoint(x: 160, y: 116)
    var tailFront: CGFloat = 0

    // Props, as opacities and positions
    var laptop: CGFloat = 0, flask: CGFloat = 0, goggles: CGFloat = 0
    var glasses: CGFloat = 0, book: CGFloat = 0, mug: CGFloat = 0, box: CGFloat = 0
    var thought: CGFloat = 0, bulb: CGFloat = 0, dream: CGFloat = 0, zzz: CGFloat = 0
    var alert: CGFloat = 0, question: CGFloat = 0
    var flaskTilt: CGFloat = 0, mugTilt: CGFloat = 0, page: CGFloat = 0
    var puff: CGFloat = 0, puffAge: CGFloat = 0
    var confetti: CGFloat = 0, confettiAge: CGFloat = 0
    var yarn: CGFloat = 0, yarnAt = CGPoint(x: 160, y: 166)
    var butterfly: CGFloat = 0, butterflyAt = CGPoint(x: 190, y: 30)
    var bowl: CGFloat = 0, food: CGFloat = 1
    var bug: CGFloat = 0, bugAt = CGPoint(x: 210, y: 173), bugWings: CGFloat = 0
    var tree: CGFloat = 0
    var questionAt = CGPoint(x: 166, y: 34)
    var vein: CGFloat = 0 // anger mark
    var tear: CGFloat = 0, tearAge: CGFloat = 0, flush: CGFloat = 0
    var post: CGFloat = 0, marks: CGFloat = 0 // scratching post, and claw marks on it
    var table: CGFloat = 0, cup: CGFloat = 0, cupAt = CGPoint(x: 160, y: 128), cupTilt: CGFloat = 0
    var spill: CGFloat = 0, splash: CGFloat = 0
    var meow: CGFloat = 0, dontTouch: CGFloat = 0, growl: CGFloat = 0 // speech bubbles
    var clawsL: CGFloat = 0, clawsR: CGFloat = 0 // paws reaching out of the screen, claws bared
    var slashL: CGFloat = 0, slashR: CGFloat = 0 // tears in the screen, as opacities
    var tornL: CGFloat = 0, tornR: CGFloat = 0 // and how far each has ripped

    static func mix(_ a: CatPose, _ b: CatPose, _ t: CGFloat) -> CatPose {
        if t >= 1 { return b }
        var r = a
        func num(_ k: WritableKeyPath<CatPose, CGFloat>) { r[keyPath: k] += (b[keyPath: k] - a[keyPath: k]) * t }
        func point(_ k: WritableKeyPath<CatPose, CGPoint>) { num(k.appending(path: \.x)); num(k.appending(path: \.y)) }
        for k in [\CatPose.bodyX, \.bodyBottom, \.bodyW, \.bodyH, \.taper, \.belly, \.feet, \.headTilt, \.earL, \.earR,
                  \.lift, \.stretch, \.lean, \.shift, \.eyes, \.smile, \.mouth, \.tongue, \.tailFront, \.laptop, \.flask,
                  \.goggles, \.glasses, \.book, \.mug, \.box, \.thought, \.bulb, \.dream, \.zzz, \.alert, \.question,
                  \.flaskTilt, \.mugTilt, \.page, \.puff, \.puffAge, \.confetti, \.confettiAge, \.yarn, \.butterfly,
                  \.bowl, \.food, \.bug, \.bugWings, \.tree, \.armsBehind,
                  \.legs, \.facing, \.brows, \.frown, \.vein, \.tear, \.tearAge, \.flush,
                  \.post, \.marks, \.table, \.cup, \.cupTilt, \.spill, \.splash, \.meow, \.dontTouch, \.growl,
                  \.clawsL, \.clawsR, \.slashL, \.slashR, \.tornL, \.tornR] { num(k) }
        for k in [\CatPose.head, \.look, \.shoulderL, \.shoulderR, \.pawL, \.pawR, \.tail0, \.tail1, \.tail2, \.tail3,
                  \.yarnAt, \.butterflyAt, \.bugAt, \.questionAt,
                  \.hipL, \.hipR, \.footL, \.footR, \.cupAt] { point(k) }
        return r
    }
}

func + (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x + b.x, y: a.y + b.y) }
