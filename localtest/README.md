# localtest —— 本地浏览器 3D 场景预览

在浏览器里预览 Live3D 的 3D 场景（黑背景 + 点阵地面 + 人物），用鼠标自由调整相机。**不依赖 Mac / 真机 / RealityKit**，用 Three.js 实现。

## 内容

- 纯黑背景
- 白色点阵地面（y=0 平面）
- 人物（3 个模型可切换：Koishi / YYB Miku / REM Miku），加载失败时退回几何体占位角色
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

## 模型（3 个，均为非商用）

页面可切换 3 个模型，glb 文件**都不在 git 里**（模型许可禁止再分发），需要本地生成：

| 页面名称 | 模型 | 来源 |
|---|---|---|
| Koishi | 古明地こいし（Miy 式） | 之前的 Koishi PMX |
| YYB Miku | YYB miku_Bubbly Voyage | `Downloads\YYB miku_Bubbly Voyage` |
| REM Miku | REM's Hatsune Miku 10th | `Downloads\REM's Hatsune Miku 10th` |

生成脚本（一次性转换全部）：

```bat
:: Koishi（单独）
D:\Tools\Blender-4.5.17-portable.cmd -b work/koishi-usd.blend --python tools/blender/export_koishi_gltf.py

:: YYB + REM（两个 Miku，从 Downloads 的 PMX 转换）
D:\Tools\Blender-4.5.17-portable.cmd -b --python tools/blender/export_models_gltf.py
```

没有 glb 时，对应模型退回几何体占位角色。

> 许可：三个模型都是 Piapro Character License（初音未来）或 Miy 式（东方），**非商用**，本地预览没问题；转换后的 glb 不提交 git。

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
