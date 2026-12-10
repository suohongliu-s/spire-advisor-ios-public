"""Entry point of the precompiled release ZIP. Requires desktop Python 3.9+."""
import argparse
from contextlib import ExitStack
import gzip
import hashlib
import json
from pathlib import Path
import plistlib
import shutil
import sys
import tarfile
import tempfile
import urllib.request
import zipfile

APP = "Payload/FullGame.app/"
LAUNCHER = "STS2Mobile-1.4.0.ipa"
PYTHON = "Python-3.13-iOS-support.b18.tar.gz"
NUMPY = "numpy-2.5.2.post1-cp313-cp313-ios_17_0_arm64_iphoneos.whl"
INPUTS = {
    LAUNCHER: ("https://github.com/MikeMikerson/sts2-ios-launcher-public/releases/download/v1.4.0/" + LAUNCHER,
               "2913cc366d72e11330e9c54fad6c04179118f0d2a82f2031cceed56f4190d315"),
    PYTHON: ("https://github.com/beeware/Python-Apple-support/releases/download/3.13-b18/" + PYTHON,
             "d06acf2a9c7964a8689566353a0e707402eff822037de5e29ba0e16040f7047d"),
    NUMPY: ("https://api.anaconda.org/download/beeware/numpy/2.5.2.post1/" + NUMPY,
            "9fd06cac5ce4ba16decd52c189b5046cb727a36a9a1e50dbd3cc38c512cac1a3"),
}


def digest(path):
    h = hashlib.sha256()
    with path.open("rb") as f:
        for block in iter(lambda: f.read(1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()


def get_input(name, folder, temp):
    url, expected = INPUTS[name]
    path = folder / name if folder else temp / name
    if not folder:
        print("Downloading " + name, flush=True)
        req = urllib.request.Request(url, headers={"User-Agent": "SpireAdvisor-iOS-installer/0.1"})
        with urllib.request.urlopen(req, timeout=90) as response, path.open("xb") as dest:
            shutil.copyfileobj(response, dest, 1024 * 1024)
    if digest(path) != expected:
        raise ValueError("SHA-256 mismatch: " + name)
    return path


def write_entry(out, name, data, mode):
    entry = zipfile.ZipInfo(name, (2026, 1, 1, 0, 0, 0))
    entry.create_system = 3
    entry.external_attr = (0o100000 | mode) << 16
    out.writestr(entry, data, compress_type=zipfile.ZIP_DEFLATED, compresslevel=6)


def assemble(kit_path, output, inputs=None):
    if output.exists():
        raise FileExistsError(f"{output} already exists. Choose a new --output path.")
    with tempfile.TemporaryDirectory(dir=output.parent) as tmp, ExitStack() as stack:
        temp = Path(tmp)
        launcher = stack.enter_context(zipfile.ZipFile(get_input(LAUNCHER, inputs, temp)))
        archive = get_input(PYTHON, inputs, temp)
        wheel = stack.enter_context(zipfile.ZipFile(get_input(NUMPY, inputs, temp)))
        # A seekable uncompressed tar keeps thousands of member reads fast.
        with gzip.open(archive, "rb") as source, (temp / "runtime.tar").open("xb") as dest:
            shutil.copyfileobj(source, dest, 1024 * 1024)
        python = stack.enter_context(tarfile.open(temp / "runtime.tar", "r:"))
        kit = stack.enter_context(zipfile.ZipFile(kit_path))
        manifest = json.loads(kit.read("manifest.json"))
        result = temp / "assembled.ipa"
        written = set()
        with zipfile.ZipFile(result, "x") as out:
            for entry in launcher.infolist():
                if entry.is_dir():
                    continue
                data = launcher.read(entry)
                if entry.filename == APP + "Info.plist":
                    info = plistlib.loads(data)
                    info["MinimumOSVersion"] = "17.0"
                    data = plistlib.dumps(info, fmt=plistlib.FMT_BINARY)
                write_entry(out, entry.filename, data, (entry.external_attr >> 16) & 0o777)
                written.add(entry.filename)
            for dest, source, member, checksum, mode in manifest:
                name = APP + dest
                if name in written or any(p in ("", ".", "..") for p in dest.split("/")):
                    raise ValueError("Invalid or duplicate app member: " + dest)
                if source == "python":
                    with python.extractfile(member) as f:
                        data = f.read()
                elif source == "numpy":
                    data = wheel.read(member)
                elif source == "kit":
                    data = kit.read(member)
                else:
                    raise ValueError("Unknown source: " + source)
                if hashlib.sha256(data).hexdigest() != checksum:
                    raise ValueError("Invalid app member: " + dest)
                write_entry(out, name, data, mode)
                written.add(name)
        # Exclusive creation also protects an output created by a concurrent run.
        with output.open("xb") as dest:
            try:
                with result.open("rb") as source:
                    shutil.copyfileobj(source, dest, 1024 * 1024)
            except BaseException:
                dest.close()
                output.unlink()
                raise
    print("Unsigned IPA: " + str(output))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--inputs", type=Path, help="Use a folder with the three original downloads, for offline assembly.")
    parser.add_argument("--output", type=Path, default=Path("SpireAdvisor-iOS-unsigned.ipa"))
    args = parser.parse_args()
    try:
        assemble(Path(sys.argv[0]), args.output, args.inputs)
    except (OSError, ValueError, zipfile.BadZipFile, tarfile.TarError) as exc:
        parser.exit(1, str(exc) + "\n")
