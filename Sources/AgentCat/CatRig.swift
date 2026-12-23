import AgentCatCore
import SwiftUI

enum Palette {
    static let line = Color(red: 0.33, green: 0.20, blue: 0.15)
    static let pink = Color(red: 0.96, green: 0.58, blue: 0.58)
}

/// Draws a `CatPose`.
enum CatRig {
    static let lineWidth: CGFloat = 3

    static func draw(_ p: CatPose, coat: Coat, season: Season? = nil, at t: Double, in c: GraphicsContext) {
        shadow(p, c)
        if p.confetti > 0 { Props.confetti(p.confettiAge, faded(c, p.confetti)) } // bursts from behind the cat
        if p.box > 0 { Props.boxBack(faded(c, p.box)) }
        if p.tree > 0 { faded(c, p.tree).drawLayer { Props.tree(t, $0) } } // fades as one shape
        if p.post > 0 { faded(c, p.post).drawLayer { Props.post(p, $0) } }
        if p.table > 0 { faded(c, p.table).drawLayer { Props.table($0) } }
        if p.spill > 0 { Props.spill(p, faded(c, p.table)) }
        if p.cup > 0 { faded(c, p.cup).drawLayer { Props.cup(p, t, $0) } }

        var cat = c
        if p.box > 0 { cat.clip(to: Path(CGRect(x: -50, y: -50, width: 320, height: CatPose.ground + 49))) }
        cat.translateBy(x: p.bodyX + p.shift, y: CatPose.ground - p.lift)
        cat.rotate(by: .degrees(p.lean))
        let facing = abs(p.facing) < 0.3 ? (p.facing < 0 ? -0.3 : 0.3) : p.facing // never quite flat
        cat.scaleBy(x: facing / p.stretch, y: p.stretch)
        cat.translateBy(x: -p.bodyX, y: -CatPose.ground)
        tail(p, coat, opacity: 1 - p.tailFront, cat)
        // On all fours, side on: the far front and back legs go behind the body, a little in shadow,
        // and the near ones in front. Legs appear at once: half-faded legs look ghostly.
        let fours = p.legs > 0.5
        if fours {
            limb(from: p.shoulderR, to: p.pawR, out: -5, coat, cat, shade: farShade, fur: coat.frontLeg(left: false))
            limb(from: p.hipL, to: p.footL, out: 4, coat, cat, shade: farShade)
        }
        body(p, coat, cat)
        tail(p, coat, opacity: p.tailFront, cat)
        if fours { limb(from: p.hipR, to: p.footR, out: 4, coat, cat) }
        if p.armsBehind > 0.5, !fours { arms(p, coat, cat) }
        head(p, coat, season, cat)
        if fours { limb(from: p.shoulderL, to: p.pawL, out: -5, coat, cat, fur: coat.frontLeg(left: true)) }
        else if p.armsBehind <= 0.5 { arms(p, coat, cat) }
        for (reach, paw, side) in [(p.clawsL, p.pawL, CGFloat(-1)), (p.clawsR, p.pawR, 1)] where reach > 0 {
            Props.claws(at: paw, reach, side: side, coat, cat)
        }
        if p.mug > 0 { Props.mug(p, coat, t, faded(cat, p.mug)) }

        if p.bowl > 0 { faded(c, p.bowl).drawLayer { Props.bowl(p, $0) } }
        if p.bug > 0 { Props.bug(p, t, faded(c, p.bug)) }
        if p.laptop > 0 { Props.laptop(t, faded(c, p.laptop)) }
        if p.book > 0 { Props.book(p, coat, faded(c, p.book)) }
        if p.box > 0 { Props.boxFront(p, coat, faded(c, p.box)) }
        if p.flask > 0 { Props.flask(p, t, faded(c, p.flask)) }
        if p.yarn > 0 { Props.yarn(p, faded(c, p.yarn)) }
        if p.butterfly > 0 { Props.butterfly(p, t, faded(c, p.butterfly)) }
        if p.thought > 0 { Props.thought(t, faded(c, p.thought)) }
        if p.bulb > 0 { Props.bulb(t, faded(c, p.bulb)) }
        if p.dream > 0 { Props.dream(t, faded(c, p.dream)) }
        if p.zzz > 0 { Props.zzz(t, faded(c, p.zzz)) }
        if p.alert > 0 { Props.alert(t, faded(c, p.alert)) }
        if p.meow > 0 { Props.meow(t, faded(c, p.meow)) }
        if p.dontTouch > 0 { Props.dontTouch(faded(c, p.dontTouch)) }
        if p.growl > 0 { Props.growl(t, faded(c, p.growl)) }
        if p.question > 0 { Props.question(p.questionAt, t, faded(c, p.question)) }
        if p.vein > 0 { Props.vein(t, faded(c, p.vein)) }
        if p.slashR > 0 { Props.slashes(p.tornR, side: 1, faded(c, p.slashR)) }
        if p.slashL > 0 { Props.slashes(p.tornL, side: -1, faded(c, p.slashL)) }
        if p.puff > 0 { Props.puff(p.puffAge, faded(c, p.puff)) }
    }

    static func faded(_ c: GraphicsContext, _ opacity: CGFloat) -> GraphicsContext {
        var c = c
        c.opacity *= opacity
        return c
    }

    static func shape(_ path: Path, _ fill: Color, _ c: GraphicsContext, line: CGFloat = lineWidth, ink: Color = Palette.line) {
        c.fill(path, with: .color(fill))
        c.stroke(path, with: .color(ink), style: StrokeStyle(lineWidth: line, lineCap: .round, lineJoin: .round))
    }

    static func ellipse(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h))
    }

    private static func shadow(_ p: CatPose, _ c: GraphicsContext) {
        guard p.box < 0.5 else { return }
        let size = max(0.5, 1 - abs(p.lift) / 90)
        c.fill(ellipse(p.bodyX + p.shift, CatPose.ground + 2, p.bodyW * 1.15 * size, 12 * size), with: .color(.black.opacity(0.16)))
    }

    // MARK: Body

    private static func body(_ p: CatPose, _ coat: Coat, _ c: GraphicsContext) {
        let x = p.bodyX, bottom = p.bodyBottom, top = bottom - p.bodyH
        let half = p.bodyW / 2, shoulder = half * p.taper
        var path = Path()
        path.move(to: CGPoint(x: x, y: top))
        for side in [CGFloat(1), -1] {
            let wide = CGPoint(x: x + side * half, y: bottom - p.bodyH * 0.3)
            if side == 1 {
                path.addCurve(to: wide, control1: CGPoint(x: x + shoulder, y: top), control2: CGPoint(x: wide.x, y: bottom - p.bodyH * 0.65))
                path.addCurve(to: CGPoint(x: x, y: bottom), control1: CGPoint(x: wide.x, y: bottom - 2), control2: CGPoint(x: x + half * 0.6, y: bottom))
            } else {
                path.addCurve(to: wide, control1: CGPoint(x: x - half * 0.6, y: bottom), control2: CGPoint(x: wide.x, y: bottom - 2))
                path.addCurve(to: CGPoint(x: x, y: top), control1: CGPoint(x: wide.x, y: bottom - p.bodyH * 0.65), control2: CGPoint(x: x - shoulder, y: top))
            }
        }
        path.closeSubpath()
        c.fill(path, with: .color(coat.fur))

        var inside = c
        inside.clip(to: path)
        if let patch = coat.patches {
            inside.fill(ellipse(x - half * 0.75, top + p.bodyH * 0.45, p.bodyW * 0.6, p.bodyH * 0.6), with: .color(patch.warm))
            inside.fill(ellipse(x + half * 0.55, top + p.bodyH * 0.12, p.bodyW * 0.55, p.bodyH * 0.5), with: .color(patch.dark))
            inside.fill(ellipse(x + half * 0.9, top + p.bodyH * 0.6, p.bodyW * 0.3, p.bodyH * 0.35), with: .color(patch.warm))
        }
        faded(inside, p.belly).fill(ellipse(x, bottom - p.bodyH * 0.26, p.bodyW * 0.56, p.bodyH * 0.72), with: .color(coat.light))
        // Back stripes, visible when curled up
        let back = faded(inside, 1 - p.belly)
        if let color = coat.stripe { for i in 0..<3 {
            let sx = x + 4 + CGFloat(i) * 19
            var stripe = Path()
            stripe.move(to: CGPoint(x: sx, y: top - 4))
            stripe.addQuadCurve(to: CGPoint(x: sx + 5, y: top + 21 - CGFloat(i) * 2), control: CGPoint(x: sx + 8, y: top + 8))
            back.stroke(stripe, with: .color(color), style: StrokeStyle(lineWidth: 6, lineCap: .round))
        } }
        c.stroke(path, with: .color(coat.line), lineWidth: lineWidth)

        let feet = faded(c, p.feet)
        for side in [CGFloat(-1), 1] { shape(ellipse(x + side * 29, bottom - 5, 27, 14), coat.light, feet, ink: coat.line) }
    }

    private static func tail(_ p: CatPose, _ coat: Coat, opacity: CGFloat, _ c: GraphicsContext) {
        guard opacity > 0 else { return }
        let c = faded(c, opacity)
        var path = Path()
        path.move(to: p.tail0)
        path.addCurve(to: p.tail3, control1: p.tail1, control2: p.tail2)
        func stroke(_ path: Path, _ color: Color, _ width: CGFloat, _ cap: CGLineCap = .round) {
            c.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: cap))
        }
        stroke(path, coat.line, 17 + lineWidth)
        stroke(path, coat.tail, 14)
        if let color = coat.tailBands { for i in 0..<3 {
            let at = 0.34 + CGFloat(i) * 0.16
            stroke(path.trimmedPath(from: at, to: at + 0.05), color, 14, .butt)
        } }
        stroke(path.trimmedPath(from: 0.85, to: 1), coat.light, 14)
    }

    private static func arms(_ p: CatPose, _ coat: Coat, _ c: GraphicsContext) {
        for (shoulder, paw, left) in [(p.shoulderL, p.pawL, true), (p.shoulderR, p.pawR, false)] {
            limb(from: shoulder, to: paw, out: shoulder.x < p.bodyX ? -5 : 5, coat, c, fur: coat.frontLeg(left: left))
        }
    }

    /// How much darker a leg on the far side of the body is.
    private static let farShade = 0.14

    private static func limb(from top: CGPoint, to paw: CGPoint, out: CGFloat, _ coat: Coat, _ c: GraphicsContext,
                             shade: Double = 0, fur color: Color? = nil) {
        let fur = (color ?? coat.fur).mix(with: .black, by: shade), light = coat.light.mix(with: .black, by: shade)
        var path = Path()
        path.move(to: top)
        path.addQuadCurve(to: paw, control: CGPoint(x: (top.x + paw.x) / 2 + out, y: (top.y + paw.y) / 2 + 4))
        c.stroke(path, with: .color(coat.line), style: StrokeStyle(lineWidth: 16 + lineWidth, lineCap: .round))
        c.stroke(path, with: .color(fur), style: StrokeStyle(lineWidth: 13, lineCap: .round))
        // Hide the outline where the limb meets the body
        c.fill(ellipse(top.x, top.y - 1, 17, 17), with: .color(fur))
        c.fill(ellipse(paw.x, paw.y, 14, 13.5), with: .color(light))
    }

    // MARK: Head (drawn around its own centre)

    private static func head(_ p: CatPose, _ coat: Coat, _ season: Season?, _ outer: GraphicsContext) {
        var c = outer
        c.translateBy(x: p.head.x, y: p.head.y)
        c.rotate(by: .degrees(p.headTilt))

        for side in [CGFloat(-1), 1] { ear(side, coat, fold: side < 0 ? p.earL : p.earR, c) }

        var skull = Path()
        skull.move(to: CGPoint(x: 0, y: -33))
        skull.addCurve(to: CGPoint(x: 46, y: 5), control1: CGPoint(x: 27, y: -33), control2: CGPoint(x: 46, y: -17))
        skull.addCurve(to: CGPoint(x: 0, y: 35), control1: CGPoint(x: 46, y: 27), control2: CGPoint(x: 24, y: 35))
        skull.addCurve(to: CGPoint(x: -46, y: 5), control1: CGPoint(x: -24, y: 35), control2: CGPoint(x: -46, y: 27))
        skull.addCurve(to: CGPoint(x: 0, y: -33), control1: CGPoint(x: -46, y: -17), control2: CGPoint(x: -27, y: -33))
        c.fill(skull, with: .color(coat.fur))

        var inside = c
        inside.clip(to: skull)
        if let color = coat.stripe {
        for (x, length) in [(CGFloat(-11), CGFloat(11)), (0, 15), (11, 11)] {
            var s = Path()
            s.move(to: CGPoint(x: x * 1.1, y: -36))
            s.addLine(to: CGPoint(x: x, y: -33 + length))
            inside.stroke(s, with: .color(color), style: StrokeStyle(lineWidth: 5, lineCap: .round))
        }
        for side in [CGFloat(-1), 1] {
            for y in [CGFloat(4), 14] {
                var s = Path()
                s.move(to: CGPoint(x: side * 48, y: y - 1))
                s.addLine(to: CGPoint(x: side * 39, y: y))
                inside.stroke(s, with: .color(color), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            }
        }
        }
        if let patch = coat.patches {
            inside.fill(ellipse(-30, -14, 52, 50), with: .color(patch.warm)) // round the left eye
            inside.fill(ellipse(26, -33, 54, 32), with: .color(patch.dark)) // above the right eye, which would vanish in it
        }
        if coat.hasBlaze {
            var blaze = Path()
            blaze.move(to: CGPoint(x: 0, y: -27))
            blaze.addCurve(to: CGPoint(x: 19, y: 20), control1: CGPoint(x: 4, y: -8), control2: CGPoint(x: 7, y: 6))
            blaze.addLine(to: CGPoint(x: -19, y: 20))
            blaze.addCurve(to: CGPoint(x: 0, y: -27), control1: CGPoint(x: -7, y: 6), control2: CGPoint(x: -4, y: -8))
            inside.fill(blaze, with: .color(coat.light))
        }
        inside.fill(ellipse(-9, 20, 26, 22), with: .color(coat.light))
        inside.fill(ellipse(9, 20, 26, 22), with: .color(coat.light))
        if coat.hasGoatee {
            var goatee = Path()
            goatee.move(to: CGPoint(x: -8, y: 25.5))
            goatee.addQuadCurve(to: CGPoint(x: 8, y: 25.5), control: CGPoint(x: 0, y: 23))
            goatee.addQuadCurve(to: CGPoint(x: 0, y: 31), control: CGPoint(x: 7, y: 30.5))
            goatee.addQuadCurve(to: CGPoint(x: -8, y: 25.5), control: CGPoint(x: -7, y: 30.5))
            inside.fill(goatee, with: .color(coat.fur))
        }
        c.stroke(skull, with: .color(coat.line), lineWidth: lineWidth)

        face(p, coat, c)
        switch season {
        case .christmas: Props.santaHat(c)
        case .newYear: Props.partyHat(c)
        case .catDay: Props.crown(c)
        case .halloween: Props.witchHat(c)
        case .lunar(let festival):
            switch (festival.kind, festival.tradition) {
            case (.newYear, .vietnamese): Props.leafHat(c)
            case (.newYear, .chinese): Props.silkCap(c)
            case (.midAutumn, _): Props.rabbitEars(c)
            }
        case nil: break
        }
        if p.goggles > 0 { Props.goggles(faded(c, p.goggles)) }
        if p.glasses > 0 { Props.glasses(faded(c, p.glasses)) }
    }

    private static func ear(_ side: CGFloat, _ coat: Coat, fold: CGFloat, _ outer: GraphicsContext) {
        var c = outer
        c.translateBy(x: side * 26, y: -20)
        c.scaleBy(x: side, y: 1)
        c.rotate(by: .degrees(fold))
        func triangle(_ s: CGFloat, _ dy: CGFloat) -> Path {
            var e = Path()
            e.move(to: CGPoint(x: -16 * s, y: -4 * s + dy))
            e.addQuadCurve(to: CGPoint(x: 9 * s, y: -33 * s + dy), control: CGPoint(x: -4 * s, y: -24 * s + dy))
            e.addQuadCurve(to: CGPoint(x: 15 * s, y: -31 * s + dy), control: CGPoint(x: 13 * s, y: -36 * s + dy))
            e.addQuadCurve(to: CGPoint(x: 17 * s, y: 12 * s + dy), control: CGPoint(x: 22 * s, y: -8 * s + dy))
            e.closeSubpath()
            return e
        }
        shape(triangle(1, 0), coat.ear(left: side < 0), c, ink: coat.line)
        c.fill(triangle(0.58, -3), with: .color(Palette.pink.opacity(0.85)))
    }

    private static func face(_ p: CatPose, _ coat: Coat, _ c: GraphicsContext) {
        let thin = StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round)
        for side in [CGFloat(-1), 1] {
            let cheek = Palette.pink.mix(with: Color(red: 0.93, green: 0.18, blue: 0.16), by: p.flush)
            c.fill(ellipse(side * 31, 15, 13 + 3 * p.flush, 8 + 2 * p.flush), with: .color(cheek.opacity(0.45 + 0.3 * p.flush)))

            let x = side * 20 + p.look.x * 3.5, y = 3 + p.look.y * 3
            if p.eyes > 0.2 {
                let h = 16 * p.eyes
                if let iris = coat.iris {
                    shape(ellipse(x, y, 15, h + 1), iris, c, line: 2, ink: coat.line)
                    c.fill(ellipse(x + p.look.x, y + p.look.y, 8.5, h * 0.8), with: .color(coat.line))
                } else {
                    c.fill(ellipse(x, y, 13, h), with: .color(coat.line))
                }
                c.fill(ellipse(x + 2 + p.look.x, y - h * 0.2 + p.look.y, 4.6, min(4.6, h * 0.5)), with: .color(.white))
                c.fill(ellipse(x - 2, y + h * 0.22, 2.2, min(2.2, h * 0.3)), with: .color(.white.opacity(0.8)))
            } else {
                let bend = 5 - p.smile * 11
                var lid = Path()
                lid.move(to: CGPoint(x: side * 20 - 7, y: 4))
                lid.addQuadCurve(to: CGPoint(x: side * 20 + 7, y: 4), control: CGPoint(x: side * 20, y: 4 + bend * 1.5))
                c.stroke(lid, with: .color(coat.lid), style: StrokeStyle(lineWidth: 2.8, lineCap: .round))
            }
            for (y0, y1) in [(CGFloat(14), CGFloat(11)), (19, 21)] {
                var w = Path()
                w.move(to: CGPoint(x: side * 34, y: y0 + 3))
                w.addQuadCurve(to: CGPoint(x: side * 57, y: y1), control: CGPoint(x: side * 46, y: y0))
                c.stroke(w, with: .color(coat.whisker), lineWidth: 1.5)
            }
        }
        if abs(p.brows) > 0.05 { // above 0, slanting down to the middle: cross; below, up to the middle: sad
            for side in [CGFloat(-1), 1] {
                var brow = Path()
                brow.move(to: CGPoint(x: side * 30, y: -12 - 3 * p.brows))
                brow.addLine(to: CGPoint(x: side * 10, y: -9 + 3 * p.brows))
                faded(c, abs(p.brows)).stroke(brow, with: .color(coat.lid), style: StrokeStyle(lineWidth: 3.6, lineCap: .round))
            }
        }
        if p.frown > 0.1, p.mouth <= 0.05 { // a downturned mouth, flat when only a little
            var m = Path()
            m.move(to: CGPoint(x: -8, y: 23))
            m.addQuadCurve(to: CGPoint(x: 8, y: 23), control: CGPoint(x: 0, y: 24 - 9 * p.frown))
            c.stroke(m, with: .color(coat.line), style: thin)
        } else if p.mouth > 0.05 {
            shape(ellipse(0, 20 + p.mouth * 5, 8 + p.mouth * 8, p.mouth * 18), Color(red: 0.62, green: 0.22, blue: 0.24), c, line: 2.2)
            c.fill(ellipse(0, 22 + p.mouth * 9, 4 + p.mouth * 6, p.mouth * 7), with: .color(Palette.pink))
        } else {
            var m = Path()
            m.move(to: CGPoint(x: -7, y: 19))
            m.addQuadCurve(to: CGPoint(x: 0, y: 17), control: CGPoint(x: -3, y: 24))
            m.addQuadCurve(to: CGPoint(x: 7, y: 19), control: CGPoint(x: 3, y: 24))
            c.stroke(m, with: .color(coat.line), style: thin)
        }
        if p.tongue > 0.05 {
            shape(Path(roundedRect: CGRect(x: -4, y: 20, width: 8, height: 10 * p.tongue), cornerRadius: 4), Palette.pink, c, line: 1.8)
        }
        if coat.hasMole { c.fill(ellipse(-11, 15, 4, 4), with: .color(coat.line)) } // beside the nose, above the mouth
        if p.tear > 0.05 { // a tear runs down each cheek, again and again
            for side in [CGFloat(-1), 1] {
                let age = (p.tearAge + (side > 0 ? 0.5 : 0)).truncatingRemainder(dividingBy: 1)
                let drop = CGPoint(x: side * 25, y: 10 + age * 18)
                var tear = Path()
                tear.move(to: CGPoint(x: drop.x, y: drop.y - 6))
                tear.addQuadCurve(to: CGPoint(x: drop.x, y: drop.y + 3.5), control: CGPoint(x: drop.x + 5.5, y: drop.y + 2))
                tear.addQuadCurve(to: CGPoint(x: drop.x, y: drop.y - 6), control: CGPoint(x: drop.x - 5.5, y: drop.y + 2))
                shape(tear, Color(red: 0.55, green: 0.80, blue: 0.98), faded(c, p.tear * (1 - age * 0.6)), line: 1.6, ink: coat.line)
            }
        }
        var nose = Path()
        nose.move(to: CGPoint(x: -4.5, y: 11.5))
        nose.addQuadCurve(to: CGPoint(x: 4.5, y: 11.5), control: CGPoint(x: 0, y: 9.5))
        nose.addQuadCurve(to: CGPoint(x: 0, y: 17), control: CGPoint(x: 4, y: 15.5))
        nose.addQuadCurve(to: CGPoint(x: -4.5, y: 11.5), control: CGPoint(x: -4, y: 15.5))
        c.fill(nose, with: .color(Color(red: 0.88, green: 0.42, blue: 0.43)))
    }
}
