# Mac 安装指南

[返回中文首页](../../README.md) · [English](mac.en.md)

本页适用于游戏 **v0.115.0** 的 iOS 测试包。仍在玩 v0.114.0 的玩家请选 [v0.1.1](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/tag/v0.1.1)。

**已装 beta.1？** 下载新版 `SpireAdvisor-Mod.zip`，在启动器 **Mods → Import from Files** 里确认替换，然后重开游戏。原 IPA 和模型可以继续用。 [Release](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/tag/v0.2.0-beta.2)

<a name="ai"></a>

## 让 AI 帮我安装

把下面这段复制给能操作你电脑的 AI。

```text
请按下面的 Mac 免编译教程，帮我把 SpireAdvisor 装到 iPhone 或 iPad。
https://github.com/suohongliu-s/spire-advisor-ios-public/blob/v0.2.0-beta.2/docs/install/mac.zh.md
如果设备已装 beta.1，只更新模组 ZIP 并重开游戏，到此完成。以下步骤用于首次安装。
先从作者的发布页 https://github.com/YuuLuo/spirenet/releases/tag/v2.1 下载 STS2-v0.114.0-A10-six-roles-19M-EMA-v2.1.zip，保持 ZIP 原样，与安装 ZIP 放在一起。用 Python 3.13 在本机转换六个模型。
下载同一版的两个 ZIP 和 SHA256SUMS.txt，在终端核对哈希，用 python3.13 运行安装 ZIP，生成 IPA 后用我的 Apple ID 侧载。
如已有游戏，先导出存档，保留原 Bundle ID、签名团队和模组。
我会亲自输入凭据。
帮我完成 Steam public-beta v0.115.0（27301894）的首次准备，导入配套 Mod ZIP。
最后拔掉 USB 验证实战建议，并说明续签方式。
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

1. 在 Apple 芯片的 Mac 上安装原生 arm64 Python 3.13 和 macOS 版 Sideloadly。使用发布包只需这两项工具，Xcode 用于后面的源码编译。[Python for macOS](https://www.python.org/downloads/macos/) · [Sideloadly 下载](https://sideloadly.io/)
2. 在上述文件所在的文件夹打开**终端**。先运行第一行，将两个哈希值分别与 `SHA256SUMS.txt` 中的同名文件核对。一致后运行第二行，在当前目录生成 IPA。

   ```sh
   shasum -a 256 SpireAdvisor-iOS-Installer.zip SpireAdvisor-Mod.zip
   python3.13 SpireAdvisor-iOS-Installer.zip
   ```

3. USB 连接并解锁设备，按提示在 Finder 和设备上确认信任。在 Sideloadly 中选择设备，拖入 `SpireAdvisor-iOS-unsigned.ipa`，用自己的 Apple ID 点 **Start** 安装，然后继续设备设置。[设备设置与模组导入](../../README.md#first-launch)
