# EMULSION / 片场

A native iPad film-camera playground and participatory digital darkroom. Built with SwiftUI, UIKit and Core Image. iPadOS 17+, no third-party dependencies.

原生 iPad 胶片相机模拟应用。每一步都需要你的参与：从开盖装卷，一直到逐帧扫描导出。

[下载未签名 IPA 1.0.0](https://github.com/LouYuhang211/emulsion-ipad/releases/download/v1.0.0/Emulsion-iPad-unsigned.ipa) · [构建与测试记录](https://github.com/LouYuhang211/emulsion-ipad/actions/runs/47996684551)

|相机工作台|数字暗房|扫描与成片|
|---|---|---|
|![相机](docs/screenshots/camera.png)|![暗房](docs/screenshots/darkroom.png)|![扫描](docs/screenshots/scanner.png)|

以上为 iPad 模拟器实测界面，扫描画面使用应用自带的原创练习插画。

## 8 款原创相机

|相机|画幅|标准卷张数|操作|
|---|---|---:|---|
|LUMEN M|135 旁轴|36|手动过片联动上弦|
|ATLAS S|135 单反|36|手动过片联动上弦|
|POCKET 38|135 便携|36|启动电动过片|
|HALF DAY|18×24 半格|72|半格过片|
|HORIZON W|宽幅风格|20|宽幅过片|
|TWIN 6|120 双反 6×6|12|过片与上弦分开|
|CUBE 66|120 单反 6×6|12|摇柄联动上弦|
|STUDIO 67|120 单反 6×7|10|过片与上弦分开|

18 种原创胶片配置：9 种 C-41 彩负、5 种黑白、4 种 E-6 反转。每种具有独立 ISO、色彩、反差、颗粒与光晕参数。机型与胶片可在器材架切换；新选择仅用于下一卷，不能把装在相机中的一卷直接换掉。

## 亲手完成全过程

- 开后盖、装入胶卷、牵引片头、固定收片轴、关盖、设置 ISO、过片、上弦。
- 选择模拟光圈/快门、ISO 测光设置、光线场景和对焦；打开系统相机实际拍照，也可按选取导入照片，或使用内置原创练习插画。取消不计张数，不允许没过片就再次曝光。
- 按解锁、旋转收卷、开盖取卷。135 收回暗盒；120 收到收片轴，不模拟错误的反向回卷。可以明确提前收卷，保留已拍照片。
- 拉好暗袋、开卷、裁片头、盘片、装罐、封罐。封罐前保持避光。
- 调节数字水浴，选择药液、注入、翻转搅动、等待计时、提罐、排空；每一段药浴都保留。黑白、C-41、E-6 使用不同顺序。
- 夹片、晾干、装片夹、擦拭除尘、调扫描曝光与色温、逐帧扫描、分享或添加到系统照片。

支持 6 张练习卷；标准卷保持不同画幅的张数。所有进度、潜影和扫描保留到本机，可以退出应用后继续。扫描结果由曝光、胶片、画幅、模拟对焦、迫冲风格和扫描参数共同生成。

## 边界与隐私

这是一款数字模拟应用。原创相机与胶片不代表任何真实品牌的精确复刻；画幅通过数字裁切模拟。工作台参数影响数字成像，真实相机硬件由系统拍照界面控制。场景亮度为用户选择，并非硬件实测测光。

暗房时间已压缩，温度是交互目标，不是实际药品配方或真实冲洗指导。参考流程：[ILFORD 黑白处理](https://www.ilfordphoto.com/beginners-guide-processing-film/)、[Kodak E-6 Z-119](https://www.kodak.com/global/plugins/acrobat/en/service/Zmanuals/z119-2.pdf)。全黑暗袋与封罐阶段独立保留，红色界面装饰不表示未显影胶片可在红灯下暴露。

没有服务器、用户账号、分析 SDK 或照片上传功能。相机权限在点击拍摄时申请；照片导入只读取选择的项目；系统照片仅请求添加权限。图像归一化限制到最长边 2400 像素并移除原始 EXIF；原片与扫描保存在应用沙盒，默认不进入系统云备份。重要成片请主动导出；卸载应用会删除本机档案。**公开仓库和 CI 中仅包含源码与原创测试插画，不包含用户照片。**

## 构建

使用 Mac / Xcode：

```sh
bash tools/build_unsigned.sh
```

输出：`build/artifacts/Emulsion-iPad-unsigned.ipa`，arm64 真机未签名包，由使用者自行签名安装。GitHub Actions 自动编译、运行状态机与成像测试，以及完整 iPad 练习胶卷流程，保存 IPA、横竖屏截图和报告。

相机权限拒绝、硬件不可用与取消均保留胶卷状态。模拟器通过练习插画覆盖整个流程；真实系统相机与相册保存须在签名后的 iPad 上确认。

## License

MIT. All camera names, film profiles, procedural illustrations and interface artwork are original to this project.
