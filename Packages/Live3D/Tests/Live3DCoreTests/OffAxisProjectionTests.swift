import XCTest
import simd
@testable import Live3DCore

final class OffAxisProjectionTests: XCTestCase {

    private let geometry = PanelGeometry()

    func testCenteredEyeProducesSymmetricTangents() {
        let frame = geometry.panelFrame(.floor, hingeAngle: .pi)
        let distance: Float = 0.4
        let eye = frame.center + frame.normal * distance
        let t = OffAxisProjection.tangents(eye: eye, frame: frame)!

        XCTAssertEqual(t.left, -frame.halfWidth / distance, accuracy: 1e-5)
        XCTAssertEqual(t.right, frame.halfWidth / distance, accuracy: 1e-5)
        XCTAssertEqual(t.bottom, -frame.halfHeight / distance, accuracy: 1e-5)
        XCTAssertEqual(t.top, frame.halfHeight / distance, accuracy: 1e-5)
    }

    func testOffAxisEyeShiftsTangents() {
        let frame = geometry.panelFrame(.floor, hingeAngle: .pi)
        let distance: Float = 0.4
        let offset: Float = 0.03
        let eye = frame.center + frame.normal * distance + frame.right * offset
        let t = OffAxisProjection.tangents(eye: eye, frame: frame)!

        XCTAssertEqual(t.left, (-frame.halfWidth - offset) / distance, accuracy: 1e-5)
        XCTAssertEqual(t.right, (frame.halfWidth - offset) / distance, accuracy: 1e-5)
    }

    func testPanelCornersMapToNDCEdges() {
        let frame = geometry.panelFrame(.floor, hingeAngle: .pi)
        let distance: Float = 0.4
        let eye = frame.center + frame.normal * distance + frame.right * 0.02 + frame.up * -0.01
        let t = OffAxisProjection.tangents(eye: eye, frame: frame)!
        let matrix = OffAxisProjection.matrix(tangents: t, near: 0.01)

        for corner in frame.corners {
            let cameraPoint = SIMD3<Float>(
                simd_dot(corner - eye, frame.right),
                simd_dot(corner - eye, frame.up),
                -distance
            )
            let ndc = OffAxisProjection.normalizedDeviceCoordinates(ofCameraPoint: cameraPoint, matrix: matrix)!
            XCTAssertLessThanOrEqual(abs(ndc.x), 1.0001)
            XCTAssertLessThanOrEqual(abs(ndc.y), 1.0001)
            // 四个角至少有 x 或 y 到达 ±1
            XCTAssertTrue(abs(abs(ndc.x) - 1) < 1e-4 || abs(abs(ndc.y) - 1) < 1e-4)
        }
    }

    func testDepthRangeIsReverseZ() {
        let t = OffAxisProjection.Tangents(left: -0.5, right: 0.5, bottom: -0.5, top: 0.5)
        let near: Float = 0.02
        let matrix = OffAxisProjection.matrix(tangents: t, near: near)

        let atNear = OffAxisProjection.normalizedDeviceCoordinates(
            ofCameraPoint: SIMD3<Float>(0, 0, -near), matrix: matrix)!
        XCTAssertEqual(atNear.z, 1, accuracy: 1e-5)

        let farAway = OffAxisProjection.normalizedDeviceCoordinates(
            ofCameraPoint: SIMD3<Float>(0, 0, -1_000_000), matrix: matrix)!
        XCTAssertEqual(farAway.z, 0, accuracy: 1e-6)
    }

    func testEyeInPanelPlaneIsRejected() {
        let frame = geometry.panelFrame(.floor, hingeAngle: .pi)
        let eye = frame.center + frame.right * 0.1 // 在平面内
        XCTAssertNil(OffAxisProjection.tangents(eye: eye, frame: frame))
    }
}
