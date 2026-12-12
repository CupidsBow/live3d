import Foundation

@MainActor
public protocol HingeProviding: AnyObject {
    var reading: HingeReading? { get }
}

@MainActor
public protocol MotionProviding: AnyObject {
    var sample: MotionSample? { get }
}

@MainActor
public protocol EyeTrackingProviding: AnyObject {
    var latest: EyeSample? { get }
}
