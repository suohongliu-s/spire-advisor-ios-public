# Install from a Mac

[Project overview](../../README.en.md) · [简体中文](mac.zh.md)

<a name="ai"></a>

## Install with an AI assistant

Copy this prompt to an assistant that can operate your computer.

```text
Follow this Mac prebuilt guide to install SpireAdvisor on my iPhone or iPad.
https://github.com/suohongliu-s/spire-advisor-ios-public/blob/main/docs/install/mac.en.md
Download STS2-v0.114.0-A10-six-roles-19M-EMA-v2.1.zip from the author at https://github.com/YuuLuo/spirenet/releases/tag/v2.1. Keep it zipped beside the installer and use Python 3.13 for local model conversion.
Download both ZIPs and SHA256SUMS.txt from one release, check the hashes in Terminal and run the installer ZIP with python3.13.
Sideload the resulting IPA with my own Apple ID.
If upgrading, export saves and retain the original Bundle ID, signing team and mods.
I will enter credentials myself.
Help me prepare my owned Steam public-beta v0.114.0 (26909018), then import the matching mod ZIP.
Disconnect USB, check a live recommendation and explain how to refresh the signature.
```

<a name="manual"></a>

## Install manually

**Download first.** Download the following three files from the same release into a new folder on your computer. Keep both ZIPs intact. For the first installation, have a USB data cable, your own Apple ID and a Steam account that owns the game. [Download the release](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/latest)

**Download the weights separately.** In Assets on [the author’s SpireNet v2.1 release](https://github.com/YuuLuo/spirenet/releases/tag/v2.1), download `STS2-v0.114.0-A10-six-roles-19M-EMA-v2.1.zip`. Keep its name and place it beside the installer ZIP without extracting it. The installer checks each checkpoint’s SHA-256 and converts it to ONNX on your computer. The first conversion needs internet access to install Python dependencies.

| File | Where to use it |
| --- | --- |
| `SpireAdvisor-iOS-Installer.zip` | Run on the computer. It downloads and verifies upstream components and assembles the unsigned IPA with all six models. |
| `SpireAdvisor-Mod.zip` | Import this ZIP in the launcher on the iPhone or iPad after installing the app. |
| `SHA256SUMS.txt` | Checksums for this project’s two ZIPs. The installer checks the six upstream checkpoints separately. |

If you already play on the device, open **Save backups → Export saves** in the launcher and save a copy outside the app. For an in-place upgrade, keep the same Apple ID, signing team and Bundle ID.

1. On an Apple silicon Mac, install native arm64 Python 3.13 and Sideloadly for macOS. These are the tools for the prebuilt route. Xcode is used for the source build below. [Python for macOS](https://www.python.org/downloads/macos/) · [Download Sideloadly](https://sideloadly.io/)
2. Open **Terminal** in the folder containing the downloads. Run the first line and compare both hashes with the matching filenames in `SHA256SUMS.txt`. If both match, run the second line to generate the IPA in that folder.

   ```sh
   shasum -a 256 SpireAdvisor-iOS-Installer.zip SpireAdvisor-Mod.zip
   python3.13 SpireAdvisor-iOS-Installer.zip
   ```

3. Connect the unlocked device by USB and confirm trust in Finder and on the device if prompted. Open Sideloadly, select the device, drop in `SpireAdvisor-iOS-unsigned.ipa`, enter your own Apple ID and click **Start**. Then finish setup on the device. [Device setup and mod import](../../README.en.md#first-launch)
