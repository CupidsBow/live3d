import XCTest
import simd
@testable import Live3DCore

final class DisplayModeTests: XCTestCase {

    func testScreenSizeWinsOverHinge() {
        let closed = HingeReading(angle: 0, status: .closed)
        XCTAssertEqual(
            DisplayModeResolver.resolve(hinge: closed,
                                        screenPixelSize: DisplayModeResolver.innerPixelSize),
            .inner
        )
        XCTAssertEqual(
            DisplayModeResolver.resolve(hinge: closed,
                                        screenPixelSize: DisplayModeResolver.outerPixelSize),
            .outer
        )
    }

    func testLandscapeSwappedSizeMatches() {
        let swapped = SIMD2<Float>(DisplayModeResolver.innerPixelSize.y,
                                   DisplayModeResolver.innerPixelSize.x)
        XCTAssertEqual(DisplayModeResolver.resolve(hinge: nil, screenPixelSize: swapped), .inner)
    }

    func testHingeFallback() {
        XCTAssertEqual(DisplayModeResolver.resolve(hinge: nil), .inner)
        XCTAssertEqual(
            DisplayModeResolver.resolve(hinge: HingeReading(angle: 0, status: .closed)),
            .outer
        )
        XCTAssertEqual(
            DisplayModeResolver.resolve(hinge: HingeReading(angle: .pi, status: .fullyOpen)),
            .inner
        )
        XCTAssertEqual(
            DisplayModeResolver.resolve(hinge: HingeReading(angle: .pi / 2, status: .partiallyOpen)),
            .inner
        )
    }

    func testTolerance() {
        let nearInner = DisplayModeResolver.innerPixelSize * 1.01
        XCTAssertEqual(DisplayModeResolver.displayMode(forScreenPixelSize: nearInner), .inner)
        let unknown = SIMD2<Float>(1000, 1000)
        XCTAssertNil(DisplayModeResolver.displayMode(forScreenPixelSize: unknown))
    }
}
