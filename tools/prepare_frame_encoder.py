"""Package the pinned upstream frame encoder for a NumPy-only inference runtime."""
import argparse
import hashlib
import json
import shutil
from pathlib import Path
from tempfile import TemporaryDirectory

import torch


def prepare(source: Path, checkpoint: Path, output: Path) -> None:
    if output.exists():
        raise FileExistsError(output)
    code = source / "server/spire"
    tokenizer = (code / "tokenize.py").read_bytes()
    if hashlib.sha256(tokenizer).hexdigest() != "3e8c2bb596261fbc6aa9e25310dda366f1d97e6e840c54b706923a1abbc273dc":
        raise ValueError("This adapter requires the pinned v0.114.0 tokenizer.")
    if hashlib.sha256(checkpoint.read_bytes()).hexdigest() != "843acad778268cac5f5c5afe5c0c412d9ae7fd4c30ac6397b58d4082a114fc17":
        raise ValueError("Expected the Ironclad 4M EMA checkpoint.")
    extra = torch.load(checkpoint, map_location="cpu", weights_only=True)["extra"]
    # Everything from batch_to onward operates on the training model's device.
    # ONNX contains those operators. Keep the original CPU feature calculations.
    text = tokenizer.decode().split("\ndef batch_to(", 1)[0]
    text = text.replace("import torch\n", "").replace("from torch import Tensor, nn\n", "")
    text = text.replace("Batch = dict[str, Tensor]", "Batch = dict[str, np.ndarray]")
    text = text.replace("torch.from_numpy(", "np.asarray(")
    # NumPy's repeat counts must fit the target pointer width (32 bits in Wasm).
    repeat = """
def _repeat(values, counts, axis=None):
    counts = np.asarray(counts)
    if counts.dtype.itemsize > np.dtype(np.intp).itemsize:
        if counts.size and (counts.min() < 0 or counts.max() > np.iinfo(np.intp).max):
            raise ValueError("Repeat count outside index range")
        counts = counts.astype(np.intp)
    return np.repeat(values, counts, axis=axis)
"""
    text = text.replace("np.repeat(", "_repeat(") + repeat
    config = {"tokenizer": extra["tokenizer"], "vocab_hash": extra["vocab_hash"],
              "catalog_hash": extra["catalog_hash"]}
    output.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=output.parent) as temp:
        package = Path(temp) / "bundle"
        modules = package / "spire"
        modules.mkdir(parents=True)
        for name in ("__init__", "proto", "schema", "vocab"):
            shutil.copyfile(code / f"{name}.py", modules / f"{name}.py")
        (modules / "tokenize.py").write_text(text)
        shutil.copyfile(source / "vocab/vocab.json", package / "vocab.json")
        shutil.copyfile(source / "LICENSE", package / "LICENSE-SpireAdvisor")
        (package / "model-config.json").write_text(json.dumps(config))
        package.rename(output)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("source", "checkpoint", "output"):
        parser.add_argument(name, type=Path)
    prepare(**vars(parser.parse_args()))
