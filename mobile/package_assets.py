"""Add the offline runtime to a new copy of the developer's launcher .app."""
import argparse
import plistlib
import shutil
import subprocess
import tempfile
import zipfile
from pathlib import Path


def copy_runtime(app, support, wheel, platform):
    simulator = platform == "iphonesimulator"
    target = "iPhoneSimulator" if simulator else "iPhoneOS"
    slice_name = "ios-arm64_x86_64-simulator" if simulator else "ios-arm64"
    if not wheel.name.endswith(f"arm64_{platform}.whl") or "-cp313-cp313-" not in wheel.name:
        raise ValueError("Expected an arm64 CPython 3.13 wheel for the selected platform.")
    slice_dir = support / slice_name
    frameworks = app / "Frameworks"
    frameworks.mkdir(exist_ok=True)
    shutil.copytree(slice_dir / "Python.framework", frameworks / "Python.framework",
                    ignore=shutil.ignore_patterns("Headers", "Modules", "_CodeSignature"))
    stdlib = app / "python/lib/python3.13"
    shutil.copytree(support / "lib/python3.13", stdlib, ignore=shutil.ignore_patterns(
        "test", "tests", "__pycache__", "idlelib", "ensurepip", "tkinter", "turtledemo"))
    shutil.copytree(slice_dir / "lib-arm64/python3.13", stdlib, dirs_exist_ok=True)
    packages = app / "app_packages"
    with zipfile.ZipFile(wheel) as z:
        z.extractall(packages)
    for tree in (stdlib / "lib-dynload", packages):
        for binary in sorted(tree.rglob("*.so")):
            relative = binary.relative_to(tree)
            name = ".".join((*relative.parts[:-1], binary.name.split(".")[0]))
            folder = frameworks / (name + ".framework")
            folder.mkdir()
            marker = binary.with_suffix(".fwork")
            marker.write_text(f"Frameworks/{folder.name}/{name}\n")
            (folder / (name + ".origin")).write_text(marker.relative_to(app).as_posix() + "\n")
            write_info(folder, name, target)
            binary.rename(folder / name)
    return slice_name, target


def write_info(folder, name, platform):
    info = dict(CFBundleIdentifier="org.spireadvisor.mobile." + name.replace("_", "-"),
                CFBundleVersion="1", CFBundleShortVersionString="1.0", CFBundleName=name,
                CFBundleExecutable=name, CFBundlePackageType="FMWK", MinimumOSVersion="17.0",
                CFBundleSupportedPlatforms=[platform])
    (folder / "Info.plist").write_bytes(plistlib.dumps(info))


def build(args):
    if args.output.exists():
        raise FileExistsError(args.output)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=args.output.parent) as temp:
        app = Path(temp) / args.output.name
        shutil.copytree(args.launcher, app, symlinks=True)
        info_path = app / "Info.plist"
        info = plistlib.loads(info_path.read_bytes())
        info["MinimumOSVersion"] = "17.0"
        info_path.write_bytes(plistlib.dumps(info, fmt=plistlib.FMT_BINARY))
        slice_name, target = copy_runtime(app, args.python, args.wheel, args.platform)
        src = Path(__file__).resolve().parent
        advisor = app / "Advisor"
        shutil.copytree(args.bundle, advisor, ignore=shutil.ignore_patterns("__pycache__", "*.pyc"))
        shutil.copyfile(src / "advisor_runtime.py", advisor / "advisor_runtime.py")
        shutil.copyfile(src.parent / "LICENSE", advisor / "LICENSE-iOS.txt")
        shutil.copyfile(src.parent / "THIRD_PARTY_NOTICES.md", advisor / "THIRD_PARTY_NOTICES.md")
        bridge = app / "Frameworks/AdvisorBridge.framework"
        bridge.mkdir()
        write_info(bridge, "AdvisorBridge", target)
        cpu = "arm64-apple-ios17.0" + ("-simulator" if args.platform == "iphonesimulator" else "")
        subprocess.run(["xcrun", "--sdk", args.platform, "clang++", "-target", cpu, "-std=c++17",
                        "-fobjc-arc", "-DPY_SSIZE_T_CLEAN", "-dynamiclib", "-O2", "-fvisibility=hidden",
                        "-F", args.python / slice_name, "-F", args.ort / slice_name, "-framework", "Foundation",
                        "-framework", "Python", "-framework", "onnxruntime",
                        "-Wl,-install_name,@rpath/AdvisorBridge.framework/AdvisorBridge", "-Wl,-rpath,@loader_path/..",
                        src / "AdvisorBridge.mm", src / "TouchOverlay.mm", src / "TouchSettings.mm",
                        "-framework", "UIKit", "-framework", "CoreGraphics", "-framework", "QuartzCore", "-o", bridge / "AdvisorBridge"], check=True)
        app.rename(args.output)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for param in ("launcher", "python", "wheel", "ort", "bundle", "output"):
        parser.add_argument("--" + param, type=Path, required=True)
    parser.add_argument("--platform", choices=("iphoneos", "iphonesimulator"), default="iphoneos")
    build(parser.parse_args())
