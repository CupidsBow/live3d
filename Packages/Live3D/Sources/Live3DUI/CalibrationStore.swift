import Foundation
import Observation
import Live3DCore

@MainActor
@Observable
public final class CalibrationStore {
    private static let key = "Live3D.calibration.v1"

    public var profile: CalibrationProfile {
        didSet { save() }
    }

    public init() {
        if let data = UserDefaults.standard.data(forKey: Self.key),
           let decoded = try? JSONDecoder().decode(CalibrationProfile.self, from: data) {
            profile = decoded
        } else {
            profile = .default
        }
    }

    public func reset() {
        profile = .default
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(profile) else { return }
        UserDefaults.standard.set(data, forKey: Self.key)
    }
}
