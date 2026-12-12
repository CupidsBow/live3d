import SwiftUI
import UIKit
import QuartzCore
import Live3DCore
import Live3DDevice

/// 用一个不可见的 UIView 挂 `UIHingeInteraction`，把 UIKit 的铰链更新喂给 HingeService。
/// 相比 SwiftUI 的 `onHingeChange`，这条路径不依赖实验性的 `canImport(_version:)`。
@available(iOS 27.1, *)
@MainActor
final class HingeProbeUIView: UIView {
    var onReading: ((HingeReading?) -> Void)?

    private var hingeInteraction: UIHingeInteraction?

    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard window != nil, hingeInteraction == nil else { return }

        let interaction = UIHingeInteraction { [weak self] _, update in
            MainActor.assumeIsolated {
                self?.handle(update.hinge)
            }
        }
        addInteraction(interaction)
        hingeInteraction = interaction
    }

    private func handle(_ hinge: UIHinge?) {
        guard let hinge else {
            onReading?(nil)
            return
        }

        let status: HingeReading.Status
        if hinge.status == .closed {
            status = .closed
        } else if hinge.status == .partiallyOpen {
            status = .partiallyOpen
        } else if hinge.status == .fullyOpen {
            status = .fullyOpen
        } else {
            status = .unknown
        }

        onReading?(HingeReading(
            angle: Float(hinge.angle),
            status: status,
            timestamp: CACurrentMediaTime()
        ))
    }
}

@available(iOS 27.1, *)
@MainActor
struct HingeProbe: UIViewRepresentable {
    let service: HingeService

    func makeUIView(context: Context) -> HingeProbeUIView {
        let view = HingeProbeUIView()
        let service = self.service
        view.onReading = { reading in
            Task { @MainActor in
                service.update(reading)
            }
        }
        return view
    }

    func updateUIView(_ uiView: HingeProbeUIView, context: Context) {}
}
