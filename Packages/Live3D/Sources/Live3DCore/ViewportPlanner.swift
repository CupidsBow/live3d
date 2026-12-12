import Foundation
import simd

/// 单个半屏的渲染计划。每个 RealityView 读取自己那一个。
public struct ViewportPlan: Sendable, Equatable {
    public var panel: PanelID
    public var isValid: Bool
    public var eyeInPanel: SIMD3<Float>
    public var distance: Float
    /// 相机在设备坐标系中的位姿：位置 = 眼睛；朝向 = 半屏的 right/up/normal。
    public var cameraTransform: RigidTransform
    public var projectionMatrix: simd_float4x4
    public var tangents: OffAxisProjection.Tangents?
    /// 该半屏在整块内屏中的归一化矩形。
    public var normalizedRect: UnitRect

    public init(panel: PanelID,
                isValid: Bool,
                eyeInPanel: SIMD3<Float>,
                distance: Float,
                cameraTransform: RigidTransform,
                projectionMatrix: simd_float4x4,
                tangents: OffAxisProjection.Tangents?,
                normalizedRect: UnitRect) {
        self.panel = panel
        self.isValid = isValid
        self.eyeInPanel = eyeInPanel
        self.distance = distance
        self.cameraTransform = cameraTransform
        self.projectionMatrix = projectionMatrix
        self.tangents = tangents
        self.normalizedRect = normalizedRect
    }
}

public enum ViewportPlanner {

    /// 眼睛距离面板平面的最小距离，低于此值认为面板侧对/背对用户，投影不可用。
    public static let minimumEyeDistance: Float = 0.02

    public static func plan(panel: PanelID,
                            eyeDevice: SIMD3<Float>,
                            hingeAngle: Float,
                            geometry: PanelGeometry,
                            near: Float = 0.01) -> ViewportPlan {

        let frame = geometry.panelFrame(panel, hingeAngle: hingeAngle)
        let eyeInPanel = frame.localPoint(eyeDevice)
        let distance = OffAxisProjection.eyeDistance(eye: eyeDevice, frame: frame)

        let cameraTransform = RigidTransform(position: eyeDevice, rotation: frame.rotation)
        let rect: UnitRect = (panel == .floor) ? .bottomHalf : .topHalf

        guard distance.isFinite,
              distance > minimumEyeDistance,
              let tangents = OffAxisProjection.tangents(eye: eyeDevice, frame: frame) else {
            return ViewportPlan(
                panel: panel,
                isValid: false,
                eyeInPanel: eyeInPanel,
                distance: distance,
                cameraTransform: cameraTransform,
                projectionMatrix: matrix_identity_float4x4,
                tangents: nil,
                normalizedRect: rect
            )
        }

        return ViewportPlan(
            panel: panel,
            isValid: true,
            eyeInPanel: eyeInPanel,
            distance: distance,
            cameraTransform: cameraTransform,
            projectionMatrix: OffAxisProjection.matrix(tangents: tangents, near: near),
            tangents: tangents,
            normalizedRect: rect
        )
    }

    /// 双视口：左右半屏各一份计划。
    public static func plans(eyeDevice: SIMD3<Float>,
                             hingeAngle: Float,
                             geometry: PanelGeometry,
                             near: Float = 0.01) -> [ViewportPlan] {
        PanelID.allCases.map {
            plan(panel: $0,
                 eyeDevice: eyeDevice,
                 hingeAngle: hingeAngle,
                 geometry: geometry,
                 near: near)
        }
    }
}

/// 一帧要交给两个场景的数据。
public struct RenderFrame: Sendable, Equatable {
    public var eyeDevice: SIMD3<Float>
    public var gravityDevice: SIMD3<Float>
    public var hingeAngle: Float
    public var plans: [ViewportPlan]
    /// 平放半屏（floor）在当前铰链角下的位姿，人物与点阵地面都站在它上面。
    public var floorFrame: PanelFrame
    public var trackingState: EyeSample.TrackingState
    public var isTracked: Bool
    public var timestamp: TimeInterval

    public init(eyeDevice: SIMD3<Float>,
                gravityDevice: SIMD3<Float>,
                hingeAngle: Float,
                plans: [ViewportPlan],
                floorFrame: PanelFrame,
                trackingState: EyeSample.TrackingState,
                isTracked: Bool,
                timestamp: TimeInterval) {
        self.eyeDevice = eyeDevice
        self.gravityDevice = gravityDevice
        self.hingeAngle = hingeAngle
        self.plans = plans
        self.floorFrame = floorFrame
        self.trackingState = trackingState
        self.isTracked = isTracked
        self.timestamp = timestamp
    }

    public func plan(for panel: PanelID) -> ViewportPlan? {
        plans.first { $0.panel == panel }
    }
}
