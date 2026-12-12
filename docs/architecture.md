# Live3D 架构设计

> 目标设备：iPhone Duo（iOS 27，书本式折叠，外屏 5.4"，内屏 7.6"）
> 技术栈：Swift + SwiftUI + RealityKit

## 0. 已确定的决策

| 日期 | 决策 |
|---|---|
| 2026-12-12 | **双视口为基线方案**：内屏左右半屏各自做离轴投影，单视口只作为调试/降级开关 |
| 2026-12-12 | 常用折叠角为 **90°–180°**，按此范围做几何与测试覆盖 |
| 2026-12-12 | **外屏/内屏互斥**：同一时刻只在一块屏幕上渲染，不做双 window |

## 1. 功能范围

### 场景 A：副屏（折叠状态）
- 外屏全屏显示跳舞的初音未来
- 固定正面视角，不需要摄像头追踪
- 目标是稳定、省电、启动快

### 场景 B：主屏（展开/半折叠状态，常用 90°–180°）
- 内屏显示跳舞的初音未来
- 前置摄像头（屏下，位于内屏右侧）追踪人眼位置
- 结合**铰链角度**和**设备放置角度（重力方向）**，计算离轴投影（off-axis projection）
- 半折叠时左右半屏各自投影（双视口）
- 让模型看起来像悬浮在屏幕上方的 3D 投影（头动视差 / head-coupled perspective）

> 注意：单块屏幕无法给左右眼分别成像（没有视差屏障），所以这里做的是**基于头部运动的单视点视差**，不是真正的双目立体。双眼位置可以取中点作为“独眼”视点。

## 2. 关键约束

| 约束 | 影响 |
|---|---|
| 无 TrueDepth / 无 Face ID | 不能用 ARKit `ARFaceTrackingConfiguration`，人眼追踪只能走普通 RGB 摄像头 + Vision |
| 屏下摄像头偏右 | 需要相机外参标定（相机相对内屏右半平面的位置） |
| 内屏可折叠 | 半折叠时屏幕不是一个平面，严格来说要按左右两个半平面分别投影 |
| 铰链 API 从 iOS 27.1 开始 | `UIHingeInteraction` / `UIHinge`；低于 27.1 或非折叠设备返回 nil，需要有降级路径 |
| 相机 + Vision + 渲染的延迟 | 30–60fps 追踪 + 120Hz 渲染，需要滤波和预测 |
| 外屏/内屏切换机制未知 | 需要抽象 Display 层，明天真机验证 |

## 3. 总体分层

```
┌─────────────────────────────────────────────────────┐
│ App Shell（SwiftUI）                                 │
│  - 启动、权限、场景路由、外屏/内屏切换                 │
├─────────────────────────────────────────────────────┤
│ Experiences                                          │
│  ├─ OuterExperience（固定正面视角）                   │
│  └─ InnerExperience（追踪 + 离轴投影）                │
├──────────────┬──────────────┬───────────────────────┤
│ Device       │ EyeTracking  │ Rendering              │
│ 铰链/姿态/屏幕│ 相机/Vision  │ RealityKit/场景/动画    │
├──────────────┴──────────────┴───────────────────────┤
│ Live3DCore（纯 Swift，无 UI 依赖）                    │
│  几何 / 折叠运动学 / 离轴投影 / 标定模型 / 协议        │
└─────────────────────────────────────────────────────┘
```

依赖方向：`Core ← Device / EyeTracking / Rendering ← Experiences ← App`。
Core 不依赖 UIKit、AVFoundation、RealityKit，保证数学可单测、可复用。

## 4. 模块清单

### 4.1 Live3DCore（纯逻辑，最先写、最该有测试）

| 类型/功能 | 职责 |
|---|---|
| `HingeProviding` | 协议：输出铰链角度（rad）和状态 |
| `MotionProviding` | 协议：输出设备姿态 / 重力向量 |
| `EyeTrackingProviding` | 协议：输出人眼样本（位置、置信度、时间戳） |
| `DisplayProviding` | 协议：输出当前显示器、尺寸、像素比 |
| `FoldKinematics` | 铰链角 + 设备姿态 → 左右半屏的刚体变换 |
| `OffAxisProjection` | 眼睛位置 + 屏幕矩形 → 非对称视锥投影矩阵 |
| `EyeProjection` | 相机坐标系 → 半屏坐标系 → 另一侧半屏坐标系 |
| `PanelGeometry` | 屏幕物理尺寸、半屏划分、相机安装偏移、像素/毫米换算 |
| `ViewportPlan` | 一帧的渲染计划：1~2 个视口，每个带相机变换+投影矩阵+像素矩形 |
| `CalibrationProfile` | 每台设备的标定参数（相机内参/外参、IPD、距离偏置），`Codable` |
| `OneEuroFilter` / `PosePredictor` | 平滑与延迟补偿（纯算法） |
| `CoordinateFrames` | `World / Device / PanelL / PanelR / Camera` 的命名与转换工具 |

### 4.2 Live3DDevice（设备能力）

| 组件 | 职责 |
|---|---|
| `HingeService` | 封装 `UIHingeInteraction` / `UIHinge`；处理 nil、状态枚举、模拟器注入 |
| `MotionService` | `CMMotionManager` 设备姿态 + 重力；低通/时间戳对齐 |
| `DisplayMonitor` | 监听外屏/内屏切换、屏幕边界、像素密度、安全区 |
| `DeviceCapabilities` | 判断是否为折叠设备、是否有铰链、有哪些摄像头 |
| `PlacementEstimator` | 由重力向量推导“放置角度”（桌面/帐篷/手持），输出面板相对重力的姿态 |

### 4.3 Live3DEyeTracking

| 组件 | 职责 |
|---|---|
| `CameraService` | 选择内屏/外屏摄像头，`AVCaptureSession` 输出 `CVPixelBuffer`，处理方向与镜像 |
| `VisionFaceTracker` | `VNDetectFaceLandmarksRequest` + `VNSequenceRequestHandler`，提取双眼/瞳孔和面部框 |
| `EyePoseEstimator` | 2D 眼点到相机坐标系：用焦距 + IPD 估算深度；用 yaw/roll 修正 |
| `TrackingFilter` | One Euro 滤波 + 速度预测（补偿相机/视觉延迟） |
| `TrackingState` | `.tracking / .lost / .lowConfidence`，丢失时的降级策略 |
| `CalibrationController` | 引导用户完成相机偏移/user IPD/距离偏置的标定 |

### 4.4 Live3DRendering

| 组件 | 职责 |
|---|---|
| `SceneController` | RealityKit 场景、环境光、地面/阴影、背景 |
| `CharacterEntity` | 加载 USDZ 模型，管理动画播放/循环/速度 |
| `CameraRig` | 根据 `ViewportPlan` 创建/更新相机；自定义投影矩阵 |
| `FrameScheduler` | 每帧读取最新 `EyeSample` 与 `HingeSample`，生成 `ViewportPlan` |
| `OuterRenderer` | 外屏固定相机渲染 |
| `DualPanelRenderer` | 内屏双视口：左右半屏各一个 RealityView，写入各自的投影矩阵 |
| `SingleViewportFallback` | 单视口近似，调试/降级用 |
| `AnimationClock` | 双视口 / 双场景时保持动画时间同步 |

### 4.5 Live3DUI

| 组件 | 职责 |
|---|---|
| `OuterScreenView` | 外屏全屏角色，无多余 UI |
| `InnerScreenView` | 内屏角色 + 可选 HUD |
| `CalibrationView` | 标定引导（对准目标、输入距离等） |
| `DebugHUD` | 铰链角、重力、眼坐标、FPS、追踪置信度（手势/长按开启） |
| `SettingsView` | 模型/动作选择、渲染缩放、灵敏度、调试开关 |
| `PermissionFlow` | 相机权限说明与引导 |

### 4.6 App Shell

- `Live3DApp`：入口，持有依赖容器
- `AppCoordinator`：状态机与路由
- `DependencyContainer`：真实实现 / 模拟器 mock / 回放实现
- Info.plist：`NSCameraUsageDescription`（如做调试录制再加相册权限）

## 5. 目录结构

```
live3d/
├─ README.md
├─ docs/
│  ├─ architecture.md          # 本文档
│  └─ device-checklist.md      # 真机验证清单（明天用）
├─ app/
│  └─ Live3D/                  # Xcode App 工程
│     ├─ App/
│     │  ├─ Live3DApp.swift
│     │  ├─ AppCoordinator.swift
│     │  └─ DependencyContainer.swift
│     ├─ Experiences/
│     │  ├─ Outer/
│     │  └─ Inner/
│     └─ Resources/
│        └─ Assets.xcassets
├─ Packages/
│  ├─ Live3DCore/              # 纯 Swift + XCTest
│  │  ├─ Sources/Live3DCore/
│  │  └─ Tests/Live3DCoreTests/
│  ├─ Live3DDevice/
│  ├─ Live3DEyeTracking/
│  ├─ Live3DRendering/
│  └─ Live3DUI/
├─ assets/
│  ├─ models/tda-miku-append/  # PMX + 贴图（不进 git）
│  ├─ motions/wavefile/        # VMD（不进 git）
│  └─ ATTRIBUTION.md
├─ tools/
│  └─ blender/                 # 验证/导入/渲染脚本
└─ work/                       # 渲染产物（不进 git）
```

## 6. 数据流

### 外屏

```
DisplayMonitor → OuterExperience
Hinge = closed → OuterRenderer（固定相机）
CharacterEntity(animation) → RealityKit → 外屏
```

### 内屏

```
CameraService ──► VisionFaceTracker ──► EyePoseEstimator ──► TrackingFilter
                                                               │ EyeSample
HingeService ──► HingeSample ──┐                               │
MotionService ─► GravitySample ─┴─► FoldKinematics ──► PanelFrames
                                                               │
CalibrationProfile ────────────────────────────────────────────┤
                                                               ▼
                                                     ViewportPlanner
                                                               │ ViewportPlan
                                                               ▼
                                              CameraRig → RealityKit → 内屏
```

关键点：**人眼位置由相机测得，相机固定在内屏右半侧**，因此：
- 右半屏的眼睛坐标 = 相机外参 × 相机坐标
- 左半屏的眼睛坐标 = 铰链变换（由折叠角决定） × 右半屏坐标
- 这就是“折叠程度”参与计算的入口

## 7. 坐标系统与几何

### 7.1 坐标帧

| 帧 | 定义 |
|---|---|
| `Device` | 设备本体，原点在铰链中心；横屏笔记本式：+X 沿铰链轴（左右）、+Y 向上、-Z 指向用户 |
| `floor` / `wall` | 平放半屏（靠近用户，法线朝上）与竖立半屏（远离用户，法线朝用户 -Z） |
| `Camera` | 屏下摄像头，固定在 `wall`（竖立半屏） |
| `PanelLocal` | 做投影时使用的局部帧：+X 右、+Y 上、+Z 从屏幕指向用户 |

### 7.2 折叠运动学

设完全展开（180°）时两半共面、都竖直朝用户，铰链角为 θ（0 = 合上，π = 完全展开）：

- `floor`（平放半屏）绕铰链轴（+X）旋转 `π − θ`：展开时法线 -Z，90° 时翻到平放（法线 +Y）。
- `wall`（竖立半屏）保持竖直朝用户（法线 -Z），中心在铰链上方。

实际符号需要在真机上确认（`UIHinge.angle` 的 0/π 与开合方向）。这个函数只做刚体变换，不涉及渲染，可以完全单测。

### 7.3 角色站位（绑定平放半屏）

角色站在 `floor` 半屏中心，脚踩点阵地面，面朝用户（-Z）。角色朝向不再跟随重力，而是垂直于 `floor` 半屏：

- 站立方向 = `floor.normal`（90° 时即 +Y 竖直）
- 朝向 = -Z（朝用户），`wall` 在角色背后作背景

这样角色始终固定在折叠屏的“地板”上，与 Duo-Gram 的效果一致。

### 7.4 人眼位置估算

1. Vision 输出归一化的双眼/瞳孔坐标 + 面部框 + yaw/roll
2. 像素坐标 → 相机归一化坐标（考虑前置镜像与方向）
3. 深度估算：
   - 正视时：`z = f_px · IPD_m / d_px`（双眼像素距离）
   - 有 yaw 时：用 yaw 修正 `d_px`，或用 3D 关键点 PnP
4. 取双眼中点作为单视点
5. One Euro 滤波 + 速度预测（1–2 帧前瞻）
6. 通过标定外参转换到面板坐标

### 7.5 离轴投影（Kooima 形式）

已知：眼睛 `e`、面板中心 `c`、面板右方向 `r`、上方向 `u`、屏幕半宽 `hw`、半高 `hh`、近平面距离 `n`。

```
va = normalize(c - e)
vr = normalize(cross(u, va))
vu = cross(va, vr)
dist = dot(c - e, -va)          // 眼睛到屏幕平面的距离
left   = (-hw - dot(e - c, vr)) * n / dist
right  = ( hw - dot(e - c, vr)) * n / dist
bottom = (-hh - dot(e - c, vu)) * n / dist
top    = ( hh - dot(e - c, vu)) * n / dist
```

边界处理：当眼睛到该面板平面的距离 `dist ≤ ε`（面板接近侧对/背对用户，常见于 90° 附近）时，投影矩阵会发散，该半屏要退化为单视口或保持上一帧，不能直接套公式。

得到非对称视锥，构造投影矩阵。RealityKit 侧：
- 使用 `ProjectiveTransformCameraComponent(projectionMatrix:)`
- **注意**：同一 entity 上不能同时挂 `PerspectiveCameraComponent`，否则自定义矩阵会被忽略
- RealityKit 使用 reverse-Z + 无限远平面，矩阵约定要匹配；iOS 27 可评估 `LowLevelRenderer.Camera.Projection.perspective(leftTangent:rightTangent:topTangent:bottomTangent:nearZ:farZ:)`

### 7.6 半折叠屏幕的双视口渲染（基线）

内屏是连续 OLED，半折叠时近似为两个刚体半平面。**已确定按双视口实现**：平放半屏（floor）与竖立半屏（wall）各用一个离轴投影，分别渲染到各自半屏的像素区域。

#### 实现方式

```
InnerScreenView
└─ VStack(spacing: 0)
   ├─ RealityView(wall)  ← ViewportPlan[0]（竖立半屏投影）
   └─ RealityView(floor) ← ViewportPlan[1]（平放半屏投影）
```

- 每个 `RealityView` 有独立的 RealityKit 场景和角色实体
- 相机用 `ProjectiveTransformCameraComponent` 写入该半屏的投影矩阵
- 两个场景共用同一个动画时钟，每帧同步动画时间，避免两半动作错位
- 眼睛样本、铰链角每帧只计算一次，转换成两个半屏的 `ViewportPlan`
- 角色与点阵地面都绑定 `floor` 半屏（`floorFrame`）

#### 为什么可以无缝拼接

两个半屏的视锥都以**同一条铰链线**为内侧边界：从眼睛到铰链线的射线，在上下两个半屏的投影里是同一个方向。因此只要标定准确，接缝处的图像是连续的；真正的分界来自物理折痕。

#### 需要重点验证/优化的点

- **显存**：两个场景各加载一份模型/贴图（约 40MB 贴图 ×2），需要实测 A20 Pro 是否可接受；必要时做贴图共享/降采样
- **动画同步**：两个 `AnimationPlaybackController` 每帧对齐时间，或用共享时间源驱动
- **两套渲染循环**：两个 RealityView 叠加的开销，需要用 Instruments 测
- **降级开关**：保留单视口近似，用于调试、低电量或极端性能场景

#### 后续优化

单 drawable + 双 scissor（`LowLevelRenderer` / Metal）可以在一个渲染器里绘制两个视口，减少一套场景和渲染循环的开销，但复杂度高。等双 RealityView 实测后再决定是否迁移。

## 8. 状态机

```
launch
  ├─ 相机权限拒绝 → PermissionView
  ├─ 折叠/外屏 → outer
  └─ 展开/内屏 → inner
       ├─ 无脸 → innerFallback（默认视点，提示“请正对屏幕”）
       ├─ 低置信度 → innerHold（保持上一帧，缓慢回中）
       ├─ 追踪中 → innerTracking
       └─ 标定中 → calibration
```

外屏/内屏切换、应用前后台、锁屏都通过 `AppCoordinator` 统一处理；渲染层不直接关心这些状态。

## 9. 性能与延迟预算

| 环节 | 目标 |
|---|---|
| 摄像头 | 30fps 起步，条件允许 60fps |
| Vision | 每帧人脸检测；landmarks 只在检测到脸后跑；后台队列 |
| 滤波/预测 | 1–2 帧前瞻，抵消视觉+渲染延迟 |
| 渲染 | 120Hz（ProMotion）；帧预算 8.3ms |
| 模型 | USDZ、合理 LOD、贴图压缩；避免每帧创建/销毁实体 |
| 线程 | Vision/滤波在后台；RealityKit 更新在主线程；共享数据加锁或 actor |

## 10. 测试策略

1. **Core 单测**（不需要真机）：
   - 眼睛居中 → 投影左右对称
   - 眼睛偏移 → 视锥切线符号/数值正确
   - 折叠 180° → 两个半屏共面；折叠 90° → 已知刚体变换
   - 重力方向 → 模型上方向正确
   - 滤波器阶跃响应/噪声抑制
2. **模拟器**：
   - `MockHinge`（XCUIDevice.shared.hinge 或固定角度）
   - `MockEyeTracker`（鼠标/触控板模拟眼睛）
   - `MockCamera`（播放录制视频帧）
   - UI 测试截图回归
3. **真机**：
   - Debug HUD 叠加眼点/视锥/角度
   - 录制会话（铰链+姿态+相机时间戳）离线回放
   - Instruments：CPU/GPU/内存/发热
4. **资产测试**：
   - USDZ 是否包含动画、骨骼数、材质数
   - 动画循环、表情 morph

## 11. 里程碑

| 阶段 | 内容 | 产出 |
|---|---|---|
| M0 | 建 Xcode 工程 + 5 个本地 Package + Core 数学 + 单测 | 可在 Mac 上跑测试 |
| M1 | 外屏体验：加载模型、播放舞蹈、固定镜头 | 外屏可看 |
| M2 | 内屏双视口：相机 → Vision → 人眼 → 左右半屏各自离轴投影（先用固定折叠角） | 展开/半折叠时都有 3D 视差 |
| M3 | 铰链 + 重力：实时折叠角、折叠运动学、重力对齐 | 90°–180° 实时正确 |
| M4 | 标定、滤波、延迟补偿、降级策略 | 稳定可用 |
| M5 | 资产管线 PMX → USDZ、真机 TestFlight、性能优化 | 可演示 |

## 12. 风险与待验证（明天真机重点）

1. **外屏/内屏如何呈现给 App**：是一个 window 在屏幕间迁移，还是两个 scene？`UIScreen.bounds` 如何变化？
2. **内屏摄像头是哪一颗**：`AVCaptureDevice` 的 uniqueID、FOV、是否支持 60fps、屏下画质如何？
3. **铰链 API**：`UIHingeInteraction` 的刷新率、角度符号、closed 状态；iOS 27.1 SDK 是否已装。
4. **半折叠时系统是否把内屏当作一个可绘制表面**：是否有 crease/panel 相关 trait 或 API（预计没有，需要自己建模）。
5. ~~能否同时在外屏和内屏渲染~~ → **已决定互斥**；仍需验证系统切换机制与过渡表现。
6. **RealityKit 自定义投影**：`ProjectiveTransformCameraComponent` 在真机上的表现；是否可用 `LowLevelRenderer`。
7. **双 RealityView 的成本与接缝**：两个场景/动画同步、显存翻倍是否可接受。
8. **性能**：120Hz + Vision + RealityKit ×2 的发热与掉帧情况。
9. **Vision 在屏下摄像头上的稳定性**：暗光、眼镜、刘海/角度。
10. **90° 附近的极端折叠**：半屏几乎正对用户、另一屏几乎侧对，左右投影差异最大，接缝和可读性需要实测。

## 13. 命名约定

- 模块：`Live3DCore`、`Live3DDevice`、`Live3DEyeTracking`、`Live3DRendering`、`Live3DUI`
- 类型：名词 + 职责（`HingeService`、`ViewportPlanner`、`EyePoseEstimator`）
- 协议：能力 + `Providing`（`HingeProviding`）
- 单位：几何内部统一用**米**和**弧度**；UI/布局才用 point/mm，转换集中在 `PanelGeometry`
