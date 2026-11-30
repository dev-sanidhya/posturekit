# PostureKit

The posture logic for a Mac menu bar posture app, written in Swift 6 as a small package. It turns body landmarks into posture issues and decides when a reminder is worth showing. It is built around one rule: **no picture is ever saved, sent or shown.**

## How the privacy rule is enforced

- `PoseExtractor` (the only code that touches the camera frame) runs Apple's Vision body pose request on the frame **in memory** and returns `Landmarks`: five points (nose, ears, shoulders), each with x, y and a confidence. The pixel buffer is read and then dropped by the caller. Nothing in the package writes a file, draws the image or keeps a reference to it.
- Everything after that (`PostureAnalyzer`, `NudgePolicy`) only ever sees `Landmarks`, a handful of numbers that cannot be turned back into a picture. There is no network code in the package.
- In an app, the matching pieces would be: no camera frame stored in a property, no `NSImage` or file output for frames, no networking entitlement for the posture path, and the sandbox camera entitlement as the only capability.

## What is in it

- `PostureAnalyzer`: shoulder tilt, head tilt, head drop and leaning towards the screen, measured relative to a baseline captured once while the user sits well. Distances are divided by shoulder width so sitting closer or further away does not matter. Low-confidence or missing landmarks give `.insufficient`, never "bad posture".
- `NudgePolicy`: a reminder fires only after bad posture lasts 20 seconds without a break, then at most once per 10 minutes, with snooze. A gap of more than 10 seconds (camera off, Mac asleep) forgets the streak. Unknown readings neither create nor break a streak. The caller passes the time in, so it is deterministic and fast to test.
- `PoseExtractor`: the Vision adapter (`VNDetectHumanBodyPoseRequest`).

## Checks

```
swift run PostureKitChecks
```

23 checks cover the analyzer (thresholds, tilt direction, distance independence, confidence, calibration with an outlier) and the nudge policy (sustain, reset, cooldown, snooze, gaps, unknown readings, which habit is reported). All 23 pass.

## Honest limits

- This is not a shipped app and I have not shipped a Mac app. It is the core logic, written to show how I would structure the work.
- `PoseExtractor` compiles but I have **not run it on a live camera**. The checks use synthetic landmarks, not real frames, so the thresholds are starting values, not tuned on real people.
- The checks run as a small executable because the machine I wrote this on only has the Command Line Tools, where Swift Testing and XCTest would not load. In a normal Xcode project I would move them to Swift Testing.
- Front-camera landmarks cannot see forward head posture directly, so head drop and leaning in are proxies.
- Not done: the menu bar UI (AppKit), settings, the reminder overlay, CPU and memory profiling with Instruments.
