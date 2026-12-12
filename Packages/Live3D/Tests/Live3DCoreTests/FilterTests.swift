import XCTest
import simd
@testable import Live3DCore

final class FilterTests: XCTestCase {

    func testOneEuroSmoothsStep() {
        let filter = OneEuroFilter(minCutoff: 1, beta: 0.2)
        var value: Float = 0
        for i in 0..<10 {
            value = filter.filter(1, timestamp: Double(i) / 60.0)
        }
        XCTAssertGreaterThan(value, 0.5)
        XCTAssertLessThan(value, 1.0)
    }

    func testEyeSmootherRejectsLostSample() {
        let smoother = EyeSmoother()
        let lost = EyeSample.lost(timestamp: 1)
        let result = smoother.process(lost)
        XCTAssertEqual(result.state, .lost)
    }

    func testPredictionMovesAlongVelocity() {
        let smoother = EyeSmoother(minCutoff: 10, beta: 0)
        var sample = EyeSample(positionCamera: SIMD3<Float>(0, 0, 0.4), confidence: 1, state: .tracking, timestamp: 0)
        for i in 1...12 {
            sample.timestamp = Double(i) / 60.0
            sample.positionCamera.x = Float(i) * 0.001
            _ = smoother.process(sample)
        }
        let predicted = smoother.predicted(sample, horizon: 0.1)
        XCTAssertGreaterThan(predicted.positionCamera.x, sample.positionCamera.x)
    }

    func testPredictionClampsDepth() {
        let smoother = EyeSmoother()
        var sample = EyeSample(positionCamera: SIMD3<Float>(0, 0, 0.1), confidence: 1, state: .tracking, timestamp: 0)
        _ = smoother.process(sample)
        sample.positionCamera.z = 0.01
        let predicted = smoother.predicted(sample, horizon: 1.0)
        XCTAssertGreaterThanOrEqual(predicted.positionCamera.z, 0.10)
    }
}
