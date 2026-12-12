import XCTest
import simd
@testable import Live3DCore

final class ViewportPlannerTests: XCTestCase {

    private let geometry = PanelGeometry()

    func testTwoPlansAlwaysReturned() {
        let eye = geometry.nominalEyeDevice(hingeAngle: .pi)
        let plans = ViewportPlanner.plans(eyeDevice: eye, hingeAngle: .pi, geometry: geometry)

        XCTAssertEqual(plans.count, 2)
        XCTAssertEqual(Set(plans.map(\.panel)), Set(PanelID.allCases))
        XCTAssertTrue(plans.allSatisfy(\.isValid))
    }

    func testCenteredEyeIsValid() {
        let frame = geometry.panelFrame(.floor, hingeAngle: .pi)
        let eye = frame.center + frame.normal * 0.4
        let plan = ViewportPlanner.plan(panel: .floor, eyeDevice: eye, hingeAngle: .pi, geometry: geometry)

        XCTAssertTrue(plan.isValid)
        XCTAssertEqual(plan.distance, 0.4, accuracy: 1e-5)
        XCTAssertEqual(plan.eyeInPanel.x, 0, accuracy: 1e-5)
        XCTAssertEqual(plan.eyeInPanel.y, 0, accuracy: 1e-5)
    }

    func testWallValidAtNinetyDegrees() {
        // 90° 时 wall 仍竖直朝 -Z，眼睛在 -Z 前方有效
        let eye = SIMD3<Float>(0, 0.3, -0.4)
        let plan = ViewportPlanner.plan(panel: .wall, eyeDevice: eye, hingeAngle: .pi / 2, geometry: geometry)

        XCTAssertTrue(plan.isValid)
        XCTAssertGreaterThan(plan.distance, 0.02)
    }

    func testFloorValidWhenEyeAbove() {
        // 90° 时 floor 平放（法线 +Y），眼睛在 floor 上方有效
        let floor = geometry.panelFrame(.floor, hingeAngle: .pi / 2)
        let eye = floor.center + floor.normal * 0.35
        let plan = ViewportPlanner.plan(panel: .floor, eyeDevice: eye, hingeAngle: .pi / 2, geometry: geometry)

        XCTAssertTrue(plan.isValid)
        XCTAssertGreaterThan(plan.distance, 0.02)
    }

    func testCameraTransformLooksAtPanel() {
        let eye = geometry.nominalEyeDevice(hingeAngle: .pi)
        let plan = ViewportPlanner.plan(panel: .wall, eyeDevice: eye, hingeAngle: .pi, geometry: geometry)
        let frame = geometry.panelFrame(.wall, hingeAngle: .pi)

        XCTAssertEqual(plan.cameraTransform.position, eye, accuracy: 1e-6)
        // 相机局部 +Z = 面板法线
        XCTAssertEqual(plan.cameraTransform.rotation.act(SIMD3<Float>(0, 0, 1)), frame.normal, accuracy: 1e-5)
    }

    func testRenderFrameLookup() {
        let eye = geometry.nominalEyeDevice(hingeAngle: .pi)
        let plans = ViewportPlanner.plans(eyeDevice: eye, hingeAngle: .pi, geometry: geometry)
        let floorFrame = geometry.panelFrame(.floor, hingeAngle: .pi)
        let frame = RenderFrame(eyeDevice: eye,
                                gravityDevice: SIMD3<Float>(0, -1, 0),
                                hingeAngle: .pi,
                                plans: plans,
                                floorFrame: floorFrame,
                                trackingState: .tracking,
                                isTracked: true,
                                timestamp: 1)

        XCTAssertEqual(frame.plan(for: .floor)?.panel, .floor)
        XCTAssertEqual(frame.plan(for: .wall)?.panel, .wall)
        XCTAssertEqual(frame.floorFrame.id, .floor)
    }
}

private func XCTAssertEqual(_ a: SIMD3<Float>, _ b: SIMD3<Float>, accuracy: Float,
                            file: StaticString = #filePath, line: UInt = #line) {
    XCTAssertEqual(a.x, b.x, accuracy: accuracy, file: file, line: line)
    XCTAssertEqual(a.y, b.y, accuracy: accuracy, file: file, line: line)
    XCTAssertEqual(a.z, b.z, accuracy: accuracy, file: file, line: line)
}
