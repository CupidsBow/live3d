import Foundation
import simd

/// iPhone Duo 的物理几何 + 摄像头安装位置。
///
/// 所有长度单位：米。角度单位：弧度。
/// 横屏笔记本式布局：铰链轴沿 +X（左右），完全展开（θ=π）时整屏竖直、屏幕朝用户（-Z）。
/// - `.floor` 半屏（靠近用户）：对折后平放桌面，法线朝上（+Y），铺点阵地面，人物站在它中心。
/// - `.wall` 半屏（远离用户）：保持竖直，法线朝用户（-Z），作背景墙。
public struct PanelGeometry: Sendable, Equatable {

    /// 横屏长边（沿 X）宽度。iPhone Duo 竖屏 1878×2670 → 横屏宽约 0.1577m。
    public var panelWidth: Float

    /// 横屏短边（沿 Y）高度。iPhone Duo ≈ 0.1109m。
    public var panelHeight: Float

    /// 铰链轴（设备坐标系）。横屏笔记本式 = +X。
    public var hingeAxis: SIMD3<Float>

    /// 屏下摄像头在竖立半屏（wall）局部坐标中的安装位置（x 右 / y 上，米）。待真机标定。
    public var cameraOffsetInWallPanel: SIMD2<Float>

    /// 摄像头沿半屏法线的偏移（通常为 0）。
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

    /// floor 半屏的折叠旋转角：θ=π（展开）→ 0；θ=π/2（90°）→ +π/2（从竖直 -Z 翻到平放 +Y）。
    public func floorRotation(for hingeAngle: Float) -> simd_quatf {
        let angle = clamp(hingeAngle, 0, .pi)
        let axis = safeNormalize(hingeAxis, fallback: SIMD3<Float>(1, 0, 0))
        return simd_quatf(angle: .pi - angle, axis: axis)
    }

    public func panelFrame(_ id: PanelID, hingeAngle: Float) -> PanelFrame {
        let halfWidth = panelWidth / 2
        let halfHeight = panelHeight / 4

        switch id {
        case .floor:
            let q = floorRotation(for: hingeAngle)
            // 展开态中心在铰链下方 -Y、法线 -Z；对折后绕 +X 轴转到平放（法线 +Y）。
            return PanelFrame(
                id: .floor,
                center: q.act(SIMD3<Float>(0, -halfHeight, 0)),
                right: q.act(SIMD3<Float>(1, 0, 0)),
                up: q.act(SIMD3<Float>(0, 1, 0)),
                normal: q.act(SIMD3<Float>(0, 0, -1)),
                halfWidth: halfWidth,
                halfHeight: halfHeight
            )
        case .wall:
            // 竖立半屏保持竖直朝用户，中心在铰链上方 +Y。
            return PanelFrame(
                id: .wall,
                center: SIMD3<Float>(0, halfHeight, 0),
                right: SIMD3<Float>(1, 0, 0),
                up: SIMD3<Float>(0, 1, 0),
                normal: SIMD3<Float>(0, 0, -1),
                halfWidth: halfWidth,
                halfHeight: halfHeight
            )
        }
    }

    public func panelFrames(hingeAngle: Float) -> [PanelID: PanelFrame] {
        [
            .floor: panelFrame(.floor, hingeAngle: hingeAngle),
            .wall: panelFrame(.wall, hingeAngle: hingeAngle)
        ]
    }

    /// 摄像头位姿：位于竖立半屏（wall），光轴沿 wall 法线（-Z，朝用户）。
    public func cameraTransform(hingeAngle: Float) -> RigidTransform {
        let panel = panelFrame(.wall, hingeAngle: hingeAngle)
        let position = panel.center
            + panel.right * cameraOffsetInWallPanel.x
            + panel.up * cameraOffsetInWallPanel.y
            + panel.normal * cameraZOffset
        return RigidTransform(position: position, rotation: panel.rotation)
    }

    /// 相机坐标系中的眼位 → 设备坐标系眼位。
    public func eyeInDevice(fromCamera eyeCamera: SIMD3<Float>, hingeAngle: Float) -> SIMD3<Float> {
        cameraTransform(hingeAngle: hingeAngle).point(eyeCamera)
    }

    /// 没有追踪数据时的默认眼位：平放半屏中心前方 0.4m、上方 0.35m。
    public func nominalEyeDevice(hingeAngle: Float) -> SIMD3<Float> {
        let floor = panelFrame(.floor, hingeAngle: hingeAngle)
        let forward = safeNormalize(
            projectOnPlane(SIMD3<Float>(0, 0, -1), up: floor.normal),
            fallback: SIMD3<Float>(0, 0, -1)
        )
        return floor.center + forward * 0.40 + floor.normal * 0.35
    }
}
