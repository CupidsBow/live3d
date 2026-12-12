import Foundation
import simd

/// iPhone Duo 的物理几何 + 摄像头安装位置。
///
/// 所有长度单位：米。角度单位：弧度。
/// Device 坐标系：+X 向右、+Y 向上、+Z 从内屏指向用户，原点在铰链中心。
public struct PanelGeometry: Sendable, Equatable {

    /// 内屏总尺寸（展开时）。iPhone Duo：1878×2670 @ 430ppi ≈ 110.9×157.7 mm。
    public var innerWidth: Float
    public var innerHeight: Float

    /// 外屏尺寸。iPhone Duo：1398×2034 @ 460ppi ≈ 77.2×112.3 mm。
    public var outerWidth: Float
    public var outerHeight: Float

    /// 铰链轴（设备坐标系）。书本式折叠、竖屏时沿 +Y。
    public var hingeAxis: SIMD3<Float>

    /// 折叠旋转方向。右侧半屏相对左侧的旋转角 = sign × (π − hingeAngle)。
    /// 默认 -1：右半屏朝用户方向折起（内屏形成凹面）。
    public var hingeRotationSign: Float

    /// 屏下摄像头在右半屏局部坐标中的安装位置（x 向右、y 向上，米）。
    public var cameraOffsetInRightPanel: SIMD2<Float>

    /// 摄像头沿半屏法线的偏移（通常为 0）。
    public var cameraZOffset: Float

    public init(innerWidth: Float = 0.1109,
                innerHeight: Float = 0.1577,
                outerWidth: Float = 0.0772,
                outerHeight: Float = 0.1123,
                hingeAxis: SIMD3<Float> = SIMD3<Float>(0, 1, 0),
                hingeRotationSign: Float = -1,
                cameraOffsetInRightPanel: SIMD2<Float> = SIMD2<Float>(0.008, 0.040),
                cameraZOffset: Float = 0) {
        self.innerWidth = innerWidth
        self.innerHeight = innerHeight
        self.outerWidth = outerWidth
        self.outerHeight = outerHeight
        self.hingeAxis = hingeAxis
        self.hingeRotationSign = hingeRotationSign
        self.cameraOffsetInRightPanel = cameraOffsetInRightPanel
        self.cameraZOffset = cameraZOffset
    }

    public static let iPhoneDuo = PanelGeometry()

    /// 右侧半屏相对左侧的旋转角。
    public func foldRotation(for hingeAngle: Float) -> simd_quatf {
        let angle = clamp(hingeAngle, 0, .pi)
        let delta = hingeRotationSign * (.pi - angle)
        return simd_quatf(angle: delta, axis: safeNormalize(hingeAxis, fallback: SIMD3<Float>(0, 1, 0)))
    }

    public func panelFrame(_ id: PanelID, hingeAngle: Float) -> PanelFrame {
        let panelHalfWidth = innerWidth / 4
        let halfHeight = innerHeight / 2
        let leftCenter = SIMD3<Float>(-innerWidth / 4, 0, 0)

        switch id {
        case .left:
            return PanelFrame(
                id: .left,
                center: leftCenter,
                right: SIMD3<Float>(1, 0, 0),
                up: SIMD3<Float>(0, 1, 0),
                normal: SIMD3<Float>(0, 0, 1),
                halfWidth: panelHalfWidth,
                halfHeight: halfHeight
            )
        case .right:
            let q = foldRotation(for: hingeAngle)
            return PanelFrame(
                id: .right,
                center: q.act(SIMD3<Float>(innerWidth / 4, 0, 0)),
                right: q.act(SIMD3<Float>(1, 0, 0)),
                up: q.act(SIMD3<Float>(0, 1, 0)),
                normal: q.act(SIMD3<Float>(0, 0, 1)),
                halfWidth: panelHalfWidth,
                halfHeight: halfHeight
            )
        }
    }

    public func panelFrames(hingeAngle: Float) -> [PanelID: PanelFrame] {
        [
            .left: panelFrame(.left, hingeAngle: hingeAngle),
            .right: panelFrame(.right, hingeAngle: hingeAngle)
        ]
    }

    /// 摄像头在设备坐标系中的位姿。摄像头光轴沿右半屏 +normal 指向用户。
    public func cameraTransform(hingeAngle: Float) -> RigidTransform {
        let panel = panelFrame(.right, hingeAngle: hingeAngle)
        let position = panel.center
            + panel.right * cameraOffsetInRightPanel.x
            + panel.up * cameraOffsetInRightPanel.y
            + panel.normal * cameraZOffset
        return RigidTransform(position: position, rotation: panel.rotation)
    }

    /// 相机坐标系中的眼位 → 设备坐标系眼位。
    public func eyeInDevice(fromCamera eyeCamera: SIMD3<Float>, hingeAngle: Float) -> SIMD3<Float> {
        cameraTransform(hingeAngle: hingeAngle).point(eyeCamera)
    }

    /// 没有追踪数据时的默认眼位：屏幕前方 40cm。
    public func nominalEyeDevice(hingeAngle: Float) -> SIMD3<Float> {
        let normal = panelFrame(.left, hingeAngle: hingeAngle).normal
        return normal * 0.40 + SIMD3<Float>(0, 0.02, 0)
    }

    /// 内屏像素 → 物理尺寸换算（用于调试/日志）。
    public var innerPointsPerMeter: Float { 1.0 }
}
