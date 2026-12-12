import Foundation
import Observation
import QuartzCore
import simd
import Live3DCore
import Live3DDevice
import Live3DEyeTracking
import Live3DRendering

@MainActor
@Observable
public final class InnerExperienceModel {
    public let frameStore: RenderFrameStore
    public let tracking: TrackingPipeline
    public let calibration: CalibrationStore

    public private(set) var trackingState: EyeSample.TrackingState = .lost
    public private(set) var fps: Double = 0
    public private(set) var hingeDegrees: Double = 180
    public private(set) var eyeText: String = "—"
    public private(set) var planText: String = "—"
    public private(set) var trackingText: String = "lost"
    public var showHUD = false

    private let hinge: HingeService
    private let motion: MotionService
    private var displayLink: CADisplayLink?
    private var displayLinkTarget: DisplayLinkTarget?
    private var lastProfile: CalibrationProfile?
    private var lastHUDPublish: CFTimeInterval = 0
    private var fpsFrameCount = 0
    private var fpsWindowStart: CFTimeInterval = 0

    public init(hinge: HingeService,
                motion: MotionService,
                calibration: CalibrationStore? = nil) {
        let calibration = calibration ?? CalibrationStore()
        self.hinge = hinge
        self.motion = motion
        self.calibration = calibration

        let profile = calibration.profile
        frameStore = RenderFrameStore(stageConfig: profile.stageConfig)
        tracking = TrackingPipeline(config: TrackingConfig(profile: profile),
                                    cameraUniqueID: profile.cameraUniqueID)

        let geometry = profile.geometry
        let initialEye = geometry.nominalEyeDevice(hingeAngle: .pi)
        let initialPlans = ViewportPlanner.plans(eyeDevice: initialEye,
                                                 hingeAngle: .pi,
                                                 geometry: geometry)
        frameStore.frame = RenderFrame(
            eyeDevice: initialEye,
            gravityDevice: SIMD3<Float>(0, -1, 0),
            hingeAngle: .pi,
            plans: initialPlans,
            floorFrame: geometry.panelFrame(.floor, hingeAngle: .pi),
            trackingState: .lost,
            isTracked: false,
            timestamp: CACurrentMediaTime()
        )

        tracking.onStatus = { [weak self] state in
            Task { @MainActor in
                self?.trackingState = state
            }
        }
    }

    public func start() {
        guard displayLink == nil else { return }
        motion.start()
        tracking.start()

        let target = DisplayLinkTarget { [weak self] link in
            MainActor.assumeIsolated {
                self?.tick(link)
            }
        }
        displayLinkTarget = target

        let link = CADisplayLink(target: target, selector: #selector(DisplayLinkTarget.tick(_:)))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        displayLink = link

        fpsWindowStart = link.timestamp
        lastHUDPublish = link.timestamp
    }

    public func stop() {
        displayLink?.invalidate()
        displayLink = nil
        displayLinkTarget = nil
        tracking.stop()
        motion.stop()
    }

    private func tick(_ link: CADisplayLink) {
        let profile = calibration.profile
        if profile != lastProfile {
            lastProfile = profile
            frameStore.stageConfig = profile.stageConfig
            tracking.update(from: profile)
        }

        let hingeAngle = hinge.reading?.clampedAngle ?? .pi
        let gravity = motion.sample?.gravity ?? SIMD3<Float>(0, -1, 0)
        let predictedEye = tracking.predicted(horizon: 1.0 / 60.0)
        let geometry = profile.geometry

        let eyeDevice: SIMD3<Float>
        if let predictedEye, predictedEye.state != .lost {
            eyeDevice = geometry.eyeInDevice(fromCamera: predictedEye.positionCamera,
                                             hingeAngle: hingeAngle)
        } else {
            eyeDevice = geometry.nominalEyeDevice(hingeAngle: hingeAngle)
        }

        let plans = ViewportPlanner.plans(eyeDevice: eyeDevice,
                                          hingeAngle: hingeAngle,
                                          geometry: geometry)

        let frame = RenderFrame(
            eyeDevice: eyeDevice,
            gravityDevice: gravity,
            hingeAngle: hingeAngle,
            plans: plans,
            floorFrame: geometry.panelFrame(.floor, hingeAngle: hingeAngle),
            trackingState: predictedEye?.state ?? .lost,
            isTracked: predictedEye?.state == .tracking,
            timestamp: link.timestamp
        )
        frameStore.frame = frame

        let newState = predictedEye?.state ?? .lost
        if trackingState != newState {
            trackingState = newState
        }

        fpsFrameCount += 1
        let elapsed = link.timestamp - fpsWindowStart
        if elapsed >= 0.5 {
            fps = Double(fpsFrameCount) / elapsed
            fpsFrameCount = 0
            fpsWindowStart = link.timestamp
        }

        if link.timestamp - lastHUDPublish >= 0.25 {
            lastHUDPublish = link.timestamp
            publishHUD(hingeAngle: hingeAngle, eyeDevice: eyeDevice, plans: plans)
        }
    }

    private func publishHUD(hingeAngle: Float,
                            eyeDevice: SIMD3<Float>,
                            plans: [ViewportPlan]) {
        hingeDegrees = Double(hingeAngle) * 180 / .pi
        eyeText = String(format: "(%.0f, %.0f, %.0f) mm",
                         Double(eyeDevice.x) * 1000, Double(eyeDevice.y) * 1000, Double(eyeDevice.z) * 1000)
        planText = plans.map { plan in
            if plan.isValid {
                return plan.panel.rawValue + " " + String(format: "%.0fmm", Double(plan.distance) * 1000)
            } else {
                return "\(plan.panel.rawValue) invalid"
            }
        }.joined(separator: "  ")
        trackingText = trackingState.rawValue
    }
}

private final class DisplayLinkTarget: NSObject {
    private let handler: (CADisplayLink) -> Void

    init(handler: @escaping (CADisplayLink) -> Void) {
        self.handler = handler
    }

    @objc func tick(_ link: CADisplayLink) {
        handler(link)
    }
}
