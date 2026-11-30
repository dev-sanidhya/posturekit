import Foundation

nonisolated(unsafe) var failures: [String] = []
nonisolated(unsafe) var currentTest = ""
func XCTAssertTrue(_ e: @autoclosure () -> Bool, _ line: UInt = #line) { if !e() { failures.append("\(currentTest) (line \(line))") } }
func XCTFail(_ msg: String, _ line: UInt = #line) { failures.append("\(currentTest): \(msg) (line \(line))") }

import PostureKit

/// A person facing the camera, sitting well: level shoulders and ears, head well above the shoulders.
private func upright(scale: Double = 1, headDrop: Double = 0, shoulderTilt: Double = 0, earTilt: Double = 0, confidence: Double = 1) -> Landmarks {
    let cx = 0.5
    let halfW = 0.15 * scale
    let shoulderY = 0.4
    let dy = tan(shoulderTilt * .pi / 180) * halfW
    let ey = tan(earTilt * .pi / 180) * 0.05 * scale
    let noseY = shoulderY + 0.25 * scale - headDrop * scale
    return Landmarks(
        nose: Point(x: cx, y: noseY, confidence: confidence),
        leftEar: Point(x: cx - 0.05 * scale, y: noseY + 0.02 - ey, confidence: confidence),
        rightEar: Point(x: cx + 0.05 * scale, y: noseY + 0.02 + ey, confidence: confidence),
        leftShoulder: Point(x: cx - halfW, y: shoulderY - dy, confidence: confidence),
        rightShoulder: Point(x: cx + halfW, y: shoulderY + dy, confidence: confidence))
}

private func baseline() -> Baseline {
    PostureAnalyzer.calibrate([upright(), upright(), upright()])!
}

enum AnalyzerTests {
    static func testUprightHasNoIssues() {
        guard case let .measured(_, issues) = PostureAnalyzer.analyze(upright(), baseline: baseline()) else { XCTFail("expected a measurement"); return }
        XCTAssertTrue(issues.isEmpty)
    }

    static func testTiltedShouldersAreFlagged() {
        guard case let .measured(m, issues) = PostureAnalyzer.analyze(upright(shoulderTilt: 9), baseline: baseline()) else { XCTFail("expected a measurement"); return }
        XCTAssertTrue(issues == [.shouldersUneven])
        XCTAssertTrue(abs(m.shoulderTiltDegrees - 9) < 0.01)
    }

    static func testTiltDirectionDoesNotMatter() {
        guard case let .measured(_, issues) = PostureAnalyzer.analyze(upright(shoulderTilt: -9), baseline: baseline()) else { XCTFail("expected a measurement"); return }
        XCTAssertTrue(issues.contains(.shouldersUneven))
    }

    static func testSmallTiltIsTolerated() {
        guard case let .measured(_, issues) = PostureAnalyzer.analyze(upright(shoulderTilt: 4, earTilt: 6), baseline: baseline()) else { XCTFail("expected a measurement"); return }
        XCTAssertTrue(issues.isEmpty)
    }

    static func testTiltedHeadIsFlagged() {
        guard case let .measured(_, issues) = PostureAnalyzer.analyze(upright(earTilt: 15), baseline: baseline()) else { XCTFail("expected a measurement"); return }
        XCTAssertTrue(issues == [.headTilted])
    }

    static func testDroppedHeadNeedsABaseline() {
        let dropped = upright(headDrop: 0.12)
        guard case let .measured(_, withBase) = PostureAnalyzer.analyze(dropped, baseline: baseline()) else { XCTFail("expected a measurement"); return }
        XCTAssertTrue(withBase.contains(.headDropped))
        guard case let .measured(_, withoutBase) = PostureAnalyzer.analyze(dropped, baseline: nil) else { XCTFail("expected a measurement"); return }
        XCTAssertTrue(!withoutBase.contains(.headDropped))
    }

    static func testLeaningInIsFlagged() {
        guard case let .measured(_, issues) = PostureAnalyzer.analyze(upright(scale: 1.35), baseline: baseline()) else { XCTFail("expected a measurement"); return }
        XCTAssertTrue(issues.contains(.leaningIn))
    }

    static func testSittingFurtherBackIsNotFlagged() {
        guard case let .measured(_, issues) = PostureAnalyzer.analyze(upright(scale: 0.8), baseline: baseline()) else { XCTFail("expected a measurement"); return }
        XCTAssertTrue(!issues.contains(.leaningIn))
        XCTAssertTrue(!issues.contains(.headDropped))
    }

    static func testLowConfidenceIsInsufficientNotBad() {
        XCTAssertTrue(PostureAnalyzer.analyze(upright(confidence: 0.1), baseline: baseline()) == .insufficient)
    }

    static func testMissingLandmarkIsInsufficient() {
        var l = upright(); l.leftEar = nil
        XCTAssertTrue(PostureAnalyzer.analyze(l, baseline: baseline()) == .insufficient)
    }

    static func testZeroWidthShouldersDoNotDivideByZero() {
        var l = upright()
        l.rightShoulder = l.leftShoulder
        XCTAssertTrue(PostureAnalyzer.metrics(from: l) == nil)
    }

    static func testCalibrationNeedsThreeSamples() {
        XCTAssertTrue(PostureAnalyzer.calibrate([upright(), upright()]) == nil)
    }

    static func testCalibrationIgnoresOneBadSample() {
        let b = PostureAnalyzer.calibrate([upright(), upright(), upright(scale: 1.6), upright()])!
        let good = PostureAnalyzer.calibrate([upright(), upright(), upright()])!
        XCTAssertTrue(abs(b.shoulderWidth - good.shoulderWidth) < 0.0001)
    }

    static func testCalibrationSkipsUnusableSamples() {
        XCTAssertTrue(PostureAnalyzer.calibrate([upright(), upright(confidence: 0.1), upright(confidence: 0.1)]) == nil)
    }
}

/// Feed one reading every 2 seconds, like the real sampler, and collect every nudge that fires.
private func feed(_ p: inout NudgePolicy, _ issues: Set<Habit>?, from: Double, to: Double) -> [Nudge] {
    var out: [Nudge] = []
    var t = from
    while t <= to {
        if let n = p.ingest(issues: issues, now: t) { out.append(n) }
        t += 2
    }
    return out
}

enum NudgeTests {
    static func testNoNudgeBeforeTheSustainTime() {
        var p = NudgePolicy()
        XCTAssertTrue(feed(&p, [.headDropped], from: 0, to: 18).isEmpty)
    }

    static func testNudgesAfterSustainedBadPosture() {
        var p = NudgePolicy()
        let n = feed(&p, [.headDropped], from: 0, to: 20)
        XCTAssertTrue(n == [Nudge(habit: .headDropped, at: 20)])
    }

    static func testGoodPostureResetsTheStreak() {
        var p = NudgePolicy()
        XCTAssertTrue(feed(&p, [.headDropped], from: 0, to: 10).isEmpty)
        XCTAssertTrue(feed(&p, [], from: 12, to: 14).isEmpty)
        XCTAssertTrue(feed(&p, [.headDropped], from: 16, to: 34).isEmpty) // only 18 s since the reset
        XCTAssertTrue(feed(&p, [.headDropped], from: 36, to: 36).count == 1)
    }

    static func testCooldownStopsRepeatNudges() {
        var p = NudgePolicy()
        XCTAssertTrue(feed(&p, [.headDropped], from: 0, to: 20).count == 1)
        XCTAssertTrue(feed(&p, [.headDropped], from: 22, to: 500).isEmpty)
    }

    static func testNudgesAgainAfterTheCooldown() {
        var p = NudgePolicy()
        XCTAssertTrue(feed(&p, [.headDropped], from: 0, to: 20).count == 1)
        let later = feed(&p, [.headDropped], from: 22, to: 700)
        XCTAssertTrue(later.count == 1)
        XCTAssertTrue((later.first?.at ?? 0) >= 620)
    }

    static func testSnoozeSilencesNudges() {
        var p = NudgePolicy()
        p.snooze(until: 100)
        XCTAssertTrue(feed(&p, [.headDropped], from: 0, to: 98).isEmpty)
        let after = feed(&p, [.headDropped], from: 100, to: 140)
        XCTAssertTrue(after.count == 1)
    }

    static func testALongGapForgetsTheStreak() {
        var p = NudgePolicy()
        XCTAssertTrue(feed(&p, [.headDropped], from: 0, to: 14).isEmpty)
        // Camera off for 40 s: the 14 s already counted must not carry over.
        XCTAssertTrue(feed(&p, [.headDropped], from: 54, to: 72).isEmpty)
        XCTAssertTrue(feed(&p, [.headDropped], from: 74, to: 74).count == 1)
    }

    static func testUnknownReadingsDoNotBreakOrCreateStreaks() {
        var p = NudgePolicy()
        XCTAssertTrue(feed(&p, [.headDropped], from: 0, to: 8).isEmpty)
        XCTAssertTrue(feed(&p, nil, from: 10, to: 14).isEmpty)       // unknown keeps the streak alive
        XCTAssertTrue(feed(&p, [.headDropped], from: 16, to: 20).count == 1)
        var q = NudgePolicy()
        XCTAssertTrue(feed(&q, nil, from: 0, to: 200).isEmpty)       // unknown alone never nudges
    }

    static func testTheLongestRunningHabitIsReported() {
        var p = NudgePolicy()
        XCTAssertTrue(feed(&p, [.headTilted], from: 0, to: 4).isEmpty)
        let n = feed(&p, [.headTilted, .leaningIn], from: 6, to: 30)
        XCTAssertTrue(n.count == 1)
        XCTAssertTrue(n.first?.habit == .headTilted)
    }
}
