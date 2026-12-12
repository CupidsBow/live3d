import SwiftUI
import UIKit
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

    private var isSimulator: Bool {
        #if targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }

    public var body: some View {
        ZStack(alignment: .topLeading) {
            Group {
                if useDualPanel {
                    DualPanelView(frameStore: model.frameStore)
                } else if isSimulator {
                    // Revyl 的 iOS 27.0 模拟器上 RealityKit 的 Metal host 会崩，
                    // 模拟器环境保留纯 SwiftUI 预览；实体非 Duo iPhone 会走下面的正视视角。
                    StaticPreviewView()
                } else {
                    // 非 Duo 实体 iPhone：与 Duo 副屏相同的正视视角内容。
                    OuterRealityView()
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

            if useDualPanel || !isSimulator {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Text("Model: MiyRain")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.45))
                    }
                }
                .padding(8)
                .allowsHitTesting(false)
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
    private var previewImage: UIImage? {
        if let image = UIImage(named: "CharacterPreview") { return image }
        guard let url = Bundle.main.url(forResource: "CharacterPreview", withExtension: "png") else { return nil }
        return UIImage(contentsOfFile: url.path)
    }

    private var videoURL: URL? {
        Bundle.main.url(forResource: "CharacterDance", withExtension: "mp4")
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.black.ignoresSafeArea()

            if let videoURL {
                LoopingVideoView(url: videoURL)
                    .ignoresSafeArea()
            } else if let previewImage {
                Image(uiImage: previewImage)
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()
            } else {
                fallback
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            if videoURL != nil || previewImage != nil {
                LinearGradient(colors: [.clear, .black.opacity(0.88)],
                               startPoint: .center, endPoint: .bottom)
                    .frame(height: 240)
                    .allowsHitTesting(false)

                VStack(spacing: 6) {
                    Text("Live3D")
                        .font(.system(size: 30, weight: .bold))
                    Text("正视视角预览 · 实体 iPhone 默认显示此画面")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Text("Duo 真机启用双视口与头部追踪")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                    Text("Model: MiyRain")
                        .font(.caption2)
                        .foregroundStyle(.quaternary)
                }
                .foregroundStyle(.white)
                .padding(.bottom, 30)
            }
        }
        .ignoresSafeArea()
    }

    private var fallback: some View {
        VStack(spacing: 18) {
            Image(systemName: "person.crop.rectangle.stack.fill")
                .font(.system(size: 88))
                .foregroundStyle(.teal)

            Text("Live3D")
                .font(.system(size: 34, weight: .bold))

            Text("iPhone Duo 3D 预览")
                .font(.headline)
                .foregroundStyle(.secondary)

            Text("模拟器环境：当前显示单屏预览。\n实体 iPhone 默认显示 Duo 副屏的正视视角；Duo 真机启用双视口与头部追踪。")
                .font(.footnote)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 32)
        }
        .foregroundStyle(.white)
    }
}
