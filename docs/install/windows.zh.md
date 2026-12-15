# Windows 安装指南

[返回中文首页](../../README.md) · [English](windows.en.md)

本页适用于游戏 **v0.115.0** 的 iOS 测试包。仍在玩 v0.114.0 的玩家请选 [v0.1.1](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/tag/v0.1.1)。

**本版尚未实测。** 升级前请导出存档，用新版助手生成 IPA，沿用原签名团队和 Bundle ID 覆盖安装，再导入同版模组 ZIP。 [Release](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/tag/v0.3.0-beta.1)

<a name="ai"></a>
## 让 AI 帮我安装

```text
请帮我用 Windows（x64）给 iPhone 或 iPad 安装适配 Steam v0.115.0（27301894）的 SpireAdvisor。使用 https://github.com/suohongliu-s/spire-advisor-ios-public/releases/download/v0.3.0-beta.1/SpireAdvisor-Assistant-Windows.zip，解压，双击 SpireAdvisor-Assistant.exe，点开始安装。如果是升级，先导出存档并沿用签名团队和 Bundle ID。用 Sideloadly 签名，账号和验证码由我自己输。将结果文件夹中的 SpireAdvisor-Mod.zip 传到设备，在启动器导入。
```

<a name="manual"></a>
## 自己安装

1. 下载 **Windows（x64）** 版 [SpireAdvisor-Assistant-Windows.zip](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/download/v0.3.0-beta.1/SpireAdvisor-Assistant-Windows.zip)，解压，双击 **SpireAdvisor-Assistant.exe**。安装界面会在默认浏览器打开。
2. 点 **开始安装**。助手从[原作者发布页](https://github.com/YuuLuo/spirenet/releases/tag/v2.1)下载模型，校验文件，准备 Python 并在本机生成 IPA。保持页面打开，等它完成。
3. 用 USB 连接并解锁设备，在 **Sideloadly** 里选择设备，填自己的 Apple ID，点 **Start**。如果助手提示找不到 Sideloadly，先[安装 Sideloadly](https://sideloadly.io/)，再点 **再打开 Sideloadly**。Windows 还需要按 Sideloadly 官网的说明安装 Apple 驱动。如果 IPA 没有自动选中，点 **打开结果文件夹**，把 IPA 拖进去。
4. 在 iPhone 或 iPad 的 Safari 里直接[下载 SpireAdvisor-Mod.zip](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/download/v0.3.0-beta.1/SpireAdvisor-Mod.zip)，保留 ZIP。打开 STS2 Mobile，用买过游戏的 Steam 账号登录，准备好 public-beta 游戏，再点 **Mods → Import from Files → Add code mod**，启用模组并点 **Play**。[设备设置和首次启动](../../README.md#first-launch)

已有存档的设备请先导出备份。覆盖安装时沿用原签名团队和 Bundle ID。

Windows 助手尚未使用 Authenticode 证书签名。

本版 Windows 助手尚未运行验证，未测试 USB 真机安装。
