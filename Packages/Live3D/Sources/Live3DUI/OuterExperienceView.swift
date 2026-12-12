import SwiftUI
import Live3DRendering

@MainActor
public struct OuterExperienceView: View {
    public init() {}

    public var body: some View {
        ZStack(alignment: .bottomTrailing) {
            OuterRealityView()
                .ignoresSafeArea()
                .background(Color.black)
            Text("Model: MiyRain")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.45))
                .padding(8)
                .allowsHitTesting(false)
        }
    }
}
