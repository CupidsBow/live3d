import XCTest
import simd
@testable import Live3DCore

final class ViewportPlannerTests: XCTestCase {

    private let geometry = PanelGeometry()

    func testTwoPlansAlwaysReturned() {
        let eye = geometry.nominalEyeDevice(hingeAngle: .pi / 2)
        let plans = ViewportPlanner.plans(eyeDevice: eye, hingeAngle: .pi / 2, geometry: geometry)

        XCTAssertEqual(plans.count, 2)
        XCTAssertEqual(Set(plans.map(\.panel)), Set(PanelID.allCases))
        XCTAssertTrue(plans.allSatisfy(\.isValid))
    }

    func testFloorPlanValidWhenEyeAbove() {
        // 90° 时 floor 平放（normal +Y），眼睛在上方有效
        let floor = geometry.panelFrame(.floor, hingeAngle: .pi / 2)
        let eye = floor.center + floor.normal * 0.35
        let plan = ViewportPlanner.plan(panel: .floor, eyeDevice: eye, hingeAngle: .pi / 2, geometry: geometry)

        XCTAssertTrue(plan.isValid)
        XCTAssertGreaterThan(plan.distance, 0.02)
    }

    func testWallPlanValidWhenEyeInFront() {
        // 90° 时 wall 竖直（normal -Z），眼睛在前方有效
        let wall = geometry.panelFrame(.wall, hingeAngle: .pi / 2)
        let eye = wall.center + wall.normal * 0.40
        let plan = ViewportPlanner.plan(panel: .wall, eyeDevice: eye, hingeAngle: .pi / 2, geometry: geometry)

        XCTAssertTrue(plan.isValid)
        XCTAssertGreaterThan(plan.distance, 0.02)
    }

    func testCameraTransformAtEye() {
        let eye = geometry.nominalEyeDevice(hingeAngle: .pi / 2)
        let plan = ViewportPlanner.plan(panel: .wall, eyeDevice: eye, hingeAngle: .pi / 2, geometry: geometry)

        XCTAssertEqual(plan.cameraTransform.position, eye, accuracy: 1e-6)
    }

    func testRenderFrameLookup() {
        let eye = geometry.nominalEyeDevice(hingeAngle: .pi / 2)
        let plans = ViewportPlanner.plans(eyeDevice: eye, hingeAngle: .pi / 2, geometry: geometry)
        let floorFrame = geometry.panelFrame(.floor, hingeAngle: .pi / 2)
        let frame = RenderFrame(eyeDevice: eye,
                                gravityDevice: SIMD3<Float>(0, -1, 0),
                                hingeAngle: .pi / 2,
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
