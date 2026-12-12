# 第三方素材署名与许可

## Tda式初音ミク・アペンド Ver1.10

- 作者：Tda（Modeling: Tda）
- 来源：https://bowlroll.net/file/4576 （下载于 2026-12-12）
- 文件：`models/tda-miku-append/Tda式初音ミク・アペンド_Ver1.10.pmx`
- 角色版权：Hatsune Miku © Crypton Future Media, INC.
- 许可：Piapro Character License（非营利二次创作）
  - 商用（App 收费/广告变现等）必须事先取得 Crypton Future Media 许可，并联系 Tda
  - 禁止再分发未修改的原始模型；禁止拆件拼接到其他模型；禁止改造成素体
  - 修改后分发需附原始规约并署名
  - 模型脚踝的 CRYPTON logo 需移除或替换（`ロゴ違いテクスチャ/` 内有替换贴图）
- 完整条款：`models/tda-miku-append/LICENSE_readme_EN.txt`、`よんでね.txt`

> 注意：本仓库仅供开发使用；若 App 用于商业发布，必须替换为已获商业授权的模型。

## WAVEFILE 舞蹈动作（wavefile_v2.vmd）

- 动作作者：hino（hino.mmd39@gmail.com）
- 原曲：ラマーズP「WAVEFILE」/ 初音ミク
- 原舞见（trace 源）：かんな＠むーみん（sm12016176）
- 来源：three.js r171 示例资产 `examples/models/mmd/vmds/wavefile_v2.vmd`
  （https://github.com/mrdoob/three.js/tree/r171/examples/models/mmd/vmds）
- 使用条件（原文）：
  - 改変、再配布自由
  - 営利目的の利用はご一報ください。無断での商用利用は禁止
  - 常識の範囲内で、権利者に迷惑をかけないこと
- 文件：`motions/wavefile/wavefile_v2.vmd`（帧数 1–2810，30fps）

> 仅用于开发/测试；商用发布前需要联系作者并替换为明确可商用的动作。

## 生成的 Character.usdz

- 由 `tools/blender/export_usdz_textured.py` 从上面的 Tda 模型 + WAVEFILE 动作导出
- 包含 1–300 帧（10 秒）骨骼动画、6 张 PNG 贴图
- 属于上述模型/动作的衍生物，同样受 Piapro Character License 与非商用限制约束，**不提交到 git**

## CharacterDance.mp4 / CharacterPreview.png

- 由上面的 Tda式初音ミク + WAVEFILE 动作渲染的正面舞蹈循环视频（1080×2346，5 秒，30fps）和首帧静图
- 用于模拟器/预览降级页；已使用模型自带的 `ロゴ違いテクスチャ` 替换脚踝 logo
- 非商用；实体 iPhone 使用实时 RealityKit 场景，不使用这些文件

## Miy式 古明地こいし バニーガール（当前测试模型）

- 作者：MiyRain（旧 Miy），Twitter @miy_001
- 利用規約：http://lit.link/miy001 （2026-10-23 更新；允许 MMD 以外用途，但**禁止商用**）
- 必须署名：`MiyRain`
- 禁止：模型原样再分发、商用、政治/宗教用途、把模型原样当作别的角色
- 允许：改色/改材质/改骨骼/morph 等可识别为 Miy 式模型的改変
- 当前仅用于本地/非商用测试：PMX、USDZ 不提交到 git；`CharacterDance.mp4` / `CharacterPreview.png` 为该模型的非商用渲染预览
