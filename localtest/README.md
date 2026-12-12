# localtest —— 本地浏览器 3D 场景预览

在浏览器里预览 Live3D 的横屏折叠 3D 场景，用鼠标调整相机。**不依赖 Mac / 真机 / RealityKit**，用 Three.js 实现，跑在本地。

## 内容

- 白色点阵地面（对应 `DottedGround`）
- 两个半屏：竖立半屏（wall）+ 平放半屏（floor），随铰链角折叠
- 占位人物（几何体拼的角色，约 0.34m 高，朝用户）
- 铰链角滑块（90°–180°）
- 鼠标 OrbitControls 调相机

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

- **左键拖动**：旋转视角（orbit）
- **滚轮**：缩放（dolly）
- **右键拖动**：平移（pan）

## 对应关系（便于对照真实代码）

| 本页面 | 真实项目 |
|---|---|
| `localtest/index.html` 的几何常量 | `Live3DCore/PanelGeometry.swift` |
| 点阵地面 | `Live3DRendering/DottedGround.swift` |
| 占位人物 | `Live3DRendering/CharacterEntity.swift` |
| floor 折叠旋转 `π-θ` | `Live3DCore/FoldKinematics.swift` |
| 相机 OrbitControls | 副屏 `OuterRealityView.swift`（固定视角）的对照 |

## 第三方库

- [Three.js](https://threejs.org/) r160（`libs/three.module.js`、`libs/OrbitControls.js`、`libs/GLTFLoader.js`），MIT 许可，本地化存放以便离线打开。

## 模型（koishi.glb）

页面会自动尝试加载 `models/koishi.glb`（真实 Koishi 模型，Miy 式，非商用）。该文件**不在 git 里**（模型许可禁止再分发），需要本地生成：

```bat
D:\Tools\Blender-4.5.17-portable.cmd -b work/koishi-usd.blend --python tools/blender/export_koishi_gltf.py
```

没有该文件时，页面会自动退回几何体占位角色。

## 模式说明

- **Orbit 相机**：普通透视投影 + OrbitControls，自由旋转查看场景。
- **离轴投影**：复刻 Duo 主屏的头动视差。移动鼠标 = 移动眼睛，滚轮 = 眼睛距离；wall 和 floor 两个半屏各自做非对称离轴投影，拼成折叠屏画面。

## 已知限制

- 这是**普通透视投影 + OrbitControls**，不是离轴投影/头动视差。要复刻离轴投影，后续可在本页加"眼位驱动投影"模式。
- 人物是几何体占位角色，不是 Koishi 模型。要加载真实模型，需把 USDZ 转成 glTF 放进 `models/`。
- 尺寸按米换算，和真实代码一致（人物 0.34m、屏幕 0.1577×0.1109m）。
