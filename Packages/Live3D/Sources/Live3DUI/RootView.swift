import SwiftUI
import Live3DCore
import Live3DDevice

@MainActor
public struct RootView: View {
    @State private var appModel = AppModel()
    @Environment(\.scenePhase) private var scenePhase

    public init() {}

    public var body: some View {
        GeometryReader { proxy in
            Group {
                switch appModel.displayMode {
                case .outer:
                    OuterExperienceView()
                case .inner:
                    InnerExperienceView(hinge: appModel.hinge, motion: appModel.motion, useDualPanel: appModel.isDuoDevice)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onAppear {
                appModel.refreshScreenMetrics()
            }
            .onChange(of: proxy.size) { _, _ in
                appModel.refreshScreenMetrics()
            }
        }
        .background {
            if #available(iOS 27.1, *) {
                HingeProbe(service: appModel.hinge)
                    .frame(width: 1, height: 1)
                    .allowsHitTesting(false)
            } else {
                Color.clear.frame(width: 1, height: 1)
            }
        }
        .preferredColorScheme(.dark)
        .statusBarHidden(true)
        .background(Color.black.ignoresSafeArea())
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                appModel.refreshScreenMetrics()
            }
        }
    }
}
