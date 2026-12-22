"""Rebuild the v0.115.0 installer from the weight-free v0.1.1 kit and the iOS inference bridge."""
import argparse
import hashlib
import json
from pathlib import Path
import tempfile
import zipfile

from assemble_ipa import digest, write_entry


BASE_KIT = "abefcc1d30bfc7d918707d7fb531d0d785f25312f16f221be0cf1adab8e40129"


def build(base, bridge, advisor, notices, output):
    if digest(base) != BASE_KIT:
        raise ValueError("Expected the unmodified v0.1.1 installer")
    if digest(notices) != "a974334579cf1290b95febeeced84fcae01926dd0bcca4a0967f42112a4d0d1a":
        raise ValueError("Expected STS2 Mobile v1.6.0 THIRD_PARTY_NOTICES.md")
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
                elif target == "Advisor/Notices/STS2Mobile-components.md":
                    data = notices.read_bytes()
                elif target == "Advisor/Notices/Sources.txt":
                    data = data.replace(b"v2.1", b"v2.2").replace(b"v1.4.0", b"v1.6.0")
                elif target == "Advisor/advisor_runtime.py":
                    data = (here.parent / "mobile/advisor_runtime.py").read_bytes()
                elif target.startswith("Advisor/") and target.endswith((".obs", ".py", ".json")):
                    # Only the base kit's allow-listed observation, schema and vocabulary files.
                    # Never enumerate this folder: it also holds the locally converted ONNX graphs.
                    data = (advisor / target.removeprefix("Advisor/")).read_bytes()
                if hashlib.sha256(data).hexdigest() != row[3]:
                    row[3] = hashlib.sha256(data).hexdigest()
                    row[2] = "files/" + row[3]
                if row[2] not in copied:
                    write_entry(kit, row[2], data, 0o644)
                    copied.add(row[2])
            for name in ("local_models.py", "export_role.py", "weights-v2.2.json"):
                write_entry(kit, name, (here / name).read_bytes(), 0o644)
            write_entry(kit, "__main__.py", (here / "assemble_ipa.py").read_bytes(), 0o644)
            write_entry(kit, "manifest.json", json.dumps(rows, separators=(",", ":")).encode(), 0o644)
        # Hard-linking within the destination filesystem publishes the complete ZIP exclusively.
        output.hardlink_to(result)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("base", "bridge", "advisor", "notices", "output"):
        parser.add_argument(name, type=Path)
    build(**vars(parser.parse_args()))
