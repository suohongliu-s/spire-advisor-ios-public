# Windows 安装指南

[返回中文首页](../../README.md) · [English](windows.en.md)

本页适用于游戏 **v0.115.0** 的 iOS 测试包。仍在玩 v0.114.0 的玩家请选 [v0.1.1](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/tag/v0.1.1)。

**已装 beta.1？** 下载新版 `SpireAdvisor-Mod.zip`，在启动器 **Mods → Import from Files** 里确认替换，然后重开游戏。原 IPA 和模型可以继续用。 [Release](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/tag/v0.2.0-beta.2)

<a name="ai"></a>

## 让 AI 帮我安装

把下面这段复制给能操作你电脑的 AI。

```text
请按下面的 Windows 免编译教程，帮我把 SpireAdvisor 装到 iPhone 或 iPad。
https://github.com/suohongliu-s/spire-advisor-ios-public/blob/v0.2.0-beta.2/docs/install/windows.zh.md
如果设备已装 beta.1，只更新模组 ZIP 并重开游戏，到此完成。以下步骤用于首次安装。
先从作者的发布页 https://github.com/YuuLuo/spirenet/releases/tag/v2.1 下载 STS2-v0.114.0-A10-six-roles-19M-EMA-v2.1.zip，保持 ZIP 原样，与安装 ZIP 放在一起。用 Python 3.13 在本机转换六个模型。
检查 64 位 Python 3.13、Sideloadly 和 Apple 驱动，从同一版 Release 取两个 ZIP 和校验文件，在 PowerShell 核对哈希并运行安装 ZIP。
用我自己的 Apple ID 将生成的 IPA 安装到设备，密码和验证码由我输入。
如果是升级，先导出存档，保留原 Bundle ID、签名团队和模组。
帮我在启动器用拥有游戏的账号准备 Steam public-beta v0.115.0（27301894），导入配套 Mod ZIP。
最后断开电脑测试真实局面的建议，并告诉我何时需要续签。
```

<a name="manual"></a>

## 手动安装

**先下载。** 从同一版 Release 下载以下三个文件，放在电脑上的同一个新文件夹里，两个 ZIP 都保留原样。首次安装需要一台电脑、一根 USB 数据线、自己的 Apple ID，以及拥有游戏的 Steam 账号。[下载发布包](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/tag/v0.2.0-beta.2)

游戏 v0.115.0 需要本版安装器生成的 IPA 及同版模组。原版 STS2 Mobile v1.4.0 会在「Links stay inside the app」这一步停止。

**再下载模型。** 打开 [作者的 SpireNet v2.1 发布页](https://github.com/YuuLuo/spirenet/releases/tag/v2.1)，在 Assets 中下载 `STS2-v0.114.0-A10-six-roles-19M-EMA-v2.1.zip`，和安装 ZIP 放在同一目录，保留原文件名，无需解压。安装器会逐个核对六份权重的 SHA-256，并在本机将其转为 ONNX。首次转换会联网安装 Python 依赖。

| 文件 | 用途 |
| --- | --- |
| `SpireAdvisor-iOS-Installer.zip` | 在电脑上运行，下载并校验上游组件，生成含六角色 AI 的未签名 IPA |
| `SpireAdvisor-Mod.zip` | 安装应用后，在 iPhone / iPad 的启动器里导入 |
| `SHA256SUMS.txt` | 核对本项目发布的两个 ZIP；作者的模型由安装器逐个校验 |

已有游戏进度的玩家，请先在启动器打开 **Save backups → Export saves**，把备份存到应用外。覆盖安装要沿用原 Apple ID、签名团队和 Bundle ID。

1. 在 x64 Windows 上安装 64 位 Python 3.13 和 Windows 版 Sideloadly。按 Sideloadly 下载页的要求安装 Apple 网站版 iTunes 和 iCloud 驱动组件；已装 Microsoft Store 版时，按该页的切换说明操作。[Python for Windows](https://www.python.org/downloads/windows/) · [Sideloadly 下载与 Windows 依赖](https://sideloadly.io/)
2. 在上述文件所在的文件夹打开 **PowerShell**。先运行第一行，将两个哈希值分别与 `SHA256SUMS.txt` 里的同名文件核对。一致后运行第二行。完成时，同一目录会出现 `SpireAdvisor-iOS-unsigned.ipa`。

   ```powershell
   Get-FileHash -Algorithm SHA256 -Path .\SpireAdvisor-iOS-Installer.zip, .\SpireAdvisor-Mod.zip
   py -3.13 .\SpireAdvisor-iOS-Installer.zip
   ```

3. USB 连接并解锁设备，点「信任」。打开 Sideloadly，选择自己的设备，拖入刚生成的 **IPA**，输入自己的 Apple ID，点 **Start**。安装完成后，继续下方的设备设置。[设备设置与模组导入](../../README.md#first-launch)

上游提供 Windows 侧载说明。本项目在 Mac 上完成了六角色版的真机安装，Windows 端到端流程仍待实机验证。[上游 Windows 说明](https://github.com/MikeMikerson/sts2-ios-launcher-public#install-without-a-mac-windows)
