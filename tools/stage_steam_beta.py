"""Stage a verified Steam installation using the iOS launcher's original file layout."""
import argparse
import hashlib
import json
import re
import sys
from pathlib import Path
from tempfile import TemporaryDirectory


# Steam public-beta, macOS arm64 depot 2868842.
GAME_VERSION = "0.115.0"
STEAM_BUILD = 27301894
STEAM_MANIFEST = "3243722108550002749"
GAME_FILES = {
    "release_info.json": "9041a67ab475b4fc8ce314bb46f723fd21c2aa039677258a783695c59ad0ba89",
    "Slay the Spire 2.pck": "14ca6954a88d849679167305c3cba5058f2f1474859b08abafe4fa94f3237011",
    "data_sts2_macos_arm64/sts2.dll": "370a9fc5e3067839d4007b17d976cdb27a4f6ae9f9aa6714471c1ca5db77f76d",
    "data_sts2_macos_arm64/Sentry.dll": "4f1619b048d0b0f604265075bc5311f9f2e4a0ecdc09662009b7ee11d50c216c",
    "data_sts2_macos_arm64/Sentry.Godot.dll": "bef522b322662f6dbf280891e23e2001483107f8bb981f1692c264928753112a",
    "data_sts2_macos_arm64/SmartFormat.dll": "6220cde1dafffde5c51a4e23db4bb16e8ec620ef52bac51c0ad5f48c4769f168",
    "data_sts2_macos_arm64/SmartFormat.ZString.dll": "723e9ffdb9cec9565d9bbbdb27b4d19a9b0ba4ff006e1ab8b94022ae5c426450",
    "data_sts2_macos_arm64/Steamworks.NET.dll": "1dac8e6e05d89dc1445cebc6e02744c64cdf063adf42f6d1bb22da287ee7d665"
}


def stage(launcher: Path, app: Path, appmanifest: Path, destination: Path) -> None:
    if destination.exists():
        raise FileExistsError(f"Choose a new destination: {destination}")
    sys.path.insert(0, str(launcher.resolve() / "tools"))
    import prepare_game_files as upstream

    setup = upstream.setup_ios
    contents = setup.discover_game(str(app))
    acf = appmanifest.read_text()
    depots = dict(re.findall(r'"(\d+)"\s*\{\s*"manifest"\s*"(\d+)"', acf))
    version = json.loads((contents / 'Resources/release_info.json').read_text())['version'].lstrip('v')
    if not all([
        re.search(r'"appid"\s+"2868840"', acf),
        re.search(r'"BetaKey"\s+"public-beta"', acf),
        re.search(rf'"buildid"\s+"{STEAM_BUILD}"', acf),
        version == GAME_VERSION,
        depots.get("2868842") == STEAM_MANIFEST,
    ]):
        raise ValueError("The Steam manifest and verified beta game files do not match the target build.")
    for name, expected in GAME_FILES.items():
        with (contents / "Resources" / name).open("rb") as source:
            if hashlib.file_digest(source, "sha256").hexdigest() != expected:
                raise ValueError(f"Unexpected v{GAME_VERSION} game file: {name}")
    destination.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=destination.parent) as scratch:
        staged = Path(scratch) / "game"
        upstream.write_files(contents, staged)
        receipt = dict(branch="public-beta", manifest=STEAM_MANIFEST, build=STEAM_BUILD,
                       version=version, tested=False)
        (staged / "installed.json").write_text(json.dumps(receipt, indent=2) + "\n")
        if destination.exists():
            raise FileExistsError(destination)
        staged.rename(destination)
    print(f"Prepared v{GAME_VERSION} public-beta game resources.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("launcher", type=Path, help="Pinned launcher checkout")
    parser.add_argument("app", type=Path, help="Locally installed Steam game .app")
    parser.add_argument("appmanifest", type=Path, help="Steam appmanifest_2868840.acf")
    parser.add_argument("destination", type=Path, help="New local game-data directory outside Git")
    stage(**vars(parser.parse_args()))
