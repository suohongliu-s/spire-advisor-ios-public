# 第三方声明 / Third-party notices

仓库根目录的 MIT 许可证适用于本项目的原创代码。下表列出 iOS 移植所使用的上游作品及其分发方式。原作者的版权与许可声明继续适用。[项目许可证](LICENSE)

The root MIT License covers this project's original code. Upstream works retain their respective copyrights and licenses. The table identifies what the port uses and what the installer distributes.

| 项目 / Component | 来源与适用范围 / Source and scope |
| --- | --- |
| SpireAdvisor | © 2026 YuuLuo，MIT。模组沿用 v1.3.0 的界面和自动打牌逻辑，以及 v1.6.0 的编码器与模型代码。The mod and encoder retain the upstream MIT notice. [原始声明 / Original notice](mobile/LICENSE-SpireAdvisor) · [Upstream](https://github.com/YuuLuo/spire-advisor) |
| SpireNet v2.1 | © 2026 YuuLuo。按作者建议，玩家从 SpireNet 官方 Release 下载六个角色的原始权重，并在自己的电脑上转为 ONNX。项目 Release 不分发原始或转换后的权重。At the author’s request, players obtain the six original checkpoints from the SpireNet release and convert them locally. This project’s downloads exclude original and converted weights. [源码许可 / Source license](https://github.com/YuuLuo/spirenet/blob/v2.1/LICENSE) · [作者的模型下载 / Official weights](https://github.com/YuuLuo/spirenet/releases/tag/v2.1) |
| STS2 Mobile v1.4.0 | © 2026 Michael Farrelly，启动器源码采用 MIT。安装工具从原发布页下载启动器并在本地组装 IPA。上游仍在核查发布 IPA 是否满足 FMOD、Spine 与 SteamKit2 的条款。The installer fetches the launcher from its publisher. Upstream is checking the binary distribution terms for FMOD, Spine and SteamKit2. [MIT](https://github.com/MikeMikerson/sts2-ios-launcher-public/blob/6cf3ad57ee247f33e25704c671e8a11ece3bcd54/LICENSE) · [组件与条款 / Component notices](https://github.com/MikeMikerson/sts2-ios-launcher-public/blob/6cf3ad57ee247f33e25704c671e8a11ece3bcd54/THIRD_PARTY_NOTICES.md) |
| ONNX Runtime 1.23.2 | Microsoft，MIT。iOS 推理桥接层链接此运行时；v0.1.0 安装包包含其许可证及第三方公告。The runtime is linked into the iOS bridge. The v0.1.0 installer carries its license and third-party notices. [License](https://github.com/microsoft/onnxruntime/blob/v1.23.2/LICENSE) · [Package](https://www.nuget.org/packages/Microsoft.ML.OnnxRuntime/1.23.2) |
| CPython / NumPy | 安装工具从各自发布源获取 BeeWare 的 Python 3.13 iOS 支持包和 NumPy 2.5.2.post1 wheel。CPython、NumPy 及其捆绑组件适用各自发行包的许可。The installer fetches these distributions from their publishers. Consult each distribution's license and component notices when redistributing its contents. [Python iOS support](https://github.com/beeware/Python-Apple-support/releases/tag/3.13-b18) · [NumPy wheel](https://anaconda.org/beeware/numpy/files) |
| BaseLib / Quick Restart 2 | 两者是从 Steam 创意工坊单独获取的可选模组。Players obtain these optional mods separately from their authors on the Steam Workshop. [BaseLib](https://steamcommunity.com/sharedfiles/filedetails/?id=3737335127) · [Quick Restart 2](https://steamcommunity.com/sharedfiles/filedetails/?id=3737322022) |
| Slay the Spire 2 | 《杀戮尖塔 2》的游戏内容、商标和 README 截图中的游戏美术归 Mega Crit 及相应权利人所有。玩家通过自己的 Steam 账号获取游戏。Game content, trademarks and artwork visible in screenshots belong to Mega Crit and the respective rights holders. Players obtain the game through Steam. [Mega Crit](https://www.megacrit.com/) |
