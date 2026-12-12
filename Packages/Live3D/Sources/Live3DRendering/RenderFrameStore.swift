import Foundation
import Observation
import Live3DCore

/// 每帧由 DisplayLink 写入、两个 RealityView 读取。刻意不做 Observable，
/// 避免每帧触发 SwiftUI 重绘。
@MainActor
public final class RenderFrameStore {
    public var frame: RenderFrame?
    public var stageConfig: StageConfig

    public init(frame: RenderFrame? = nil,
                stageConfig: StageConfig = StageConfig()) {
        self.frame = frame
        self.stageConfig = stageConfig
    }
}
