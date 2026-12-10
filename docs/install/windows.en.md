# Install from Windows

[Project overview](../../README.en.md) · [简体中文](windows.zh.md)

<a name="ai"></a>

## Install with an AI assistant

Copy this prompt to an assistant that can operate your computer.

```text
Follow this Windows prebuilt guide to install SpireAdvisor on my iPhone or iPad.
https://github.com/suohongliu-s/spire-advisor-ios-public/blob/main/docs/install/windows.en.md
Check Python 3.9+, Sideloadly and the Apple drivers.
Download both ZIPs and the checksum file from one release, verify the hashes in PowerShell, then run the installer ZIP.
Use my Apple ID to sideload the resulting IPA.
I will enter credentials and verification codes myself.
If upgrading, export saves and keep the original Bundle ID, signing team and mods.
Help me prepare my owned Steam public-beta v0.114.0 (26909018) and import the matching mod ZIP.
Disconnect the computer, check a live recommendation and explain when I need to renew the signature.
```

<a name="manual"></a>

## Install manually

**Download first.** Download the following three files from the same release into a new folder on your computer. Keep both ZIPs intact. For the first installation, have a USB data cable, your own Apple ID and a Steam account that owns the game. [Download the release](https://github.com/suohongliu-s/spire-advisor-ios-public/releases/latest)

| File | Where to use it |
| --- | --- |
| `SpireAdvisor-iOS-Installer.zip` | Run on the computer. It downloads and verifies upstream components and assembles the unsigned IPA with all six models. |
| `SpireAdvisor-Mod.zip` | Import this ZIP in the launcher on the iPhone or iPad after installing the app. |
| `SHA256SUMS.txt` | Compare the two ZIP checksums with this file. It also lists the checksum of the IPA assembled for this release. |

If you already play on the device, open **Save backups → Export saves** in the launcher and save a copy outside the app. For an in-place upgrade, keep the same Apple ID, signing team and Bundle ID.

1. Install Python 3.9 or later and Sideloadly for Windows. Follow Sideloadly’s download instructions for Apple’s web versions of iTunes and iCloud. If you use the Microsoft Store versions, follow the replacement instructions on that page. [Python for Windows](https://www.python.org/downloads/windows/) · [Sideloadly and Windows prerequisites](https://sideloadly.io/)
2. Open **PowerShell** in the folder containing the three downloads. Run the first line and compare both hashes with the matching filenames in `SHA256SUMS.txt`. If both match, run the second line. It writes `SpireAdvisor-iOS-unsigned.ipa` in the same folder.

   ```powershell
   Get-FileHash -Algorithm SHA256 -Path .\SpireAdvisor-iOS-Installer.zip, .\SpireAdvisor-Mod.zip
   py -3 .\SpireAdvisor-iOS-Installer.zip
   ```

3. Connect the unlocked device by USB and tap **Trust**. Open Sideloadly, select the device, drop in the generated **IPA**, enter your own Apple ID and click **Start**. Then finish setup on the device. [Device setup and mod import](../../README.en.md#first-launch)

The upstream launcher documents Windows sideloading. This project installed the six-character build on a physical device from a Mac. An end-to-end test on Windows is still pending. [Upstream Windows instructions](https://github.com/MikeMikerson/sts2-ios-launcher-public#install-without-a-mac-windows)
