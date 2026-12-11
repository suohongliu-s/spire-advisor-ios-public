"""Entry point of the precompiled release ZIP. Use 64-bit desktop Python 3.13."""
import argparse
from contextlib import ExitStack
import gzip
import hashlib
import json
from pathlib import Path
import plistlib
import shutil
import sys
import subprocess
import tarfile
import tempfile
import urllib.request
import zipfile

import launcher_delta
import local_models

APP = "Payload/FullGame.app/"
LAUNCHER = "STS2Mobile-1.4.0.ipa"
PYTHON = "Python-3.13-iOS-support.b18.tar.gz"
NUMPY = "numpy-2.5.2.post1-cp313-cp313-ios_17_0_arm64_iphoneos.whl"
BASELINE = "fair-localization-eng.json"
INPUTS = {
    BASELINE: ("https://api.github.com/repos/YuuLuo/spire-advisor/contents/vocab/" + BASELINE +
               "?ref=e4e55d5c72b6e3ef425ffd2249d6d971ad799e6a",
               "06200e3a94994feae0fcf635876dd9eefe3e27168b183b176626769147d685a8"),
    "SpireAdvisor-encoder.zip": ("https://codeload.github.com/YuuLuo/spire-advisor/zip/" + local_models.ENCODER_REV,
                               "9b6412df6b6b685f3d335b285cdc8b0c18e7e3e25300be7a201039af529f06f1"),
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
        headers = {"User-Agent": "SpireAdvisor-iOS-installer/0.2"}
        if name == BASELINE:
            headers["Accept"] = "application/vnd.github.raw+json"
        req = urllib.request.Request(url, headers=headers)
        try:
            with urllib.request.urlopen(req, timeout=90) as response, path.open("xb") as dest:
                shutil.copyfileobj(response, dest, 1024 * 1024)
        except OSError:
            curl = shutil.which("curl")
            if not curl:
                raise
            command = [curl, "--fail", "--location", "--retry", "2", "--connect-timeout", "30",
                       "--proto", "=https", "--proto-redir", "=https", "--silent", "--show-error"]
            for header, value in headers.items():
                command.extend(["--header", f"{header}: {value}"])
            subprocess.run([*command, "--output", str(path), url], check=True)
    if digest(path) != expected:
        raise ValueError("SHA-256 mismatch: " + name)
    return path


def write_entry(out, name, data, mode):
    entry = zipfile.ZipInfo(name, (2026, 1, 1, 0, 0, 0))
    entry.create_system = 3
    entry.external_attr = (0o100000 | mode) << 16
    out.writestr(entry, data, compress_type=zipfile.ZIP_DEFLATED, compresslevel=6)


def assemble(kit_path, output, inputs=None, weights=None):
    if output.exists():
        raise FileExistsError(f"{output} already exists. Choose a new --output path.")
    with tempfile.TemporaryDirectory(dir=output.parent) as tmp, ExitStack() as stack:
        temp = Path(tmp)
        kit = stack.enter_context(zipfile.ZipFile(kit_path))
        specs = json.loads(kit.read("weights-v2.1.json"))
        location = weights if weights is not None else kit_path.resolve().parent / local_models.BUNDLE_NAME
        checkpoints = local_models.read_checkpoints(location, specs, temp, digest)
        encoder = get_input("SpireAdvisor-encoder.zip", inputs, temp)
        baseline = get_input(BASELINE, inputs, temp)
        launcher = stack.enter_context(zipfile.ZipFile(get_input(LAUNCHER, inputs, temp)))
        archive = get_input(PYTHON, inputs, temp)
        wheel = stack.enter_context(zipfile.ZipFile(get_input(NUMPY, inputs, temp)))
        # A seekable uncompressed tar keeps thousands of member reads fast.
        with gzip.open(archive, "rb") as source, (temp / "runtime.tar").open("xb") as dest:
            shutil.copyfileobj(source, dest, 1024 * 1024)
        python = stack.enter_context(tarfile.open(temp / "runtime.tar", "r:"))
        converter = local_models.converter_python(temp)
        for part in ("launcher_delta.py", "host.json", "host.zst"):
            with kit.open(part) as src, (temp / part).open("xb") as dst:
                shutil.copyfileobj(src, dst)
        host = temp / "original-host"
        with launcher.open(launcher_delta.MEMBER) as src, host.open("xb") as dst:
            shutil.copyfileobj(src, dst)
        rebuilt = temp / "updated-host"
        subprocess.run([converter, str(temp / "launcher_delta.py"), "apply", str(host), str(temp), str(rebuilt)], check=True)
        manifest = json.loads(kit.read("manifest.json"))
        result = temp / "assembled.ipa"
        written = set()
        with zipfile.ZipFile(result, "x") as out:
            for entry in launcher.infolist():
                if entry.is_dir():
                    continue
                data = rebuilt.read_bytes() if entry.filename == launcher_delta.MEMBER else launcher.read(entry)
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
            baseline_path = APP + "Advisor/" + BASELINE
            if baseline_path in written:
                raise ValueError("Duplicate localization baseline")
            write_entry(out, baseline_path, baseline.read_bytes(), 0o644)
            for role, model in local_models.export_models(kit, specs, checkpoints, encoder, temp, converter):
                name = APP + "Advisor/" + role + ".onnx"
                if name in written:
                    raise ValueError("Model already present before local conversion: " + role)
                write_entry(out, name, model.read_bytes(), 0o644)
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
    parser.add_argument("--inputs", type=Path, help="Read the pinned launcher, runtime, encoder archives and localization baseline from this folder.")
    parser.add_argument("--weights", type=Path, help="Official six-role ZIP or folder of the six original .pt files.")
    parser.add_argument("--output", type=Path, default=Path("SpireAdvisor-iOS-unsigned.ipa"))
    args = parser.parse_args()
    try:
        assemble(Path(sys.argv[0]), args.output, args.inputs, args.weights)
    except (OSError, ValueError, subprocess.CalledProcessError, zipfile.BadZipFile, tarfile.TarError) as exc:
        parser.exit(1, str(exc) + "\n")
