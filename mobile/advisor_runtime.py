"""In-process single-player advisor. The game sends the same binary observations as on desktop."""
import json
import math
import time
from pathlib import Path

import numpy as np
from _spire_ort import score
from spire import schema
from spire.cycle import CycleBan, CycleStatus
from spire.proto import parse_frame
from spire.removal import load_rule
from spire.tokenize import Tokenizer, TokenizerConfig
from spire.vocab import Vocab, check_hashes

root = Path(__file__).parent
roles = json.loads((root / "roles.json").read_text())
names = {"IRONCLAD": "铁甲战士", "SILENT": "静默猎手", "DEFECT": "故障机器人",
         "NECROBINDER": "亡灵契约师", "REGENT": "储君", "FOOL": "愚者"}
by_id = {spec["character_id"]: role for role, spec in roles.items()}
vocab = Vocab.load(root / "vocab.json")
removal = load_rule(vocab, root / "removal-ratings.json")
active = settings = tokenizer = None
session_key = None
cycle = pending = last_key = last_reply = None


def select(role):
    global active, tokenizer, settings
    if role != active:
        settings = TokenizerConfig(**roles[role]["tokenizer"])
        tokenizer = Tokenizer(vocab, settings, native=False)
        active = role


def rank(frame, tracker):
    encoded = tokenizer.encode_batch([frame], sort=True)
    sample = encoded.samples()[0]
    tracker.observe(frame, sample)
    batch = tokenizer.collate_encoded(encoded, 0, 1)
    raw, win, value = score(active, batch)
    logits = np.array(raw[:frame.n_actions], dtype=np.float64)
    legal = np.isfinite(logits)
    if not legal.any():
        raise ValueError("No legal action in this observation")
    best = logits[legal].max()
    probs = np.zeros_like(logits)
    probs[legal] = np.exp(logits[legal] - best)
    probs /= probs.sum()
    nonzero = probs > 0
    entropy = float(-np.sum(probs[nonzero] * np.log(probs[nonzero])))
    actions = [{"row": int(i), "prob": float(probs[i]), "banned": not bool(legal[i]),
                "delta_logit": float(logits[i] - best) if legal[i] else 0.0}
               for i in sorted(range(len(logits)), key=lambda i: (not legal[i], -probs[i], i))]
    return {"ok": True, "actions": actions, "role": active, "model": names[active] + " · iOS 本地", "pwin": 1 / (1 + math.exp(-win)),
            "value": value, "entropy": entropy, "entropy_norm": entropy / math.log(legal.sum()) if legal.sum() > 1 else 0}


def new_cycle():
    return CycleBan(vocab, commit_select=settings.commit_select, removal=removal, mode=settings.rules_mode,
                    mask_dominated_potion_discard=settings.mask_dominated_potion_discard,
                    mask_reward_relic_before_card=settings.mask_reward_relic_before_card)


def preview_cycle(current):
    # Match the upstream server snapshot. A pending real decision must stay available
    # to record even when one or more intermediate UI previews arrive.
    saved = current.observed
    try:
        current.observed = None
        preview = current.fork()
    finally:
        current.observed = saved
    preview.observed = None
    preview.active_bans = ()
    preview.status = CycleStatus()
    preview.rule_row = preview.rule_class = None
    return preview


def request(text, payload):
    global session_key, cycle, pending, last_key, last_reply
    header = json.loads(text)
    if header["op"] == "hello":
        return json.dumps({"ok": True, "model": {"name": "SpireNet v2.1"}, "roles": list(roles)})
    if header["op"] == "selftest":
        for role, spec in roles.items():
            payload = (root / (role + ".obs")).read_bytes()
            args = {"op": "infer", "game": "reference-" + role}
            result = json.loads(request(json.dumps(args), payload))
            preview = json.loads(request(json.dumps(dict(args, peek=True)), payload))
            expected = np.asarray(spec["reference_logits"])
            probabilities = np.exp(expected - np.max(expected))
            probabilities /= probabilities.sum()
            for reply in (result, preview):
                if reply.get("role") != role:
                    raise ValueError(f"{role} selected the wrong model: {reply}")
                observed = [a["prob"] for a in sorted(reply["actions"], key=lambda a: a["row"])]
                np.testing.assert_allclose(observed, probabilities, atol=1e-4, rtol=1e-4)
                if (abs(reply["value"] - spec["reference_value"]) > 1e-4 or
                    abs(reply["pwin"] - 1/(1 + math.exp(-spec["reference_win"]))) > 1e-4):
                    raise ValueError(f"{role} reference value differs")
            cycle.record(pending, result["actions"][0]["row"])
            session_key = None
        return json.dumps({"ok": True, "roles": list(roles)})
    if header["op"] != "infer":
        raise ValueError("Unexpected advisor request")
    start = time.monotonic()
    f = parse_frame(payload)
    if not f.is_obs or f.elided or f.n_actions < 1:
        raise ValueError("Incomplete decision")
    seats = f.table(schema.Table.SEATS)
    role = by_id.get(int(seats[0, schema.SeatCol.CHARACTER_ID])) if len(seats) == 1 else None
    if role is None:
        raise ValueError("请选择已支持的单人角色")
    spec = roles[role]
    check_hashes(f.vocab_hash, f.catalog_hash, vocab.hash, spec["catalog_hash"])
    if int(f.header[schema.H.N_TABLES]) != spec["tables"]:
        raise ValueError(f"{role} observation format differs from installed model")
    select(role)
    game = (header.get("game"), f.episode_id, role)
    if game != session_key:
        session_key, cycle, pending, last_key, last_reply = game, new_cycle(), None, None, None
    peek = header.get("peek", False)
    key = (f.episode_id, f.step_id)
    if not peek and last_key == key:
        return json.dumps(dict(last_reply, id=header.get("id")))
    if not peek and pending is not None:
        prev = header.get("prev_action", -1)
        if 0 <= prev < pending.n_actions and prev not in cycle.active_bans:
            cycle.record(pending, prev)
        else:
            cycle.clear()
    result = rank(f, preview_cycle(cycle) if peek else cycle)
    result.update(id=header.get("id"), infer_ms=round((time.monotonic()-start)*1000, 1))
    if not peek:
        pending, last_key, last_reply = f, key, result
    return json.dumps(result, allow_nan=False)
