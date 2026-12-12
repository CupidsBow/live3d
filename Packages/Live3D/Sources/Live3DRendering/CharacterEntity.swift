import Foundation
import RealityKit
import UIKit
import simd
import Live3DCore

/// Character 实体。优先加载 App Bundle 里的 `Character.usdz`，没有则使用程序化占位角色。
/// 占位角色会做简单的舞蹈动作，保证整条渲染链路先跑通。
@MainActor
public final class CharacterEntity {
    public let root = Entity()

    private let bodyRoot = Entity()
    private let head = Entity()
    private let leftArmPivot = Entity()
    private let rightArmPivot = Entity()
    private let leftTailPivot = Entity()
    private let rightTailPivot = Entity()

    private var usingUSDZ = false
    private var usdzRoot: Entity?
    private var didStartUSDZAnimation = false
    private var startTime: TimeInterval?

    public init(loadUSDZ: Bool = true) {
        root.addChild(bodyRoot)
        buildPlaceholder()
        if loadUSDZ {
            loadBundledUSDZIfAvailable()
        }
    }

    /// 每个渲染循环调用。`time` 用全局时钟，保证两个 RealityView 的动作同步。
    public func update(time: TimeInterval, deltaTime: TimeInterval) {
        if startTime == nil { startTime = time }
        let t = Float(time - (startTime ?? time))

        if usingUSDZ {
            if !didStartUSDZAnimation, let usdzRoot {
                didStartUSDZAnimation = true
                _ = playFirstAnimation(in: usdzRoot)
            }
            return
        }

        bodyRoot.position.y = sin(t * 4.4) * 0.004
        let armSwing = sin(t * 4.4)
        leftArmPivot.orientation = simd_quatf(angle: armSwing * 0.55 - 0.15, axis: SIMD3<Float>(0, 0, 1))
        rightArmPivot.orientation = simd_quatf(angle: -armSwing * 0.55 + 0.15, axis: SIMD3<Float>(0, 0, 1))
        head.orientation = simd_quatf(angle: sin(t * 2.2) * 0.16, axis: SIMD3<Float>(0, 1, 0))

        let tailSwing = sin(t * 3.1) * 0.25
        leftTailPivot.orientation = simd_quatf(angle: tailSwing + 0.18, axis: SIMD3<Float>(0, 0, 1))
        rightTailPivot.orientation = simd_quatf(angle: -tailSwing - 0.18, axis: SIMD3<Float>(0, 0, 1))
    }

    // MARK: - Placeholder

    private func buildPlaceholder() {
        let teal = SimpleMaterial(color: UIColor(red: 0.18, green: 0.86, blue: 0.82, alpha: 1), isMetallic: false)
        let dark = SimpleMaterial(color: UIColor(red: 0.12, green: 0.14, blue: 0.16, alpha: 1), isMetallic: false)
        let skin = SimpleMaterial(color: UIColor(red: 0.96, green: 0.82, blue: 0.74, alpha: 1), isMetallic: false)
        let pink = SimpleMaterial(color: UIColor(red: 0.95, green: 0.35, blue: 0.55, alpha: 1), isMetallic: false)

        // 腿 / 靴
        for side: Float in [-1, 1] {
            let leg = ModelEntity(mesh: .generateCylinder(height: 0.11, radius: 0.016), materials: [dark])
            leg.position = SIMD3<Float>(side * 0.022, 0.055, 0)
            bodyRoot.addChild(leg)
        }

        // 裙子
        let skirt = ModelEntity(mesh: .generateCone(height: 0.065, radius: 0.062), materials: [dark])
        skirt.position = SIMD3<Float>(0, 0.135, 0)
        bodyRoot.addChild(skirt)

        // 上身
        let torso = ModelEntity(mesh: .generateCylinder(height: 0.10, radius: 0.030), materials: [teal])
        torso.position = SIMD3<Float>(0, 0.205, 0)
        bodyRoot.addChild(torso)

        // 头 + 头发 + 眼睛
        head.position = SIMD3<Float>(0, 0.288, 0)
        bodyRoot.addChild(head)

        let headMesh = ModelEntity(mesh: .generateSphere(radius: 0.043), materials: [skin])
        head.addChild(headMesh)

        let hair = ModelEntity(mesh: .generateSphere(radius: 0.048), materials: [teal])
        hair.position = SIMD3<Float>(0, 0.006, -0.008)
        head.addChild(hair)

        for side: Float in [-1, 1] {
            let eye = ModelEntity(mesh: .generateSphere(radius: 0.005), materials: [pink])
            eye.position = SIMD3<Float>(side * 0.015, 0.005, 0.040)
            head.addChild(eye)
        }

        // 双马尾
        leftTailPivot.position = SIMD3<Float>(-0.050, 0.300, -0.005)
        rightTailPivot.position = SIMD3<Float>(0.050, 0.300, -0.005)
        bodyRoot.addChild(leftTailPivot)
        bodyRoot.addChild(rightTailPivot)

        for pivot in [leftTailPivot, rightTailPivot] {
            let tail = ModelEntity(mesh: .generateCylinder(height: 0.17, radius: 0.014), materials: [teal])
            tail.position = SIMD3<Float>(0, -0.085, 0)
            pivot.addChild(tail)
        }

        // 手臂
        leftArmPivot.position = SIMD3<Float>(-0.048, 0.245, 0)
        rightArmPivot.position = SIMD3<Float>(0.048, 0.245, 0)
        bodyRoot.addChild(leftArmPivot)
        bodyRoot.addChild(rightArmPivot)

        for pivot in [leftArmPivot, rightArmPivot] {
            let arm = ModelEntity(mesh: .generateCylinder(height: 0.13, radius: 0.012), materials: [skin])
            arm.position = SIMD3<Float>(0, -0.065, 0)
            pivot.addChild(arm)

            let hand = ModelEntity(mesh: .generateSphere(radius: 0.015), materials: [skin])
            hand.position = SIMD3<Float>(0, -0.135, 0)
            pivot.addChild(hand)
        }

        // 小舞台，让占位角色不至于悬空
        let base = ModelEntity(mesh: .generateCylinder(height: 0.006, radius: 0.10),
                               materials: [SimpleMaterial(color: UIColor(red: 0.08, green: 0.10, blue: 0.12, alpha: 1),
                                                          isMetallic: false)])
        base.position = SIMD3<Float>(0, 0.003, 0)
        bodyRoot.addChild(base)
    }

    // MARK: - USDZ

    private func loadBundledUSDZIfAvailable() {
        guard let url = Bundle.main.url(forResource: "Character", withExtension: "usdz") else { return }
        do {
            let entity = try Entity.load(contentsOf: url)

            // 把任意尺寸的 USDZ 缩放到占位角色相近的高度（约 0.34m），并把脚底对齐到 y = 0。
            let bounds = entity.visualBounds(relativeTo: nil)
            let height = bounds.extents.y
            if height.isFinite, height > 0.01 {
                let fit = 0.34 / height
                entity.scale = SIMD3<Float>(repeating: fit)
                entity.position = SIMD3<Float>(
                    -(bounds.min.x + bounds.max.x) * 0.5 * fit,
                    -bounds.min.y * fit,
                    -(bounds.min.z + bounds.max.z) * 0.5 * fit
                )
            } else {
                // 取不到 bounds 时按 MMD 单位（约 20 单位高）兜底
                entity.scale = SIMD3<Float>(repeating: 0.017)
            }

            root.addChild(entity)
            usdzRoot = entity
            bodyRoot.isEnabled = false
            usingUSDZ = true
        } catch {
            // 加载失败继续用占位角色
        }
    }

    @discardableResult
    private func playFirstAnimation(in entity: Entity) -> Bool {
        if let animation = entity.availableAnimations.first {
            entity.playAnimation(animation.repeat())
            return true
        }
        for child in entity.children {
            if playFirstAnimation(in: child) { return true }
        }
        return false
    }

    /// 由外部每帧设置：位置 + 朝向 + 缩放。
    public func setStageTransform(_ transform: RigidTransform, scale: Float) {
        root.position = transform.position
        root.orientation = transform.rotation
        root.scale = SIMD3<Float>(repeating: max(scale, 0.01))
    }
}
