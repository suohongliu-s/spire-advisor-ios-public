# SpireAdvisor for iOS

[简体中文](README.md) · English

This port brings YuuLuo’s SpireAdvisor game assistant and SpireNet character models into STS2 Mobile, the launcher developed by Michael Farrelly (MikeMikerson). You can see advice for your current Slay the Spire 2 run directly in the game on iPhone or iPad. [SpireAdvisor](https://github.com/YuuLuo/spire-advisor) · [SpireNet](https://github.com/YuuLuo/spirenet) · [STS2 Mobile](https://github.com/MikeMikerson/sts2-ios-launcher-public) · [Credits and licenses](#credits)

**Choose by game version.** For v0.115.0 (build 27301894), use the [iOS v0.3.0-beta.1 prerelease](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/tag/v0.3.0-beta.1). For v0.114.0 (build 26909018), use [iOS v0.1.1](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/tag/v0.1.1).

**Untested prerelease.** Export your saves first. Use the new assistant to generate an IPA, install it over the existing app with the same signing team and Bundle ID, then import the matching mod ZIP. Prefer the previous UI? [v0.2.0-beta.2](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/tag/v0.2.0-beta.2).

**First install for v0.115.0**　[Mac assistant (Apple silicon)](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/download/v0.3.0-beta.1/SpireAdvisor-Assistant-Mac.zip) · [Windows assistant (x64)](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/download/v0.3.0-beta.1/SpireAdvisor-Assistant-Windows.zip) · [Previous Mac walkthrough (Mandarin, older UI)](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/download/v0.2.0-beta.2/SpireAdvisor-Mac-Guide-zh.mp4)

**Install with an AI assistant**　[Windows prompt](docs/install/windows.en.md#ai) · [Mac prompt](docs/install/mac.en.md#ai)

<details>
<summary>Previous iPhone and iPad screenshots · the new release uses the upstream UI</summary>

**iPhone 17 Pro**

[![An Ironclad battle with a recommended card highlighted and the AI button at the right edge](docs/images/iphone-collapsed.jpg)](docs/images/iphone-collapsed.jpg)

| Touch panel · auto-play and card highlighting | Full settings · timing controls |
| --- | --- |
| [![Expanded iPhone controls for full settings, auto-play, highlights and detailed advice](docs/images/iphone-controls.jpg)](docs/images/iphone-controls.jpg) | [![Timing sliders and stepper buttons in the full iPhone settings](docs/images/iphone-settings.jpg)](docs/images/iphone-settings.jpg) |

**M1 iPad Pro**

| iPad gameplay · advice and touch controls | Full settings · presets and switches |
| --- | --- |
| [![In combat, the advisor ranks actions and highlights the recommended card](docs/images/ipad-combat.jpg)](docs/images/ipad-combat.jpg) | [![Native iPad settings with speed presets, auto-play and single-step assist](docs/images/ipad-settings.jpg)](docs/images/ipad-settings.jpg) |

**Combat with the panel collapsed.** Tap the small “AI” button at the upper-right edge to reopen the advisor.

[![An iPad battle with the advice panel hidden and the AI button at the right edge](docs/images/ipad-collapsed.jpg)](docs/images/ipad-collapsed.jpg)

</details>

**What changed for iOS?**

- **On-device inference.** The game process loads the model for your character when you enter a single-player run. Once initial game setup finishes, you can disconnect the computer and get advice offline.
- **Live win rate.** In solo runs, the latest AI win estimate appears to the left of the timer, including when the AI panel is collapsed. Toggle it in the full settings.
- **Upstream UI.** SpireAdvisor v1.9.0 provides the advice panel, mini win-rate bar, settings and auto-play logic.
- **Touch and keyboard.** Tap Fold to shrink the panel and Show to bring it back. Use the panel for highlights, auto-play and single-step assist, or use F6–F11 on a keyboard.

| Component | Compatibility |
| --- | --- |
| Game | Steam `public-beta` v0.115.0 dated 2026-12-11, build `27301894` |
| Launcher | STS2 Mobile v1.5.0, arm64, iOS / iPadOS 17.0 or later |
| Single-player characters | Ironclad, Silent, Defect, Regent, Necrobinder and Fool |

Built against Steam v0.115.0. This prerelease has not been installed or run. Earlier device results on M1 iPad Pro and iPhone 17 Pro apply only to older builds.

<details>
<summary>Device tests on game v0.114.0</summary>

| Device | Verified on this device |
| --- | --- |
| M1 iPad Pro (hardware) | Reached the game menu, loaded the AI panel and passed reference decisions for all six characters. An earlier build also returned live Ironclad advice. |
| iPhone 17 Pro (hardware, iOS 27.3) | v0.1.0 reached the game menu and loaded the AI panel. All six character reference decisions passed on the phone. The screenshots show card recommendations during a live Ironclad battle. |
| iPhone 17 Pro (simulator) | Inference for six characters, touch controls, and settings layout and touch targets at four window sizes. |

Individual live battles for every character on the six-model build remain untested. Memory requirements and gameplay on other devices still need testing.

</details>

<a name="ai-install"></a>
<a name="windows"></a>
<a name="mac"></a>

## 1. Install the prebuilt release

Download the assistant for your computer, unzip it, double-click and choose **Start installation**. It gets the six-role model archive directly from YuuLuo, verifies the SHA-256 hashes and converts the models on your computer. It then opens the generated IPA in Sideloadly. The output folder under Downloads also contains the matching mod ZIP. [SpireNet v2.1](https://github.com/YuuLuo/spirenet/releases/tag/v2.1)

| My computer | AI-assisted setup | Manual setup |
| --- | --- | --- |
| **Windows** | [Install with an AI assistant](docs/install/windows.en.md#ai) | [Install manually](docs/install/windows.en.md#manual) |
| **Mac** | [Install with an AI assistant](docs/install/mac.en.md#ai) | [Install manually](docs/install/mac.en.md#manual) |

<a name="first-launch"></a>

### Finish installation on the iPhone or iPad

1. If prompted, enable **Settings → Privacy & Security → Developer Mode**, restart and confirm. If iOS reports an untrusted developer when you open the app, trust your own developer account in **Settings → General → VPN & Device Management**.
2. Open **STS2 Mobile**, sign in to the Steam account that owns the game, select `public-beta` and confirm v0.115.0 (build `27301894`). Stay online until the initial game download and preparation finish.
3. Save `SpireAdvisor-Mod.zip` in Files on the device. In the launcher, open **Mods → Import from Files**, select the ZIP, tap **Add code mod** and enable **SpireAdvisor**. Follow any prompts and tap **Play**. The screen may stay black for about 30 seconds while the game loads. Leave the app open until the main menu appears. Load times vary by device.
4. Disconnect USB and enter a single-player battle. Play a card and check that the recommendations update for the new hand. Tap **Show** on the mini win-rate bar to restore a collapsed panel.

For Quick Restart 2, install it and BaseLib from **Mods → Browse Steam Workshop** and enable the BaseLib Compatibility Helper as well. [BaseLib](https://steamcommunity.com/sharedfiles/filedetails/?id=3737335127) · [Quick Restart 2](https://steamcommunity.com/sharedfiles/filedetails/?id=3737322022)

<a name="source"></a>

## 2. Build from source on a Mac

The native bridge is built with Xcode’s iOS SDK. Players with a Windows PC can install the prebuilt release directly. [Windows installation](docs/install/windows.en.md)

### Build with an AI assistant

```text
Clone https://github.com/suohongliu-s/spire-advisor-ios-public and follow the English README’s source build guide on my Mac.
Confirm my local Steam installation is public-beta v0.115.0, build 27301894.
Use the pinned launcher, UI, encoder, six SpireNet v2.1 weights and iOS dependencies.
Generate references from my own game, run build_models.py, build_mod.py and package_assets.py, and check all six model comparisons.
Sideload the IPA with my signing identity and install the matching mod ZIP.
When upgrading, retain saves, mods, Bundle ID and signing team.
Keep game files, saves, signing material and account data local.
Check a real decision after disconnecting the computer.
Distinguish reference tests, device observations and untested cases in the final report.
```

### Manual build

Use a Mac with Xcode and the iOS SDK, Git, GitHub CLI, .NET 9 SDK and Python 3.13. Clone this repository and run the commands from its root. Create a fresh build directory outside the checkout and set `BUILD` to its absolute path. Set `GAME_LIBS` to the directory containing `sts2.dll` in your own v0.115.0 installation.

Prepare the three iOS runtime dependencies. The commands below set `LAUNCHER_APP` to the extracted upstream app. Set `PYTHON_XCFRAMEWORK` to `Python.xcframework` in the extracted iOS support archive, and `NUMPY_WHEEL` to the cp313 wheel ending in `arm64_iphoneos.whl`. Set `ORT_XCFRAMEWORK` to the framework extracted from `runtimes/ios/native/onnxruntime.xcframework.zip` inside the NuGet package. [STS2 Mobile v1.5.0](https://github.com/MikeMikerson/sts2-ios-launcher-public/releases/tag/v1.5.0) · [Python 3.13-b18](https://github.com/beeware/Python-Apple-support/releases/tag/3.13-b18) · [NumPy 2.5.2.post1](https://anaconda.org/beeware/numpy/files) · [ONNX Runtime 1.23.2](https://www.nuget.org/packages/Microsoft.ML.OnnxRuntime/1.23.2)

```sh
gh release download v1.5.0 -R MikeMikerson/sts2-ios-launcher-public -p "STS2Mobile-1.5.0.ipa" -D "$BUILD"
unzip -q "$BUILD/STS2Mobile-1.5.0.ipa" -d "$BUILD/launcher-app"
LAUNCHER_APP="$BUILD/launcher-app/Payload/FullGame.app"
python3.13 -m venv "$BUILD/venv"
. "$BUILD/venv/bin/activate"
python -m pip install torch==2.9.1 numpy==2.3.5 onnx==1.23.2 onnxruntime==1.32.0
git clone https://github.com/YuuLuo/spire-advisor "$BUILD/ui"
git -C "$BUILD/ui" checkout e4e55d5c72b6e3ef425ffd2249d6d971ad799e6a
git clone https://github.com/YuuLuo/spire-advisor "$BUILD/encoder"
git -C "$BUILD/encoder" checkout 3c6c5f5646283cf95073fc73f9b2ef6da147a993
gh release download v2.1 -R YuuLuo/spirenet -p '*.pt' -D "$BUILD/weights"
python tools/build_models.py "$BUILD/encoder" "$BUILD/weights" "$BUILD/Advisor"
mkdir -p "$BUILD/refs"
cp "$GAME_LIBS/GodotSharp.dll" "$GAME_LIBS/0Harmony.dll" "$BUILD/refs/"
dotnet run --project tools/PublicRefs -- "$GAME_LIBS/sts2.dll" "$BUILD/refs/sts2.publicized.dll"
cp "$BUILD/ui/vocab/fair-localization-eng.json" "$BUILD/Advisor/"
python tools/build_mod.py "$BUILD/ui" "$BUILD/refs" "$BUILD/SpireAdvisor-Mod.zip"
python mobile/package_assets.py --launcher "$LAUNCHER_APP" --python "$PYTHON_XCFRAMEWORK" \
  --wheel "$NUMPY_WHEEL" --ort "$ORT_XCFRAMEWORK" --bundle "$BUILD/Advisor" --output "$BUILD/Payload/FullGame.app"
(cd "$BUILD" && /usr/bin/zip -qry SpireAdvisor-iOS-unsigned.ipa Payload)
```

The scripts verify the six checkpoint hashes, compare each ONNX graph with its PyTorch model, and generate vocabulary, encoder settings and reference observations. Sign and install the generated IPA using Sideloadly, then import your newly built mod ZIP on the device and check a live battle. [Mac sideloading steps](docs/install/mac.en.md#manual) · [Device setup and mod import](#first-launch)

<a name="after-install"></a>

## After installation

| Situation | What to do |
| --- | --- |
| Playing day to day | Disconnect the computer once the initial game setup finishes. Inference runs on the device for all six characters, including offline. |
| Renewing a free Apple ID signature | The signature lasts 7 days. If it expires, reinstall the same IPA over the existing app with the original Apple ID and Bundle ID using Sideloadly. Keep the app installed to preserve local saves. |
| Automatic refresh over Wi-Fi | Pair once over USB and enable automatic refresh in Sideloadly. The computer’s refresh service must be running and the device on the same Wi-Fi for renewal. Enable Wi-Fi sync in Finder on Mac. Windows may need Bonjour. |
| Upgrading this project | Export saves and use the assistant that matches the new game build. Install the updated IPA over the app with the original signing team and Bundle ID, import the matching mod ZIP and confirm it is enabled. |
| A new Steam Beta | Check the compatibility table above. A successful retest can be recorded there. Launcher or AI updates depend on what changed. |

A signature renewal keeps existing game resources and saves when installed in place. If you only own an iPhone or iPad, this guide still requires access to a computer for first installation. [Sideloadly refresh FAQ](https://sideloadly.io/) · [Upstream renewal and save guidance](https://github.com/MikeMikerson/sts2-ios-launcher-public#install-without-a-mac-windows)

### Game compatibility and download errors

Recheck compatibility for each new game build. If the existing launcher, mod and models pass on that build, updating the compatibility table is enough. Changes to game resource hashes can require a launcher profile update. Game API changes can require a new managed mod. Changes to characters, vocabulary, observations or actions may require an updated encoder or model. Export a save backup before upgrading. A newer Steam `public-beta` becomes a supported build after verification.

If the launcher shows `InvalidOperationException`, check its startup log. For the specific message `Steam offered no content server this app may use`, you can stage the same build from your owned Mac installation with `python3 tools/stage_steam_beta.py LAUNCHER_SOURCE GAME_APP APPMANIFEST NEW_GAME_FOLDER`. The tool verifies the Steam manifest and game inputs. For a fresh installation with no game data, transfer the resulting directory to the launcher's `Documents/game` and reopen the app. Use the [STS2 Mobile v1.5.0 source tree](https://github.com/MikeMikerson/sts2-ios-launcher-public/tree/v1.5.0) as LAUNCHER_SOURCE and install `zstandard==0.25.0` in a Python 3.13 virtual environment. The tool verifies the Steam build, macOS depot manifest and SHA-256 hashes of eight v0.115.0 game files. [Staging script](tools/stage_steam_beta.py)

## Touch and hardware keyboard

| Action | Touch | Default key |
| --- | --- | --- |
| Toggle highlights | Highlight | F6 |
| Show action scores | Details | F7 |
| Collapse or restore | Fold / Show | F8 |
| Execute the top action | Enable single-step assist in Settings, then tap the top-action button | F9 |
| Start or stop auto-play | Tap the auto-play or stop button | F10 |
| Settings | Gear button | F11 |

Quick Restart 2 re-enters the current room. An optional [cold-start optimization](tools/BatchBaseLib) targets the BaseLib v3.4.9 DLL only.

<a name="credits-and-distribution"></a>
<a name="credits"></a>

## Credits and licenses

The original iOS integration, touch interface and installation scripts in this project use the MIT License. The third-party notices describe the terms and scope for upstream code, model weights and launcher components. [Project license](LICENSE) · [Third-party notices](THIRD_PARTY_NOTICES.md)

- **YuuLuo** developed the game-state encoder, action recommendations and auto-play logic, and released the trained character models. Thank you for sharing the code and models that power the advisor on iOS. This port uses SpireAdvisor v1.9.0 UI, auto-play logic, in-game observation encoder and English localization baseline, v1.6.0 model conversion code, and SpireNet v2.1 weights. Both projects publish their source code under MIT. [SpireAdvisor](https://github.com/YuuLuo/spire-advisor) · [SpireNet v2.1](https://github.com/YuuLuo/spirenet/releases/tag/v2.1) · [SpireAdvisor MIT](https://github.com/YuuLuo/spire-advisor/blob/e4e55d5c72b6e3ef425ffd2249d6d971ad799e6a/LICENSE) · [SpireNet MIT](https://github.com/YuuLuo/spirenet/blob/v2.1/LICENSE)
- **Michael Farrelly (MikeMikerson)** developed STS2 Mobile. Thank you for the iOS game runtime, Steam ownership checks and mod importer. The launcher source uses the MIT license. Its third-party notices describe the terms for bundled components. [STS2 Mobile](https://github.com/MikeMikerson/sts2-ios-launcher-public) · [MIT](https://github.com/MikeMikerson/sts2-ios-launcher-public/blob/v1.5.0/LICENSE) · [Third-party notices](https://github.com/MikeMikerson/sts2-ios-launcher-public/blob/v1.5.0/THIRD_PARTY_NOTICES.md)
- **Mega Crit** developed Slay the Spire 2. Each player obtains the game through their own Steam account. Game artwork shown in the device screenshots belongs to Mega Crit and the respective rights holders.

**Release contents.** The assistant downloads and verifies STS2 Mobile v1.5.0 and the original models, then assembles the IPA locally. Downloads exclude game files, model weights, personal signing identities, saves and credentials.
