import Foundation
import Observation
import CoreMotion
import QuartzCore
import Live3DCore

/// 设备重力方向（设备坐标系）。视差不需要绝对朝向/指南针，只需要重力。
@MainActor
@Observable
public final class MotionService: MotionProviding {
    public private(set) var sample: MotionSample?
    public private(set) var isRunning = false

    private let manager = CMMotionManager()

    public init() {
        manager.deviceMotionUpdateInterval = 1.0 / 60.0
    }

    public func start() {
        guard !isRunning, manager.isDeviceMotionAvailable else { return }
        isRunning = true
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let motion else { return }
            let g = motion.gravity
            self.sample = MotionSample(
                gravity: SIMD3<Float>(Float(g.x), Float(g.y), Float(g.z)),
                timestamp: motion.timestamp
            )
        }
    }

    public func stop() {
        guard isRunning else { return }
        manager.stopDeviceMotionUpdates()
        isRunning = false
    }

    /// 模拟器/预览用。
    public func updateMock(gravity: SIMD3<Float>) {
        sample = MotionSample(gravity: gravity, timestamp: CACurrentMediaTime())
    }
}
