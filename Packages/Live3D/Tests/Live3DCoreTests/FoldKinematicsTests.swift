import XCTest
import simd
@testable import Live3DCore

final class FoldKinematicsTests: XCTestCase {

    private let geometry = PanelGeometry()

    func testFlatPanelsAreCoplanar() {
        let frames = geometry.panelFrames(hingeAngle: .pi)
        let left = frames[.left]!
        let right = frames[.right]!

        XCTAssertEqual(left.center.x, -geometry.innerWidth / 4, accuracy: 1e-6)
        XCTAssertEqual(right.center.x,  geometry.innerWidth / 4, accuracy: 1e-6)
        XCTAssertEqual(right.center.z, 0, accuracy: 1e-6)
        XCTAssertEqual(right.normal.z, 1, accuracy: 1e-6)

        // 左半屏右边缘与右半屏左边缘重合于 x = 0
        XCTAssertEqual(left.point(u: 1, v: 0).x, 0, accuracy: 1e-6)
        XCTAssertEqual(right.point(u: -1, v: 0).x, 0, accuracy: 1e-6)
    }

    func testNinetyDegreesFoldsTowardViewer() {
        let frames = geometry.panelFrames(hingeAngle: .pi / 2)
        let right = frames[.right]!

        // 默认 sign = -1：右半屏中心转到 +Z（朝用户），法线转到 -X
        XCTAssertEqual(right.center.x, 0, accuracy: 1e-5)
        XCTAssertEqual(right.center.z, geometry.innerWidth / 4, accuracy: 1e-5)
        XCTAssertEqual(right.normal.x, -1, accuracy: 1e-5)
        XCTAssertEqual(right.normal.z, 0, accuracy: 1e-5)
    }

    func testOneHundredTwentyDegrees() {
        let frames = geometry.panelFrames(hingeAngle: 2 * .pi / 3) // 120°
        let right = frames[.right]!

        let angle: Float = .pi / 3 // 折叠偏差 60°
        XCTAssertEqual(right.normal.x, -Float(sin(Double(angle))), accuracy: 1e-5)
        XCTAssertEqual(right.normal.z, Float(cos(Double(angle))), accuracy: 1e-5)
    }

    func testClosedOverlapsLeft() {
        let frames = geometry.panelFrames(hingeAngle: 0)
        let left = frames[.left]!
        let right = frames[.right]!

        XCTAssertEqual(right.center.x, left.center.x, accuracy: 1e-5)
        XCTAssertEqual(right.center.z, left.center.z, accuracy: 1e-5)
        XCTAssertEqual(right.normal.z, -1, accuracy: 1e-5)
    }

    func testCameraMovesWithRightPanel() {
        let flat = geometry.cameraTransform(hingeAngle: .pi)
        let folded = geometry.cameraTransform(hingeAngle: .pi / 2)

        XCTAssertNotEqual(flat.position, folded.position)
        XCTAssertEqual(folded.rotation.act(SIMD3<Float>(0, 0, 1)),
                       geometry.panelFrame(.right, hingeAngle: .pi / 2).normal,
                       accuracy: 1e-5)
    }

    func testRelativeFoldRotationSign() {
        XCTAssertEqual(FoldKinematics.relativeFoldRotation(hingeAngle: .pi, geometry: geometry), 0, accuracy: 1e-6)
        XCTAssertEqual(FoldKinematics.relativeFoldRotation(hingeAngle: .pi / 2, geometry: geometry), -.pi / 2, accuracy: 1e-6)
        XCTAssertTrue(FoldKinematics.isFlat(hingeAngle: .pi))
    }
}

private func XCTAssertEqual(_ a: SIMD3<Float>, _ b: SIMD3<Float>, accuracy: Float,
                            file: StaticString = #filePath, line: UInt = #line) {
    XCTAssertEqual(a.x, b.x, accuracy: accuracy, file: file, line: line)
    XCTAssertEqual(a.y, b.y, accuracy: accuracy, file: file, line: line)
    XCTAssertEqual(a.z, b.z, accuracy: accuracy, file: file, line: line)
}
