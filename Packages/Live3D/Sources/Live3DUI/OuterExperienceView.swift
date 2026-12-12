import SwiftUI
import Live3DRendering

@MainActor
public struct OuterExperienceView: View {
    public init() {}

    public var body: some View {
        OuterRealityView()
            .ignoresSafeArea()
            .background(Color.black)
    }
}
