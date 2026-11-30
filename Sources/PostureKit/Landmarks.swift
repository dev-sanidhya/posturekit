import Foundation

/// A single body landmark. Coordinates are normalised (0...1) with the origin at the bottom left,
/// the same convention Apple's Vision framework uses.
public struct Point: Sendable, Equatable {
    public var x: Double
    public var y: Double
    public var confidence: Double

    public init(x: Double, y: Double, confidence: Double = 1) {
        self.x = x
        self.y = y
        self.confidence = confidence
    }
}

/// The only thing that ever leaves the camera step: a handful of numbers.
/// No pixels, no image, nothing that could be saved or sent as a picture of the user.
public struct Landmarks: Sendable, Equatable {
    public var nose: Point?
    public var leftEar: Point?
    public var rightEar: Point?
    public var leftShoulder: Point?
    public var rightShoulder: Point?

    public init(nose: Point? = nil, leftEar: Point? = nil, rightEar: Point? = nil,
                leftShoulder: Point? = nil, rightShoulder: Point? = nil) {
        self.nose = nose
        self.leftEar = leftEar
        self.rightEar = rightEar
        self.leftShoulder = leftShoulder
        self.rightShoulder = rightShoulder
    }
}

/// Measurements derived from one set of landmarks, independent of how far the user sits from the camera.
public struct Metrics: Sendable, Equatable {
    /// Tilt of the line between the shoulders, in degrees. 0 means level.
    public var shoulderTiltDegrees: Double
    /// Tilt of the line between the ears, in degrees. 0 means level.
    public var headTiltDegrees: Double
    /// Vertical distance from the shoulder midpoint up to the nose, divided by shoulder width.
    /// Gets smaller when the head drops towards the chest.
    public var headHeightRatio: Double
    /// Shoulder width in the frame. Gets larger when the user leans towards the screen.
    public var shoulderWidth: Double

    public init(shoulderTiltDegrees: Double, headTiltDegrees: Double, headHeightRatio: Double, shoulderWidth: Double) {
        self.shoulderTiltDegrees = shoulderTiltDegrees
        self.headTiltDegrees = headTiltDegrees
        self.headHeightRatio = headHeightRatio
        self.shoulderWidth = shoulderWidth
    }
}
