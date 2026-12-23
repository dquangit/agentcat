import AgentCatCore
import Foundation

/// Something the cat can act out.
enum Act: Equatable {
    case mood(Mood)
    case idle(IdleAction)
    /// Still asking for attention after a long wait, angry and meowing about it.
    case angry
    /// Woken by a click: "Don't touch me!", then back to sleep.
    case disturbed
    /// Clicked over and over: growls and claws at you.
    case provoked
    /// Clicked even after that: runs off, stays away for a while, and comes back.
    case fleeing, gone, returning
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
        case .mood(.testing): [Beat(length: 3, pose: observe), Beat(length: 2.6, pose: swirl), Beat(length: 2.4, pose: bang),
                               Beat(length: 9, pose: bugHunt)]
        case .mood(.reading): [Beat(length: 4.2, pose: scan), Beat(length: 1.1, pose: turnPage), Beat(length: 3, pose: scan), Beat(length: 1.8, pose: nod), Beat(length: 1.1, pose: turnPage)]
        case .mood(.needsYou): [Beat(length: 2.6, pose: waveHello), Beat(length: 1.8, pose: hopForAttention), Beat(length: 2, pose: plead)]
        case .mood(.done): [Beat(length: 2.2, pose: cheer), Beat(length: 3.8, pose: dance)]
        case .disturbed: [Beat(length: 4.8, pose: disturbed)]
        case .provoked: [Beat(length: provokedLength, pose: provoked)]
        case .fleeing: [Beat(length: fleeingLength, pose: fleeing)]
        case .gone: [Beat(length: 1, pose: { _ in fleeing(fleeingLength) })]
        case .returning: [Beat(length: returningLength, pose: returning)]
        case .angry: [Beat(length: 3.4, pose: glare), Beat(length: 2.6, pose: tapPaw), Beat(length: 2.6, pose: hmph), Beat(length: 2.2, pose: sideEye)]
        case .idle(.stretch): [Beat(length: IdleAction.stretch.duration, pose: stretching)]
        case .idle(.groom): [Beat(length: 7, pose: grooming)]
        case .idle(.butterfly): [Beat(length: 9, pose: chasing)]
        case .idle(.yarn): [Beat(length: 8, pose: batting)]
        case .idle(.lookAround): [Beat(length: 5, pose: lookingAround)]
        case .idle(.box): [Beat(length: 8.5, pose: boxing)]
        case .idle(.eat): [Beat(length: IdleAction.eat.duration, pose: eating)]
        case .idle(.climb): [Beat(length: IdleAction.climb.duration, pose: climbing)]
        case .idle(.zoomies): [Beat(length: IdleAction.zoomies.duration, pose: zooming)]
        case .idle(.lieDown): [Beat(length: IdleAction.lieDown.duration, pose: lyingDown)]
        case .idle(.scratch): [Beat(length: IdleAction.scratch.duration, pose: scratching)]
        case .idle(.coffee): [Beat(length: IdleAction.coffee.duration, pose: knockingOver)]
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

    /// A proper cat stretch first, front paws forward and rear in the air, then sits up for a yawn.
    static func stretching(_ t: Double) -> CatPose {
        let bow = hold(t, 0.2, 3.4, edge: 0.7)
        var p = CatPose.mix(sitting(t), bowing(t), bow)
        let t = t - 3.4
        let up = hold(t, 0.5, 3.3, edge: 0.6)
        p.shoulderL = mix(p.shoulderL, CGPoint(x: 74, y: 130), up)
        p.shoulderR = mix(p.shoulderR, CGPoint(x: 126, y: 130), up)
        p.pawL = mix(p.pawL, CGPoint(x: 40, y: 56), up)
        p.pawR = mix(p.pawR, CGPoint(x: 160, y: 56), up)
        p.stretch = 1 + up * 0.1 + up * wave(t, 0.25) * 0.004
        p.lean = wave(t, 2.8) * 5 * up
        p.mouth = up
        if t > 0 { p.eyes = min(p.eyes, 1 - up) }
        p.earL += up * 18
        p.earR += up * 18
        let shake = hold(t, 3.4, 4.4)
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

    static func bowing(_ t: Double) -> CatPose {
        var p = lounging(t)
        let shiver = wave(t, 0.18) * 0.6
        p.lean = -15 + shiver
        p.lift = 12
        p.bodyH = 70
        p.head = CGPoint(x: 50, y: 134)
        p.headTilt = -16
        p.eyes = 0
        p.smile = 1
        p.mouth = 0
        p.earL = 10
        p.earR = 10
        p.shoulderL = CGPoint(x: 66, y: 164)
        p.shoulderR = CGPoint(x: 80, y: 166)
        p.pawL = CGPoint(x: 14, y: 176)
        p.pawR = CGPoint(x: 30, y: 177)
        p.tail0 = CGPoint(x: 172, y: 142)
        p.tail1 = CGPoint(x: 196, y: 124)
        p.tail2 = CGPoint(x: 194, y: 84 + shiver * 3)
        p.tail3 = CGPoint(x: 176, y: 66 + shiver * 4)
        p.tailFront = 0
        return p
    }

    /// Lying down awake, head up and front paws out: sleep's shape with the eyes open.
    static func lounging(_ t: Double) -> CatPose {
        var p = sleeping(t)
        p.zzz = 0
        p.head = CGPoint(x: 62, y: 128)
        p.headTilt = -4 + wave(t, 3) * 3
        p.eyes = 0.75 - pulse(t, every: 2.9, length: 0.35, offset: 1.2) * 0.75
        p.earL = 0
        p.earR = 0
        p.shoulderL = CGPoint(x: 64, y: 166)
        p.shoulderR = CGPoint(x: 84, y: 166)
        p.pawL = CGPoint(x: 34, y: 174)
        p.pawR = CGPoint(x: 50, y: 175)
        p.tail3.y -= max(0, wave(t, 1.6)) * 10
        p.tail3.x += wave(t, 1.6) * 6
        return p
    }

    static func eating(_ t: Double) -> CatPose {
        var p = sitting(t)
        p.bowl = ramp(t, 0, 0.4) * (1 - ramp(t, 7.5, 8))
        let sniff = hold(t, 0.4, 1.2, edge: 0.25), down = hold(t, 1.1, 5.7, edge: 0.4)
        let chomp = max(0, wave(t, 0.42))
        p.food = 1 - ramp(t, 1.4, 5.5) * 0.85
        p.armsBehind = hold(t, 0.4, 6, edge: 0.1)
        p.head.y += sniff * 14 + down * (42 + chomp * 3)
        p.head.x += wave(t, 0.16) * 1.5 * sniff
        p.headTilt = wave(t, 0.84) * 6 * down
        p.look = CGPoint(x: 0, y: 1)
        p.eyes = 1 - down
        p.smile = 1
        p.mouth = down * (0.1 + chomp * 0.2)
        p.earL = down * wave(t, 0.42) * 8
        p.earR = -down * wave(t, 0.42) * 8
        p.stretch = 1 - down * 0.04
        // Then sits up and licks its lips, very pleased
        let after = hold(t, 5.7, 7.6)
        p.tongue = after * pulse(t, every: 0.6, length: 0.45, offset: 0.2)
        p.eyes = min(p.eyes, 1 - after)
        p.headTilt += after * 6
        p.tail3.x += wave(t, 0.9) * 12
        return p
    }

    // MARK: On all fours

    /// Lowers the body between its legs, paws staying where they are.
    static func crouch(_ p: inout CatPose, _ k: CGFloat) {
        p.bodyBottom += 9 * k
        p.head.y += 9 * k
        p.shoulderL.y += 9 * k
        p.shoulderR.y += 9 * k
        p.hipL.y += 9 * k
        p.hipR.y += 9 * k
    }

    /// A trotting step cycle, for standing poses.
    static func walk(_ p: inout CatPose, _ t: Double, _ k: CGFloat) {
        let step = wave(t, 0.5) * 6 * k
        p.pawL.x += step
        p.pawR.x -= step
        p.footL.x -= step
        p.footR.x += step
        p.pawL.y -= max(0, wave(t, 0.5)) * 4 * k
        p.footR.y -= max(0, wave(t, 0.5)) * 4 * k
        p.pawR.y -= max(0, -wave(t, 0.5)) * 4 * k
        p.footL.y -= max(0, -wave(t, 0.5)) * 4 * k
        p.lift += abs(wave(t, 0.5)) * 1.5 * k
    }

    /// Nose up on take-off, nose down to land, legs reaching out: one leap through `x` from 0 to 1.
    static func leap(_ p: inout CatPose, _ x: Double, height: CGFloat) {
        let air = CGFloat(sin(min(1, max(0, x)) * .pi))
        p.lift += air * height
        p.lean += p.facing * CGFloat(cos(x * .pi)) * 12 * air
        p.pawL = mix(p.pawL, CGPoint(x: 54, y: 162), air)
        p.pawR = mix(p.pawR, CGPoint(x: 66, y: 166), air)
        p.footL = mix(p.footL, CGPoint(x: 166, y: 166), air)
        p.footR = mix(p.footR, CGPoint(x: 178, y: 162), air)
        p.tail2.y -= air * 10
    }

    /// Testing: hunting bugs, goggles on.
    static func bugHunt(_ t: Double) -> CatPose {
        var p = huntingBug(t)
        p.goggles = 1
        return p
    }

    /// The ladybug comes in from the left. The cat gets up, stalks it, pounces, peeks, and it flies off.
    static func huntingBug(_ t: Double) -> CatPose {
        let rest: CGFloat = 70 // where the bug stops, under the cat's front paw after the pounce
        let crawl = ramp(t, 0, 2.6), escape = ramp(t, 6.3, 8.6)
        let crawling = CGPoint(x: 4 + (rest - 4) * crawl + wave(t, 0.5) * 2 * (1 - crawl), y: 173)
        let flying = CGPoint(x: rest - 40 * escape + wave(t, 0.9) * 10 * escape, y: 173 - 150 * escape)

        let from: CGFloat = 16, to = rest - 76 // the paw sits 76 left of the body in the cat's own drawing
        let up = ramp(t, 0.6, 1.4), stalk = hold(t, 2.6, 4.3, edge: 0.4), pounce = (t - 4.2) / 0.7
        let peek = hold(t, 6.1, 7.7, edge: 0.25), down = ramp(t, 7.7, 8.7)

        var p = standing(t)
        p.shift = pounce < 0 ? from : pounce > 1 ? to : from + (to - from) * ease(pounce)
        crouch(&p, stalk)
        p.lean += stalk * wave(t, 0.24) * 2.5 // the wiggle before the pounce
        p.tail3.y += stalk * 18
        p.tail3.x += stalk * (wave(t, 0.2) * 6 - 10) // low and twitching, close in
        if pounce > 0, pounce < 1 { leap(&p, pounce, height: 24) }
        let bug = t < 6.3 ? crawling : flying
        let side = min(1, max(-1, (bug.x - (p.bodyX + p.shift - 38)) / 40))
        p.look = CGPoint(x: side, y: t < 6.3 ? 1 : -1)
        p.headTilt = 7 * peek
        p.eyes = 1 + stalk * 0.25 + peek * 0.25
        p.earL = -stalk * 10
        p.earR = -stalk * 10
        let proud = hold(t, 5, 6.1)
        p.eyes = min(p.eyes, 1 - proud)
        p.smile = 1
        p.mouth = peek * 0.3
        p.pawL = mix(p.pawL, CGPoint(x: 70, y: 156), peek) // lifts the paw for a look
        p.question = hold(t, 6.6, 8.2)
        p.questionAt = CGPoint(x: 140, y: 30)

        var sat = sitting(t)
        sat.look = CGPoint(x: -0.6, y: -1)
        sat.eyes = 1.1
        var r = CatPose.mix(CatPose.mix(sitting(t), p, up), sat, down)
        r.bugAt = bug
        r.bugWings = ramp(t, 6.2, 6.4)
        r.bug = ramp(t, 0, 0.4) * (1 - hold(t, 4.85, 6.35, edge: 0.05)) * (1 - ramp(t, 8.3, 8.8))
        r.question = p.question
        r.questionAt = p.questionAt
        return r
    }

    /// Clinging to the trunk on the left: the standing cat turned nose up, legs on the bark.
    static func clinging(_ t: Double, climb: CGFloat) -> CatPose {
        var p = standing(t)
        p.lean = 90
        p.shift = -65
        p.lift = 56 + climb
        p.headTilt = -90 // keeps the face upright
        p.tail0 = CGPoint(x: 160, y: 132)
        p.tail1 = CGPoint(x: 172, y: 110)
        p.tail2 = CGPoint(x: 162 + wave(t, 1.6) * 4, y: 90)
        p.tail3 = CGPoint(x: 146 + wave(t, 1.6, -0.1) * 6, y: 82)
        return p
    }

    static func climbing(_ t: Double) -> CatPose {
        let up = ramp(t, 0.6, 1.4), walking = hold(t, 1.4, 2.5, edge: 0.2), rear = ramp(t, 2.4, 3.2)
        let height = 14 * ramp(t, 3.2, 5) * (1 - ramp(t, 7.2, 7.9))
        let off = ramp(t, 7.9, 8.5), sit = ramp(t, 8.5, 9.4)

        var ground = standing(t)
        ground.shift = -14 * ramp(t, 1.4, 2.5)
        walk(&ground, t, walking)
        ground.look = CGPoint(x: -0.6, y: -0.9)

        var tree = clinging(t, climb: height)
        let step = wave(t, 0.7) * (height > 0.5 && height < 13.5 ? 1 : 0) // paw over paw
        tree.pawL.x -= step * 8
        tree.pawR.x += step * 8
        tree.footL.x += step * 6
        tree.footR.x -= step * 6
        let stuck = hold(t, 5, 7.2, edge: 0.25)
        tree.look = mix(CGPoint(x: 0, y: -1), CGPoint(x: 0.3, y: 1), stuck) // looks down: that's high
        tree.eyes = 1 + stuck * 0.3
        tree.mouth = stuck * (0.1 + 0.2 * max(0, wave(t, 0.8)))
        tree.earL = stuck * 18
        tree.earR = stuck * 18
        tree.shift += stuck * wave(t, 0.09) * 0.8
        tree.eyes = min(tree.eyes, 1 - hold(t, 7.2, 8.2, edge: 0.1)) // eyes shut for the slide

        var sat = sitting(t)
        let cool = hold(t, 8.5, 10)
        sat.eyes = 1 - cool * 0.45
        sat.look = CGPoint(x: 1, y: -0.2) // as if it meant to do that
        sat.smile = cool
        sat.headTilt = 5 * cool

        var p = CatPose.mix(sitting(t), ground, up)
        p = CatPose.mix(p, tree, rear * (1 - off))
        p.lift += pulse(max(0, t - 7.9), every: 10, length: 0.5) * 8 * off // hops off
        p = CatPose.mix(p, sat, sit)
        p.tree = ramp(t, 0, 0.5) * (1 - ramp(t, 9.5, 10))
        p.question = hold(t, 5.3, 7.2)
        p.questionAt = CGPoint(x: 160, y: 28)
        return p
    }

    /// Where a point on screen falls in the cat's own drawing, given how it is moved, leant and stretched,
    /// so feet and paws can be planted while the body tilts.
    static func local(_ world: CGPoint, _ p: CatPose) -> CGPoint {
        let dx = world.x - (p.bodyX + p.shift), dy = world.y - (CatPose.ground - p.lift)
        let a = -Double(p.lean) * .pi / 180
        let rx = dx * cos(a) - dy * sin(a), ry = dx * sin(a) + dy * cos(a)
        let facing = abs(p.facing) < 0.3 ? (p.facing < 0 ? -0.3 : 0.3) : p.facing
        return CGPoint(x: p.bodyX + rx * p.stretch / facing, y: CatPose.ground + ry / p.stretch)
    }

    /// Walks to the post on the left, rears up and drags its claws down it, one paw then the other.
    static func scratching(_ t: Double) -> CatPose {
        let up = ramp(t, 0.5, 1.2), walking = hold(t, 1.2, 2.1, edge: 0.2), rear = ramp(t, 2.0, 2.7) * (1 - ramp(t, 6.3, 6.9))
        let sit = ramp(t, 7.1, 8)

        var ground = standing(t)
        ground.shift = -12 * ramp(t, 1.2, 2.1) // further and the whiskers leave the window
        walk(&ground, t, walking)
        ground.look = CGPoint(x: -0.8, y: 0)

        var reared = standing(t)
        reared.lean = 38
        reared.shift = -48
        reared.lift = 24
        let scratch = t > 2.7 && t < 6.3
        for (left, phase) in [(true, 0.0), (false, 0.5)] {
            let x = scratch ? (t * 1.6 + phase).truncatingRemainder(dividingBy: 1) : 0.3
            let pull = CGFloat(x < 0.7 ? x / 0.7 : 1 - (x - 0.7) / 0.3) // drag down, then reach up again
            let paw = local(CGPoint(x: 49, y: 70 + pull * 36), reared)
            if left { reared.pawL = paw } else { reared.pawR = paw }
        }
        reared.footL = local(CGPoint(x: 112, y: 176), reared)
        reared.footR = local(CGPoint(x: 128, y: 176), reared)
        let joy = hold(t, 3, 6.2)
        reared.eyes = 1 - joy // eyes shut, loving it
        reared.smile = 1
        reared.headTilt = -38 + 5 * joy * wave(t, 0.62) // face kept upright
        reared.earL = -joy * 6
        reared.earR = -joy * 6
        reared.tail3.x += wave(t, 0.3) * 6 * joy

        var after = sitting(t)
        after.eyes = 0.6
        after.smile = 1
        after.look = CGPoint(x: -0.7, y: -0.2) // admiring the work

        var p = CatPose.mix(sitting(t), ground, up)
        p = CatPose.mix(p, reared, rear)
        p = CatPose.mix(p, after, sit)
        p.post = ramp(t, 0, 0.5) * (1 - ramp(t, 8, 8.5))
        p.marks = ramp(t, 2.9, 6)
        return p
    }

    /// Looks at the cup, looks at you, taps it twice, and pushes it off the table. Looks innocent, walks off
    /// to the left as if nothing happened, and strolls back in from the right once the mess is gone.
    static func knockingOver(_ t: Double) -> CatPose {
        var p = sitting(t)
        for k in [\CatPose.tail0, \.tail1, \.tail2, \.tail3] { p[keyPath: k].x = 2 * p.bodyX - p[keyPath: k].x } // tail on the left, clear of the table
        let start = CGPoint(x: 158, y: 126), edge = CGPoint(x: 184, y: 126)
        let push = ramp(t, 4.6, 5.5), fall = min(1, max(0, (t - 5.5) / 0.5))
        let landed = t >= 6

        let eyeing = hold(t, 0.5, 1.7, edge: 0.3), atYou = hold(t, 1.7, 2.5, edge: 0.25) + hold(t, 3.9, 4.5, edge: 0.2)
        p.look = CGPoint(x: 1 - atYou, y: 0.3 * (1 - atYou))
        p.eyes = min(p.eyes, 1 - 0.3 * (eyeing + atYou)) // a sly look
        p.smile = 1

        let reach = hold(t, 2.5, 3.1, edge: 0.15) + hold(t, 3.2, 3.8, edge: 0.15) + hold(t, 4.5, 5.7, edge: 0.2)
        let tap = pulse(t, every: 0.7, length: 0.25, offset: -2.7) * (t < 3.9 ? 1 : 0)
        p.shoulderR = CGPoint(x: 120, y: 132)
        p.pawR = mix(p.pawR, CGPoint(x: 142 + 26 * push, y: 114), reach)

        var cup = start
        var tilt = tap * 10
        if push > 0 { cup = mix(start, edge, push) }
        if fall > 0 {
            cup = CGPoint(x: edge.x + 2 * CGFloat(fall), y: edge.y + 40 * CGFloat(fall * fall))
            tilt = 90 * CGFloat(fall)
        }
        if landed { cup = CGPoint(x: 178, y: 166); tilt = 90 } // on its side, open end in the puddle

        let startle = hold(t, 6, 6.7, edge: 0.1)
        p.lift += startle * 8
        p.eyes = max(p.eyes, startle * 1.3)
        p.earL -= startle * 12
        p.earR -= startle * 12
        let down = hold(t, 6.6, 8, edge: 0.3), innocent = hold(t, 8, 9.4, edge: 0.3)
        if t > 6.6 {
            p.look = CGPoint(x: down, y: down) // that's a mess
            p.eyes = 1 + innocent * 0.3
            p.headTilt = 8 * innocent
            p.mouth = down * 0.15
        }

        func steady(_ from: Double, _ to: Double) -> CGFloat { CGFloat(min(1, max(0, (t - from) / (to - from)))) }
        var walker = standing(t)
        // Coming back from the other side, as if it went round, it never has to turn and go thin
        walker.shift = t > 13.2 ? 240 * (1 - steady(13.2, 14.8)) : -240 * steady(9.8, 12)
        walk(&walker, t, 1)
        walker.eyes = 0.55 // nothing to see here
        walker.smile = 1
        walker.headTilt = -6
        p = CatPose.mix(p, walker, ramp(t, 9.2, 9.8) * (1 - ramp(t, 14.8, 15.5)))

        p.table = ramp(t, 0, 0.4) * (1 - ramp(t, 12.4, 13.2))
        p.cup = p.table
        p.cupAt = cup
        p.cupTilt = tilt
        p.spill = landed ? ramp(t, 6, 7) : 0
        p.splash = landed ? CGFloat(min(1, (t - 6) / 0.6)) : 0
        return p
    }

    /// Woken by a click: sits up cross, says "Don't touch me!", turns its nose up and lies back down.
    static func disturbed(_ t: Double) -> CatPose {
        let up = ramp(t, 0.1, 0.6), down = ramp(t, 3.7, 4.7)
        var cross = sitting(t)
        cross.brows = 0.85
        cross.frown = 1
        cross.eyes = 0.5
        cross.look = .zero
        cross.earL = 24
        cross.earR = 24
        let thump = pulse(t, every: 0.8, length: 0.3)
        cross.tail2 = CGPoint(x: 176, y: 170 - thump * 14)
        cross.tail3 = CGPoint(x: 196, y: 170 - thump * 26)
        cross.dontTouch = hold(t, 0.6, 3.5, edge: 0.2)
        let hmph = hold(t, 2.5, 3.8, edge: 0.3)
        cross.headTilt = -12 * hmph
        cross.head.x -= 6 * hmph
        cross.eyes = 0.5 * (1 - hmph)
        var p = CatPose.mix(sleeping(t), cross, up)
        p = CatPose.mix(p, sleeping(t), down)
        return p
    }

    // These end in a pose they hold for the last 0.4 seconds, so the next act can take over on time
    static let provokedLength = 5.2, fleeingLength = 2.4, returningLength = 5.2

    /// Clicked once too often: growls, claws at the screen with one paw and then the other, and turns its
    /// nose up. It starts and ends sitting calmly, to blend with whatever comes before and after.
    static func provoked(_ t: Double) -> CatPose {
        let mad = hold(t, 0, 4.8, edge: 0.25)
        var p = sitting(t)
        p.brows = 1
        p.frown = 1
        p.eyes = 0.75
        p.look = .zero
        p.earL = 34
        p.earR = 34
        p.vein = 1
        p.flush = 1
        p.head.x += CGFloat(sin(t * 38)) * 1.2 // shaking with rage
        let thump = pulse(t, every: 0.5, length: 0.3)
        p.tail2 = CGPoint(x: 176, y: 166 - thump * 16)
        p.tail3 = CGPoint(x: 196, y: 160 - thump * 30)

        let growl = hold(t, 0.15, 1.15, edge: 0.15)
        p.growl = growl
        p.mouth = max(growl, hold(t, 1.15, 2.7, edge: 0.15) * 0.6)

        // Each paw winds up, then rips down across to the other side
        func swipe(_ from: Double, _ left: Bool) -> (paw: CGPoint, claws: CGFloat, torn: CGFloat, slash: CGFloat) {
            let side: CGFloat = left ? -1 : 1
            let rest = left ? p.pawL : p.pawR
            let high = CGPoint(x: 100 + side * 58, y: 66), low = CGPoint(x: 100 - side * 16, y: 150)
            let wind = ramp(t, from, from + 0.3), rip = ramp(t, from + 0.35, from + 0.6), fade = ramp(t, from + 0.95, from + 1.5), back = ramp(t, from + 0.75, from + 1)
            return (mix(mix(mix(rest, high, wind), low, rip), rest, back), wind * (1 - back), rip, (rip > 0 ? 1 : 0) * (1 - fade))
        }
        let right = swipe(0.95, false), left = swipe(1.7, true)
        p.pawR = right.paw
        p.clawsR = right.claws
        p.tornR = right.torn
        p.slashR = right.slash
        p.pawL = left.paw
        p.clawsL = left.claws
        p.tornL = left.torn
        p.slashL = left.slash
        p.lean = 4 * (left.claws - right.claws)
        p.lift = 5 * max(left.claws, right.claws)

        let hmph = hold(t, 3, 4.7, edge: 0.3)
        p.headTilt = -13 * hmph
        p.head.x -= 6 * hmph
        p.eyes *= 1 - hmph
        return CatPose.mix(sitting(t), p, mad)
    }

    /// A flat-out run on all fours, in place.
    private static func running(_ t: Double) -> CatPose {
        var p = standing(t)
        let x = (t / 0.4).truncatingRemainder(dividingBy: 1), air = CGFloat(sin(x * .pi))
        p.lift = air * 16
        p.lean = CGFloat(cos(x * .pi)) * 9
        p.pawL = mix(p.pawL, CGPoint(x: 54, y: 162), air) // front legs reach forward
        p.pawR = mix(p.pawR, CGPoint(x: 66, y: 166), air)
        p.footL = mix(p.footL, CGPoint(x: 166, y: 166), air) // back legs kick out behind
        p.footR = mix(p.footR, CGPoint(x: 178, y: 162), air)
        return p
    }

    /// Has had enough: jumps up in alarm and bolts off to the left.
    static func fleeing(_ t: Double) -> CatPose {
        var alarmed = sitting(t)
        alarmed.lift = pulse(t, every: 10, length: 0.4) * 16
        var run = running(t)
        let gone = CGFloat(min(1, max(0, (t - 0.75) / 1.2)))
        run.shift = -240 * gone * gone // gathers speed
        var p = CatPose.mix(alarmed, run, ramp(t, 0.45, 0.75))
        p.eyes = 1.3
        p.earL = 30
        p.earR = 30
        p.brows = -0.7
        p.mouth = 0.4
        return p
    }

    /// Trots back in from the right, as if it went round, and sits down still a little sulky.
    static func returning(_ t: Double) -> CatPose {
        var trot = standing(t)
        trot.shift = 240 * (1 - CGFloat(min(1, t / 2.2)))
        walk(&trot, t, 1)
        trot.eyes = 0.6
        var sat = sitting(t)
        let sulk = 1 - ramp(t, 4, 4.7)
        sat.look = CGPoint(x: 0.9 * sulk, y: 0) // won't look at you yet
        sat.headTilt = -8 * sulk
        sat.eyes = min(sat.eyes, 1 - 0.4 * sulk)
        sat.frown = 0.6 * sulk
        sat.brows = 0.5 * sulk
        trot.frown = 0.6
        trot.brows = 0.5
        return CatPose.mix(trot, sat, ramp(t, 2.2, 2.8))
    }

    // MARK: Emotions

    /// Puts an emotion on the cat's face over whatever it is doing, by `w` from 0 to 1.
    static func feel(_ p: inout CatPose, _ emotion: Emotion, _ w: CGFloat, at t: Double) {
        func toward(_ k: WritableKeyPath<CatPose, CGFloat>, _ v: CGFloat) { p[keyPath: k] += (v - p[keyPath: k]) * w }
        p.smile *= 1 - w
        switch emotion {
        case .grumpy:
            toward(\.brows, 0.55)
            toward(\.frown, 1)
            p.eyes = min(p.eyes, 1 - 0.42 * w) // heavy lids
            p.earL += 12 * w
            p.earR += 12 * w
        case .bored:
            let yawn = pulse(t, every: 9, length: 1.8, offset: 4)
            toward(\.frown, 0.12) // flat
            p.eyes = min(p.eyes, 1 - (0.5 + 0.5 * yawn) * w)
            p.mouth = max(p.mouth, 0.8 * yawn * w)
            p.look = mix(p.look, CGPoint(x: 0.7, y: -0.5), w)
            p.headTilt += 9 * w
            p.earL += 16 * w
            p.earR += 10 * w
        case .sad:
            toward(\.brows, -1)
            toward(\.frown, 1)
            p.look = mix(p.look, CGPoint(x: 0, y: 0.7), w)
            p.earL += 34 * w // drooping
            p.earR += 34 * w
            p.head.y += 3 * w
            p.tear = w
            p.tearAge = CGFloat((t / 1.4).truncatingRemainder(dividingBy: 1))
        case .angry:
            toward(\.brows, 1)
            toward(\.frown, 1)
            p.earL += 28 * w
            p.earR += 28 * w
            p.vein = max(p.vein, w)
            p.flush = w
            p.head.x += CGFloat(sin(t * 38)) * 1.2 * w // shaking with rage
        }
    }

    // MARK: Grumpy

    /// Arms crossed, ears back, glaring, tail thumping: kept waiting far too long.
    static func glare(_ t: Double) -> CatPose {
        var p = sitting(t)
        p.brows = 1
        p.frown = 1
        p.eyes = 0.55
        p.look = .zero
        p.earL = 26 + wave(t, 1.7) * 3
        p.earR = 26 - wave(t, 1.7) * 3
        p.shoulderL = CGPoint(x: 82, y: 132)
        p.shoulderR = CGPoint(x: 118, y: 132)
        p.pawL = CGPoint(x: 114, y: 140) // arms crossed
        p.pawR = CGPoint(x: 86, y: 144)
        let thump = pulse(t, every: 0.9, length: 0.35)
        p.tail2 = CGPoint(x: 176, y: 170 - thump * 16)
        p.tail3 = CGPoint(x: 196, y: 170 - thump * 30)
        p.alert = 1
        p.vein = 1
        p.flush = 1
        p.head.x += CGFloat(sin(t * 38)) * 1.2 // shaking with rage
        let meow = pulse(t, every: 2.4, length: 0.9, offset: 1.4) // and shouting about it
        p.mouth = meow * 0.75
        p.head.y -= meow * 3
        p.meow = min(1, meow * 3)
        p.alert = 1 - p.meow
        return p
    }

    static func tapPaw(_ t: Double) -> CatPose {
        var p = glare(t)
        p.shoulderL = CGPoint(x: 78, y: 134)
        p.pawL = CGPoint(x: 72, y: 171 - max(0, wave(t, 0.4)) * 7) // tap, tap, tap
        p.pawR = CGPoint(x: 100, y: 146)
        p.headTilt = wave(t, 1.3) * 4
        p.look = CGPoint(x: 0, y: 0.2)
        return p
    }

    static func hmph(_ t: Double) -> CatPose {
        var p = glare(t)
        let away = hold(t, 0, 2.6, edge: 0.3)
        p.headTilt = -14 * away
        p.head.x -= 7 * away
        p.head.y -= 3 * away
        p.eyes = 1 - away // eyes shut, nose in the air
        p.lean = -2 * away
        return p
    }

    static func sideEye(_ t: Double) -> CatPose {
        var p = glare(t)
        p.headTilt = -10
        p.head.x -= 5
        p.eyes = 0.5
        p.look = CGPoint(x: 1, y: 0.1) // still watching you
        return p
    }

    /// Standing on all fours, side on, head at the left. `facing` turns it round.
    static func standing(_ t: Double) -> CatPose {
        var p = CatPose()
        let breath = wave(t, 3.2)
        p.bodyX = 112
        p.bodyW = 112
        p.bodyH = 54 + breath
        p.taper = 0.95
        p.belly = 0
        p.feet = 0
        p.bodyBottom = CatPose.ground - 24
        p.head = CGPoint(x: 74, y: 106 - breath)
        p.eyes = 1 - pulse(t, every: 3.7, length: 0.2, offset: 1)
        p.shoulderL = CGPoint(x: 80, y: 146)
        p.shoulderR = CGPoint(x: 94, y: 148)
        p.pawL = CGPoint(x: 76, y: 175)
        p.pawR = CGPoint(x: 96, y: 176)
        p.legs = 1
        p.tail0 = CGPoint(x: 162, y: 132)
        p.tail1 = CGPoint(x: 184, y: 122)
        p.tail2 = CGPoint(x: 192 + wave(t, 2.6) * 4, y: 92)
        p.tail3 = CGPoint(x: 178 + wave(t, 2.6, -0.12) * 8, y: 76)
        p.tailFront = 0
        return p
    }

    /// Zoomies: bounds back and forth on all fours, turning round each time, then sits down out of breath.
    static func zooming(_ t: Double) -> CatPose {
        let spots: [CGFloat] = [0, 4, -6, 4, -6, 4, -4, 0] // further and the whiskers leave the window
        let heights: [CGFloat] = [22, 28, 18, 30, 20, 26, 16]
        let start = 0.55, hop = 0.66
        let up = ramp(t, 0.1, 0.5), down = ramp(t, start + hop * 7, start + hop * 7 + 0.45)
        var p = standing(t)
        let i = min(heights.count - 1, max(0, Int((t - start) / hop)))
        let x = min(1, max(0, (t - start) / hop - Double(i)))
        let way: CGFloat = spots[i + 1] >= spots[i] ? 1 : -1 // 1 is to the right
        let before: CGFloat = i == 0 ? 1 : (spots[i] >= spots[i - 1] ? -1 : 1)
        p.facing = before + (-way - before) * ramp(x, 0, 0.2) // turns round while crouching
        if t >= start, t < start + hop * 7 {
            let crouch = x < 0.22 ? CGFloat(sin(x / 0.22 * .pi)) : x > 0.85 ? CGFloat(sin((x - 0.85) / 0.15 * .pi)) : 0
            let airX = min(1, max(0, (x - 0.22) / 0.63)), air = x > 0.22 && x < 0.85 ? CGFloat(sin(airX * .pi)) : 0
            p.shift = spots[i] + (spots[i + 1] - spots[i]) * ease((x - 0.22) / 0.63)
            p.lift = air * heights[i]
            p.stretch = 1 - crouch * 0.08 + air * 0.04 // a squash widens the cat, pushing its head out
            p.lean = p.facing * CGFloat(cos(airX * .pi)) * 12 * air // nose up, then nose down to land
            p.pawL = mix(p.pawL, CGPoint(x: 54, y: 162), air) // front legs reach forward
            p.pawR = mix(p.pawR, CGPoint(x: 66, y: 166), air)
            p.footL = mix(p.footL, CGPoint(x: 166, y: 166), air) // back legs kick out behind
            p.footR = mix(p.footR, CGPoint(x: 178, y: 162), air)
            p.tail2.y -= air * 10
        } else if t >= start {
            p.facing = 1
        }
        p.eyes = 1.3
        p.earL = -14
        p.earR = -14
        p.tail3.x += wave(t, 0.3) * 10
        // Sits down out of breath
        var sat = sitting(t)
        let puffed = hold(t, start + hop * 7 + 0.2, 7, edge: 0.25)
        sat.mouth = puffed * 0.28
        sat.tongue = puffed * (0.6 + 0.4 * abs(wave(t, 0.36)))
        sat.stretch += puffed * wave(t, 0.36) * 0.02
        sat.eyes = 1.15 - puffed * 0.45
        sat.earL = -6 * (1 - puffed)
        sat.earR = -6 * (1 - puffed)
        return CatPose.mix(CatPose.mix(sitting(t), p, up), sat, down)
    }

    static func lyingDown(_ t: Double) -> CatPose {
        let flop = ramp(t, 0.2, 1.1), sprawl = hold(t, 2.2, 6.2, edge: 0.7), chin = ramp(t, 6.6, 7.4)
        var p = CatPose.mix(sitting(t), lounging(t), flop)
        p.lift += pulse(max(0, t - 0.9), every: 10, length: 0.3) * 4 // flop!
        if sprawl > 0 { p = CatPose.mix(p, sprawling(t), sprawl) }
        // Chin on its paws, slow blinks
        p.head = mix(p.head, CGPoint(x: 58, y: 146), chin)
        p.headTilt = p.headTilt * (1 - chin) - 6 * chin
        p.eyes = min(p.eyes, 1 - chin * (0.5 + 0.5 * pulse(t, every: 1.6, length: 0.8)))
        p.smile = max(p.smile, chin)
        p.pawL = mix(p.pawL, CGPoint(x: 48, y: 172), chin)
        p.pawR = mix(p.pawR, CGPoint(x: 66, y: 173), chin)
        return p
    }

    /// Stretched out on its side: front paws forward, back legs out behind, head down, very content.
    static func sprawling(_ t: Double) -> CatPose {
        var p = lounging(t)
        p.bodyX = 124
        p.bodyW = 140
        p.bodyH = 54 + wave(t, Breath.length) * 3
        p.head = CGPoint(x: 62, y: 144)
        p.headTilt = -22 + wave(t, 3) * 2
        p.eyes = 0.45 - pulse(t, every: 2.4, length: 0.5, offset: 0.8) * 0.45
        p.smile = 1
        p.shoulderL = CGPoint(x: 78, y: 164)
        p.shoulderR = CGPoint(x: 90, y: 166)
        p.pawL = CGPoint(x: 30 + wave(t, 1.9) * 2, y: 172)
        p.pawR = CGPoint(x: 44, y: 175)
        p.legs = 1
        p.hipL = CGPoint(x: 156, y: 164)
        p.hipR = CGPoint(x: 166, y: 166)
        p.footL = CGPoint(x: 192, y: 173)
        p.footR = CGPoint(x: 202 + wave(t, 1.9, 0.3) * 2, y: 170)
        p.tail0 = CGPoint(x: 176, y: 142)
        p.tail1 = CGPoint(x: 196, y: 132)
        p.tail2 = CGPoint(x: 200, y: 110)
        p.tail3 = CGPoint(x: 192 + wave(t, 1.6) * 5, y: 96 - max(0, wave(t, 1.6)) * 6)
        p.tailFront = 0
        return p
    }
}

func += (a: inout CGPoint, b: CGPoint) { a = a + b }
