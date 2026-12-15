"""Rebuild the v0.115.0 installer from the weight-free v0.1.1 kit and the iOS inference bridge."""
import argparse
import hashlib
import json
from pathlib import Path
import tempfile
import zipfile

from assemble_ipa import digest, write_entry


BASE_KIT = "abefcc1d30bfc7d918707d7fb531d0d785f25312f16f221be0cf1adab8e40129"


def build(base, bridge, output):
    if digest(base) != BASE_KIT:
        raise ValueError("Expected the unmodified v0.1.1 installer")
    here = Path(__file__).resolve().parent
    with tempfile.TemporaryDirectory(dir=output.parent) as tmp:
        result = Path(tmp) / "installer.zip"
        with zipfile.ZipFile(base) as old, zipfile.ZipFile(result, "x") as kit:
            rows = json.loads(old.read("manifest.json"))
            copied = set()
            for row in rows:
                target, source, member, _, _ = row
                if source != "kit":
                    continue
                data = old.read(member)
                if target == "Frameworks/AdvisorBridge.framework/AdvisorBridge":
                    data = bridge.read_bytes()
                elif target == "Advisor/THIRD_PARTY_NOTICES.md":
                    data = (here.parent / "THIRD_PARTY_NOTICES.md").read_bytes()
                elif target == "Advisor/advisor_runtime.py":
                    data = (here.parent / "mobile/advisor_runtime.py").read_bytes()
                if hashlib.sha256(data).hexdigest() != row[3]:
                    row[3] = hashlib.sha256(data).hexdigest()
                    row[2] = "files/" + row[3]
                if row[2] not in copied:
                    write_entry(kit, row[2], data, 0o644)
                    copied.add(row[2])
            for name in ("local_models.py", "export_role.py", "weights-v2.1.json"):
                write_entry(kit, name, (here / name).read_bytes(), 0o644)
            write_entry(kit, "__main__.py", (here / "assemble_ipa.py").read_bytes(), 0o644)
            write_entry(kit, "manifest.json", json.dumps(rows, separators=(",", ":")).encode(), 0o644)
        # Hard-linking within the destination filesystem publishes the complete ZIP exclusively.
        output.hardlink_to(result)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("base", "bridge", "output"):
        parser.add_argument(name, type=Path)
    build(**vars(parser.parse_args()))
