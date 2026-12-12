import Foundation
import Observation
import UIKit
import simd
import Live3DCore
import Live3DDevice

@MainActor
@Observable
public final class AppModel {
    public let hinge: HingeService
    public let motion: MotionService

    /// 当前窗口所在屏幕的原生像素尺寸，用来区分 1878×2670（内屏）和 1398×2034（外屏）。
    public private(set) var screenPixelSize: SIMD2<Float> = .zero
    /// 只在真正切换内外屏时变化；避免铰链角度每帧更新导致 SwiftUI 重算。
    public private(set) var displayMode: DisplayMode = .inner

    public init(hinge: HingeService? = nil,
                motion: MotionService? = nil) {
        let hinge = hinge ?? HingeService()
        let motion = motion ?? MotionService()
        self.hinge = hinge
        self.motion = motion
        self.hinge.onUpdate = { [weak self] _ in
            self?.refreshDisplayMode()
        }
        refreshScreenMetrics()
    }

    /// 在屏幕切换/旋转时调用，刷新像素尺寸并重算显示模式。
    public func refreshScreenMetrics() {
        let screen: UIScreen? = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first(where: { $0.isKeyWindow })?
            .screen
        let bounds = (screen ?? UIScreen.main).nativeBounds.size
        screenPixelSize = SIMD2<Float>(Float(bounds.width), Float(bounds.height))
        refreshDisplayMode()
    }

    /// 是否识别为 iPhone Duo（内/外屏尺寸匹配）。普通 iPhone/模拟器为 false。
    public var isDuoDevice: Bool {
        DisplayModeResolver.displayMode(forScreenPixelSize: screenPixelSize) != nil
    }

    private func refreshDisplayMode() {
        let mode = DisplayModeResolver.resolve(hinge: hinge.reading,
                                               screenPixelSize: screenPixelSize)
        if displayMode != mode {
            displayMode = mode
        }
    }
}
