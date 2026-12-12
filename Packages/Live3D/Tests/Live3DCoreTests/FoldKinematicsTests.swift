import XCTest
import simd
@testable import Live3DCore

final class FoldKinematicsTests: XCTestCase {

    private let geometry = PanelGeometry()

    func testFlatPanelsAreCoplanar() {
        let frames = geometry.panelFrames(hingeAngle: .pi)
        let floor = frames[.floor]!
        let wall = frames[.wall]!

        // 展开时两半都竖直朝用户（-Z）
        XCTAssertEqual(floor.normal.z, -1, accuracy: 1e-6)
        XCTAssertEqual(wall.normal.z, -1, accuracy: 1e-6)
        // floor 在铰链下方，wall 在铰链上方
        XCTAssertEqual(floor.center.y, -geometry.panelHeight / 4, accuracy: 1e-6)
        XCTAssertEqual(wall.center.y, geometry.panelHeight / 4, accuracy: 1e-6)
    }

    func testNinetyDegreesFloorFlatWallUpright() {
        let frames = geometry.panelFrames(hingeAngle: .pi / 2)
        let floor = frames[.floor]!
        let wall = frames[.wall]!

        // floor 平放（法线朝上），wall 仍竖直朝用户
        XCTAssertEqual(floor.normal.y, 1, accuracy: 1e-5)
        XCTAssertEqual(wall.normal.z, -1, accuracy: 1e-5)
        // floor 平放：y=0，中心在铰链的 -Z（朝用户）一侧
        XCTAssertEqual(floor.center.y, 0, accuracy: 1e-5)
        XCTAssertEqual(floor.center.z, -geometry.panelHeight / 4, accuracy: 1e-5)
    }

    func testOneHundredTwentyDegreesFloorTilts() {
        let frames = geometry.panelFrames(hingeAngle: 2 * .pi / 3) // 120°
        let floor = frames[.floor]!

        let a: Float = .pi / 3 // π - θ = 60°
        XCTAssertEqual(floor.normal.y, Float(sin(Double(a))), accuracy: 1e-5)
        XCTAssertEqual(floor.normal.z, -Float(cos(Double(a))), accuracy: 1e-5)
    }

    func testCameraStaysOnWall() {
        // 摄像头在竖立半屏上，不随铰链角变化
        let flat = geometry.cameraTransform(hingeAngle: .pi)
        let folded = geometry.cameraTransform(hingeAngle: .pi / 2)
        XCTAssertEqual(flat.position, folded.position, accuracy: 1e-5)
        XCTAssertEqual(flat.rotation.act(SIMD3<Float>(0, 0, 1)).z, -1, accuracy: 1e-5)
    }

    func testFloorRotation() {
        XCTAssertEqual(FoldKinematics.floorRotation(hingeAngle: .pi, geometry: geometry), 0, accuracy: 1e-6)
        XCTAssertEqual(FoldKinematics.floorRotation(hingeAngle: .pi / 2, geometry: geometry), .pi / 2, accuracy: 1e-6)
        XCTAssertTrue(FoldKinematics.isFlat(hingeAngle: .pi))
    }
}

private func XCTAssertEqual(_ a: SIMD3<Float>, _ b: SIMD3<Float>, accuracy: Float,
                            file: StaticString = #filePath, line: UInt = #line) {
    XCTAssertEqual(a.x, b.x, accuracy: accuracy, file: file, line: line)
    XCTAssertEqual(a.y, b.y, accuracy: accuracy, file: file, line: line)
    XCTAssertEqual(a.z, b.z, accuracy: accuracy, file: file, line: line)
}
