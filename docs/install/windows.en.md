# Install from Windows

[Project overview](../../README.en.md) · [简体中文](windows.zh.md)

This guide is for the **v0.115.0** iOS prerelease. For game v0.114.0 use [v0.1.1](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/tag/v0.1.1).

**Already on v0.4.0-beta.1?** [Download the new mod ZIP](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/download/v0.4.0-beta.2/SpireAdvisor-Mod.zip) on your iPhone or iPad. In **Mods → Import from Files**, select the ZIP, confirm replacement, enable SpireAdvisor and reopen when prompted. Keep your current IPA and signature.

**Coming from an older version?** Export your saves, generate the IPA with the new assistant and install over the existing app with the same signing team and Bundle ID. Then import the new mod ZIP. [Release](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/tag/v0.4.0-beta.2)

<a name="ai"></a>
## Let AI help

```text
If iOS v0.4.0-beta.1 is already installed, download https://github.com/suohongliu-s/spire-advisor-ios-public/releases/download/v0.4.0-beta.2/SpireAdvisor-Mod.zip and help me replace and enable it in Mods → Import from Files. Stop there.
Help me install SpireAdvisor for Steam v0.115.0 (27301894) on my iPhone or iPad using Windows (x64). Use the desktop assistant at https://github.com/suohongliu-s/spire-advisor-ios-public/releases/download/v0.4.0-beta.2/SpireAdvisor-Assistant-Windows.zip. Extract it, open SpireAdvisor-Assistant.exe, and choose Start installation. For upgrades, export my saves first and keep the same signing team and Bundle ID. Use Sideloadly for signing. I will enter my credentials. Transfer SpireAdvisor-Mod.zip to Files and import it in STS2 Mobile.
```

<a name="manual"></a>
## Install it yourself

1. Download [SpireAdvisor-Assistant-Windows.zip](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/download/v0.4.0-beta.2/SpireAdvisor-Assistant-Windows.zip) for **Windows (x64)**, extract it and double-click **SpireAdvisor-Assistant.exe**. The controls open in your default browser.
2. Click **Start installation**. The assistant downloads the models from [the author's release](https://github.com/YuuLuo/spirenet/releases/tag/v2.2), checks the files, prepares Python and builds the IPA locally. Leave the assistant open until this finishes.
3. Connect and unlock the device over USB. In **Sideloadly**, select it, enter your Apple ID and click **Start**. If prompted, [install Sideloadly](https://sideloadly.io/), then click **Open Sideloadly again**. On Windows, install the Apple drivers required by the Sideloadly download page. If the IPA is not selected, click **Show output folder** and drag the IPA into Sideloadly.
4. On the iPhone or iPad, use Safari to [download SpireAdvisor-Mod.zip](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/download/v0.4.0-beta.2/SpireAdvisor-Mod.zip). Keep it zipped. Open STS2 Mobile with the Steam account that owns the game, prepare the public-beta build, then choose **Mods → Import from Files → Add code mod**. Enable the mod and tap **Play**. [Device setup and first launch](../../README.en.md#first-launch)

For an existing installation, export saves first and keep the same signing team and bundle identifier.

The Windows executable has no Authenticode signature.

The Windows assistant for this prerelease has not been run or tested with a device.
