import AgentCatCore
import Foundation

/// Something the cat can act out.
enum Act: Equatable {
    case mood(Mood)
    case idle(IdleAction)
}

/// One step of a routine: a pose as a function of the seconds since the step began.
struct Beat {
    let length: Double
    let pose: (Double) -> CatPose
}

enum Poses {
    static let beatBlend = 0.3

    /// Moods loop through several beats, so the cat doesn't repeat one short motion.
    static func routine(for act: Act) -> [Beat] {
        switch act {
        case .mood(.sleeping): Breath.night.map { Beat(length: Breath.length, pose: $0.pose) }
        case .mood(.thinking): [Beat(length: 3.4, pose: chinTap), Beat(length: 2.8, pose: ponder), Beat(length: 2.2, pose: scratchHead), Beat(length: 2, pose: eureka)]
        case .mood(.coding): [Beat(length: 3.6, pose: typing), Beat(length: 2.4, pose: frenzy), Beat(length: 2.6, pose: typing), Beat(length: 3, pose: coffee), Beat(length: 2.2, pose: peer)]
        case .mood(.testing): [Beat(length: 3, pose: observe), Beat(length: 2.6, pose: swirl), Beat(length: 2.4, pose: bang)]
        case .mood(.reading): [Beat(length: 4.2, pose: scan), Beat(length: 1.1, pose: turnPage), Beat(length: 3, pose: scan), Beat(length: 1.8, pose: nod), Beat(length: 1.1, pose: turnPage)]
        case .mood(.needsYou): [Beat(length: 2.6, pose: waveHello), Beat(length: 1.8, pose: hopForAttention), Beat(length: 2, pose: plead)]
        case .mood(.done): [Beat(length: 2.2, pose: cheer), Beat(length: 3.8, pose: dance)]
        case .idle(.stretch): [Beat(length: 5, pose: stretching)]
        case .idle(.groom): [Beat(length: 7, pose: grooming)]
        case .idle(.butterfly): [Beat(length: 9, pose: chasing)]
        case .idle(.yarn): [Beat(length: 8, pose: batting)]
        case .idle(.lookAround): [Beat(length: 5, pose: lookingAround)]
        case .idle(.box): [Beat(length: 8.5, pose: boxing)]
        }
    }

    static func pose(for act: Act, at t: Double) -> CatPose {
        let beats = routine(for: act)
        var local = t.truncatingRemainder(dividingBy: beats.reduce(0) { $0 + $1.length })
        var index = 0
        while index < beats.count - 1, local >= beats[index].length {
            local -= beats[index].length
            index += 1
        }
        let pose = beats[index].pose(local)
        guard beats.count > 1, local < beatBlend, t >= beatBlend else { return pose }
        let previous = beats[(index + beats.count - 1) % beats.count]
        return CatPose.mix(previous.pose(previous.length + local), pose, ease(local / beatBlend))
    }

    /// A random point to join a looping routine, so short visits to a mood differ.
    static func randomStart(for act: Act) -> Double {
        guard case .mood(let mood) = act, mood.isWorking else { return 0 }
        let beats = routine(for: act)
        let index = Int.random(in: 0..<beats.count)
        return index == 0 ? 0 : beats[..<index].reduce(0) { $0 + $1.length } + beatBlend
    }

    // MARK: Motion helpers

    static func ease(_ x: Double) -> CGFloat {
        let x = min(1, max(0, x))
        return CGFloat(x * x * (3 - 2 * x))
    }

    /// Eases from 0 to 1 between two times.
    static func ramp(_ t: Double, _ from: Double, _ to: Double) -> CGFloat { ease((t - from) / (to - from)) }

    /// Eases up, holds, and eases back down.
    static func hold(_ t: Double, _ from: Double, _ to: Double, edge: Double = 0.35) -> CGFloat {
        ramp(t, from, from + edge) * (1 - ramp(t, to - edge, to))
    }

    static func wave(_ t: Double, _ period: Double, _ phase: Double = 0) -> CGFloat {
        CGFloat(sin((t / period + phase) * 2 * .pi))
    }

    /// 0 most of the time, rising to 1 and back for `length` seconds in every `period`.
    static func pulse(_ t: Double, every period: Double, length: Double, offset: Double = 0) -> CGFloat {
        let x = (t + offset).truncatingRemainder(dividingBy: period)
        return x < length ? CGFloat(sin(x / length * .pi)) : 0
    }

    static func mix(_ a: CGPoint, _ b: CGPoint, _ t: CGFloat) -> CGPoint {
        CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
    }

    /// One jump per period: crouch, spring up, land with a squash.
    static func jump(_ p: inout CatPose, _ t: Double, period: Double, height: CGFloat) {
        let x = t.truncatingRemainder(dividingBy: period) / period
        let air = x > 0.22 && x < 0.8 ? CGFloat(sin((x - 0.22) / 0.58 * .pi)) : 0
        let crouch = x < 0.22 ? CGFloat(sin(x / 0.22 * .pi)) : x > 0.8 ? CGFloat(sin((x - 0.8) / 0.2 * .pi)) : 0
        p.lift += air * height
        p.stretch += air * 0.07 - crouch * 0.11
        p.earL -= air * 8
        p.earR -= air * 8
        p.tail3.y -= air * 12
    }

    static func sitting(_ t: Double) -> CatPose {
        var p = CatPose()
        let breath = wave(t, 3.2)
        p.bodyH += breath * 1.2
        p.head.y -= breath * 1.2
        p.eyes = 1 - pulse(t, every: 3.7, length: 0.2, offset: 1)
        p.earR = pulse(t, every: 4.3, length: 0.25) * 14
        p.earL = pulse(t, every: 5.9, length: 0.25, offset: 2) * 14
        p.tail2.x += wave(t, 2.6) * 8
        p.tail3.x += wave(t, 2.6, -0.12) * 14
        return p
    }

    // MARK: Sleeping

    /// Sleep is built from breaths of equal length that all start and end in the same pose,
    /// so `SleepFlipbook` can draw each kind once and replay them in any order.
    enum Breath: CaseIterable {
        case still, flick, dreamBegins, dreamEnds, twitch
        static let length = 4.0
        static let night: [Breath] = [.still, .flick, .dreamBegins, .dreamEnds, .still, .flick, .twitch]

        func pose(_ t: Double) -> CatPose {
            switch self {
            case .still: Poses.sleeping(t)
            case .flick: Poses.flicking(t)
            case .dreamBegins: Poses.dreamBegins(t)
            case .dreamEnds: Poses.dreamEnds(t)
            case .twitch: Poses.twitching(t)
            }
        }
    }

    static func sleeping(_ t: Double) -> CatPose {
        var p = CatPose()
        let breath = wave(t, Breath.length)
        p.bodyX = 112
        p.bodyW = 134 + breath * 1.5
        p.bodyH = 66 + breath * 4
        p.taper = 0.95
        p.belly = 0
        p.feet = 0
        p.head = CGPoint(x: 66, y: 143 - breath * 1.6)
        p.headTilt = -9 + breath * 0.8
        p.eyes = 0
        p.earL = 6
        p.earR = 6
        p.shoulderL = CGPoint(x: 70, y: 170)
        p.shoulderR = CGPoint(x: 92, y: 170)
        p.pawL = CGPoint(x: 62, y: 172)
        p.pawR = CGPoint(x: 84, y: 172)
        p.tail0 = CGPoint(x: 172, y: 154)
        p.tail1 = CGPoint(x: 182, y: 180)
        p.tail2 = CGPoint(x: 140, y: 174)
        p.tail3 = CGPoint(x: 108, y: 168)
        p.tailFront = 1
        p.zzz = 1
        return p
    }

    static func flicking(_ t: Double) -> CatPose {
        var p = sleeping(t)
        p.earR += (pulse(t, every: 10, length: 0.35, offset: 9.2) + pulse(t, every: 10, length: 0.35, offset: 8.8)) * 16
        p.tail3.y -= pulse(t, every: 10, length: 0.8, offset: 7.6) * 9
        return p
    }

    static func dreamBegins(_ t: Double) -> CatPose {
        var p = sleeping(t)
        p.dream = ramp(t, 0.1, 0.6)
        p.zzz = 1 - ramp(t, 0, 0.3)
        return p
    }

    static func dreamEnds(_ t: Double) -> CatPose {
        var p = sleeping(t)
        let tasty = hold(t, 0.3, 3.2)
        p.smile = 0.15 * tasty
        p.mouth = tasty * (0.16 + 0.1 * abs(wave(t, 0.5))) // chewing in its sleep
        p.dream = 1 - ramp(t, 3.3, 3.8)
        p.zzz = ramp(t, 3.6, 4)
        return p
    }

    static func twitching(_ t: Double) -> CatPose {
        var p = sleeping(t)
        let run = hold(t, 0.4, 3.4)
        p.pawL.x += wave(t, 0.5) * 3.5 * run
        p.pawR.x += wave(t, 0.5, 0.4) * 3.5 * run
        p.pawL.y -= max(0, wave(t, 0.5)) * 3 * run
        p.pawR.y -= max(0, wave(t, 0.5, 0.4)) * 3 * run
        p.earL += wave(t, 0.6) * 7 * run
        p.tail3.y -= abs(wave(t, 1)) * 10 * run
        return p
    }

    // MARK: Thinking

    static func chinTap(_ t: Double) -> CatPose {
        var p = sitting(t)
        p.headTilt = 6 + wave(t, 3.4) * 3
        p.look = CGPoint(x: 0.7 + wave(t, 3.4) * 0.3, y: -0.8)
        p.shoulderR = CGPoint(x: 124, y: 136)
        p.pawR = CGPoint(x: 112, y: 117 + abs(wave(t, 0.9)) * 4)
        p.tail2.x += wave(t, 1.8) * 10
        p.tail3.x += wave(t, 1.8, -0.15) * 16
        p.thought = 1
        return p
    }

    static func ponder(_ t: Double) -> CatPose {
        var p = chinTap(t)
        let side = 1 - 2 * ramp(t, 1.1, 1.5) // right, then left
        p.headTilt = side * 10
        p.head.x += side * 4
        p.lean = side * 3
        p.look = CGPoint(x: side, y: -0.5)
        return p
    }

    static func scratchHead(_ t: Double) -> CatPose {
        var p = sitting(t)
        p.headTilt = -9
        p.eyes = 0.55
        p.look = CGPoint(x: -0.4, y: 0.3)
        p.shoulderR = CGPoint(x: 126, y: 130)
        p.pawR = CGPoint(x: 141 + wave(t, 0.22) * 4, y: 62 + wave(t, 0.22, 0.2) * 3)
        p.earR = 12 + wave(t, 0.22) * 8
        p.thought = 1
        return p
    }

    static func eureka(_ t: Double) -> CatPose {
        var p = sitting(t)
        jump(&p, min(t, 0.75), period: 0.75, height: 16)
        p.eyes = 1.2
        p.look.y = -0.5
        p.shoulderR = CGPoint(x: 126, y: 132)
        p.pawR = CGPoint(x: 150, y: 88 + wave(t, 0.7) * 2) // "aha!"
        p.mouth = hold(t, 0.1, 1.2) * 0.5
        p.bulb = ramp(t, 0.05, 0.3)
        return p
    }

    // MARK: Coding

    private static func atLaptop(_ t: Double) -> CatPose {
        var p = sitting(t)
        p.head.y += 4
        p.shoulderL = CGPoint(x: 72, y: 138)
        p.shoulderR = CGPoint(x: 128, y: 138)
        p.pawL = CGPoint(x: 84, y: 137)
        p.pawR = CGPoint(x: 116, y: 137)
        p.laptop = 1
        return p
    }

    static func typing(_ t: Double) -> CatPose {
        var p = atLaptop(t)
        p.head.y += abs(wave(t, 0.5)) * 1.8
        p.headTilt = wave(t, 1.9) * 4
        p.look = CGPoint(x: wave(t, 1.3) * 0.7, y: 0.9)
        p.pawL.y -= max(0, wave(t, 0.26)) * 9
        p.pawR.y -= max(0, wave(t, 0.26, 0.5)) * 9
        return p
    }

    static func frenzy(_ t: Double) -> CatPose {
        var p = atLaptop(t)
        p.stretch = 1 + wave(t, 0.3) * 0.025
        p.head.x += wave(t, 0.3) * 2.5
        p.headTilt = wave(t, 0.6) * 6
        p.look.y = 1
        p.eyes = 0.7
        p.earL = 18 + wave(t, 0.3) * 5
        p.earR = 18 - wave(t, 0.3) * 5
        p.pawL += CGPoint(x: wave(t, 0.31) * 6, y: -max(0, wave(t, 0.15)) * 13)
        p.pawR += CGPoint(x: wave(t, 0.27) * 6, y: -max(0, wave(t, 0.15, 0.5)) * 13)
        p.tail3.x += wave(t, 0.5) * 14
        return p
    }

    static func coffee(_ t: Double) -> CatPose {
        var p = atLaptop(t)
        let sip = hold(t, 0.6, 2.2)
        p.mug = 1
        p.pawR = mix(CGPoint(x: 134, y: 124), CGPoint(x: 115, y: 111), sip)
        p.mugTilt = -24 * sip
        p.headTilt = -5 * sip
        p.eyes = 1 - sip
        p.smile = 1
        p.look.x = 0.4
        p.tail3.x += wave(t, 1.4) * 10
        return p
    }

    static func peer(_ t: Double) -> CatPose {
        var p = atLaptop(t)
        let close = hold(t, 0.1, 1.5)
        p.head.y += close * 9
        p.eyes = 1 - close * 0.5
        p.look = CGPoint(x: wave(t, 0.9) * close, y: 0.8)
        p.earL = close * -6
        p.earR = close * -6
        p.head.y += pulse(t, every: 0.35, length: 0.35) * 4 * ramp(t, 1.5, 1.6) // nods: looks right
        return p
    }

    // MARK: Testing

    static func observe(_ t: Double) -> CatPose {
        var p = sitting(t)
        p.headTilt = 8 + wave(t, 2.4) * 4
        p.head.x += 4 + wave(t, 2.4) * 2
        p.look = CGPoint(x: 1, y: 0.5 + wave(t, 1.2) * 0.5)
        p.shoulderR = CGPoint(x: 124, y: 132)
        p.pawR = CGPoint(x: 147 + wave(t, 0.9) * 2, y: 150)
        p.tail0.x = 72
        p.tail1 = CGPoint(x: 30, y: 178) // tail on the free side
        p.tail2 = CGPoint(x: 22 + wave(t, 1.8) * 8, y: 142)
        p.tail3 = CGPoint(x: 40 + wave(t, 1.8, -0.12) * 13, y: 120)
        p.flask = 1
        p.goggles = 1
        return p
    }

    static func swirl(_ t: Double) -> CatPose {
        var p = observe(t)
        let turn = wave(t, 0.65)
        p.flaskTilt = turn * 11
        p.pawR = CGPoint(x: 156 + turn * 8, y: 138)
        p.lean = turn * 2
        p.look = CGPoint(x: 1, y: 0.2 + turn * 0.4)
        return p
    }

    static func bang(_ t: Double) -> CatPose {
        var p = observe(t)
        let shock = hold(t, 0.1, 1.5, edge: 0.12)
        p.puffAge = min(1, CGFloat(t) / 1.3)
        p.puff = t < 1.3 ? 1 : 0
        p.lift = pulse(min(t, 0.45), every: 1, length: 0.45) * 15
        p.lean = -6 * shock
        p.eyes = 1 + 0.25 * shock
        p.mouth = 0.4 * shock
        p.earL = 24 * shock
        p.earR = 24 * shock
        p.pawR = mix(p.pawR, CGPoint(x: 136, y: 112), shock)
        p.pawL = mix(p.pawL, CGPoint(x: 64, y: 112), shock)
        p.flaskTilt = wave(t, 0.16) * 4 * shock
        return p
    }

    // MARK: Reading

    static func scan(_ t: Double) -> CatPose {
        var p = sitting(t)
        let line = CGFloat(t.truncatingRemainder(dividingBy: 1.4) / 1.4)
        let x = line < 0.85 ? line / 0.85 * 2 - 1 : 1 - (line - 0.85) / 0.15 * 2 // sweep, then snap back
        p.look = CGPoint(x: x, y: 0.9)
        p.headTilt = x * 3
        p.head.y += 5
        p.shoulderL = CGPoint(x: 72, y: 136)
        p.shoulderR = CGPoint(x: 128, y: 136)
        p.pawL = CGPoint(x: 53, y: 160)
        p.pawR = CGPoint(x: 147, y: 160)
        p.glasses = 1
        p.book = 1
        return p
    }

    static func turnPage(_ t: Double) -> CatPose {
        var p = scan(0.6)
        let turn = ramp(t, 0.1, 0.9)
        p.page = turn
        p.pawR = mix(p.pawR, CGPoint(x: 100, y: 134), CGFloat(sin(Double(turn) * .pi)))
        p.look = CGPoint(x: 1 - turn * 2, y: 0.7)
        p.headTilt = 4 - turn * 8
        return p
    }

    static func nod(_ t: Double) -> CatPose {
        var p = scan(0.6)
        p.look = CGPoint(x: 0, y: -0.3)
        p.eyes = 1 - hold(t, 0.3, 1.5)
        p.smile = 1
        p.head.y += abs(wave(t, 0.9)) * 5
        return p
    }

    // MARK: Needs you

    static func waveHello(_ t: Double) -> CatPose {
        var p = sitting(t)
        p.shoulderL = CGPoint(x: 74, y: 130)
        p.pawL = CGPoint(x: 38 + wave(t, 0.52) * 11, y: 72 - abs(wave(t, 0.52)) * 3)
        p.headTilt = 5 + wave(t, 1.04) * 4
        p.lean = wave(t, 1.04) * 2.5
        p.mouth = 0.22 + 0.16 * max(0, wave(t, 0.86)) // calling
        p.alert = 1
        return p
    }

    static func hopForAttention(_ t: Double) -> CatPose {
        var p = sitting(t)
        jump(&p, t, period: 0.6, height: 20)
        p.shoulderL = CGPoint(x: 74, y: 130)
        p.shoulderR = CGPoint(x: 126, y: 130)
        p.pawL = CGPoint(x: 40 + wave(t, 0.3) * 5, y: 76)
        p.pawR = CGPoint(x: 160 - wave(t, 0.3) * 5, y: 84)
        p.eyes = 1.15
        p.mouth = 0.4
        p.alert = 1
        return p
    }

    static func plead(_ t: Double) -> CatPose {
        var p = sitting(t)
        p.eyes = 1.3
        p.headTilt = -10 + wave(t, 2) * 3
        p.head.y += 3
        p.earL = 16
        p.earR = 16
        p.shoulderL = CGPoint(x: 78, y: 134)
        p.shoulderR = CGPoint(x: 122, y: 134)
        p.pawL = CGPoint(x: 94, y: 134 + wave(t, 0.7) * 2.5)
        p.pawR = CGPoint(x: 107, y: 134 + wave(t, 0.7) * 2.5)
        p.alert = 1
        return p
    }

    // MARK: Done

    static func cheer(_ t: Double) -> CatPose {
        var p = sitting(t)
        jump(&p, t, period: 0.73, height: 24)
        p.shoulderL = CGPoint(x: 74, y: 130)
        p.shoulderR = CGPoint(x: 126, y: 130)
        p.pawL = CGPoint(x: 42, y: 70 + wave(t, 0.37) * 4)
        p.pawR = CGPoint(x: 158, y: 70 - wave(t, 0.37) * 4)
        p.eyes = 0
        p.smile = 1
        p.mouth = 0.45
        p.confettiAge = min(1, CGFloat(t) / 2.1)
        p.confetti = t < 2.1 ? 1 : 0
        return p
    }

    static func dance(_ t: Double) -> CatPose {
        var p = sitting(t)
        let sway = wave(t, 0.95)
        p.lean = sway * 8
        p.shift = sway * 6
        p.lift = abs(wave(t, 0.95, 0.25)) * 5
        p.stretch = 1 + wave(t, 0.475) * 0.03
        p.headTilt = -sway * 9
        p.shoulderL = CGPoint(x: 76, y: 132)
        p.shoulderR = CGPoint(x: 124, y: 132)
        p.pawL = CGPoint(x: 56, y: 118 - max(0, sway) * 30)
        p.pawR = CGPoint(x: 144, y: 118 - max(0, -sway) * 30)
        p.eyes = 0
        p.smile = 1
        p.tail3.x += sway * 16
        return p
    }

    // MARK: Idle actions (each starts from sleep and ends ready to lie down again)

    static func stretching(_ t: Double) -> CatPose {
        var p = sitting(t)
        let up = hold(t, 0.7, 3.5, edge: 0.6)
        p.shoulderL = mix(p.shoulderL, CGPoint(x: 74, y: 130), up)
        p.shoulderR = mix(p.shoulderR, CGPoint(x: 126, y: 130), up)
        p.pawL = mix(p.pawL, CGPoint(x: 40, y: 56), up)
        p.pawR = mix(p.pawR, CGPoint(x: 160, y: 56), up)
        p.stretch = 1 + up * 0.1 + up * wave(t, 0.25) * 0.004
        p.lean = wave(t, 2.8) * 5 * up
        p.mouth = up
        p.eyes = t < 0.7 ? 0.4 : min(p.eyes, 1 - up)
        p.earL = up * 18
        p.earR = up * 18
        let shake = hold(t, 3.6, 4.6)
        p.headTilt = wave(t, 0.2) * 9 * shake
        p.head.x += wave(t, 0.2) * 3 * shake
        return p
    }

    static func grooming(_ t: Double) -> CatPose {
        var p = sitting(t)
        let lick = hold(t, 0.2, 3), wipe = hold(t, 3, 5.8)
        let busy = max(lick, wipe)
        p.eyes = min(p.eyes, 1 - busy)
        p.smile = 1
        p.shoulderR = CGPoint(x: 124, y: 133)
        let licking = CGPoint(x: 112, y: 112 + wave(t, 0.55) * 4)
        let wiping = CGPoint(x: 130 + wave(t, 0.8) * 9, y: 80 + wave(t, 0.8, 0.2) * 21)
        p.pawR = mix(mix(p.pawR, licking, lick), wiping, wipe)
        p.tongue = lick * (0.45 + 0.55 * max(0, wave(t, 0.55)))
        p.headTilt = 6 * lick + (10 + wave(t, 0.8) * 5) * wipe
        p.head.y += wave(t, 0.55) * 2 * lick
        p.earR = max(0, -wave(t, 0.8)) * 24 * wipe
        p.tongue += pulse(t, every: 10, length: 0.5, offset: 3.9) * 0.7 // one last lick at 6.1 s
        return p
    }

    static func chasing(_ t: Double) -> CatPose {
        var p = sitting(t)
        let landing = ramp(t, 6.6, 7.4)
        let flying = CGPoint(x: 112 + wave(t, 4.2, 0.2) * 78, y: 40 + wave(t, 2.1) * 22)
        p.butterflyAt = mix(flying, CGPoint(x: 100, y: 47), landing) // settles on its head
        p.butterfly = ramp(t, 0, 0.5) * (1 - ramp(t, 8.6, 9))
        let side = (p.butterflyAt.x - 100) / 70
        p.look = CGPoint(x: max(-1, min(1, side)), y: -0.9)
        p.headTilt = side * 11 * (1 - landing)
        p.lean = side * 5 * (1 - landing)
        let swipe = pulse(t, every: 1.5, length: 0.6, offset: 0.5) * (1 - landing) * ramp(t, 0.6, 1) * min(1, abs(side) * 1.6)
        p.lift = swipe * 13
        p.stretch = 1 + swipe * 0.07
        let reach = CGPoint(x: p.butterflyAt.x, y: p.butterflyAt.y + 34)
        if side > 0 {
            p.shoulderR = CGPoint(x: 125, y: 131)
            p.pawR = mix(p.pawR, reach, swipe * 0.9)
        } else {
            p.shoulderL = CGPoint(x: 75, y: 131)
            p.pawL = mix(p.pawL, reach, swipe * 0.9)
        }
        p.eyes = max(p.eyes, landing) * 1.1
        return p
    }

    static func batting(_ t: Double) -> CatPose {
        var p = sitting(t)
        let hug = ramp(t, 6, 6.5)
        let swing = wave(t, 1.9) * (1 - hug)
        p.yarn = ramp(t, 0, 0.3) * (1 - ramp(t, 7.7, 8))
        p.yarnAt = CGPoint(x: 100 + swing * 56, y: 164 - abs(wave(t, 0.95)) * 7 * (1 - hug))
        p.head = CGPoint(x: 100 + swing * 11, y: 90)
        p.headTilt = swing * 9
        p.lean = swing * 4
        p.look = CGPoint(x: swing, y: 1 - hug * 0.6)
        p.shoulderL = CGPoint(x: 76, y: 133)
        p.shoulderR = CGPoint(x: 124, y: 133)
        let left = max(0, -swing), right = max(0, swing)
        p.pawL = mix(CGPoint(x: 74, y: 152), CGPoint(x: 50, y: 156), left)
        p.pawR = mix(CGPoint(x: 126, y: 152), CGPoint(x: 150, y: 156), right)
        p.pawL = mix(p.pawL, CGPoint(x: 84, y: 160), hug)
        p.pawR = mix(p.pawR, CGPoint(x: 116, y: 160), hug)
        p.eyes = min(p.eyes, 1 - ramp(t, 6.5, 6.8))
        p.smile = 1
        p.tail2.x += wave(t, 0.6) * 8
        p.tail3.x += wave(t, 0.6, -0.1) * 12
        return p
    }

    static func lookingAround(_ t: Double) -> CatPose {
        var p = sitting(t)
        let x = -hold(t, 0.4, 1.9) + hold(t, 1.9, 3.4)
        p.look = CGPoint(x: x, y: -0.2)
        p.head.x += x * 9
        p.headTilt = x * 7 + hold(t, 3.5, 4.9) * 13
        p.lean = x * 3
        p.earL = max(0, -x) * -12 + wave(t, 0.5) * 5 * abs(x)
        p.earR = max(0, x) * -12 + wave(t, 0.5) * 5 * abs(x)
        p.question = hold(t, 3.4, 4.9)
        return p
    }

    static func boxing(_ t: Double) -> CatPose {
        var p = sitting(t)
        let hidden: CGFloat = -86, peeking: CGFloat = -31
        p.box = ramp(t, 0, 0.35)
        p.lift = hidden * ramp(t, 0.1, 0.7)
        p.lift += (peeking - hidden) * hold(t, 1.4, 2.8, edge: 0.3)
        p.shift = -8 * hold(t, 1.3, 2.9) + 10 * hold(t, 3.3, 4.6)
        p.lift += (peeking - hidden) * hold(t, 3.4, 4.5, edge: 0.18)
        let out = ramp(t, 5.2, 5.5)
        p.lift += (-12 - hidden) * out + pulse(max(0, t - 5.2), every: 10, length: 0.7) * 22
        p.look = CGPoint(x: t < 3 ? wave(t, 1.1) : 0.8 * wave(t, 0.9), y: -0.1)
        p.earL = wave(t, 0.5) * 6 * (1 - out)
        p.earR = wave(t, 0.5, 0.3) * 6 * (1 - out)
        p.eyes = min(p.eyes, 1 - ramp(t, 6.1, 6.4))
        p.smile = 1
        p.mouth = hold(t, 5.2, 6.2) * 0.5
        p.headTilt = wave(t, 1.3) * 7 * ramp(t, 6.1, 6.5)
        p.tail0 = CGPoint(x: 112, y: 160)
        p.tail1 = CGPoint(x: 130, y: 150)
        p.tail2 = CGPoint(x: 126, y: 122)
        p.tail3 = CGPoint(x: 128 + (14 + wave(t, 1.2) * 8) * out, y: 98)
        p.pawL = CGPoint(x: 78, y: 150)
        p.pawR = CGPoint(x: 122, y: 150)
        return p
    }
}

func += (a: inout CGPoint, b: CGPoint) { a = a + b }
