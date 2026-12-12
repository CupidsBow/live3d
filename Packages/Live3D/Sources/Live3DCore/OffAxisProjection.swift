import Foundation
import simd

/// 离轴透视投影（Kooima 形式），使用 RealityKit 约定：
/// 相机看向 -Z、reverse-Z、无限远平面（clip.w = -z，clip.z = near）。
public enum OffAxisProjection {

    public struct Tangents: Sendable, Equatable {
        public var left: Float
        public var right: Float
        public var bottom: Float
        public var top: Float

        public init(left: Float, right: Float, bottom: Float, top: Float) {
            self.left = left
            self.right = right
            self.bottom = bottom
            self.top = top
        }

        public var width: Float { right - left }
        public var height: Float { top - bottom }

        public var isFinite: Bool {
            left.isFinite && right.isFinite && bottom.isFinite && top.isFinite
        }
    }

    /// 眼睛相对半屏平面的距离（沿法线，眼睛在前方时为正）。
    public static func eyeDistance(eye: SIMD3<Float>, frame: PanelFrame) -> Float {
        simd_dot(eye - frame.center, frame.normal)
    }

    /// 由眼睛位置和半屏矩形计算相机空间中的四个切线。
    ///
    /// 相机空间：+X = 半屏 right，+Y = 半屏 up，-Z = 看向屏幕（屏幕在 z = -distance）。
    public static func tangents(eye: SIMD3<Float>, frame: PanelFrame) -> Tangents? {
        let distance = eyeDistance(eye: eye, frame: frame)
        guard distance.isFinite, distance > 1e-4 else { return nil }

        var xs: [Float] = []
        var ys: [Float] = []
        xs.reserveCapacity(4)
        ys.reserveCapacity(4)

        for corner in frame.corners {
            let d = corner - eye
            xs.append(simd_dot(d, frame.right) / distance)
            ys.append(simd_dot(d, frame.up) / distance)
        }

        guard let left = xs.min(), let right = xs.max(),
              let bottom = ys.min(), let top = ys.max() else { return nil }

        let tangents = Tangents(left: left, right: right, bottom: bottom, top: top)
        guard tangents.isFinite,
              tangents.width > 1e-6,
              tangents.height > 1e-6,
              tangents.width < 1e4,
              tangents.height < 1e4 else { return nil }

        return tangents
    }

    /// 构造 reverse-Z、无限远平面的离轴投影矩阵。
    public static func matrix(tangents: Tangents, near: Float = 0.01) -> simd_float4x4 {
        let width = tangents.width
        let height = tangents.height
        guard width.isFinite, height.isFinite, width > 1e-6, height > 1e-6,
              near.isFinite, near > 0 else {
            return matrix_identity_float4x4
        }

        let xScale = 2 / width
        let yScale = 2 / height
        let shiftX = -(tangents.right + tangents.left) / width
        let shiftY = -(tangents.top + tangents.bottom) / height

        // clip.w = -z；clip.z = near（near 平面映射到 1，无穷远映射到 0）。
        return simd_float4x4(columns: (
            SIMD4<Float>(xScale, 0, 0, 0),
            SIMD4<Float>(0, yScale, 0, 0),
            SIMD4<Float>(-shiftX, -shiftY, 0, -1),
            SIMD4<Float>(0, 0, near, 0)
        ))
    }

    /// 便捷方法：眼睛 + 半屏 → 投影矩阵。
    public static func matrix(eye: SIMD3<Float>, frame: PanelFrame, near: Float = 0.01) -> simd_float4x4? {
        guard let tangents = tangents(eye: eye, frame: frame) else { return nil }
        return matrix(tangents: tangents, near: near)
    }

    /// 把相机空间点投影到 NDC（用于单测/调试）。相机空间点必须在 z < 0。
    public static func normalizedDeviceCoordinates(
        ofCameraPoint point: SIMD3<Float>,
        matrix: simd_float4x4
    ) -> SIMD3<Float>? {
        guard point.z < 0 else { return nil }
        let clip = matrix * SIMD4<Float>(point, 1)
        guard abs(clip.w) > 1e-9 else { return nil }
        return SIMD3<Float>(clip.x / clip.w, clip.y / clip.w, clip.z / clip.w)
    }
}
