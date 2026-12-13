import Foundation
import simd

/// 铰链几何的纯函数封装，方便单独测试与替换。
public enum FoldKinematics {

    /// 给定铰链角，返回两个半屏（floor/wall）在设备坐标系中的位姿。
    public static func panelFrames(hingeAngle: Float,
                                   geometry: PanelGeometry) -> [PanelID: PanelFrame] {
        geometry.panelFrames(hingeAngle: hingeAngle)
    }

    public static func panelFrame(_ id: PanelID,
                                  hingeAngle: Float,
                                  geometry: PanelGeometry) -> PanelFrame {
        geometry.panelFrame(id, hingeAngle: hingeAngle)
    }

    /// 折叠旋转角 φ（弧度）：θ=π 展开时 0，θ=π/2 时 +π/2。上屏绕铰链旋转此角。
    public static func foldRotation(hingeAngle: Float,
                                    geometry: PanelGeometry) -> Float {
        geometry.foldRotation(for: hingeAngle)
    }

    /// 完全展开（π）时两半共面（都平放在 y=0）。
    public static func isFlat(hingeAngle: Float, tolerance: Float = 0.001) -> Bool {
        abs(clamp(hingeAngle, 0, .pi) - .pi) <= tolerance
    }
}
