import Foundation
import simd

/// iPhone Duo 的物理几何 + 摄像头安装位置。
///
/// 所有长度单位：米。角度单位：弧度。
/// 横屏笔记本式，**原点 = 下板块屏幕中心 = 人物落脚点 (0,0,0)**。
/// - `.floor`（下屏）：平放，与点阵平面（y=0）重合，中心在原点。
/// - `.wall`（上屏）：从铰链竖起，随折叠角 θ 旋转。铰链在下屏远离用户一侧（+Z）边缘。
/// - 摄像头位于上屏（wall），其世界坐标随折叠角变化。
public struct PanelGeometry: Sendable, Equatable {

    /// 横屏长边（沿 X）宽度。iPhone Duo 竖屏 1878×2670 → 横屏宽约 0.1577m。
    public var panelWidth: Float

    /// 横屏短边（沿 Y，展开态）高度。iPhone Duo ≈ 0.1109m。
    public var panelHeight: Float

    /// 铰链轴（设备坐标系）。横屏笔记本式 = +X。
    public var hingeAxis: SIMD3<Float>

    /// 屏下摄像头在上屏（wall）局部坐标中的安装位置（x 右 / y 上，米）。待真机标定。
    public var cameraOffsetInWallPanel: SIMD2<Float>

    /// 摄像头沿上屏法线的偏移（通常为 0）。
    public var cameraZOffset: Float

    public init(panelWidth: Float = 0.1577,
                panelHeight: Float = 0.1109,
                hingeAxis: SIMD3<Float> = SIMD3<Float>(1, 0, 0),
                cameraOffsetInWallPanel: SIMD2<Float> = SIMD2<Float>(0.040, 0.020),
                cameraZOffset: Float = 0) {
        self.panelWidth = panelWidth
        self.panelHeight = panelHeight
        self.hingeAxis = hingeAxis
        self.cameraOffsetInWallPanel = cameraOffsetInWallPanel
        self.cameraZOffset = cameraZOffset
    }

    public static let iPhoneDuo = PanelGeometry()

    /// 每半屏沿 X 的半宽。
    public var halfWidth: Float { panelWidth / 2 }

    /// 每半屏的「半深」：下屏平放后沿 Z 的一半（= 短边一半的一半）。
    public var halfDepth: Float { panelHeight / 4 }

    /// 铰链在下屏 +Z 边缘的 Z 坐标。
    public var hingeZ: Float { halfDepth }

    /// 折叠旋转角 φ = π - θ：展开（θ=π）为 0，90° 折叠（θ=π/2）为 π/2。
    public func foldRotation(for hingeAngle: Float) -> Float {
        .pi - clamp(hingeAngle, 0, .pi)
    }

    public func panelFrame(_ id: PanelID, hingeAngle: Float) -> PanelFrame {
        let phi = foldRotation(for: hingeAngle)

        switch id {
        case .floor:
            // 下屏恒平放，y=0，中心 = 原点。
            return PanelFrame(
                id: .floor,
                center: .zero,
                right: SIMD3<Float>(1, 0, 0),
                up: SIMD3<Float>(0, 0, 1),
                normal: SIMD3<Float>(0, 1, 0),
                halfWidth: halfWidth,
                halfHeight: halfDepth
            )
        case .wall:
            // 上屏绕铰链（X 轴，z = hingeZ）旋转 φ。展开时与下屏共面（normal +Y），90° 时竖直（normal -Z）。
            let sinPhi = sin(phi)
            let cosPhi = cos(phi)
            return PanelFrame(
                id: .wall,
                center: SIMD3<Float>(0, halfDepth * sinPhi, hingeZ + halfDepth * cosPhi),
                right: SIMD3<Float>(1, 0, 0),
                up: SIMD3<Float>(0, sinPhi, cosPhi),
                normal: SIMD3<Float>(0, cosPhi, -sinPhi),
                halfWidth: halfWidth,
                halfHeight: halfDepth
            )
        }
    }

    public func panelFrames(hingeAngle: Float) -> [PanelID: PanelFrame] {
        [
            .floor: panelFrame(.floor, hingeAngle: hingeAngle),
            .wall: panelFrame(.wall, hingeAngle: hingeAngle)
        ]
    }

    /// 摄像头位姿：位于上屏（wall），随折叠角变化。光轴沿上屏法线（-Z 朝用户）。
    public func cameraTransform(hingeAngle: Float) -> RigidTransform {
        let panel = panelFrame(.wall, hingeAngle: hingeAngle)
        let position = panel.center
            + panel.right * cameraOffsetInWallPanel.x
            + panel.up * cameraOffsetInWallPanel.y
            + panel.normal * cameraZOffset
        return RigidTransform(position: position, rotation: panel.rotation)
    }

    /// 相机坐标系中的眼位 → 世界坐标系眼位（相对原点 = 人物落脚点）。
    public func eyeInDevice(fromCamera eyeCamera: SIMD3<Float>, hingeAngle: Float) -> SIMD3<Float> {
        cameraTransform(hingeAngle: hingeAngle).point(eyeCamera)
    }

    /// 没有追踪数据时的默认眼位：人物面部前方平视。
    public func nominalEyeDevice(hingeAngle: Float) -> SIMD3<Float> {
        SIMD3<Float>(0, 0.28, -0.40)
    }
}
