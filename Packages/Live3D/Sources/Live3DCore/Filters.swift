import Foundation
import simd

/// One Euro Filter（Casiez et al.），用于抑制人眼追踪抖动。
public final class OneEuroFilter {
    public var minCutoff: Float
    public var beta: Float
    public var derivativeCutoff: Float

    private var lastValue: Float?
    private var lastDerivative: Float = 0
    private var lastTimestamp: TimeInterval?

    public init(minCutoff: Float = 1.0, beta: Float = 0.5, derivativeCutoff: Float = 1.0) {
        self.minCutoff = minCutoff
        self.beta = beta
        self.derivativeCutoff = derivativeCutoff
    }

    public func reset() {
        lastValue = nil
        lastDerivative = 0
        lastTimestamp = nil
    }

    public func filter(_ value: Float, timestamp: TimeInterval) -> Float {
        guard value.isFinite else { return lastValue ?? 0 }

        let dt = max(timestamp - (lastTimestamp ?? timestamp), 1.0 / 240.0)
        let previous = lastValue ?? value
        let rawDerivative = (value - previous) / Float(dt)
        let derivativeAlpha = alpha(cutoff: derivativeCutoff, dt: dt)
        let derivative = lastDerivative + derivativeAlpha * (rawDerivative - lastDerivative)
        let cutoff = minCutoff + beta * abs(derivative)
        let valueAlpha = alpha(cutoff: cutoff, dt: dt)
        let filtered = previous + valueAlpha * (value - previous)

        lastValue = filtered
        lastDerivative = derivative
        lastTimestamp = timestamp
        return filtered
    }

    private func alpha(cutoff: Float, dt: TimeInterval) -> Float {
        let tau = 1 / (2 * .pi * max(cutoff, 0.001))
        return 1 / (1 + tau / Float(dt))
    }
}

/// 三维眼位的平滑 + 速度预测。
public final class EyeSmoother {
    private let xFilter: OneEuroFilter
    private let yFilter: OneEuroFilter
    private let zFilter: OneEuroFilter
    private var lastSmoothed: SIMD3<Float>?
    private var lastTimestamp: TimeInterval?
    private var velocity: SIMD3<Float> = .zero

    public init(minCutoff: Float = 1.2, beta: Float = 0.7) {
        xFilter = OneEuroFilter(minCutoff: minCutoff, beta: beta)
        yFilter = OneEuroFilter(minCutoff: minCutoff, beta: beta)
        zFilter = OneEuroFilter(minCutoff: minCutoff, beta: beta)
    }

    public func reset() {
        xFilter.reset(); yFilter.reset(); zFilter.reset()
        lastSmoothed = nil
        lastTimestamp = nil
        velocity = .zero
    }

    public func process(_ sample: EyeSample) -> EyeSample {
        guard sample.state != .lost else {
            reset()
            return sample
        }

        let t = sample.timestamp
        let p = sample.positionCamera
        let smoothed = SIMD3<Float>(
            xFilter.filter(p.x, timestamp: t),
            yFilter.filter(p.y, timestamp: t),
            zFilter.filter(p.z, timestamp: t)
        )

        if let previous = lastSmoothed, let lastTime = lastTimestamp, t > lastTime {
            let dt = Float(max(t - lastTime, 1.0 / 240.0))
            let instant = (smoothed - previous) / dt
            velocity = velocity * 0.7 + instant * 0.3
        } else {
            velocity = .zero
        }

        lastSmoothed = smoothed
        lastTimestamp = t
        return EyeSample(positionCamera: smoothed,
                         confidence: sample.confidence,
                         state: sample.state,
                         timestamp: sample.timestamp)
    }

    /// 向前预测 `horizon` 秒，补偿相机/视觉/渲染延迟。
    public func predicted(_ sample: EyeSample, horizon: TimeInterval) -> EyeSample {
        guard sample.state != .lost, let last = lastSmoothed else { return sample }
        var p = last + velocity * Float(max(horizon, 0))
        p.z = clamp(p.z, 0.10, 2.0)
        return EyeSample(positionCamera: p,
                         confidence: sample.confidence,
                         state: sample.state,
                         timestamp: sample.timestamp + horizon)
    }
}
