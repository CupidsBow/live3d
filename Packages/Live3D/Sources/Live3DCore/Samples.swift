import Foundation
import simd

public struct HingeReading: Sendable, Equatable {
    public enum Status: String, Sendable, Codable {
        case closed
        case partiallyOpen
        case fullyOpen
        case unknown
    }

    /// 弧度。0 = 合上，π = 完全展开。
    public var angle: Float
    public var status: Status
    public var timestamp: TimeInterval

    public init(angle: Float, status: Status, timestamp: TimeInterval = 0) {
        self.angle = angle
        self.status = status
        self.timestamp = timestamp
    }

    public var clampedAngle: Float {
        clamp(angle, 0, .pi)
    }

    public var degrees: Double {
        Double(angle) * 180.0 / .pi
    }
}

public struct MotionSample: Sendable, Equatable {
    /// 设备坐标系下的重力方向（单位向量，指向地心）。CoreMotion 的坐标系与我们的 Device 坐标系一致：
    /// +X 右、+Y 上、+Z 从屏幕指向用户。
    public var gravity: SIMD3<Float>
    public var timestamp: TimeInterval

    public init(gravity: SIMD3<Float>, timestamp: TimeInterval = 0) {
        self.gravity = gravity
        self.timestamp = timestamp
    }

    public var up: SIMD3<Float> {
        safeNormalize(-gravity, fallback: SIMD3<Float>(0, 1, 0))
    }
}

public struct EyeSample: Sendable, Equatable {
    public enum TrackingState: String, Sendable, Codable {
        case tracking
        case lowConfidence
        case lost
    }

    /// 相机坐标系：+X 右、+Y 上、+Z 从屏幕指向用户（米）。
    public var positionCamera: SIMD3<Float>
    public var confidence: Float
    public var state: TrackingState
    public var timestamp: TimeInterval

    public init(positionCamera: SIMD3<Float>,
                confidence: Float,
                state: TrackingState,
                timestamp: TimeInterval) {
        self.positionCamera = positionCamera
        self.confidence = confidence
        self.state = state
        self.timestamp = timestamp
    }

    public static func lost(timestamp: TimeInterval = 0) -> EyeSample {
        EyeSample(positionCamera: .zero, confidence: 0, state: .lost, timestamp: timestamp)
    }
}

public enum DisplayMode: String, Sendable, Codable {
    case outer
    case inner
}

public enum DisplayModeResolver {
    /// 内屏/外屏的原生像素尺寸（iPhone Duo）。
    public static let innerPixelSize = SIMD2<Float>(1878, 2670)
    public static let outerPixelSize = SIMD2<Float>(1398, 2034)

    /// 优先用屏幕像素尺寸判断（内外屏分辨率不同），拿不到时退回铰链状态。
    /// - `.closed` → 外屏（帐篷模式下铰链可能是 closed 但角度大于 0，仍在外屏）
    /// - `.partiallyOpen` / `.fullyOpen` → 内屏
    /// - 无铰链信息 → 内屏（普通设备 / 模拟器）
    public static func resolve(hinge: HingeReading?,
                               screenPixelSize: SIMD2<Float>? = nil) -> DisplayMode {
        if let size = screenPixelSize,
           let mode = displayMode(forScreenPixelSize: size) {
            return mode
        }

        guard let hinge else { return .inner }
        switch hinge.status {
        case .closed:
            return .outer
        case .partiallyOpen, .fullyOpen:
            return .inner
        case .unknown:
            return .inner
        }
    }

    public static func displayMode(forScreenPixelSize size: SIMD2<Float>) -> DisplayMode? {
        guard size.x > 0, size.y > 0 else { return nil }

        if matches(size, innerPixelSize) || matches(size, swapped(innerPixelSize)) {
            return .inner
        }
        if matches(size, outerPixelSize) || matches(size, swapped(outerPixelSize)) {
            return .outer
        }
        return nil
    }

    private static func swapped(_ size: SIMD2<Float>) -> SIMD2<Float> {
        SIMD2<Float>(size.y, size.x)
    }

    private static func matches(_ a: SIMD2<Float>, _ b: SIMD2<Float>) -> Bool {
        guard b.x > 0, b.y > 0 else { return false }
        return abs(a.x - b.x) / b.x < 0.02 && abs(a.y - b.y) / b.y < 0.02
    }
}
