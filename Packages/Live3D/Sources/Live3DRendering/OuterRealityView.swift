import Foundation
import SwiftUI
import RealityKit
import UIKit
import QuartzCore
import simd
import Live3DCore

/// 外屏 / 非 Duo 单屏：固定正视视角，人物站在点阵地面，面朝用户（-Z）。
@MainActor
public struct OuterRealityView: View {
    @State private var host = OuterSceneHost()

    public init() {}

    public var body: some View {
        RealityView { content in
            host.attach(to: &content)
        }
        .ignoresSafeArea()
    }
}

@MainActor
private final class OuterSceneHost {
    private let anchor = AnchorEntity(world: .zero)
    private let camera = PerspectiveCamera()
    private let character = CharacterEntity()
    private var subscription: EventSubscription?
    private var isBuilt = false

    func attach(to content: inout RealityViewCameraContent) {
        guard !isBuilt else { return }
        isBuilt = true

        content.camera = .virtual

        let keyLight = DirectionalLight()
        keyLight.light.intensity = 14_000
        keyLight.orientation = simd_quatf(angle: -.pi / 4, axis: SIMD3<Float>(1, 0, 0))
        content.add(keyLight)

        let fillLight = DirectionalLight()
        fillLight.light.intensity = 6_000
        fillLight.light.color = UIColor(red: 0.7, green: 0.85, blue: 1.0, alpha: 1)
        fillLight.orientation = simd_quatf(angle: .pi / 3, axis: SIMD3<Float>(0, 1, 0))
        content.add(fillLight)

        let ground = DottedGroundFactory.make()
        anchor.addChild(ground)

        camera.camera.near = 0.01
        camera.camera.far = 100
        camera.camera.fieldOfViewInDegrees = 42
        // 相机固定在人物面部前方，平视人物
        camera.position = SIMD3<Float>(0, 0.28, -0.50)
        camera.look(at: SIMD3<Float>(0, 0.28, 0),
                     from: camera.position,
                     relativeTo: nil)
        anchor.addChild(camera)

        // 人物站在原点（水平地面，法线 +Y），面朝用户（-Z）。
        let floorFrame = PanelFrame(id: .floor,
                                    center: .zero,
                                    right: SIMD3<Float>(1, 0, 0),
                                    up: SIMD3<Float>(0, 0, 1),
                                    normal: SIMD3<Float>(0, 1, 0),
                                    halfWidth: 1,
                                    halfHeight: 1)
        let stage = StagePlanner.modelTransform(floorFrame: floorFrame, config: StageConfig())
        character.setStageTransform(stage, scale: 1)
        anchor.addChild(character.root)

        content.add(anchor)

        subscription = content.subscribe(to: SceneEvents.Update.self) { [weak self] event in
            MainActor.assumeIsolated {
                self?.character.update(time: CACurrentMediaTime(), deltaTime: event.deltaTime)
            }
        }
    }
}
