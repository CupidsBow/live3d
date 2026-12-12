# Mac 开发环境与运行说明

## 1. 环境

- macOS（Apple Silicon 推荐）
- **Xcode 27.1+**（需要 iOS 27.1 SDK；`UIHingeInteraction` / `ProjectiveTransformCameraComponent` 都在这个 SDK 里）
- **XcodeGen**：`brew install xcodegen`
- iPhone Duo 真机（摄像头/铰链只有真机可用）。App 最低支持 **iOS 27.0**；铰链 API `UIHingeInteraction` 需要 **iOS 27.1+**，在 27.0 上会自动跳过铰链探针（其余界面/渲染可用）
- Apple Developer Program（真机运行/TestFlight）

## 2. 生成工程

```bash
cd live3d
xcodegen generate
open Live3D.xcodeproj
```

`project.yml` 会：
- 引用本地 Swift Package `Packages/Live3D`
- 生成 `app/Live3D/Resources/Info.plist`（含相机权限说明）
- 设置 deployment target 27.1、仅 iPhone

在 Xcode 的 Signing & Capabilities 里选择自己的 Team，然后选择 iPhone Duo 运行。

## 3. 先跑纯逻辑测试（不需要真机）

```bash
swift test --package-path Packages/Live3D
```

覆盖：
- 折叠运动学（0° / 90° / 120° / 180°）
- 离轴投影矩阵、NDC 边界、reverse-Z
- 双视口规划、面板侧对时的无效保护
- One Euro 滤波 / 预测
- 重力对齐

## 4. 模拟器

```bash
# 创建 iPhone Duo 模拟器（首次）
xcrun simctl create 'iPhone Duo' \
  com.apple.CoreSimulator.SimDeviceType.iPhone-Duo \
  com.apple.CoreSimulator.SimRuntime.iOS-27-1
```

- 模拟器没有真实摄像头：眼位会退回默认值（屏幕前 40cm），用来验证渲染/投影/折叠几何。
- 铰链角度：Device Hub 的隐藏 Action Bar 可以拖角度；或运行 UI 测试时用 `XCUIDevice.shared.hinge`。
- Xcode 27.1 的 `devicectl device motion` 被移除，读取角度可能需要 `simctl spawn` 方案（见社区工具）。

## 5. 真机第一次运行

1. 运行后默认进入内屏体验（双 RealityView）。
2. **长按屏幕 0.8 秒** 显示 Debug HUD：铰链角、眼位、左右面板距离、追踪状态、FPS。
3. 点“设置”调参：
   - **摄像头 X/Y 偏移**：屏下摄像头在右半屏中的位置，主要影响接缝与水平视差。
   - **折叠方向**：如果模型/视差错位，先把“朝用户/朝背面”切换一次。
   - **瞳距 / 距离偏置**：眼位前后不准时调。
   - **舞台深度 / 模型缩放**：控制 角色的大小和离屏幕的距离。
4. 把设备折到 90° / 120° / 150° / 180°，观察左右半屏接缝是否连续。
5. 若某一半屏显示 “invalid”，说明眼睛离该面板平面太近/在背面（90° 附近的正常边界），HUD 会显示对应面板。

## 6. 摄像头方向

`CameraService` 默认设置：
- 竖屏旋转 90°、镜像
- 1280×720

真机上如果画面上下/左右颠倒，或眼位左右反向：
- 修改 `CameraService.rotationAngle` / `mirrored`
- 或在设置里打开“图像未镜像（翻转 X）”

## 7. 真实角色模型（已生成）

`app/Live3D/Resources/Character.usdz` 已经由 Blender 脚本生成（**不在 git 里**，因为模型许可禁止再分发）。如果用 git 同步到 Mac，请把本机的这个文件单独拷到 Mac 项目的同路径；否则 App 会使用占位角色。

- Tda式初音ミク + WAVEFILE 动作，1–300 帧（10 秒），254 骨骼
- 6 张 PNG 贴图，Y-up，RealityKit 可直接加载
- `CharacterEntity` 会自动把任意高度的 USDZ 缩放到约 0.34m，并隐藏占位角色
- 动画通过 `availableAnimations.first` 循环播放

如果文件不存在（例如新 clone 后没有运行导出脚本），App 会自动退回程序化占位角色。

重新生成：

```bat
:: Windows（本机，便携版 Blender）
D:\Tools\Blender-4.5.17-portable.cmd -b work/miku-dance.blend --python tools/blender/export_usdz_textured.py
```

然后用设置里的“模型朝向/模型缩放”校正朝向和比例；若 USDZ 的动画在 RealityKit 里不播放，先检查 `availableAnimations`（Blender 的 UsdSkel 动画有时需要重新烘焙）。

## 8. 已知限制 / 下一步

- `ProjectiveTransformCameraComponent` 与 `PerspectiveCameraComponent` 不能共存；代码里用 `CameraLens` 切换。
- 双 RealityView 会各加载一份模型/贴图，先测显存；必要时降采样或迁移到 `LowLevelRenderer` 单 drawable 双视口。
- 目前内屏双视口按**竖屏**布局（左右半屏）。横屏内屏需要把 HStack 换成 VStack 并旋转面板坐标系，尚未实现。
- 外屏/内屏切换依赖系统行为；`DisplayModeResolver` 先用铰链状态判断，真机验证后可以改成更精确的屏幕/场景检测。
- 铰链通过 UIKit 的 `UIHingeInteraction` 探针读取（`HingeObserver.swift`），需要 Xcode 27.1+ 的 iOS 27.1 SDK；缺失时无法编译。
