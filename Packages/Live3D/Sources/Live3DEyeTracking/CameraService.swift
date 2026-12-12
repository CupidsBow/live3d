import Foundation
import AVFoundation
import CoreVideo
import ImageIO

public struct CameraFrame: @unchecked Sendable {
    public let pixelBuffer: CVPixelBuffer
    public let orientation: CGImagePropertyOrientation
    public let timestamp: TimeInterval
    public let width: Int
    public let height: Int
    public let fieldOfViewDegrees: Float

    public init(pixelBuffer: CVPixelBuffer,
                orientation: CGImagePropertyOrientation,
                timestamp: TimeInterval,
                width: Int,
                height: Int,
                fieldOfViewDegrees: Float) {
        self.pixelBuffer = pixelBuffer
        self.orientation = orientation
        self.timestamp = timestamp
        self.width = width
        self.height = height
        self.fieldOfViewDegrees = fieldOfViewDegrees
    }
}

public enum CameraServiceError: Error {
    case permissionDenied
    case noCamera
    case configurationFailed
}

/// 前置摄像头采集。默认使用 1280×720、30fps、竖屏旋转 + 镜像。
/// 真机上如果发现画面方向不对，改 `rotationAngle` / `mirrored` 即可。
public final class CameraService: NSObject {
    public var onFrame: ((CameraFrame) -> Void)?

    public private(set) var fieldOfViewDegrees: Float = 60
    public private(set) var isRunning = false

    private let session = AVCaptureSession()
    private let output = AVCaptureVideoDataOutput()
    private let sessionQueue = DispatchQueue(label: "live3d.camera.session")
    private let frameQueue = DispatchQueue(label: "live3d.camera.frames")
    private let preferredUniqueID: String?

    /// 真机调试时按需修改。
    public var rotationAngle: CGFloat = 90
    public var mirrored: Bool = true

    public init(preferredUniqueID: String? = nil) {
        self.preferredUniqueID = preferredUniqueID
        super.init()
    }

    public func start() async throws {
        let granted = await AVCaptureDevice.requestAccess(for: .video)
        guard granted else { throw CameraServiceError.permissionDenied }

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            sessionQueue.async {
                do {
                    try self.configureIfNeeded()
                    if !self.session.isRunning {
                        self.session.startRunning()
                    }
                    DispatchQueue.main.async { self.isRunning = true }
                    continuation.resume()
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    public func stop() {
        sessionQueue.async {
            if self.session.isRunning {
                self.session.stopRunning()
            }
            DispatchQueue.main.async { self.isRunning = false }
        }
    }

    private var isConfigured = false

    private func configureIfNeeded() throws {
        guard !isConfigured else { return }
        session.beginConfiguration()
        defer {
            session.commitConfiguration()
            isConfigured = true
        }

        if session.canSetSessionPreset(.hd1280x720) {
            session.sessionPreset = .hd1280x720
        } else {
            session.sessionPreset = .high
        }

        guard let device = selectDevice() else { throw CameraServiceError.noCamera }
        fieldOfViewDegrees = device.activeFormat.videoFieldOfView

        let input = try AVCaptureDeviceInput(device: device)
        guard session.canAddInput(input) else { throw CameraServiceError.configurationFailed }
        session.addInput(input)

        output.alwaysDiscardsLateVideoFrames = true
        output.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ]
        output.setSampleBufferDelegate(self, queue: frameQueue)
        guard session.canAddOutput(output) else { throw CameraServiceError.configurationFailed }
        session.addOutput(output)

        if let connection = output.connection(with: .video) {
            if connection.isVideoRotationAngleSupported(rotationAngle) {
                connection.videoRotationAngle = rotationAngle
            }
            if connection.isVideoMirroringSupported {
                connection.isVideoMirrored = mirrored
            }
        }
    }

    private func selectDevice() -> AVCaptureDevice? {
        if let preferredUniqueID,
           let device = AVCaptureDevice(uniqueID: preferredUniqueID) {
            return device
        }

        let discovery = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInWideAngleCamera, .builtInTrueDepthCamera],
            mediaType: .video,
            position: .front
        )

        var devices = discovery.devices
        if devices.isEmpty {
            // 兜底：包含未来新增的 device type
            devices = AVCaptureDevice.devices(for: .video).filter { $0.position == .front }
        }

        #if DEBUG
        for device in devices {
            print("[CameraService] front device:",
                  device.uniqueID,
                  device.localizedName,
                  "fov=", device.activeFormat.videoFieldOfView)
        }
        #endif

        // iPhone Duo 内屏是屏下摄像头，外屏是 Center Stage；优先选屏下那颗。
        if let underDisplay = devices.first(where: {
            let name = $0.localizedName
            return name.localizedCaseInsensitiveContains("under")
                || name.contains("屏下")
                || name.contains("内屏")
        }) {
            return underDisplay
        }
        if let notCenterStage = devices.first(where: {
            let name = $0.localizedName
            return !name.localizedCaseInsensitiveContains("center")
                && !name.contains("外屏")
        }) {
            return notCenterStage
        }
        return devices.first
            ?? AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front)
    }
}

extension CameraService: AVCaptureVideoDataOutputSampleBufferDelegate {
    public func captureOutput(_ output: AVCaptureOutput,
                              didOutput sampleBuffer: CMSampleBuffer,
                              from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let timestamp = CMSampleBufferGetPresentationTimeStamp(sampleBuffer).seconds
        let frame = CameraFrame(
            pixelBuffer: pixelBuffer,
            orientation: .up,
            timestamp: timestamp,
            width: CVPixelBufferGetWidth(pixelBuffer),
            height: CVPixelBufferGetHeight(pixelBuffer),
            fieldOfViewDegrees: fieldOfViewDegrees
        )
        onFrame?(frame)
    }
}
