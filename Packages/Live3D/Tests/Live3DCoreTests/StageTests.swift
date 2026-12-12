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

    func testFlatFloorKeepsCharacterUprightFacingUser() {
        let t = StagePlanner.modelTransform(floorFrame: horizontalFloor(), config: StageConfig())

        let up = t.rotation.act(SIMD3<Float>(0, 1, 0))
        XCTAssertEqual(up.x, 0, accuracy: 1e-5)
        XCTAssertEqual(up.y, 1, accuracy: 1e-5)
        XCTAssertEqual(up.z, 0, accuracy: 1e-5)

        // 角色局部 +Z（正面）朝向用户（-Z）
        let forward = t.rotation.act(SIMD3<Float>(0, 0, 1))
        XCTAssertEqual(forward.z, -1, accuracy: 1e-5)
        XCTAssertEqual(t.position, .zero, accuracy: 1e-6)
    }

    func testLiftMovesCharacterAlongNormal() {
        let t = StagePlanner.modelTransform(floorFrame: horizontalFloor(),
                                            config: StageConfig(depth: 0.1))
        XCTAssertEqual(t.position.y, 0.1, accuracy: 1e-5)
    }

    func testTiltedFloorKeepsCharacterPerpendicular() {
        // 120° 折叠的倾斜地板
        let floorFrame = geometry.panelFrame(.floor, hingeAngle: 2 * .pi / 3)
        let t = StagePlanner.modelTransform(floorFrame: floorFrame, config: StageConfig())

        let up = t.rotation.act(SIMD3<Float>(0, 1, 0))
        XCTAssertEqual(up.x, floorFrame.normal.x, accuracy: 1e-4)
        XCTAssertEqual(up.y, floorFrame.normal.y, accuracy: 1e-4)
        XCTAssertEqual(up.z, floorFrame.normal.z, accuracy: 1e-4)
    }

    func testBasisIsOrthonormal() {
        let floorFrame = geometry.panelFrame(.floor, hingeAngle: 2 * .pi / 3)
        let t = StagePlanner.modelTransform(floorFrame: floorFrame, config: StageConfig())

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
