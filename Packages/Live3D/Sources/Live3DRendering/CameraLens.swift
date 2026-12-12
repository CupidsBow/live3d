import RealityKit
import simd

/// RealityKit 在 entity 同时带有 PerspectiveCameraComponent 时会忽略
/// ProjectiveTransformCameraComponent，所以要在两者之间切换。
public struct CameraLens {
    private var shelvedPerspective: PerspectiveCameraComponent?

    public init() {}

    public mutating func apply(_ matrix: simd_float4x4, to camera: Entity) {
        if shelvedPerspective == nil,
           let perspective = camera.components[PerspectiveCameraComponent.self] {
            shelvedPerspective = perspective
            camera.components.remove(PerspectiveCameraComponent.self)
        }
        camera.components.set(ProjectiveTransformCameraComponent(projectionMatrix: matrix))
    }

    public mutating func clear(on camera: Entity) {
        camera.components.remove(ProjectiveTransformCameraComponent.self)
        if let perspective = shelvedPerspective {
            shelvedPerspective = nil
            camera.components.set(perspective)
        }
    }
}
