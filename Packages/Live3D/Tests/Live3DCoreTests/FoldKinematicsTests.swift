import XCTest
import simd
@testable import Live3DCore

final class FoldKinematicsTests: XCTestCase {

    private let geometry = PanelGeometry()

    func testFlatPanelsAreCoplanar() {
        let frames = geometry.panelFrames(hingeAngle: .pi)
        let floor = frames[.floor]!
        let wall = frames[.wall]!

        // 展开时两半都平放（normal +Y）
        XCTAssertEqual(floor.normal.y, 1, accuracy: 1e-6)
        XCTAssertEqual(wall.normal.y, 1, accuracy: 1e-6)
        // floor 中心在原点
        XCTAssertEqual(floor.center, .zero, accuracy: 1e-6)
        // wall 中心在铰链 +Z 方向（展开共面，在 y=0 平面）
        XCTAssertEqual(wall.center.z, geometry.panelHeight / 2, accuracy: 1e-6)
        XCTAssertEqual(wall.center.y, 0, accuracy: 1e-6)
    }

    func testNinetyDegreesFloorFlatWallUpright() {
        let frames = geometry.panelFrames(hingeAngle: .pi / 2)
        let floor = frames[.floor]!
        let wall = frames[.wall]!

        // floor 恒平放（normal +Y），中心在原点
        XCTAssertEqual(floor.normal.y, 1, accuracy: 1e-5)
        XCTAssertEqual(floor.center, .zero, accuracy: 1e-5)
        // wall 竖直朝用户（normal -Z），中心在铰链上方
        XCTAssertEqual(wall.normal.z, -1, accuracy: 1e-5)
        XCTAssertEqual(wall.center.y, geometry.halfDepth, accuracy: 1e-5)
        XCTAssertEqual(wall.center.z, geometry.hingeZ, accuracy: 1e-5)
    }

    func testFloorDoesNotMoveWithHinge() {
        // floor 恒平放，铰链角变化不改变它
        let flat = geometry.panelFrame(.floor, hingeAngle: .pi)
        let folded = geometry.panelFrame(.floor, hingeAngle: .pi / 2)
        XCTAssertEqual(flat.center, folded.center, accuracy: 1e-5)
        XCTAssertEqual(flat.normal, folded.normal, accuracy: 1e-5)
    }

    func testCameraStaysOnWall() {
        // 摄像头在上屏，随折叠角变化（wall 位姿变了）
        let flat = geometry.cameraTransform(hingeAngle: .pi)
        let folded = geometry.cameraTransform(hingeAngle: .pi / 2)
        XCTAssertNotEqual(flat.position, folded.position)
        // 折叠时摄像头光轴沿 wall 法线（-Z）
        XCTAssertEqual(folded.rotation.act(SIMD3<Float>(0, 0, 1)).z, -1, accuracy: 1e-5)
    }

    func testFoldRotation() {
        XCTAssertEqual(FoldKinematics.foldRotation(hingeAngle: .pi, geometry: geometry), 0, accuracy: 1e-6)
        XCTAssertEqual(FoldKinematics.foldRotation(hingeAngle: .pi / 2, geometry: geometry), .pi / 2, accuracy: 1e-6)
        XCTAssertTrue(FoldKinematics.isFlat(hingeAngle: .pi))
    }
}

private func XCTAssertEqual(_ a: SIMD3<Float>, _ b: SIMD3<Float>, accuracy: Float,
                            file: StaticString = #filePath, line: UInt = #line) {
    XCTAssertEqual(a.x, b.x, accuracy: accuracy, file: file, line: line)
    XCTAssertEqual(a.y, b.y, accuracy: accuracy, file: file, line: line)
    XCTAssertEqual(a.z, b.z, accuracy: accuracy, file: file, line: line)
}
