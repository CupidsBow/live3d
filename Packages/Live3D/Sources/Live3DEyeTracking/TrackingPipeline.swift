import Foundation
import Observation
import QuartzCore
import Live3DCore

public struct TrackingConfig: Sendable, Equatable {
    public var ipdMeters: Float
    public var distanceBias: Float
    public var focalScale: Float
    public var flipX: Bool
    public var cameraRotationAngle: Float
    public var cameraMirrored: Bool

    public init(ipdMeters: Float = 0.063,
                distanceBias: Float = 0,
                focalScale: Float = 1,
                flipX: Bool = false,
                cameraRotationAngle: Float = 90,
                cameraMirrored: Bool = true) {
        self.ipdMeters = ipdMeters
        self.distanceBias = distanceBias
        self.focalScale = focalScale
        self.flipX = flipX
        self.cameraRotationAngle = cameraRotationAngle
        self.cameraMirrored = cameraMirrored
    }

    public static let `default` = TrackingConfig()

    public init(profile: CalibrationProfile) {
        self.init(ipdMeters: profile.ipdMeters,
                  distanceBias: profile.distanceBias,
                  focalScale: profile.focalScale,
                  flipX: profile.cameraFlipX,
                  cameraRotationAngle: profile.cameraRotationAngle,
                  cameraMirrored: profile.cameraMirrored)
    }
}

/// 相机 → Vision → 眼位 → 平滑，输出最新的 EyeSample。
@MainActor
@Observable
public final class TrackingPipeline: EyeTrackingProviding {
    public private(set) var latest: EyeSample?
    public private(set) var isRunning = false
    public private(set) var lastError: String?

    public var onStatus: ((EyeSample.TrackingState) -> Void)?

    private let camera: CameraService
    private let vision = VisionFaceTracker()
    private let estimator = EyePoseEstimator()
    private let smoother = EyeSmoother()

    private var config: TrackingConfig
    private var lastFaceHostTime: TimeInterval = 0
    private var startTask: Task<Void, Never>?

    public init(config: TrackingConfig = .default,
                cameraUniqueID: String? = nil) {
        self.config = config
        self.camera = CameraService(preferredUniqueID: cameraUniqueID)
        self.camera.rotationAngle = CGFloat(config.cameraRotationAngle)
        self.camera.mirrored = config.cameraMirrored

        let vision = self.vision
        camera.onFrame = { frame in
            vision.process(frame: frame)
        }
        vision.onObservation = { [weak self] observation in
            Task { @MainActor in
                self?.receive(observation)
            }
        }
    }

    public func start() {
        guard !isRunning else { return }
        startTask = Task { [weak self] in
            guard let self else { return }
            do {
                try await self.camera.start()
                self.isRunning = true
                self.lastError = nil
            } catch {
                self.lastError = String(describing: error)
                self.publishLost()
            }
        }
    }

    public func stop() {
        startTask?.cancel()
        startTask = nil
        camera.stop()
        isRunning = false
        smoother.reset()
        latest = nil
    }

    public func update(config: TrackingConfig) {
        self.config = config
    }

    public func update(from profile: CalibrationProfile) {
        update(config: TrackingConfig(profile: profile))
    }

    /// 带延迟补偿的预测眼位。
    public func predicted(horizon: TimeInterval = 1.0 / 60.0) -> EyeSample? {
        guard let latest else { return nil }
        return smoother.predicted(latest, horizon: horizon)
    }

    // MARK: - Main actor handling

    private func receive(_ observation: FaceObservation?) {
        guard isRunning else { return }
        guard let observation else {
            handleLoss()
            return
        }

        let calibration = CameraCalibration.make(
            fieldOfViewDegrees: observation.fieldOfViewDegrees,
            imageWidth: observation.imageSize.x,
            imageHeight: observation.imageSize.y,
            ipdMeters: config.ipdMeters,
            distanceBias: config.distanceBias,
            focalScale: config.focalScale,
            flipX: config.flipX
        )

        guard let raw = estimator.estimate(observation, calibration: calibration) else {
            handleLoss()
            return
        }

        lastFaceHostTime = CACurrentMediaTime()
        let previousState = latest?.state
        let smoothed = smoother.process(raw)
        latest = smoothed
        if previousState != smoothed.state {
            onStatus?(smoothed.state)
        }
    }

    private func handleLoss() {
        let now = CACurrentMediaTime()
        guard now - lastFaceHostTime > 0.25 else { return }
        publishLost()
    }

    private func publishLost() {
        guard latest?.state != .lost else { return }
        smoother.reset()
        latest = EyeSample.lost(timestamp: CACurrentMediaTime())
        onStatus?(.lost)
    }
}
