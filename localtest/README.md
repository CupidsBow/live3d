# localtest —— 本地浏览器 3D 场景预览

在浏览器里预览 Live3D 的 3D 场景（黑背景 + 点阵地面 + 人物），用鼠标自由调整相机。**不依赖 Mac / 真机 / RealityKit**，用 Three.js 实现。

## 内容

- 纯黑背景
- 白色点阵地面（y=0 平面）
- 人物（真实 Koishi 模型，加载失败时退回几何体占位角色）
- 鼠标 OrbitControls 自由调相机
- 「模型朝向」滑块（如果 glTF 里角色背对，拖它转正）

## 如何打开

ES Module 不能直接用 `file://` 打开（会 CORS 拦截），需要本地 HTTP 服务。

**Windows（双击或命令行）：**

```bat
start.bat
```

或手动：

```bat
cd /d d:\live3d\localtest
python -m http.server 8000
```

然后浏览器打开 <http://localhost:8000/>

## 鼠标操作

- **左键拖动**：旋转视角
- **滚轮**：缩放
- **右键拖动**：平移

## 模型（koishi.glb）

页面会自动加载 `models/koishi.glb`（真实 Koishi 模型，Miy 式，非商用）。该文件**不在 git 里**（模型许可禁止再分发），需要本地生成：

```bat
D:\Tools\Blender-4.5.17-portable.cmd -b work/koishi-usd.blend --python tools/blender/export_koishi_gltf.py
```

没有该文件时，页面自动退回几何体占位角色。

## 第三方库

- [Three.js](https://threejs.org/) r160（`libs/three.module.js`、`libs/OrbitControls.js`、`libs/GLTFLoader.js`、`utils/BufferGeometryUtils.js`），MIT 许可，本地化存放以便离线打开。

## 对应关系（便于对照真实代码）

| 本页面 | 真实项目 |
|---|---|
| 点阵地面 | `Live3DRendering/DottedGround.swift` |
| 占位人物 | `Live3DRendering/CharacterEntity.swift` |
| 正视相机（默认视角） | 副屏 `OuterRealityView.swift` |
| 模型缩放 0.34m / 脚底对齐 | `CharacterEntity.swift` 的 USDZ 加载逻辑 |

## 已知限制

- 人物是真实 Koishi glTF 模型；尺寸按米换算（人物 0.34m），和真实代码一致。
- 这是普通的 3D 场景预览 + OrbitControls，**不是**离轴投影/头动视差（那部分只在真机 RealityKit 里）。
