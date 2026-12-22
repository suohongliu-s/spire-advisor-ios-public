# Mac 安装指南

[返回中文首页](../../README.md) · [English](mac.en.md)

本页适用于游戏 **v0.115.0** 的 iOS 测试包。仍在玩 v0.114.0 的玩家请选 [v0.1.1](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/tag/v0.1.1)。

**已安装 v0.4.0-beta.1**　用 iPhone 或 iPad [下载新版模组 ZIP](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/download/v0.4.0-beta.2/SpireAdvisor-Mod.zip)，无需重新签名或安装 IPA。在启动器点 **Mods → Import from Files**，选择 ZIP，确认替换并启用 SpireAdvisor，按提示重开。

**从更早版本升级**　先导出存档，再用新版助手生成 IPA。沿用原签名团队和 Bundle ID 覆盖安装，最后导入新版模组 ZIP。 [Release](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/tag/v0.4.0-beta.2)

<a name="ai"></a>
## 让 AI 帮我安装

```text
如果已安装 iOS v0.4.0-beta.1，只需下载 https://github.com/suohongliu-s/spire-advisor-ios-public/releases/download/v0.4.0-beta.2/SpireAdvisor-Mod.zip 并指导我在 Mods → Import from Files 替换、启用模组，完成后停止。
请帮我用 Mac（Apple 芯片）给 iPhone 或 iPad 安装适配 Steam v0.115.0（27301894）的 SpireAdvisor。使用 https://github.com/suohongliu-s/spire-advisor-ios-public/releases/download/v0.4.0-beta.2/SpireAdvisor-Assistant-Mac.zip，解压，双击 SpireAdvisor Assistant.app，点开始安装。如果是升级，先导出存档并沿用签名团队和 Bundle ID。用 Sideloadly 签名，账号和验证码由我自己输。将结果文件夹中的 SpireAdvisor-Mod.zip 传到设备，在启动器导入。
```

<a name="manual"></a>
## 自己安装

1. 下载 **Mac（Apple 芯片）** 版 [SpireAdvisor-Assistant-Mac.zip](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/download/v0.4.0-beta.2/SpireAdvisor-Assistant-Mac.zip)，解压，双击 **SpireAdvisor Assistant.app**。安装界面会在默认浏览器打开。
2. 点 **开始安装**。助手从[原作者发布页](https://github.com/YuuLuo/spirenet/releases/tag/v2.2)下载模型，校验文件，准备 Python 并在本机生成 IPA。保持页面打开，等它完成。
3. 用 USB 连接并解锁设备，在 **Sideloadly** 里选择设备，填自己的 Apple ID，点 **Start**。如果助手提示找不到 Sideloadly，先[安装 Sideloadly](https://sideloadly.io/)，再点 **再打开 Sideloadly**。 如果 IPA 没有自动选中，点 **打开结果文件夹**，把 IPA 拖进去。
4. 点 **打开结果文件夹**，将 **SpireAdvisor-Mod.zip** 传到设备的「文件」。打开 STS2 Mobile，用买过游戏的 Steam 账号登录，准备好 public-beta 游戏，再点 **Mods → Import from Files → Add code mod**，启用模组并点 **Play**。[设备设置和首次启动](../../README.md#first-launch)

[旧版 Mac 安装视频（界面有变化）](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/download/v0.2.0-beta.2/SpireAdvisor-Mac-Guide-zh.mp4)。

已有存档的设备请先导出备份。覆盖安装时沿用原签名团队和 Bundle ID。

Mac 助手使用本地临时签名，尚未经过 Apple 公证。 首次打开时，如果 macOS 提示无法验证开发者，先确认 ZIP 来自本项目 Release。确认后，到「系统设置 → 隐私与安全性」找到这款助手，点「仍要打开」。[Apple 说明](https://support.apple.com/zh-cn/102445)
