import Foundation
import simd

/// 决定角色在设备坐标系中的位置和朝向。
///
/// 横屏笔记本式：角色站在平放半屏（floor）中心，脚踩点阵地面，
/// 面朝用户（-Z），竖立半屏（wall）在角色背后作背景。
public enum StagePlanner {

    /// 角色：站在 floor 半屏中心，脚踩地面，面朝用户（-Z）。
    public static func modelTransform(floorFrame: PanelFrame,
                                      config: StageConfig) -> RigidTransform {
        let up = floorFrame.normal
        var forward = safeNormalize(
            projectOnPlane(SIMD3<Float>(0, 0, -1), up: up),
            fallback: SIMD3<Float>(0, 0, -1)
        )
        if abs(config.facingYaw) > 1e-6 {
            let yaw = simd_quatf(angle: config.facingYaw, axis: up)
            forward = safeNormalize(yaw.act(forward), fallback: forward)
        }
        let basis = rotationBasis(up: up, forward: forward)
        let rotation = simd_quatf(basis)
        let position = floorFrame.center + up * config.depth
        return RigidTransform(position: position, rotation: rotation)
    }

    /// 点阵地面：与 floor 半屏共面的大平面，中心在 floor 半屏中心。
    public static func floorTransform(floorFrame: PanelFrame) -> RigidTransform {
        let forward = safeNormalize(
            projectOnPlane(SIMD3<Float>(0, 0, -1), up: floorFrame.normal),
            fallback: SIMD3<Float>(0, 0, -1)
        )
        let basis = rotationBasis(up: floorFrame.normal, forward: forward)
        return RigidTransform(position: floorFrame.center, rotation: simd_quatf(basis))
    }
}
