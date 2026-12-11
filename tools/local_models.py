"""Convert the user's official SpireNet checkpoints on their computer."""
from importlib import metadata
import os
from pathlib import Path
import shutil
import subprocess
import sys
import venv
import zipfile

SOURCE_URL = "https://github.com/YuuLuo/spirenet/releases/tag/v2.1"
BUNDLE_NAME = "STS2-v0.114.0-A10-six-roles-19M-EMA-v2.1.zip"
ENCODER_REV = "3c6c5f5646283cf95073fc73f9b2ef6da147a993"
REQUIREMENTS = {"torch": "2.9.1", "numpy": "2.3.5", "onnx": "1.23.2", "onnxruntime": "1.32.0"}


def converter_python(temp):
    try:
        if all(metadata.version(pkg).split("+")[0] == ver for pkg, ver in REQUIREMENTS.items()):
            return sys.executable
    except metadata.PackageNotFoundError:
        pass
    target = temp / "converter-venv"
    print("Setting up the model converter in a temporary Python environment...", flush=True)
    venv.EnvBuilder(with_pip=True).create(target)
    python = target / ("Scripts/python.exe" if os.name == "nt" else "bin/python")
    subprocess.run([str(python), "-m", "pip", "install", "--only-binary=:all:",
                    *(f"{pkg}=={ver}" for pkg, ver in REQUIREMENTS.items())], check=True)
    return str(python)


def read_checkpoints(location, specs, temp, digest):
    if location.is_dir():
        root = location
    else:
        if not location.is_file():
            raise ValueError(f"Download {BUNDLE_NAME} from the author's release: {SOURCE_URL}\n"
                             "Place it beside the installer, or pass --weights PATH.")
        root = temp / "weights"
        root.mkdir()
        with zipfile.ZipFile(location) as source:
            for spec in specs.values():
                name = spec["filename"]
                matches = [i for i in source.infolist() if Path(i.filename).name == name]
                if len(matches) != 1 or matches[0].file_size > 160_000_000:
                    raise ValueError(f"Expected one official checkpoint named {name} in {location.name}")
                with source.open(matches[0]) as src, (root / name).open("xb") as dst:
                    shutil.copyfileobj(src, dst)
    for spec in specs.values():
        checkpoint = root / spec["filename"]
        if not checkpoint.is_file() or digest(checkpoint) != spec["sha256"]:
            raise ValueError(f"Incorrect or missing {checkpoint.name}. Get the v2.1 weights from {SOURCE_URL}")
    return root


def export_models(kit, specs, weights, encoder_archive, temp):
    source = temp / "encoder"
    with zipfile.ZipFile(encoder_archive) as archive:
        archive.extractall(source)  # The installer checks the pinned source archive's digest first.
    encoder = source / ("spire-advisor-" + ENCODER_REV)
    script = temp / "export_role.py"
    script.write_bytes(kit.read("export_role.py"))
    python = converter_python(temp)
    env = dict(os.environ, OMP_NUM_THREADS="1", MKL_NUM_THREADS="1", PYTHONUTF8="1")
    for index, (role, spec) in enumerate(specs.items(), 1):
        print(f"Converting and checking {role} ({index}/{len(specs)})...", flush=True)
        path = temp / (role + ".onnx")
        command = [python, str(script), str(encoder), str(weights / spec["filename"]), str(path)]
        try:
            subprocess.run(command, env=env, check=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        except subprocess.CalledProcessError as exc:
            sys.stderr.buffer.write(exc.stdout)
            raise
        yield role, path
