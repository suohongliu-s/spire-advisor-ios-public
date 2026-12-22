"""Build the six v2.2 ONNX specialists, the arm64 NumPy encoder and reference observations."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

import numpy as np
import torch

tools = Path(__file__).resolve().parent
names = json.loads((tools / "weights-v2.2.json").read_text())


def build(source, weights, output, graphs, *, references_only=False):
    if output.exists():
        raise FileExistsError(output)
    sys.path[:0] = [str(source / "server"), str(source / "server/tests")]
    from infer import load_model
    from test_server import _pack_obs_frame
    from spire import schema
    from spire.proto import parse_frame

    code = source / "server/spire"
    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=output.parent) as scratch:
        bundle = Path(scratch) / "Advisor"
        modules = bundle / "spire"
        modules.mkdir(parents=True)
        for n in ("__init__", "proto", "schema", "vocab", "removal", "cycle"):
            shutil.copyfile(code / f"{n}.py", modules / f"{n}.py")
        rules = next(line for line in (code / "rules.py").read_text().splitlines() if line.startswith("RULES_MODES ="))
        (modules / "rules.py").write_text(rules + "\n")
        # Preserve CPU feature calculations. Torch tensors start at batch_to and are replaced by ONNX.
        tokenizer = (code / "tokenize.py").read_text().split("\ndef batch_to(", 1)[0]
        tokenizer = tokenizer.replace("import torch\n", "").replace("from torch import Tensor, nn\n", "")
        tokenizer = tokenizer.replace("Batch = dict[str, Tensor]", "Batch = dict[str, np.ndarray]").replace("torch.from_numpy(", "np.asarray(")
        (modules / "tokenize.py").write_text(tokenizer)
        for n in ("catalog.json", "vocab.json", "removal-ratings.json"):
            shutil.copyfile(source / "vocab" / n, bundle / n)
        shutil.copyfile(source / "LICENSE", bundle / "LICENSE-SpireAdvisor")
        roles = {}
        for role, spec in names.items():
            cp = weights / spec["filename"]
            if hashlib.sha256(cp.read_bytes()).hexdigest() != spec["sha256"]:
                raise ValueError(f"Incorrect v2.2 checkpoint for {role}")
            target = bundle / (role + ".onnx")
            if references_only:
                pass  # Release kits only need the CPU reference decisions.
            elif graphs is None:
                subprocess.run([sys.executable, str(tools / "export_role.py"), str(source), str(cp), str(target)], check=True)
            else:
                shutil.copyfile(graphs / target.name, target)
            m = load_model(cp, device=torch.device("cpu"), vocab_dir=source / "vocab")
            char = m.vocab.id("character", role)
            tc = m.tok.config
            obs = _pack_obs_frame(vocab_hash=m.vocab.hash, catalog_hash=m.catalog.hash,
                map_nodes=1, seats=[(0,char,2)], cards=[(int(schema.Zone.HAND),0,1,1,0)],
                include_forecast=tc.forecast, include_calc=tc.calc, include_struct_ref=tc.structured_obs,
                include_public_v2=tc.public_inputs_v2, include_calc5=tc.calc5_inputs, include_calc6=tc.calc6_inputs)
            frame = parse_frame(obs, verify_hashes=True)
            if int(frame.header[schema.H.N_TABLES]) != m.expected_n_tables:
                raise ValueError(f"{role} reference table count does not match checkpoint")
            enc = m.tok.encode_batch([frame], sort=True)
            from spire.cycle import CycleBan
            cycle = CycleBan(m.vocab, commit_select=tc.commit_select, removal=m.removal, mode=tc.rules_mode,
                             mask_dominated_potion_discard=tc.mask_dominated_potion_discard,
                             mask_reward_relic_before_card=tc.mask_reward_relic_before_card)
            cycle.observe(frame, enc.samples()[0])
            batch = m.tok.collate_encoded(enc, 0, 1)
            with torch.inference_mode():
                reference = m.net(batch)
            (bundle / (role + ".obs")).write_bytes(obs)
            tokenizer_config = dict(m.extra["tokenizer"])
            if tokenizer_config.get("removal_ratings"):
                tokenizer_config["removal_ratings"] = "removal-ratings.json"
            roles[role] = dict(character_id=char, tokenizer=tokenizer_config, reset_flags=m.reset_flags,
                               tables=m.expected_n_tables, vocab_hash=m.vocab.hash, catalog_hash=m.catalog.hash,
                               reference_logits=reference["logits"][0, :frame.n_actions].tolist(),
                               reference_value=reference["value"].item(), reference_win=reference["pwin_logit"].item())
            print(role, "flags", m.reset_flags, "tables", m.expected_n_tables, flush=True)
        (bundle / "roles.json").write_text(json.dumps(roles, indent=2, allow_nan=False))
        bundle.rename(output)


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    for arg in ("source", "weights", "output"):
        p.add_argument(arg, type=Path)
    options = p.add_mutually_exclusive_group()
    options.add_argument("--references-only", action="store_true", help="Prepare the weight-free release kit inputs only.")
    options.add_argument("--graphs", type=Path, help="Reuse graphs already verified with export_role.py.")
    a = p.parse_args()
    build(a.source.resolve(), a.weights.resolve(), a.output.resolve(), a.graphs, references_only=a.references_only)
