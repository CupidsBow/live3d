import XCTest
import simd
@testable import Live3DCore

final class StageTests: XCTestCase {

    func testUprightGravityKeepsModelUpright() {
        let config = StageConfig(depth: -0.5)
        let t = StagePlanner.modelTransform(gravityDevice: SIMD3<Float>(0, -1, 0), config: config)

        let up = t.rotation.act(SIMD3<Float>(0, 1, 0))
        XCTAssertEqual(up.x, 0, accuracy: 1e-5)
        XCTAssertEqual(up.y, 1, accuracy: 1e-5)
        XCTAssertEqual(up.z, 0, accuracy: 1e-5)
        XCTAssertEqual(t.position.z, -0.5, accuracy: 1e-5)
    }

    func testTiltedGravityAlignsUp() {
        let gravity = simd_normalize(SIMD3<Float>(0, -1, -1))
        let t = StagePlanner.modelTransform(gravityDevice: gravity, config: StageConfig())

        let up = t.rotation.act(SIMD3<Float>(0, 1, 0))
        XCTAssertEqual(up.x, -gravity.x, accuracy: 1e-4)
        XCTAssertEqual(up.y, -gravity.y, accuracy: 1e-4)
        XCTAssertEqual(up.z, -gravity.z, accuracy: 1e-4)
    }

    func testBasisIsOrthonormal() {
        let t = StagePlanner.modelTransform(gravityDevice: simd_normalize(SIMD3<Float>(0.3, -1, 0.2)),
                                            config: StageConfig())
        let x = t.rotation.act(SIMD3<Float>(1, 0, 0))
        let y = t.rotation.act(SIMD3<Float>(0, 1, 0))
        let z = t.rotation.act(SIMD3<Float>(0, 0, 1))

        XCTAssertEqual(simd_length(x), 1, accuracy: 1e-5)
        XCTAssertEqual(simd_length(y), 1, accuracy: 1e-5)
        XCTAssertEqual(simd_length(z), 1, accuracy: 1e-5)
        XCTAssertEqual(simd_dot(x, y), 0, accuracy: 1e-5)
        XCTAssertEqual(simd_dot(y, z), 0, accuracy: 1e-5)
        XCTAssertEqual(simd_dot(x, z), 0, accuracy: 1e-5)
    }
}
