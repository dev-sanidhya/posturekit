#if canImport(Vision) && canImport(CoreVideo)
import Vision
import CoreVideo

/// Turns one camera frame into landmarks, in memory, on the device.
///
/// The frame is read and then dropped by the caller. Nothing here writes a file, draws the image,
/// or keeps a reference to the pixel buffer. Only `Landmarks` (a few numbers) leaves this function.
public enum PoseExtractor {
    public static func landmarks(from pixelBuffer: CVPixelBuffer) throws -> Landmarks? {
        let request = VNDetectHumanBodyPoseRequest()
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, options: [:])
        try handler.perform([request])
        guard let observation = request.results?.first else { return nil }

        func point(_ joint: VNHumanBodyPoseObservation.JointName) -> Point? {
            guard let p = try? observation.recognizedPoint(joint) else { return nil }
            return Point(x: Double(p.location.x), y: Double(p.location.y), confidence: Double(p.confidence))
        }
        return Landmarks(nose: point(.nose),
                         leftEar: point(.leftEar), rightEar: point(.rightEar),
                         leftShoulder: point(.leftShoulder), rightShoulder: point(.rightShoulder))
    }
}
#endif
