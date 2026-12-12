import Foundation
import simd

/// 两个半屏。横屏笔记本式布局：
/// - `.floor`：平放半屏（靠近用户，水平贴桌面，法线朝上，铺点阵地面）
/// - `.wall`：竖立半屏（远离用户，竖直朝用户，背景墙）
/// 设备坐标系：+X 沿铰链轴（左右）、+Y 向上、+Z 指向远离用户（墙侧）、-Z 指向用户。
public enum PanelID: String, CaseIterable, Sendable, Codable {
    case floor
    case wall
}

/// 刚体变换：先旋转，再平移。
public struct RigidTransform: Sendable, Equatable {
    public var position: SIMD3<Float>
    public var rotation: simd_quatf

    public init(position: SIMD3<Float> = .zero,
                rotation: simd_quatf = simd_quatf(angle: 0, axis: SIMD3<Float>(0, 1, 0))) {
        self.position = position
        self.rotation = rotation
    }

    public static let identity = RigidTransform()

    /// 将父坐标系中的点变换到子坐标系。
    public func point(_ point: SIMD3<Float>) -> SIMD3<Float> {
        position + rotation.act(point)
    }

    /// 只旋转方向，不平移。
    public func direction(_ direction: SIMD3<Float>) -> SIMD3<Float> {
        rotation.act(direction)
    }

    public var inverse: RigidTransform {
        let inv = rotation.inverse
        return RigidTransform(position: inv.act(-position), rotation: inv)
    }

    public static func * (lhs: RigidTransform, rhs: RigidTransform) -> RigidTransform {
        RigidTransform(position: lhs.point(rhs.position),
                       rotation: lhs.rotation * rhs.rotation)
    }

    public var matrix: simd_float4x4 {
        var m = matrix_identity_float4x4
        let r = simd_float3x3(columns: (
            rotation.act(SIMD3<Float>(1, 0, 0)),
            rotation.act(SIMD3<Float>(0, 1, 0)),
            rotation.act(SIMD3<Float>(0, 0, 1))
        ))
        m.columns.0 = SIMD4<Float>(r.columns.0, 0)
        m.columns.1 = SIMD4<Float>(r.columns.1, 0)
        m.columns.2 = SIMD4<Float>(r.columns.2, 0)
        m.columns.3 = SIMD4<Float>(position, 1)
        return m
    }
}

/// 一个半屏在设备坐标系中的位置、朝向和物理尺寸（米）。
public struct PanelFrame: Sendable, Equatable {
    public var id: PanelID
    public var center: SIMD3<Float>
    public var right: SIMD3<Float>
    public var up: SIMD3<Float>
    public var normal: SIMD3<Float>
    public var halfWidth: Float
    public var halfHeight: Float

    public init(id: PanelID,
                center: SIMD3<Float>,
                right: SIMD3<Float>,
                up: SIMD3<Float>,
                normal: SIMD3<Float>,
                halfWidth: Float,
                halfHeight: Float) {
        self.id = id
        self.center = center
        self.right = right
        self.up = up
        self.normal = normal
        self.halfWidth = halfWidth
        self.halfHeight = halfHeight
    }

    /// 半屏局部坐标（u/v ∈ [-1, 1]）转设备坐标。
    public func point(u: Float, v: Float) -> SIMD3<Float> {
        center + right * (u * halfWidth) + up * (v * halfHeight)
    }

    /// 半屏四角，顺序：左下、右下、右上、左上。
    public var corners: [SIMD3<Float>] {
        [
            point(u: -1, v: -1),
            point(u:  1, v: -1),
            point(u:  1, v:  1),
            point(u: -1, v:  1)
        ]
    }

    /// 设备坐标 → 半屏局部坐标。
    public func localPoint(_ point: SIMD3<Float>) -> SIMD3<Float> {
        let d = point - center
        return SIMD3<Float>(simd_dot(d, right), simd_dot(d, up), simd_dot(d, normal))
    }

    /// 半屏局部坐标 → 设备坐标。
    public func devicePoint(_ local: SIMD3<Float>) -> SIMD3<Float> {
        center + right * local.x + up * local.y + normal * local.z
    }

    /// 以半屏自身为基准的旋转（局部 +X = right，+Y = up，+Z = normal）。
    public var rotation: simd_quatf {
        simd_quatf(simd_float3x3(columns: (right, up, normal)))
    }

    public var transform: RigidTransform {
        RigidTransform(position: center, rotation: rotation)
    }
}

/// 归一化的屏幕矩形（0...1），用于描述视口在半屏中的位置。
public struct UnitRect: Sendable, Equatable {
    public var x: Float
    public var y: Float
    public var width: Float
    public var height: Float

    public init(x: Float, y: Float, width: Float, height: Float) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public static let full = UnitRect(x: 0, y: 0, width: 1, height: 1)
    public static let bottomHalf = UnitRect(x: 0, y: 0, width: 1, height: 0.5)
    public static let topHalf = UnitRect(x: 0, y: 0.5, width: 1, height: 0.5)
}

// MARK: - Math helpers

@inline(__always)
public func clamp(_ value: Float, _ lower: Float, _ upper: Float) -> Float {
    min(max(value, lower), upper)
}

@inline(__always)
public func safeNormalize(_ v: SIMD3<Float>, fallback: SIMD3<Float> = SIMD3<Float>(0, 1, 0)) -> SIMD3<Float> {
    let length = simd_length(v)
    guard length.isFinite, length > 1e-6 else { return fallback }
    return v / length
}

/// 将向量投影到与 `up` 垂直的平面上。
@inline(__always)
public func projectOnPlane(_ v: SIMD3<Float>, up: SIMD3<Float>) -> SIMD3<Float> {
    v - up * simd_dot(v, up)
}

/// 由 up 和 forward 构造正交基，forward 会先垂直于 up 投影。
public func rotationBasis(up rawUp: SIMD3<Float>, forward rawForward: SIMD3<Float>) -> simd_float3x3 {
    let up = safeNormalize(rawUp)
    var forward = projectOnPlane(rawForward, up: up)
    if simd_length(forward) < 1e-5 {
        forward = projectOnPlane(SIMD3<Float>(0, 0, 1), up: up)
    }
    forward = safeNormalize(forward)
    let right = safeNormalize(simd_cross(up, forward))
    let forwardOrtho = safeNormalize(simd_cross(right, up))
    return simd_float3x3(columns: (right, up, forwardOrtho))
}
