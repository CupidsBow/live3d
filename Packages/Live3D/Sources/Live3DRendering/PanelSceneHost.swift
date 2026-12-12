import Foundation
import SwiftUI
import RealityKit
import UIKit
import QuartzCore
import simd
import Live3DCore

/// 单个半屏的 RealityKit 场景。左右各一个实例。
@MainActor
public final class PanelSceneHost {
    public let panel: PanelID

    private let frameStore: RenderFrameStore
    private let anchor = AnchorEntity(world: .zero)
    private let camera = PerspectiveCamera()
    private let character = CharacterEntity()
    private var floor: ModelEntity?
    private var lens = CameraLens()
    private var subscription: EventSubscription?
    private var isBuilt = false

    public init(panel: PanelID, frameStore: RenderFrameStore) {
        self.panel = panel
        self.frameStore = frameStore
    }

    public func attach(to content: inout RealityViewCameraContent) {
        guard !isBuilt else { return }
        isBuilt = true

        content.camera = .virtual

        let keyLight = DirectionalLight()
        keyLight.light.intensity = 14_000
        keyLight.light.color = .white
        keyLight.orientation = simd_quatf(angle: -.pi / 4, axis: SIMD3<Float>(1, 0, 0))
        content.add(keyLight)

        let fillLight = DirectionalLight()
        fillLight.light.intensity = 6_000
        fillLight.light.color = UIColor(red: 0.7, green: 0.85, blue: 1.0, alpha: 1)
        fillLight.orientation = simd_quatf(angle: .pi / 3, axis: SIMD3<Float>(0, 1, 0))
        content.add(fillLight)

        let floorMesh = MeshResource.generateBox(size: SIMD3<Float>(1.2, 0.004, 1.2))
        let floorMaterial = SimpleMaterial(color: UIColor(white: 0.10, alpha: 1), isMetallic: false)
        let floor = ModelEntity(mesh: floorMesh, materials: [floorMaterial])
        self.floor = floor
        anchor.addChild(floor)

        camera.camera.near = 0.01
        camera.camera.far = 100
        camera.camera.fieldOfViewInDegrees = 60
        anchor.addChild(camera)

        anchor.addChild(character.root)
        content.add(anchor)

        subscription = content.subscribe(to: SceneEvents.Update.self) { [weak self] event in
            MainActor.assumeIsolated {
                self?.update(deltaTime: event.deltaTime)
            }
        }
    }

    private func update(deltaTime: TimeInterval) {
        guard let frame = frameStore.frame,
              let plan = frame.plan(for: panel) else { return }

        camera.position = plan.cameraTransform.position
        camera.orientation = plan.cameraTransform.rotation

        if plan.isValid {
            lens.apply(plan.projectionMatrix, to: camera)
        } else {
            lens.clear(on: camera)
        }

        let stage = StagePlanner.modelTransform(gravityDevice: frame.gravityDevice,
                                                config: frameStore.stageConfig)
        character.setStageTransform(stage, scale: frameStore.stageConfig.modelScale)
        character.update(time: frame.timestamp, deltaTime: deltaTime)

        if let floor {
            let floorTransform = StagePlanner.floorTransform(gravityDevice: frame.gravityDevice,
                                                             config: frameStore.stageConfig)
            floor.position = floorTransform.position
            floor.orientation = floorTransform.rotation
        }
    }
}
