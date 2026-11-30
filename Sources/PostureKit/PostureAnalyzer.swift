import Foundation

public enum Habit: String, Sendable, CaseIterable {
    case shouldersUneven
    case headTilted
    case headDropped
    case leaningIn
}

public enum Analysis: Sendable, Equatable {
    /// Not enough confident landmarks to say anything. Never treated as bad posture.
    case insufficient
    case measured(Metrics, issues: Set<Habit>)
}

public struct Config: Sendable {
    public var minConfidence: Double = 0.3
    public var maxShoulderTiltDegrees: Double = 6
    public var maxHeadTiltDegrees: Double = 10
    /// A head height below this fraction of the calibrated value counts as dropped.
    public var headDropFraction: Double = 0.8
    /// A shoulder width above this multiple of the calibrated value counts as leaning in.
    public var leanInFactor: Double = 1.2

    public init() {}
}

/// Good posture as seen by this camera, captured once while the user sits well.
public struct Baseline: Sendable, Equatable {
    public var headHeightRatio: Double
    public var shoulderWidth: Double

    public init(headHeightRatio: Double, shoulderWidth: Double) {
        self.headHeightRatio = headHeightRatio
        self.shoulderWidth = shoulderWidth
    }
}

public enum PostureAnalyzer {
    /// Turn landmarks into metrics. Returns nil if a needed landmark is missing or below the confidence floor.
    public static func metrics(from l: Landmarks, minConfidence: Double = 0.3) -> Metrics? {
        guard let ls = l.leftShoulder, let rs = l.rightShoulder,
              let le = l.leftEar, let re = l.rightEar, let nose = l.nose,
              [ls, rs, le, re, nose].allSatisfy({ $0.confidence >= minConfidence }) else { return nil }

        let width = hypot(ls.x - rs.x, ls.y - rs.y)
        guard width > 0.0001 else { return nil }

        let shoulderTilt = tilt(from: ls, to: rs)
        let headTilt = tilt(from: le, to: re)
        let midY = (ls.y + rs.y) / 2
        return Metrics(shoulderTiltDegrees: shoulderTilt,
                       headTiltDegrees: headTilt,
                       headHeightRatio: (nose.y - midY) / width,
                       shoulderWidth: width)
    }

    /// Angle of the line between two points relative to horizontal, folded so left and right order does not matter.
    static func tilt(from a: Point, to b: Point) -> Double {
        var degrees = atan2(b.y - a.y, b.x - a.x) * 180 / .pi
        if degrees > 90 { degrees -= 180 }
        if degrees < -90 { degrees += 180 }
        return degrees
    }

    /// Build a baseline from several good-posture samples. Needs at least three usable samples.
    public static func calibrate(_ samples: [Landmarks], minConfidence: Double = 0.3) -> Baseline? {
        let ms = samples.compactMap { metrics(from: $0, minConfidence: minConfidence) }
        guard ms.count >= 3 else { return nil }
        let heads = ms.map(\.headHeightRatio).sorted()
        let widths = ms.map(\.shoulderWidth).sorted()
        // The median ignores a stray bad sample.
        return Baseline(headHeightRatio: heads[heads.count / 2], shoulderWidth: widths[widths.count / 2])
    }

    public static func analyze(_ l: Landmarks, baseline: Baseline?, config: Config = Config()) -> Analysis {
        guard let m = metrics(from: l, minConfidence: config.minConfidence) else { return .insufficient }
        var issues = Set<Habit>()
        if abs(m.shoulderTiltDegrees) > config.maxShoulderTiltDegrees { issues.insert(.shouldersUneven) }
        if abs(m.headTiltDegrees) > config.maxHeadTiltDegrees { issues.insert(.headTilted) }
        if let b = baseline {
            if b.headHeightRatio > 0, m.headHeightRatio < b.headHeightRatio * config.headDropFraction { issues.insert(.headDropped) }
            if b.shoulderWidth > 0, m.shoulderWidth > b.shoulderWidth * config.leanInFactor { issues.insert(.leaningIn) }
        }
        return .measured(m, issues: issues)
    }
}
