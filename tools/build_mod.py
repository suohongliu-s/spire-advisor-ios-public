"""Build the touch UI and character-aware frame encoder against your own game's references."""
import argparse
import json
from pathlib import Path
import shutil
import subprocess
import tempfile
import zipfile

def build(ui, encoder, refs, output, dotnet):
    mobile = Path(__file__).resolve().parents[1] / "mobile"
    if output.exists():
        raise FileExistsError(output)
    with tempfile.TemporaryDirectory() as temp:
        root = Path(temp)
        mod = root / "mod"
        shutil.copytree(ui / "mod", mod, ignore=shutil.ignore_patterns("bin", "obj", "*.dll", "*.pdb"))
        def patch(name):
            subprocess.run(["patch", "-s", "-p1", "-i", str(mobile / name)], cwd=root, check=True)
        patch("upstream-ios.patch")
        shutil.rmtree(mod / "HostSrc")
        shutil.copytree(encoder / "mod/HostSrc", mod / "HostSrc")
        for path in ("Shim/RunContext.cs", "src/Advisor/FrameSource.cs", "src/Game/DrawKnowledgeTracker.cs", "src/Game/Capture.cs",
                     "src/Ui/TopBarWinRate.cs"):
            shutil.copyfile(encoder / "mod" / path, mod / path)
        patch("role-encoder.patch")
        patch("topbar-winrate.patch")
        for src, dest in (("StartupPropertyCache.cs","src/StartupPropertyCache.cs"),
                          ("AdvisorClient.cs","src/Net/AdvisorClient.cs"), ("TouchHud.cs","src/Ui/Hud.cs"),
                          ("SettingsBindings.cs","src/Ui/SettingsBindings.cs")):
            shutil.copyfile(mobile / src, mod / dest)
        subprocess.run([dotnet, "build", str(mod / "SpireAdvisor.csproj"), "-c", "Release", "--disable-build-servers",
                        "-p:UseSharedCompilation=false", "-p:DebugType=None", "-p:DebugSymbols=false",
                        f"-p:Sts2RefsDir={refs}", f"-p:PathMap={root}=/_/src"], check=True)
        meta = json.loads((mod / "SpireAdvisor.json").read_text())
        meta.update(min_game_version="0.115.0", version="0.2.0-beta.2", name="SpireAdvisor · iOS", description="Six on-device SpireNet v2.1 single-player specialists with touch and keyboard controls.")
        with zipfile.ZipFile(output, "x", compression=zipfile.ZIP_DEFLATED) as archive:
            archive.write(mod / "bin/Release/net9.0/SpireAdvisor.dll", "SpireAdvisor/SpireAdvisor.dll")
            archive.writestr("SpireAdvisor/SpireAdvisor.json", json.dumps(meta, ensure_ascii=False, indent=2))
            archive.write(mobile / "LICENSE-SpireAdvisor", "SpireAdvisor/LICENSE.txt")
            archive.write(mobile.parent / "LICENSE", "SpireAdvisor/LICENSE-iOS.txt")

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("ui", "encoder", "refs", "output"):
        parser.add_argument(name, type=Path)
    parser.add_argument("--dotnet", default="dotnet")
    a = parser.parse_args()
    build(a.ui.resolve(), a.encoder.resolve(), a.refs.resolve(), a.output.resolve(), a.dotnet)
