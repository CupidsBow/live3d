import Foundation
import simd

/// 决定 Miku 在设备坐标系中的位置和朝向。
///
/// 关键点：模型的“上”对齐真实重力（而不是屏幕的 Y 轴），这样设备倾斜/帐篷模式下她仍然站着；
/// 模型的朝向固定在设备前方（+Z），不会跟着眼睛转动。
public enum StagePlanner {

    public static func modelTransform(gravityDevice: SIMD3<Float>,
                                      config: StageConfig) -> RigidTransform {
        let up = safeNormalize(-gravityDevice, fallback: SIMD3<Float>(0, 1, 0))

        // 屏幕前方（+Z）在重力平面上的投影
        var forward = projectOnPlane(SIMD3<Float>(0, 0, 1), up: up)
        if simd_length(forward) < 1e-5 {
            forward = projectOnPlane(SIMD3<Float>(0, 1, 0), up: up)
        }
        forward = safeNormalize(forward, fallback: SIMD3<Float>(0, 0, 1))

        if abs(config.facingYaw) > 1e-6 {
            let yaw = simd_quatf(angle: config.facingYaw, axis: up)
            forward = safeNormalize(yaw.act(forward), fallback: forward)
        }

        let basis = rotationBasis(up: up, forward: forward)
        let rotation = simd_quatf(basis)
        // 把脚底放在视线中心下方约半个身高处，让角色在画面中居中。
        let position = SIMD3<Float>(0, 0, config.depth) - up * (0.17 * config.modelScale)
        return RigidTransform(position: position, rotation: rotation)
    }

    /// 地面/舞台平面：局部 XZ 平面，法线 +Y。
    public static func floorTransform(gravityDevice: SIMD3<Float>,
                                      config: StageConfig) -> RigidTransform {
        let up = safeNormalize(-gravityDevice, fallback: SIMD3<Float>(0, 1, 0))
        var forward = projectOnPlane(SIMD3<Float>(0, 0, 1), up: up)
        if simd_length(forward) < 1e-5 {
            forward = projectOnPlane(SIMD3<Float>(0, 1, 0), up: up)
        }
        forward = safeNormalize(forward, fallback: SIMD3<Float>(0, 0, 1))
        let basis = rotationBasis(up: up, forward: forward)
        let position = SIMD3<Float>(0, 0, config.depth) - up * (0.17 * config.modelScale)
        return RigidTransform(position: position, rotation: simd_quatf(basis))
    }
}
