import XCTest
import simd
@testable import Live3DCore

final class StageTests: XCTestCase {

    private let geometry = PanelGeometry()

    private func horizontalFloor() -> PanelFrame {
        PanelFrame(id: .floor,
                   center: .zero,
                   right: SIMD3<Float>(1, 0, 0),
                   up: SIMD3<Float>(0, 0, 1),
                   normal: SIMD3<Float>(0, 1, 0),
                   halfWidth: 1,
                   halfHeight: 1)
    }

    func testCharacterStandsAtOriginFacingUser() {
        let t = StagePlanner.modelTransform(floorFrame: horizontalFloor(), config: StageConfig())

        // 人物站原点（脚踩 (0,0,0)）
        XCTAssertEqual(t.position, .zero, accuracy: 1e-6)
        // 站立方向 +Y
        let up = t.rotation.act(SIMD3<Float>(0, 1, 0))
        XCTAssertEqual(up, SIMD3<Float>(0, 1, 0), accuracy: 1e-5)
        // 正面朝用户（-Z）
        let forward = t.rotation.act(SIMD3<Float>(0, 0, 1))
        XCTAssertEqual(forward, SIMD3<Float>(0, 0, -1), accuracy: 1e-5)
    }

    func testLiftMovesCharacterAlongNormal() {
        let t = StagePlanner.modelTransform(floorFrame: horizontalFloor(),
                                            config: StageConfig(depth: 0.1))
        XCTAssertEqual(t.position.y, 0.1, accuracy: 1e-5)
    }

    func testBasisIsOrthonormal() {
        let wall = geometry.panelFrame(.wall, hingeAngle: 2 * .pi / 3)  // 120° 倾斜上屏
        let t = StagePlanner.modelTransform(floorFrame: wall, config: StageConfig())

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

private func XCTAssertEqual(_ a: SIMD3<Float>, _ b: SIMD3<Float>, accuracy: Float,
                            file: StaticString = #filePath, line: UInt = #line) {
    XCTAssertEqual(a.x, b.x, accuracy: accuracy, file: file, line: line)
    XCTAssertEqual(a.y, b.y, accuracy: accuracy, file: file, line: line)
    XCTAssertEqual(a.z, b.z, accuracy: accuracy, file: file, line: line)
}
