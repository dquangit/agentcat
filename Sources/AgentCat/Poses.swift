import AgentCatCore
import Foundation

/// Something the cat can act out.
enum Act: Equatable {
    case mood(Mood)
    case idle(IdleAction)
}

/// Each act is a function of the seconds since it began.
enum Poses {
    static func pose(for act: Act, at t: Double) -> CatPose {
        switch act {
        case .mood(.sleeping): sleeping(t)
        case .mood(.thinking): thinking(t)
        case .mood(.coding): coding(t)
        case .mood(.testing): testing(t)
        default: sitting(t)
        }
    }

    // MARK: Building blocks

    static func wave(_ t: Double, _ period: Double, _ phase: Double = 0) -> CGFloat {
        CGFloat(sin((t / period + phase) * 2 * .pi))
    }

    /// 0 most of the time, rising to 1 and back for `length` seconds in every `period`.
    static func pulse(_ t: Double, every period: Double, length: Double, offset: Double = 0) -> CGFloat {
        let x = (t + offset).truncatingRemainder(dividingBy: period)
        return x < length ? CGFloat(sin(x / length * .pi)) : 0
    }

    static func sitting(_ t: Double) -> CatPose {
        var p = CatPose()
        let breath = wave(t, 3.2)
        p.bodyH += breath * 1.2
        p.head.y -= breath * 1.2
        p.eyes = 1 - pulse(t, every: 3.7, length: 0.2, offset: 1)
        p.earR = pulse(t, every: 5.3, length: 0.25) * 14
        p.tail2.x += wave(t, 2.6) * 8
        p.tail3.x += wave(t, 2.6, -0.12) * 14
        return p
    }

    // MARK: Moods

    static func sleeping(_ t: Double) -> CatPose {
        var p = CatPose()
        let breath = wave(t, 4.2)
        p.bodyX = 112
        p.bodyW = 134 + breath * 1.5
        p.bodyH = 66 + breath * 3
        p.taper = 0.95
        p.belly = 0
        p.feet = 0
        p.head = CGPoint(x: 66, y: 143 - breath * 1.2)
        p.headTilt = -9
        p.eyes = 0
        p.earL = 6
        p.earR = 6 + pulse(t, every: 6.1, length: 0.3) * 16
        p.shoulderL = CGPoint(x: 70, y: 170)
        p.shoulderR = CGPoint(x: 92, y: 170)
        p.pawL = CGPoint(x: 62, y: 172)
        p.pawR = CGPoint(x: 84, y: 172)
        p.tail0 = CGPoint(x: 172, y: 154)
        p.tail1 = CGPoint(x: 182, y: 180)
        p.tail2 = CGPoint(x: 140, y: 174)
        p.tail3 = CGPoint(x: 108, y: 168 + pulse(t, every: 7.7, length: 0.7) * -7)
        p.tailFront = 1
        p.zzz = 1
        return p
    }

    static func thinking(_ t: Double) -> CatPose {
        var p = sitting(t)
        p.headTilt = 6 + wave(t, 5) * 3
        p.look = CGPoint(x: 0.7 + wave(t, 5) * 0.3, y: -0.8)
        p.pawR = CGPoint(x: 112, y: 117 + pulse(t, every: 1.6, length: 0.5) * 3) // tapping its chin
        p.shoulderR = CGPoint(x: 124, y: 136)
        p.tail2.x += wave(t, 1.8) * 10
        p.tail3.x += wave(t, 1.8, -0.15) * 16
        p.thought = 1
        return p
    }

    static func coding(_ t: Double) -> CatPose {
        var p = sitting(t)
        // Bursts of typing with short pauses to look up
        let pause = min(1, pulse(t, every: 5, length: 1.1, offset: 1.2) * 3)
        let typing = 1 - pause
        p.head.y += 4 - pause * 4 + abs(wave(t, 0.36)) * 1.2 * typing
        p.headTilt = wave(t, 2.9) * 2
        p.look = CGPoint(x: wave(t, 1.7) * 0.5, y: 0.9 - pause * 0.9)
        p.shoulderL = CGPoint(x: 72, y: 138)
        p.shoulderR = CGPoint(x: 128, y: 138)
        p.pawL = CGPoint(x: 84, y: 137 - max(0, wave(t, 0.26)) * 8 * typing)
        p.pawR = CGPoint(x: 116, y: 137 - max(0, wave(t, 0.26, 0.5)) * 8 * typing)
        p.laptop = 1
        return p
    }

    static func testing(_ t: Double) -> CatPose {
        var p = sitting(t)
        p.headTilt = 8 + wave(t, 3) * 2
        p.head.x += 4
        p.look = CGPoint(x: 1, y: 0.5)
        p.shoulderR = CGPoint(x: 124, y: 132)
        p.pawR = CGPoint(x: 147 + wave(t, 0.9) * 2, y: 150)
        p.tail0.x = 72; p.tail1 = CGPoint(x: 30, y: 178) // tail on the free side
        p.tail2 = CGPoint(x: 22 + wave(t, 2.2) * 6, y: 142)
        p.tail3 = CGPoint(x: 40 + wave(t, 2.2, -0.12) * 10, y: 120)
        p.flask = 1
        p.goggles = 1
        return p
    }
}
