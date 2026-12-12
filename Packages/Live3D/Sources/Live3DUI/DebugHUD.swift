import SwiftUI

@MainActor
struct DebugHUD: View {
    let model: InnerExperienceModel
    let onSettings: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(String(format: "hinge  %.0f°", model.hingeDegrees))
            Text("eye    " + model.eyeText)
            Text("panel  " + model.planText)
            Text("track  " + model.trackingText)
            Text(String(format: "fps    %.0f", model.fps))

            HStack(spacing: 12) {
                Button("设置") { onSettings() }
                Button("隐藏") { model.showHUD = false }
            }
            .font(.system(size: 12, weight: .semibold))
            .padding(.top, 2)
        }
        .font(.system(size: 11, design: .monospaced))
        .foregroundStyle(.white)
        .padding(10)
        .background(Color.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 8))
    }
}
