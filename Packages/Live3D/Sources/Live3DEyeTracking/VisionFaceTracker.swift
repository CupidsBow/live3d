import Foundation
import Vision
import CoreVideo
import simd
import Live3DCore

/// 一帧人脸观测结果。坐标：像素，原点左上角。
public struct FaceObservation: Sendable {
    public var leftEye: SIMD2<Float>
    public var rightEye: SIMD2<Float>
    public var leftPupil: SIMD2<Float>?
    public var rightPupil: SIMD2<Float>?
    /// 归一化人脸框，Vision 坐标（原点左下）。
    public var boundingBox: UnitRect
    public var yaw: Float
    public var roll: Float
    public var confidence: Float
    public var imageSize: SIMD2<Float>
    public var fieldOfViewDegrees: Float
    public var timestamp: TimeInterval

    public init(leftEye: SIMD2<Float>,
                rightEye: SIMD2<Float>,
                leftPupil: SIMD2<Float>?,
                rightPupil: SIMD2<Float>?,
                boundingBox: UnitRect,
                yaw: Float,
                roll: Float,
                confidence: Float,
                imageSize: SIMD2<Float>,
                fieldOfViewDegrees: Float,
                timestamp: TimeInterval) {
        self.leftEye = leftEye
        self.rightEye = rightEye
        self.leftPupil = leftPupil
        self.rightPupil = rightPupil
        self.boundingBox = boundingBox
        self.yaw = yaw
        self.roll = roll
        self.confidence = confidence
        self.imageSize = imageSize
        self.fieldOfViewDegrees = fieldOfViewDegrees
        self.timestamp = timestamp
    }
}

/// 用 Vision 检测最大的人脸，并提取双眼/瞳孔。
/// 所有回调都在内部串行队列上，调用方负责切回主线程。
public final class VisionFaceTracker: @unchecked Sendable {
    public var onObservation: ((FaceObservation?) -> Void)?

    private let queue = DispatchQueue(label: "live3d.vision")
    private let sequenceHandler = VNSequenceRequestHandler()
    private let request = VNDetectFaceLandmarksRequest()

    public init() {}

    public func process(frame: CameraFrame) {
        queue.async { [weak self] in
            guard let self else { return }
            do {
                try self.sequenceHandler.perform([self.request],
                                                 on: frame.pixelBuffer,
                                                 orientation: frame.orientation)
                let faces = (self.request.results ?? []).sorted {
                    Self.area($0.boundingBox) > Self.area($1.boundingBox)
                }
                guard let face = faces.first else {
                    self.onObservation?(nil)
                    return
                }
                self.onObservation?(Self.makeObservation(face, frame: frame))
            } catch {
                self.onObservation?(nil)
            }
        }
    }

    private static func makeObservation(_ face: VNFaceObservation,
                                        frame: CameraFrame) -> FaceObservation? {
        let box = face.boundingBox
        let size = CGSize(width: CGFloat(frame.width), height: CGFloat(frame.height))
        let imageSize = SIMD2<Float>(Float(frame.width), Float(frame.height))

        guard let leftEye = regionCenter(face.landmarks?.leftEye, box: box, imageSize: size),
              let rightEye = regionCenter(face.landmarks?.rightEye, box: box, imageSize: size) else {
            return nil
        }

        let leftPupil = regionCenter(face.landmarks?.leftPupil, box: box, imageSize: size)
        let rightPupil = regionCenter(face.landmarks?.rightPupil, box: box, imageSize: size)

        return FaceObservation(
            leftEye: leftEye,
            rightEye: rightEye,
            leftPupil: leftPupil,
            rightPupil: rightPupil,
            boundingBox: UnitRect(x: Float(box.origin.x),
                                  y: Float(box.origin.y),
                                  width: Float(box.size.width),
                                  height: Float(box.size.height)),
            yaw: face.yaw?.floatValue ?? 0,
            roll: face.roll?.floatValue ?? 0,
            confidence: face.confidence,
            imageSize: imageSize,
            fieldOfViewDegrees: frame.fieldOfViewDegrees,
            timestamp: frame.timestamp
        )
    }

    /// landmark 的 normalizedPoints 相对人脸框；转换为图像像素（左上角原点）。
    private static func regionCenter(_ region: VNFaceLandmarkRegion2D?,
                                     box: CGRect,
                                     imageSize: CGSize) -> SIMD2<Float>? {
        guard let region, !region.normalizedPoints.isEmpty else { return nil }

        var sumX: CGFloat = 0
        var sumY: CGFloat = 0
        for point in region.normalizedPoints {
            sumX += point.x
            sumY += point.y
        }
        let count = CGFloat(region.normalizedPoints.count)
        let nx = box.origin.x + (sumX / count) * box.size.width
        let ny = box.origin.y + (sumY / count) * box.size.height

        let px = nx * imageSize.width
        let py = (1 - ny) * imageSize.height
        return SIMD2<Float>(Float(px), Float(py))
    }

    private static func area(_ rect: CGRect) -> CGFloat {
        rect.width * rect.height
    }
}
