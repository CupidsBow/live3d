import Foundation
import simd

/// 铰链几何的纯函数封装，方便单独测试与替换。
public enum FoldKinematics {

    /// 给定铰链角，返回两个半屏在设备坐标系中的刚体位姿。
    public static func panelFrames(hingeAngle: Float,
                                   geometry: PanelGeometry) -> [PanelID: PanelFrame] {
        geometry.panelFrames(hingeAngle: hingeAngle)
    }

    public static func panelFrame(_ id: PanelID,
                                  hingeAngle: Float,
                                  geometry: PanelGeometry) -> PanelFrame {
        geometry.panelFrame(id, hingeAngle: hingeAngle)
    }

    /// 右半屏相对左半屏的旋转角（弧度）。
    public static func relativeFoldRotation(hingeAngle: Float,
                                            geometry: PanelGeometry) -> Float {
        geometry.hingeRotationSign * (.pi - clamp(hingeAngle, 0, .pi))
    }

    /// 完全展开（π）时两半共面。
    public static func isFlat(hingeAngle: Float, tolerance: Float = 0.001) -> Bool {
        abs(clamp(hingeAngle, 0, .pi) - .pi) <= tolerance
    }

    /// 把右半屏中的局部点变换到左半屏坐标系（通过设备坐标系中转）。
    public static func pointFromRightPanelToLeft(_ point: SIMD3<Float>,
                                                 hingeAngle: Float,
                                                 geometry: PanelGeometry) -> SIMD3<Float> {
        let right = geometry.panelFrame(.right, hingeAngle: hingeAngle)
        let left = geometry.panelFrame(.left, hingeAngle: hingeAngle)
        return left.localPoint(right.devicePoint(point))
    }
}
