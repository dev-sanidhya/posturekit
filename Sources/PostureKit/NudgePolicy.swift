import Foundation

public struct Nudge: Sendable, Equatable {
    public var habit: Habit
    public var at: TimeInterval

    public init(habit: Habit, at: TimeInterval) {
        self.habit = habit
        self.at = at
    }
}

/// Decides when to show a reminder. It never reads a clock itself: the caller passes the time in,
/// so behaviour is deterministic and quick to test.
public struct NudgePolicy: Sendable {
    /// Bad posture must last this long, without a break, before a nudge.
    public var sustainSeconds: TimeInterval = 20
    /// Minimum time between two nudges.
    public var cooldownSeconds: TimeInterval = 600
    /// If no sample arrives for this long (camera off, Mac asleep), the streak is forgotten.
    public var maxGapSeconds: TimeInterval = 10

    private var streakStart: [Habit: TimeInterval] = [:]
    private var lastSample: TimeInterval?
    private var lastNudge: TimeInterval?
    private var snoozedUntil: TimeInterval = -.infinity

    public init() {}

    public mutating func snooze(until time: TimeInterval) { snoozedUntil = max(snoozedUntil, time) }

    /// Feed one analysis result. `issues` is empty for good posture. Pass nil for an insufficient reading.
    public mutating func ingest(issues: Set<Habit>?, now: TimeInterval) -> Nudge? {
        defer { lastSample = now }

        if let last = lastSample, now - last > maxGapSeconds { streakStart.removeAll() }
        guard let issues else { return nil } // unknown is not bad: leave streaks as they are

        for habit in Habit.allCases where !issues.contains(habit) { streakStart[habit] = nil }
        for habit in issues where streakStart[habit] == nil { streakStart[habit] = now }

        guard now >= snoozedUntil else { return nil }
        if let n = lastNudge, now - n < cooldownSeconds { return nil }

        // The habit that has been bad the longest, ties broken by a fixed order so results are stable.
        let ready = issues
            .filter { now - (streakStart[$0] ?? now) >= sustainSeconds }
            .sorted { (streakStart[$0] ?? now, $0.rawValue) < (streakStart[$1] ?? now, $1.rawValue) }
        guard let habit = ready.first else { return nil }

        lastNudge = now
        streakStart.removeAll()
        return Nudge(habit: habit, at: now)
    }
}
