import SwiftUI
import Live3DCore

@MainActor
struct SettingsView: View {
    let model: InnerExperienceModel
    @Bindable var calibration: CalibrationStore
    @Environment(\.dismiss) private var dismiss

    init(model: InnerExperienceModel) {
        self.model = model
        _calibration = Bindable(wrappedValue: model.calibration)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("测距") {
                    valueRow("瞳距", value: calibration.profile.ipdMeters * 1000, unit: "mm")
                    Slider(value: $calibration.profile.ipdMeters, in: 0.050...0.075)
                    valueRow("距离偏置", value: calibration.profile.distanceBias * 1000, unit: "mm")
                    Slider(value: $calibration.profile.distanceBias, in: -0.100...0.100)
                    valueRow("焦距缩放", value: calibration.profile.focalScale, unit: "×")
                    Slider(value: $calibration.profile.focalScale, in: 0.5...1.5)
                }

                Section("摄像头位置（竖立半屏局部坐标）") {
                    valueRow("X", value: calibration.profile.cameraOffsetX * 1000, unit: "mm")
                    Slider(value: $calibration.profile.cameraOffsetX, in: -0.030...0.030)
                    valueRow("Y", value: calibration.profile.cameraOffsetY * 1000, unit: "mm")
                    Slider(value: $calibration.profile.cameraOffsetY, in: -0.030...0.060)
                    Toggle("图像未镜像（翻转 X）", isOn: $calibration.profile.cameraFlipX)
                    Stepper(value: $calibration.profile.cameraRotationAngle, in: 0...270, step: 90) {
                        Text("画面旋转：" + String(format: "%.0f°", Double(calibration.profile.cameraRotationAngle)))
                    }
                    Toggle("画面镜像", isOn: $calibration.profile.cameraMirrored)
                    Text("旋转/镜像修改后需重启 App。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("角色与舞台") {
                    valueRow("角色抬升", value: calibration.profile.stageDepth * 1000, unit: "mm")
                    Slider(value: $calibration.profile.stageDepth, in: -0.10...0.50)
                    valueRow("模型缩放", value: calibration.profile.modelScale, unit: "×")
                    Slider(value: $calibration.profile.modelScale, in: 0.3...2.0)
                    valueRow("模型朝向", value: calibration.profile.modelFacingYaw * 180 / .pi, unit: "°")
                    Slider(value: $calibration.profile.modelFacingYaw, in: -Float.pi...Float.pi)
                }

                Section("摄像头") {
                    TextField("uniqueID（留空自动选择）",
                              text: Binding(
                                get: { calibration.profile.cameraUniqueID ?? "" },
                                set: { calibration.profile.cameraUniqueID = $0.isEmpty ? nil : $0 }
                              ))
                    Text("修改后需重启 App 生效。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section {
                    Button("恢复默认", role: .destructive) {
                        calibration.reset()
                    }
                }

                Section("说明") {
                    Text("调整会实时保存并生效。若上下两半屏（墙/地板）接缝不连续，优先检查摄像头 X/Y 偏移；若模型大小或位置不对，调整角色抬升、模型缩放或朝向。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("设置")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    private func valueRow(_ title: String, value: Float, unit: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(String(format: "%.1f", value) + " " + unit)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
    }
}
