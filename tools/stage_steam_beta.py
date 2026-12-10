"""Stage a verified Steam installation using the iOS launcher's original file layout."""
import argparse
import json
import re
import sys
from pathlib import Path
from tempfile import TemporaryDirectory


def stage(launcher: Path, app: Path, appmanifest: Path, destination: Path) -> None:
    if destination.exists():
        raise FileExistsError(f"Choose a new destination: {destination}")
    sys.path.insert(0, str(launcher.resolve() / "tools"))
    import prepare_game_files as upstream

    setup = upstream.setup_ios
    contents = setup.discover_game(str(app))
    profiles = setup.game_profiles(json.loads(setup.MANIFEST.read_text()))
    profile = setup.check_game(contents, profiles)
    acf = appmanifest.read_text()
    depots = dict(re.findall(r'"(\d+)"\s*\{\s*"manifest"\s*"(\d+)"', acf))
    version = json.loads((contents / 'Resources/release_info.json').read_text())['version'].lstrip('v')
    if not all([
        re.search(r'"appid"\s+"2868840"', acf),
        re.search(r'"BetaKey"\s+"public-beta"', acf),
        re.search(r'"buildid"\s+"26909018"', acf),
        version == profile["version"] == "0.114.0",
        depots.get(str(profile["steam_depot"])) == profile["steam_manifest"],
    ]):
        raise ValueError("The Steam manifest and verified beta game files do not match the target build.")
    destination.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=destination.parent) as scratch:
        staged = Path(scratch) / "game"
        upstream.write_files(contents, staged)
        receipt = dict(branch="public-beta", manifest=profile["steam_manifest"], build=26909018,
                       version=version, tested=True)
        (staged / "installed.json").write_text(json.dumps(receipt, indent=2) + "\n")
        if destination.exists():
            raise FileExistsError(destination)
        staged.rename(destination)
    print("Prepared v0.114.0 public-beta game resources.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("launcher", type=Path, help="Pinned launcher checkout")
    parser.add_argument("app", type=Path, help="Locally installed Steam game .app")
    parser.add_argument("appmanifest", type=Path, help="Steam appmanifest_2868840.acf")
    parser.add_argument("destination", type=Path, help="New local game-data directory outside Git")
    stage(**vars(parser.parse_args()))
