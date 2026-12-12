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

    func testCenteredLeftEyeIsValid() {
        let frame = geometry.panelFrame(.left, hingeAngle: .pi)
        let eye = frame.center + frame.normal * 0.4
        let plan = ViewportPlanner.plan(panel: .left, eyeDevice: eye, hingeAngle: .pi, geometry: geometry)

        XCTAssertTrue(plan.isValid)
        XCTAssertEqual(plan.distance, 0.4, accuracy: 1e-5)
        XCTAssertEqual(plan.eyeInPanel.x, 0, accuracy: 1e-5)
        XCTAssertEqual(plan.eyeInPanel.y, 0, accuracy: 1e-5)
    }

    func testRightPanelIsInvalidAtNinetyDegreesOnHingeAxis() {
        // 90° 时，铰链轴正前方的点恰好落在右半屏平面内 → 距离为 0 → 无效
        let eye = SIMD3<Float>(0, 0, 0.4)
        let rightPlan = ViewportPlanner.plan(panel: .right, eyeDevice: eye, hingeAngle: .pi / 2, geometry: geometry)

        XCTAssertFalse(rightPlan.isValid)
        XCTAssertEqual(rightPlan.distance, 0, accuracy: 1e-3)
    }

    func testRightPanelValidWhenUserIsInFrontOfItsFace() {
        // 90° 时右半屏法线朝 -X，用户位于左侧才看得到它的正面
        let eye = SIMD3<Float>(-0.20, 0.05, 0.35)
        let rightPlan = ViewportPlanner.plan(panel: .right, eyeDevice: eye, hingeAngle: .pi / 2, geometry: geometry)

        XCTAssertTrue(rightPlan.isValid)
        XCTAssertGreaterThan(rightPlan.distance, 0.02)
    }

    func testCameraTransformLooksAtPanel() {
        let eye = geometry.nominalEyeDevice(hingeAngle: .pi)
        let plan = ViewportPlanner.plan(panel: .left, eyeDevice: eye, hingeAngle: .pi, geometry: geometry)
        let frame = geometry.panelFrame(.left, hingeAngle: .pi)

        XCTAssertEqual(plan.cameraTransform.position, eye, accuracy: 1e-6)
        // 相机局部 +Z = 面板法线，-Z 指向屏幕
        XCTAssertEqual(plan.cameraTransform.rotation.act(SIMD3<Float>(0, 0, 1)), frame.normal, accuracy: 1e-5)
    }

    func testRenderFrameLookup() {
        let eye = geometry.nominalEyeDevice(hingeAngle: .pi)
        let plans = ViewportPlanner.plans(eyeDevice: eye, hingeAngle: .pi, geometry: geometry)
        let frame = RenderFrame(eyeDevice: eye,
                                gravityDevice: SIMD3<Float>(0, -1, 0),
                                hingeAngle: .pi,
                                plans: plans,
                                trackingState: .tracking,
                                isTracked: true,
                                timestamp: 1)

        XCTAssertEqual(frame.plan(for: .left)?.panel, .left)
        XCTAssertEqual(frame.plan(for: .right)?.panel, .right)
    }
}

private func XCTAssertEqual(_ a: SIMD3<Float>, _ b: SIMD3<Float>, accuracy: Float,
                            file: StaticString = #filePath, line: UInt = #line) {
    XCTAssertEqual(a.x, b.x, accuracy: accuracy, file: file, line: line)
    XCTAssertEqual(a.y, b.y, accuracy: accuracy, file: file, line: line)
    XCTAssertEqual(a.z, b.z, accuracy: accuracy, file: file, line: line)
}
