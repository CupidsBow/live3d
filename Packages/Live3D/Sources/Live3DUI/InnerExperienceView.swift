import SwiftUI
import Live3DDevice
import Live3DRendering

@MainActor
public struct InnerExperienceView: View {
    @State private var model: InnerExperienceModel
    @State private var showSettings = false
    @Environment(\.scenePhase) private var scenePhase
    private let useDualPanel: Bool

    public init(hinge: HingeService, motion: MotionService, useDualPanel: Bool = true) {
        self.useDualPanel = useDualPanel
        _model = State(initialValue: InnerExperienceModel(hinge: hinge, motion: motion))
    }

    public var body: some View {
        ZStack(alignment: .topLeading) {
            Group {
                if useDualPanel {
                    DualPanelView(frameStore: model.frameStore)
                } else {
                    // 普通 iPhone / 模拟器：纯 SwiftUI 预览。
                    // Revyl 的 iOS 27.0 模拟器上 RealityKit 的 Metal host 会崩，这里完全不碰 RealityKit/相机。
                    StaticPreviewView()
                }
            }
            .ignoresSafeArea()

            // 左上角 80×80 的隐形长按热区：RealityView 可能吞掉手势
            Color.clear
                .frame(width: 80, height: 80)
                .contentShape(Rectangle())
                .onLongPressGesture(minimumDuration: 0.8) {
                    model.showHUD.toggle()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            if model.showHUD {
                DebugHUD(model: model) {
                    showSettings = true
                }
                .padding(12)
            }

            if let error = model.tracking.lastError {
                Text("相机不可用：\(error)")
                    .font(.footnote)
                    .foregroundStyle(.white)
                    .padding(10)
                    .background(Color.black.opacity(0.6), in: RoundedRectangle(cornerRadius: 8))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                    .padding(.bottom, 24)
            }
        }
        .background(Color.black)
        .onAppear {
            if useDualPanel { model.start() }
        }
        .onDisappear {
            model.stop()
        }
        .onChange(of: useDualPanel) { _, dual in
            if dual { model.start() } else { model.stop() }
        }
        .onChange(of: scenePhase) { _, phase in
            guard useDualPanel else { return }
            switch phase {
            case .active:
                model.start()
            case .background:
                model.stop()
            default:
                break
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView(model: model)
        }
        .statusBarHidden(true)
    }
}


/// 非 Duo 设备/模拟器上的稳定预览，不依赖 RealityKit 或摄像头。
@MainActor
private struct StaticPreviewView: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [
                Color(red: 0.04, green: 0.10, blue: 0.14),
                Color.black
            ], startPoint: .top, endPoint: .bottom)

            VStack(spacing: 18) {
                Image(systemName: "person.crop.rectangle.stack.fill")
                    .font(.system(size: 88))
                    .foregroundStyle(.teal)

                Text("Live3D")
                    .font(.system(size: 34, weight: .bold))

                Text("iPhone Duo 3D 预览")
                    .font(.headline)
                    .foregroundStyle(.secondary)

                Text("当前设备不是 iPhone Duo，已切换到单屏预览模式。\n在 Duo 真机上会启用双视口与头部追踪。")
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 32)
            }
            .foregroundStyle(.white)
        }
        .ignoresSafeArea()
    }
}
