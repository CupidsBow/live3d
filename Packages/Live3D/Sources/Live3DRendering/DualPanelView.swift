import Foundation
import SwiftUI
import RealityKit
import Live3DCore

/// 内屏：横屏笔记本式，竖立半屏（wall）在上、平放半屏（floor）在下，
/// 各一个 RealityView，各自使用自己的离轴投影。
@MainActor
public struct DualPanelView: View {
    private let frameStore: RenderFrameStore

    public init(frameStore: RenderFrameStore) {
        self.frameStore = frameStore
    }

    public var body: some View {
        VStack(spacing: 0) {
            PanelSceneView(panel: .wall, frameStore: frameStore)
            PanelSceneView(panel: .floor, frameStore: frameStore)
        }
        .background(Color.black)
    }
}

@MainActor
private struct PanelSceneView: View {
    let panel: PanelID
    let frameStore: RenderFrameStore

    @State private var host: PanelSceneHost

    init(panel: PanelID, frameStore: RenderFrameStore) {
        self.panel = panel
        self.frameStore = frameStore
        _host = State(initialValue: PanelSceneHost(panel: panel, frameStore: frameStore))
    }

    var body: some View {
        RealityView { content in
            host.attach(to: &content)
        }
        .ignoresSafeArea()
    }
}
