# iPhone Duo 真机验证清单

> 设备到手后逐项记录；标 ✅/❌ 并填写实测值。
> 注：需要 Xcode + 测试 App 的项，等 Mac 到位后执行；其余可先用系统行为观察。

## A. 显示与折叠

- [ ] 合上时，App 是否显示在外屏？外屏可用分辨率/安全区是多少？
- [ ] 展开时，App 是否自动迁移到内屏？迁移有没有黑屏/重启 Activity？
- [ ] 半折叠（约 90°–150°）时，App 显示在哪块屏？内容是否被系统压缩/裁切？
- [ ] 内屏半折叠时，系统是否把它当作一个连续绘制表面？有没有 crease/panel 相关 API 或 trait？
- [ ] 内外屏互斥已确定；验证切换瞬间的表现（黑屏/闪烁/旋转）与恢复时间
- [ ] 记录：外屏 bounds/scale、内屏 bounds/scale、SafeArea、屏幕刷新率

## B. 铰链

- [ ] `UIHingeInteraction` 是否可用（iOS 27.1+）？加入 view 后多久收到第一次更新？
- [ ] `UIHinge.angle`（弧度）的符号：合上=？展开=？半折叠=？
- [ ] `UIHinge.status` 的 `.closed / .partiallyOpen / .fullyOpen` 切换是否准确？
- [ ] 更新频率/延迟：快速开合时回调是否跟手？
- [ ] `update.hinge == nil` 的情况：非折叠设备/旧 SDK 下的降级表现

## C. 摄像头

- [ ] 内屏屏下摄像头是哪一颗？`AVCaptureDevice.DeviceType` / uniqueID
- [ ] 外屏前置摄像头是哪一颗？
- [ ] 内屏摄像头支持的分辨率/帧率（30/60fps）
- [ ] 视场角（`videoFieldOfView`）与画面方向/镜像关系
- [ ] 屏下区域遮挡：预览画面是否有明显雾化/偏色/亮度下降
- [ ] `AVCaptureSession` 在内屏/外屏切换时是否需要重建
- [ ] 默认旋转 90°/镜像后，画面方向是否正确（不对就记录正确的 rotation/mirrored）
- [ ] Xcode 控制台里的 `[CameraService] front device` 日志：uniqueID / 名称 / FOV

## D. Vision 人眼追踪

- [ ] 正常距离（30–50cm）双眼/瞳孔关键点稳定性
- [ ] 戴眼镜/暗光/侧脸时的置信度与丢失率
- [ ] `VNFaceObservation.yaw/roll` 的精度
- [ ] 单帧 landmarks 耗时（A20 Pro）
- [ ] 用 IPD 估距离的误差（在 30/40/50cm 处各测 10 次）

## E. 渲染与性能

- [ ] RealityKit `ProjectiveTransformCameraComponent` 自定义投影是否生效
- [ ] 与 `PerspectiveCameraComponent` 冲突的表现（确认要被移除）
- [ ] 120Hz 下 RealityView + Vision 的帧率/发热
- [ ] 双 RealityView（左右半屏各一个）是否可行，内存/同步/接缝表现
- [ ] 90° / 120° / 150° / 180° 四档折叠角下，左右半屏接缝是否连续
- [ ] 两套场景各加载一份模型后的显存占用（Xcode GPU 内存报告）
- [ ] `LowLevelRenderer`（iOS 27）是否可用，能否单 drawable 双视口
- [ ] `Character.usdz` 是否加载成功：模型朝向、缩放、脚底是否在地面
- [ ] USDZ 的 10 秒舞蹈动画是否播放；两个半屏的动作是否同步
- [ ] 占位角色（删除 USDZ 后）是否正常，作为回退验证

## F. 记录模板

| 项目 | 实测值 | 备注 |
|---|---|---|
| 外屏分辨率/scale | | |
| 内屏分辨率/scale | | |
| 铰链 closed/flat 角度 | | |
| 内屏摄像头 uniqueID | | |
| 内屏摄像头 FOV | | |
| 单帧 Vision 耗时 | | |
| 120Hz 平均帧率 | | |
