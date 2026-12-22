# SpireAdvisor iOS 版

简体中文 · [English](README.en.md)

这个项目把 YuuLuo 的 SpireAdvisor 游戏助手和 SpireNet 角色模型接入了 Michael Farrelly（MikeMikerson）开发的 STS2 Mobile，让你在 iPhone 或 iPad 上玩《杀戮尖塔 2》时，直接在游戏里查看 AI 建议。[SpireAdvisor](https://github.com/YuuLuo/spire-advisor) · [SpireNet](https://github.com/YuuLuo/spirenet) · [STS2 Mobile](https://github.com/MikeMikerson/sts2-ios-launcher-public) · [完整致谢与许可](#credits)

**按游戏版本下载**　v0.115.0（构建 27301894）用 [iOS v0.4.0-beta.2 测试包](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/tag/v0.4.0-beta.2)，v0.114.0（构建 26909018）用 [iOS v0.1.1](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/tag/v0.1.1)。

**已安装 v0.4.0-beta.1**　用 iPhone 或 iPad [下载新版模组 ZIP](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/download/v0.4.0-beta.2/SpireAdvisor-Mod.zip)，无需重新签名或安装 IPA。在启动器点 **Mods → Import from Files**，选择 ZIP，确认替换并启用 SpireAdvisor，按提示重开。

**从更早版本升级**　先导出存档，再用新版助手生成 IPA。沿用原签名团队和 Bundle ID 覆盖安装，最后导入新版模组 ZIP。

**安装或升级 v0.115.0**　[下载 Mac 助手（Apple 芯片）](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/download/v0.4.0-beta.2/SpireAdvisor-Assistant-Mac.zip) · [下载 Windows 助手（x64）](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/download/v0.4.0-beta.2/SpireAdvisor-Assistant-Windows.zip) · [旧版 Mac 安装视频（界面有变化）](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/download/v0.2.0-beta.2/SpireAdvisor-Mac-Guide-zh.mp4)

**让 AI 帮我安装**　[Windows 提示词](docs/install/windows.zh.md#ai) · [Mac 提示词](docs/install/mac.zh.md#ai)

<details>
<summary>旧版 iPhone 和 iPad 实机截图（本版新增详情页和分组设置）</summary>

**iPhone 17 Pro 实机**

[![铁甲战士战斗中，手牌上显示 AI 推荐，右侧边缘保留 AI 按钮](docs/images/iphone-collapsed.jpg)](docs/images/iphone-collapsed.jpg)

| 触控面板 · 自动打牌与高亮推荐 | 完整设置 · 调整等待时间 |
| --- | --- |
| [![iPhone 展开的 SpireAdvisor 面板，包含完整设置、自动打牌、高亮和详细建议](docs/images/iphone-controls.jpg)](docs/images/iphone-controls.jpg) | [![iPhone 完整设置中的时间滑块和加减按钮](docs/images/iphone-settings.jpg)](docs/images/iphone-settings.jpg) |

**M1 iPad Pro 实机**

| iPad 实战 · AI 建议与触控按钮 | 完整设置 · 节奏与功能开关 |
| --- | --- |
| [![铁甲战士战斗中，AI 面板列出建议并高亮手牌](docs/images/ipad-combat.jpg)](docs/images/ipad-combat.jpg) | [![iPad 上的完整设置页，包含节奏预设、自动爬塔和单步辅助](docs/images/ipad-settings.jpg)](docs/images/ipad-settings.jpg) |

**收起面板后的战斗画面**　右上角只留一个「AI」按钮，点一下就能恢复建议面板。

[![iPad 实机战斗中，建议面板已收起，右侧边缘保留 AI 悬浮按钮](docs/images/ipad-collapsed.jpg)](docs/images/ipad-collapsed.jpg)

</details>

**iOS 版改了什么？**

- **本地推理。** 把模型放进游戏进程，进入单人局时按角色加载对应模型。首次游戏资源准备完成后，拔掉电脑也能离线获得建议。
- **当局胜率。** 单人局里，计时器左边显示 AI 最近一次决策估算的胜率。收起 AI 面板后仍可见，可在完整设置里关闭。
- **原生触控面板。** 点「详情 F7」查看全部候选动作、目标、推荐概率和与首选的分差。动作名可以换行，点「ᴀA」切换字号。简洁页仍按条数和累计概率筛选。
- **触控与键盘。** 点「−」收起，点边缘的「AI」恢复。拖动标题或悬浮按钮可换边。设置分为常用、显示、预设和时长，保留 F6–F11 快捷键。

| 兼容项 | 本版范围 |
| --- | --- |
| 游戏 | Steam `public-beta` 2026-12-11 的 v0.115.0，构建号 `27301894` |
| 启动器 | STS2 Mobile v1.6.0，arm64，iOS / iPadOS 17.0 起 |
| 单人角色 | 铁甲战士、静默猎手、故障机器人、储君、亡灵契约师、愚者 |

六个角色均使用 SpireNet v2.2。原作者的模型下载文件名带有 v0.114.0，SpireAdvisor v1.9.0 支持在游戏 v0.115.0 使用这些模型。旧版游戏的胜率数据仅供参考。

**启动实测**　两台设备均启用 SpireAdvisor、BaseLib v3.4.10 和 Quick Restart 2 v2.0.0，六角色本地自检均通过。

| 设备 | 从启动器启动到游戏主菜单 |
| --- | --- |
| iPhone 17 Pro | 中位数 10.93 秒，三次分别为 10.12、10.93、11.97 秒。上一版单次为 27.01 秒。 |
| M1 iPad Pro | 16.74 秒（一次普通启动） |

计时使用自动点击 Play，不含首次特效预热、六角色自检或手动等待。主菜单出现后可能还有短暂卡顿。新版减少了游戏类型和编号的重复计算。想保留片头，可在 **完整设置 F11** 中关闭「启动时跳过片头」。

Mac 上已完成六角色共 18 组 PyTorch 与 ONNX 输出对比。上一版在 iPhone 17 Pro 上验证过铁甲战士的实战建议和顶栏胜率。本次未逐一实战，也未在 Windows 真机测试安装。上方截图和下方折叠表来自旧版。

<details>
<summary>v0.114.0 的设备实测记录</summary>

| 设备 | 已验证范围 |
| --- | --- |
| M1 iPad Pro（真机） | 进入游戏主菜单、加载 AI 面板，六个角色的参考局面均通过本地推理校验。早期版本另有铁甲战士实战记录。 |
| iPhone 17 Pro（真机，iOS 27.3） | v0.1.0 已进入游戏主菜单并加载 AI 面板；六个角色的参考局面均在手机上通过推理校验。上图记录了铁甲战士实战中的手牌推荐。 |
| iPhone 17 Pro（模拟器） | 六角色推理、触控按钮，以及四种窗口尺寸下的设置布局和点按位置。 |

六角色版尚未逐一实测所有角色的真实战斗。其他机型的内存需求与实战表现待验证。

</details>

<a name="ai-install"></a>
<a name="windows"></a>
<a name="mac"></a>

## 一、使用发布包（免编译）

选自己的电脑下载助手，解压后双击，点 **开始安装**。助手会从 YuuLuo 的原发布页下载六角色模型，核对 SHA-256，在你的电脑上转换并生成 IPA，随后打开 Sideloadly。配套模组 ZIP 也在「下载」里的同一结果文件夹。 [SpireNet v2.2](https://github.com/YuuLuo/spirenet/releases/tag/v2.2)

| 我的电脑 | 交给 AI | 自己操作 |
| --- | --- | --- |
| **Windows** | [让 AI 帮我安装](docs/install/windows.zh.md#ai) | [手动安装](docs/install/windows.zh.md#manual) |
| **Mac** | [让 AI 帮我安装](docs/install/mac.zh.md#ai) | [手动安装](docs/install/mac.zh.md#manual) |

<a name="first-launch"></a>

### 在 iPhone 或 iPad 上完成安装

1. 如有提示，在**设置 → 隐私与安全性 → 开发者模式**启用并按提示重启、确认。若打开应用时提示开发者未受信任，到**设置 → 通用 → VPN 与设备管理**信任自己的开发者账号。
2. 打开 **STS2 Mobile**，用拥有游戏的 Steam 账号登录，选择 `public-beta`，核对 v0.115.0（构建 `27301894`），联网完成首次游戏资源准备。
3. 将 `SpireAdvisor-Mod.zip` 存入设备的「文件」。在启动器打开 **Mods → Import from Files**，选择此 ZIP，点 **Add code mod**，启用 **SpireAdvisor**。按提示操作，点 **Play**。首次安装或升级看到 **Preparing effects** 时，请留在应用内等几分钟，完成后按提示关闭再打开。如果询问是否跳过模组，请在确认模组兼容后选择 **Play with mods**。加载时可能短暂黑屏，部分设备需等 30 秒或更久。请保持游戏打开，等主菜单出现。
4. 拔掉 USB，进入一个单人战斗。打出一张牌后，面板应按新手牌更新建议。如果面板已收起，点屏幕边缘的 **AI** 恢复。

真机上 BaseLib 的 `SceneConversionPatch` 无法修改 GodotSharp 的场景实例化方法，依赖此功能的其他模组可能受影响。SpireAdvisor 可独立运行。

要用 Quick Restart 2，可在 **Mods → Browse Steam Workshop** 安装它和 BaseLib。使用 BaseLib v3.4.10 时，请停用旧的 BaseLib Compatibility Helper。[BaseLib](https://steamcommunity.com/sharedfiles/filedetails/?id=3737335127) · [Quick Restart 2](https://steamcommunity.com/sharedfiles/filedetails/?id=3737322022)

<a name="source"></a>

## 二、在 Mac 上从源码编译

本项目的原生桥接层使用 Xcode 的 iOS SDK 构建。手边是 Windows 电脑的玩家可以直接使用已编译的发布包。[Windows 安装步骤](docs/install/windows.zh.md)

### 让 AI 帮我编译

```text
请克隆 https://github.com/suohongliu-s/spire-advisor-ios-public，按中文 README「从源码编译」在我的 Mac 构建并安装。
确认本机 Steam 游戏为 public-beta v0.115.0 构建 27301894。
按文档锁定启动器、界面、编码器、六份 SpireNet v2.2 权重和 iOS 原生依赖，用我自己的游戏生成编译引用，运行 build_models.py、build_mod.py、package_assets.py。
核对六个角色的参考测试，再用我的签名安装 IPA 和配套模组 ZIP。
升级需保留存档、模组、原 Bundle ID 与团队。
游戏文件、存档、签名和账号资料都留在本机。
最后断开 Mac 做实战检查，分别报告模型测试、真机运行和未验证项。
```

### 手动编译

准备装有 Xcode 和 iOS SDK 的 Mac，以及 Git、GitHub CLI、.NET 9 SDK、Python 3.13。克隆本仓库，在仓库根目录运行命令。将 `BUILD` 设为仓库外的全新构建目录并创建它，`GAME_LIBS` 指向自己的 v0.115.0 游戏中存放 `sts2.dll` 的目录。

下方命令会下载并解压上游启动器，并设置 `LAUNCHER_APP`。准备其余三个 iOS 依赖，`PYTHON_XCFRAMEWORK` 指向解开 iOS support 归档后的 `Python.xcframework`，`NUMPY_WHEEL` 指向文件名以 `arm64_iphoneos.whl` 结尾的 cp313 wheel，`ORT_XCFRAMEWORK` 指向解开 NuGet 包内 `runtimes/ios/native/onnxruntime.xcframework.zip` 后的框架目录。[STS2 Mobile v1.6.0](https://github.com/MikeMikerson/sts2-ios-launcher-public/releases/tag/v1.6.0) · [Python 3.13-b18](https://github.com/beeware/Python-Apple-support/releases/tag/3.13-b18) · [NumPy 2.5.2.post1](https://anaconda.org/beeware/numpy/files) · [ONNX Runtime 1.23.2](https://www.nuget.org/packages/Microsoft.ML.OnnxRuntime/1.23.2)

```sh
gh release download v1.6.0 -R MikeMikerson/sts2-ios-launcher-public -p "STS2Mobile-1.6.0.ipa" -D "$BUILD"
unzip -q "$BUILD/STS2Mobile-1.6.0.ipa" -d "$BUILD/launcher-app"
LAUNCHER_APP="$BUILD/launcher-app/Payload/FullGame.app"
python3.13 -m venv "$BUILD/venv"
. "$BUILD/venv/bin/activate"
python -m pip install torch==2.9.1 numpy==2.3.5 onnx==1.23.2 onnxruntime==1.32.0 zstandard==0.25.0
git clone https://github.com/YuuLuo/spire-advisor "$BUILD/ui"
git -C "$BUILD/ui" checkout e4e55d5c72b6e3ef425ffd2249d6d971ad799e6a
gh release download v2.2 -R YuuLuo/spirenet -p '*.pt' -D "$BUILD/weights"
python tools/build_models.py "$BUILD/ui" "$BUILD/weights" "$BUILD/Advisor"
mkdir -p "$BUILD/refs"
cp "$GAME_LIBS/GodotSharp.dll" "$GAME_LIBS/0Harmony.dll" "$BUILD/refs/"
dotnet run --project tools/PublicRefs -- "$GAME_LIBS/sts2.dll" "$BUILD/refs/sts2.publicized.dll"
cp "$BUILD/ui/vocab/fair-localization-eng.json" "$BUILD/Advisor/"
python tools/build_mod.py "$BUILD/ui" "$BUILD/refs" "$BUILD/SpireAdvisor-Mod.zip"
python mobile/package_assets.py --launcher "$LAUNCHER_APP" --python "$PYTHON_XCFRAMEWORK" \
  --wheel "$NUMPY_WHEEL" --ort "$ORT_XCFRAMEWORK" --bundle "$BUILD/Advisor" --output "$BUILD/Payload/FullGame.app"
(cd "$BUILD" && /usr/bin/zip -qry SpireAdvisor-iOS-unsigned.ipa Payload)
```

脚本校验六份原始权重，逐角色对比 ONNX 与 PyTorch，并生成运行时需要的词表、局面编码参数和测试局面。用 Sideloadly 签名并安装生成的 IPA，然后在设备上导入自己构建的模组 ZIP，进入战斗验证。[Mac 侧载步骤](docs/install/mac.zh.md#manual) · [设备设置与模组导入](#first-launch)

<a name="after-install"></a>

## 安装以后

| 场景 | 怎么做 |
| --- | --- |
| 日常游玩 | 首次资源准备完成后可以断开电脑。六角色 AI 在设备本地推理，离线也能给建议。 |
| 免费 Apple ID 续签 | 签名有效期为 7 天。到期打不开时，用相同 Apple ID 和 Bundle ID 通过 Sideloadly 覆盖安装原 IPA。保留应用，卸载会删除本机存档。 |
| 用 Wi-Fi 自动续签 | 首次用 USB 配对，在 Sideloadly 启用自动刷新。续签时让电脑运行其后台服务，并与设备处于同一 Wi-Fi。Mac 在 Finder 开启 Wi-Fi 同步；Windows 按需安装 Bonjour。 |
| 更新本项目 | 从 v0.4.0-beta.1 升到 beta.2 只需替换模组 ZIP。其他版本请按对应发布说明操作，保留原应用和存档。 |
| Steam 推送新 Beta | 先查顶部兼容表。新构建通过复测即可更新兼容表；启动器或 AI 是否要发新版取决于实际变化。 |

续签后可以继续使用已有游戏资源和存档。仅有 iPhone 或 iPad 的用户，当前教程仍需要借用电脑完成首次安装。[Sideloadly 续签说明](https://sideloadly.io/) · [启动器的存档与覆盖安装说明](https://github.com/MikeMikerson/sts2-ios-launcher-public#install-without-a-mac-windows)

### 游戏兼容与下载故障

每次游戏更新都要重新核对兼容性。相同的启动器、模组和模型通过新构建的验证后，可以只更新兼容表。启动器不识别新资源时，要更新其游戏配置；游戏程序集接口变化时，要重新编译和测试模组；角色、卡牌词表、观测格式或动作变化时，还需更新编码器或相应模型。升级前导出存档。当前表只记录已经核对的构建，新的 `public-beta` 不会自动列为兼容。

排查 `InvalidOperationException` 时先看启动日志。若出现 `Steam offered no content server this app may use`，可用已购买并安装同一构建的 Mac 游戏生成本地资源。运行 `python3 tools/stage_steam_beta.py LAUNCHER_SOURCE GAME_APP APPMANIFEST NEW_GAME_FOLDER`，脚本会核对 Steam 和游戏文件。仅对尚无游戏数据的全新安装，将生成的目录放入启动器的 `Documents/game`，再打开启动器。此版工具核对 v0.115.0 的 Steam 构建、macOS depot 清单和八个游戏文件的 SHA-256。请先在 Python 3.13 虚拟环境安装 `zstandard==0.25.0`，并使用[STS2 Mobile v1.6.0 源码](https://github.com/MikeMikerson/sts2-ios-launcher-public/tree/v1.6.0) 作为 LAUNCHER_SOURCE。[资源导入脚本](tools/stage_steam_beta.py)

## 触控与外接键盘

推荐概率表示模型选择该动作的倾向。当局胜率单独显示在计时器旁。详情页中，分差越接近 0，评分越接近首选。完全相同的动作会合并显示概率，排名仍按单个动作计算。

| 操作 | 触控 | 默认按键 |
| --- | --- | --- |
| 切换高亮 | 高亮 | F6 |
| 切换全部动作 / 简洁列表 | 详情 / 简洁 | F7 |
| 收起 / 恢复 | − / AI（自动打牌时显示「自动」） | F8 |
| 执行首选动作 | 在「设置 → 常用」启用单步辅助，再点「单步」 | F9 |
| 自动打牌 / 停止 | 自动 / 停止 | F10 |
| 完整设置 | 设置 | F11 |

Quick Restart 2 用来重进当前房间。另有一项可选的[冷启动优化](tools/BatchBaseLib)，仅适用于已核对的 BaseLib v3.4.9 和 v3.4.10 DLL。

<a name="致谢与分发"></a>
<a name="credits"></a>

## 致谢与许可

本项目原创的 iOS 适配代码、触控界面和安装脚本采用 MIT 许可证。上游代码、模型权重及启动器组件各自的授权范围见第三方声明。[项目许可证](LICENSE) · [第三方声明](THIRD_PARTY_NOTICES.md)

- **YuuLuo** 提供了游戏局面编码、出牌建议和自动打牌逻辑，并发布了各角色的训练模型。感谢作者开放源码和模型，让这次移植可以沿用原有的决策逻辑。本版采用 SpireAdvisor v1.9.0 的设置逻辑、自动打牌逻辑、游戏局面编码器、英文本地化基线和模型定义，以及 SpireNet v2.2 权重。两个项目的源码均采用 MIT 许可证。[SpireAdvisor](https://github.com/YuuLuo/spire-advisor) · [SpireNet v2.2](https://github.com/YuuLuo/spirenet/releases/tag/v2.2) · [SpireAdvisor MIT](https://github.com/YuuLuo/spire-advisor/blob/e4e55d5c72b6e3ef425ffd2249d6d971ad799e6a/LICENSE) · [SpireNet MIT](https://github.com/YuuLuo/spirenet/blob/v2.2/LICENSE)
- **Michael Farrelly（MikeMikerson）** 开发了 STS2 Mobile。感谢作者提供 iOS 游戏运行环境、Steam 所有权验证和模组导入功能。启动器源码采用 MIT 许可证，随附组件各自适用的条款见上游公告。[STS2 Mobile](https://github.com/MikeMikerson/sts2-ios-launcher-public) · [MIT](https://github.com/MikeMikerson/sts2-ios-launcher-public/blob/v1.6.0/LICENSE) · [Third-party notices](https://github.com/MikeMikerson/sts2-ios-launcher-public/blob/v1.6.0/THIRD_PARTY_NOTICES.md)
- **Mega Crit** 开发了《杀戮尖塔 2》。玩家通过自己拥有游戏的 Steam 账号获取游戏。实机截图中的游戏画面归 Mega Crit 及相应权利人所有。

**发布包的内容。** 助手从原作者处下载并校验 STS2 Mobile v1.6.0 和模型，在你的电脑上组装 IPA。发布包不含游戏本体、模型权重、个人签名、存档或登录资料。
