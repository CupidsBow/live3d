import Foundation
import simd
import Live3DCore

public struct CameraCalibration: Sendable, Equatable {
    public var focalLengthPixels: Float
    public var principalPoint: SIMD2<Float>
    public var imageSize: SIMD2<Float>
    public var ipdMeters: Float
    public var distanceBias: Float
    /// 若图像未镜像，可打开此项把 x 翻转。
    public var flipX: Bool

    public init(focalLengthPixels: Float,
                principalPoint: SIMD2<Float>,
                imageSize: SIMD2<Float>,
                ipdMeters: Float,
                distanceBias: Float,
                flipX: Bool) {
        self.focalLengthPixels = focalLengthPixels
        self.principalPoint = principalPoint
        self.imageSize = imageSize
        self.ipdMeters = ipdMeters
        self.distanceBias = distanceBias
        self.flipX = flipX
    }

    /// 由水平 FOV 和图像尺寸估算焦距（像素）。
    public static func make(fieldOfViewDegrees: Float,
                            imageWidth: Float,
                            imageHeight: Float,
                            ipdMeters: Float,
                            distanceBias: Float,
                            focalScale: Float = 1,
                            flipX: Bool = false) -> CameraCalibration {
        let hfov = max(fieldOfViewDegrees, 10) * .pi / 180
        let focal = (imageWidth / 2) / Float(tan(Double(hfov) / 2)) * focalScale
        return CameraCalibration(
            focalLengthPixels: focal,
            principalPoint: SIMD2<Float>(imageWidth / 2, imageHeight / 2),
            imageSize: SIMD2<Float>(imageWidth, imageHeight),
            ipdMeters: ipdMeters,
            distanceBias: distanceBias,
            flipX: flipX
        )
    }
}

/// 单目 IPD 测距 + 像素 → 相机坐标。
public struct EyePoseEstimator: Sendable {

    public init() {}

    public func estimate(_ observation: FaceObservation,
                         calibration: CameraCalibration) -> EyeSample? {
        var left = observation.leftPupil ?? observation.leftEye
        var right = observation.rightPupil ?? observation.rightEye

        if calibration.flipX {
            let width = calibration.imageSize.x
            left.x = width - left.x
            right.x = width - right.x
        }

        let midpoint = (left + right) * 0.5
        let pixelDistance = simd_distance(left, right)
        guard pixelDistance.isFinite, pixelDistance > 1 else { return nil }

        // 头部偏航会让双眼像素距离缩短，粗略补偿
        let yawCosine = max(abs(Float(cos(Double(observation.yaw)))), 0.30)
        let correctedDistance = pixelDistance / yawCosine

        let focal = max(calibration.focalLengthPixels, 1)
        let depth = focal * max(calibration.ipdMeters, 0.02) / correctedDistance
            + calibration.distanceBias
        guard depth.isFinite, depth > 0.05, depth < 2.0 else { return nil }

        let x = (midpoint.x - calibration.principalPoint.x) * depth / focal
        let y = -(midpoint.y - calibration.principalPoint.y) * depth / focal

        let state: EyeSample.TrackingState = observation.confidence >= 0.5
            ? .tracking
            : .lowConfidence

        return EyeSample(
            positionCamera: SIMD3<Float>(x, y, depth),
            confidence: observation.confidence,
            state: state,
            timestamp: observation.timestamp
        )
    }
}
