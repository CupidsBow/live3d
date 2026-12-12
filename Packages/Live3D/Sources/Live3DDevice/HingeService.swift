import Foundation
import Observation
import Live3DCore

/// 铰链状态的可观察容器。DeviceHinge → HingeReading 的映射在 UI 层完成
/// （只有 SwiftUI 的 onHingeChange 能直接拿到 DeviceHinge）。
@MainActor
@Observable
public final class HingeService: HingeProviding {
    public private(set) var reading: HingeReading?

    /// 铰链变化回调（主线程）。AppModel 用它来刷新显示模式，避免 SwiftUI 每帧重算。
    public var onUpdate: ((HingeReading?) -> Void)?

    public init(reading: HingeReading? = nil) {
        self.reading = reading
    }

    public func update(_ newReading: HingeReading?) {
        reading = newReading
        onUpdate?(newReading)
    }

    public func update(angle: Float, status: HingeReading.Status, timestamp: TimeInterval = 0) {
        update(HingeReading(angle: angle, status: status, timestamp: timestamp))
    }

    public func clear() {
        update(nil)
    }

    /// 模拟器/预览用：手动设置一个固定的折叠状态。
    public func setSimulated(angle: Float, status: HingeReading.Status = .partiallyOpen) {
        update(HingeReading(angle: angle, status: status, timestamp: 0))
    }
}
