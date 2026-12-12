import Foundation
import simd

/// 每台设备/每个用户的标定参数。全部可以通过设置页调整。
public struct CalibrationProfile: Codable, Sendable, Equatable {

    /// 瞳距（米）。默认 63mm。
    public var ipdMeters: Float
    /// 单目测距的系统性偏置（米），正值表示把眼睛估得更远。
    public var distanceBias: Float
    /// 焦距缩放，用于修正 FOV 估计误差。
    public var focalScale: Float

    /// 屏下摄像头在右半屏中的安装位置（米，x 右 / y 上）。
    public var cameraOffsetX: Float
    public var cameraOffsetY: Float
    public var cameraZOffset: Float

    /// 折叠方向：-1 表示右半屏朝用户折起。
    public var hingeRotationSign: Float

    /// 舞台深度（米）。负值 = 屏幕后方，屏幕像一扇窗。
    public var stageDepth: Float
    /// 模型整体缩放。
    public var modelScale: Float
    /// 模型自身朝向相对 +Z 的偏航（弧度），USDZ 转换后可能需要 180°。
    public var modelFacingYaw: Float

    /// 调试/降级：只用一个视口。
    public var singleViewport: Bool

    /// 指定使用的摄像头 uniqueID（nil = 自动选择前置广角）。
    public var cameraUniqueID: String?
    /// 图像未镜像时打开，把眼位 x 翻转。
    public var cameraFlipX: Bool
    /// 相机画面旋转角（度）：竖屏通常 90。
    public var cameraRotationAngle: Float
    /// 相机画面是否镜像。
    public var cameraMirrored: Bool

    public init(ipdMeters: Float = 0.063,
                distanceBias: Float = 0,
                focalScale: Float = 1,
                cameraOffsetX: Float = 0.008,
                cameraOffsetY: Float = 0.040,
                cameraZOffset: Float = 0,
                hingeRotationSign: Float = -1,
                stageDepth: Float = -0.65,
                modelScale: Float = 1,
                modelFacingYaw: Float = 0,
                singleViewport: Bool = false,
                cameraUniqueID: String? = nil,
                cameraFlipX: Bool = false,
                cameraRotationAngle: Float = 90,
                cameraMirrored: Bool = true) {
        self.ipdMeters = ipdMeters
        self.distanceBias = distanceBias
        self.focalScale = focalScale
        self.cameraOffsetX = cameraOffsetX
        self.cameraOffsetY = cameraOffsetY
        self.cameraZOffset = cameraZOffset
        self.hingeRotationSign = hingeRotationSign
        self.stageDepth = stageDepth
        self.modelScale = modelScale
        self.modelFacingYaw = modelFacingYaw
        self.singleViewport = singleViewport
        self.cameraUniqueID = cameraUniqueID
        self.cameraFlipX = cameraFlipX
        self.cameraRotationAngle = cameraRotationAngle
        self.cameraMirrored = cameraMirrored
    }

    private enum CodingKeys: String, CodingKey {
        case ipdMeters, distanceBias, focalScale
        case cameraOffsetX, cameraOffsetY, cameraZOffset
        case hingeRotationSign
        case stageDepth, modelScale, modelFacingYaw
        case singleViewport, cameraUniqueID, cameraFlipX
        case cameraRotationAngle, cameraMirrored
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = CalibrationProfile()
        ipdMeters = try c.decodeIfPresent(Float.self, forKey: .ipdMeters) ?? d.ipdMeters
        distanceBias = try c.decodeIfPresent(Float.self, forKey: .distanceBias) ?? d.distanceBias
        focalScale = try c.decodeIfPresent(Float.self, forKey: .focalScale) ?? d.focalScale
        cameraOffsetX = try c.decodeIfPresent(Float.self, forKey: .cameraOffsetX) ?? d.cameraOffsetX
        cameraOffsetY = try c.decodeIfPresent(Float.self, forKey: .cameraOffsetY) ?? d.cameraOffsetY
        cameraZOffset = try c.decodeIfPresent(Float.self, forKey: .cameraZOffset) ?? d.cameraZOffset
        hingeRotationSign = try c.decodeIfPresent(Float.self, forKey: .hingeRotationSign) ?? d.hingeRotationSign
        stageDepth = try c.decodeIfPresent(Float.self, forKey: .stageDepth) ?? d.stageDepth
        modelScale = try c.decodeIfPresent(Float.self, forKey: .modelScale) ?? d.modelScale
        modelFacingYaw = try c.decodeIfPresent(Float.self, forKey: .modelFacingYaw) ?? d.modelFacingYaw
        singleViewport = try c.decodeIfPresent(Bool.self, forKey: .singleViewport) ?? d.singleViewport
        cameraUniqueID = try c.decodeIfPresent(String.self, forKey: .cameraUniqueID)
        cameraFlipX = try c.decodeIfPresent(Bool.self, forKey: .cameraFlipX) ?? d.cameraFlipX
        cameraRotationAngle = try c.decodeIfPresent(Float.self, forKey: .cameraRotationAngle) ?? d.cameraRotationAngle
        cameraMirrored = try c.decodeIfPresent(Bool.self, forKey: .cameraMirrored) ?? d.cameraMirrored
    }

    public var geometry: PanelGeometry {
        PanelGeometry(hingeRotationSign: hingeRotationSign,
                      cameraOffsetInRightPanel: SIMD2<Float>(cameraOffsetX, cameraOffsetY),
                      cameraZOffset: cameraZOffset)
    }

    public var stageConfig: StageConfig {
        StageConfig(depth: stageDepth,
                    modelScale: modelScale,
                    facingYaw: modelFacingYaw)
    }

    public static let `default` = CalibrationProfile()
}

/// 舞台/内容的摆放参数。
public struct StageConfig: Sendable, Equatable {
    /// 相对设备原点的 z 偏移（米）。负值在屏幕后方。
    public var depth: Float
    public var modelScale: Float
    /// 模型自身朝向修正（弧度）。
    public var facingYaw: Float

    public init(depth: Float = -0.65, modelScale: Float = 1, facingYaw: Float = 0) {
        self.depth = depth
        self.modelScale = modelScale
        self.facingYaw = facingYaw
    }
}
