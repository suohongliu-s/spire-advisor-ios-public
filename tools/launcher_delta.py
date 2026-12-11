"""Build or apply the iOS game-host delta. The original launcher comes from its publisher."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import tempfile
import zipfile

MEMBER = "Payload/FullGame.app/Frameworks/STS2Mobile.FullGame.framework/STS2Mobile.FullGame"
BASE_IPA_SHA256 = "2913cc366d72e11330e9c54fad6c04179118f0d2a82f2031cceed56f4190d315"


def sha256(path):
    with path.open("rb") as source:
        return hashlib.file_digest(source, "sha256").hexdigest()


def extract_host(ipa, output):
    with zipfile.ZipFile(ipa) as archive, archive.open(MEMBER) as src, output.open("xb") as dst:
        shutil.copyfileobj(src, dst)


def build(original, rebuilt, output):
    if sha256(original) != BASE_IPA_SHA256:
        raise ValueError("Unexpected upstream v1.4.0 launcher")
    output.mkdir()
    with tempfile.TemporaryDirectory() as scratch:
        root = Path(scratch)
        base, target = root / "original", root / "rebuilt"
        extract_host(original, base)
        extract_host(rebuilt, target)
        patch = output / "host.zst"
        subprocess.run(["zstd", "-6", "--patch-from", str(base), str(target), "-o", str(patch)], check=True)
        # Check the delta before the build artifact leaves CI.
        verified = root / "verified"
        subprocess.run(["zstd", "-d", "--long=30", "--patch-from", str(base), str(patch), "-o", str(verified)], check=True)
        target_hash = sha256(target)
        if sha256(verified) != target_hash:
            raise ValueError("Launcher delta failed reconstruction")
        info = dict(original_sha256=sha256(base), target_sha256=target_hash,
                    patch_sha256=sha256(patch), target_size=target.stat().st_size)
        (output / "host.json").write_text(json.dumps(info, indent=2) + "\n")


def apply(original, patch_dir, output):
    import zstandard

    patch = patch_dir / "host.zst"
    info = json.loads((patch_dir / "host.json").read_bytes())
    if sha256(original) != info["original_sha256"] or sha256(patch) != info["patch_sha256"]:
        raise ValueError("Incorrect launcher or damaged delta")
    dictionary = zstandard.ZstdCompressionDict(original.read_bytes(), dict_type=zstandard.DICT_TYPE_RAWCONTENT)
    decoder = zstandard.ZstdDecompressor(dict_data=dictionary, max_window_size=2**30)
    with patch.open("rb") as src, decoder.stream_reader(src) as stream, output.open("xb") as dst:
        shutil.copyfileobj(stream, dst)
    if output.stat().st_size != info["target_size"] or sha256(output) != info["target_sha256"]:
        raise ValueError("Rebuilt launcher failed verification")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    actions = parser.add_subparsers(dest="action", required=True)
    for name, params in (("build", ("original", "rebuilt", "output")),
                         ("apply", ("original", "patch_dir", "output"))):
        sub = actions.add_parser(name)
        for param in params:
            sub.add_argument(param, type=Path)
    values = vars(parser.parse_args())
    action = values.pop("action")
    (build if action == "build" else apply)(**values)
