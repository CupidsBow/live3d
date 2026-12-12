# live3d

## 概述

这是一个计划运行在 iphone duo 上的 app。 \
app 内容分为两部分：

- 副屏显示时：屏幕上显示一个在跳舞的初音未来
- 主屏显示时：屏幕上显示一个在跳舞的初音未来，并且通过摄像头捕捉人眼的位置，根据人眼的位置与屏幕折叠的程度动态地计算屏幕显示的画面，让画面内容看起来像是 3D 投影一样

## 开发文档

- [架构设计](docs/architecture.md)：模块划分、坐标系统、折叠运动学、离轴投影、双视口方案
- [Mac 环境与运行](docs/setup-mac.md)：XcodeGen 生成工程、模拟器、真机调试、标定步骤
- [真机验证清单](docs/device-checklist.md)：iPhone Duo 到手后逐项验证

## 代码结构

```
app/Live3D/            iOS App（SwiftUI）
Packages/Live3D/       Swift Package
  Live3DCore/          纯数学：几何 / 折叠 / 离轴投影 / 滤波 / 标定
  Live3DDevice/        铰链、重力、显示模式
  Live3DEyeTracking/   摄像头 + Vision + 眼位估算
  Live3DRendering/     RealityKit 双视口 / 模型 / 动画
  Live3DUI/            外屏/内屏体验、HUD、设置
assets/                模型与动作（不进 git）
docs/                  设计与验证文档
```

> `app/Live3D/Resources/Character.usdz` 已在本机生成，但模型许可禁止再分发，所以被 `.gitignore` 排除。用 git 同步到 Mac 时需要单独拷贝这个文件；缺失时 App 会使用程序化占位角色。

构建：

```bash
xcodegen generate
open Live3D.xcodeproj
swift test --package-path Packages/Live3D
```
