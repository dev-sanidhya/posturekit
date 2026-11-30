import Foundation

func run(_ name: String, _ body: () -> Void) {
    currentTest = name
    let before = failures.count
    body()
    print(failures.count == before ? "ok   \(name)" : "FAIL \(name)")
}

run("AnalyzerTests.testUprightHasNoIssues") { AnalyzerTests.testUprightHasNoIssues() }
run("AnalyzerTests.testTiltedShouldersAreFlagged") { AnalyzerTests.testTiltedShouldersAreFlagged() }
run("AnalyzerTests.testTiltDirectionDoesNotMatter") { AnalyzerTests.testTiltDirectionDoesNotMatter() }
run("AnalyzerTests.testSmallTiltIsTolerated") { AnalyzerTests.testSmallTiltIsTolerated() }
run("AnalyzerTests.testTiltedHeadIsFlagged") { AnalyzerTests.testTiltedHeadIsFlagged() }
run("AnalyzerTests.testDroppedHeadNeedsABaseline") { AnalyzerTests.testDroppedHeadNeedsABaseline() }
run("AnalyzerTests.testLeaningInIsFlagged") { AnalyzerTests.testLeaningInIsFlagged() }
run("AnalyzerTests.testSittingFurtherBackIsNotFlagged") { AnalyzerTests.testSittingFurtherBackIsNotFlagged() }
run("AnalyzerTests.testLowConfidenceIsInsufficientNotBad") { AnalyzerTests.testLowConfidenceIsInsufficientNotBad() }
run("AnalyzerTests.testMissingLandmarkIsInsufficient") { AnalyzerTests.testMissingLandmarkIsInsufficient() }
run("AnalyzerTests.testZeroWidthShouldersDoNotDivideByZero") { AnalyzerTests.testZeroWidthShouldersDoNotDivideByZero() }
run("AnalyzerTests.testCalibrationNeedsThreeSamples") { AnalyzerTests.testCalibrationNeedsThreeSamples() }
run("AnalyzerTests.testCalibrationIgnoresOneBadSample") { AnalyzerTests.testCalibrationIgnoresOneBadSample() }
run("AnalyzerTests.testCalibrationSkipsUnusableSamples") { AnalyzerTests.testCalibrationSkipsUnusableSamples() }
run("NudgeTests.testNoNudgeBeforeTheSustainTime") { NudgeTests.testNoNudgeBeforeTheSustainTime() }
run("NudgeTests.testNudgesAfterSustainedBadPosture") { NudgeTests.testNudgesAfterSustainedBadPosture() }
run("NudgeTests.testGoodPostureResetsTheStreak") { NudgeTests.testGoodPostureResetsTheStreak() }
run("NudgeTests.testCooldownStopsRepeatNudges") { NudgeTests.testCooldownStopsRepeatNudges() }
run("NudgeTests.testNudgesAgainAfterTheCooldown") { NudgeTests.testNudgesAgainAfterTheCooldown() }
run("NudgeTests.testSnoozeSilencesNudges") { NudgeTests.testSnoozeSilencesNudges() }
run("NudgeTests.testALongGapForgetsTheStreak") { NudgeTests.testALongGapForgetsTheStreak() }
run("NudgeTests.testUnknownReadingsDoNotBreakOrCreateStreaks") { NudgeTests.testUnknownReadingsDoNotBreakOrCreateStreaks() }
run("NudgeTests.testTheLongestRunningHabitIsReported") { NudgeTests.testTheLongestRunningHabitIsReported() }

print("\n\(23 - failures.count) of 23 checks passed")
exit(failures.isEmpty ? 0 : 1)
