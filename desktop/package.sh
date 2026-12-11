#!/bin/bash
# Create the two launchers on an Apple silicon Mac with Go installed.
set -euo pipefail
out=$(mkdir -p "${1:?output directory}" && cd "$1" && pwd)
cd "$(dirname "$0")"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
bundle="$stage/SpireAdvisor Assistant.app/Contents"
mkdir -p "$bundle/MacOS" "$bundle/Resources" "$stage/Windows"
export CGO_ENABLED=0
GOOS=darwin GOARCH=arm64 go build -trimpath -buildvcs=false -ldflags='-s -w' -o "$bundle/MacOS/SpireAdvisor" .
cat >"$bundle/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>org.spireadvisor.desktop.installer</string>
<key>CFBundleName</key><string>SpireAdvisor Assistant</string>
<key>CFBundleExecutable</key><string>SpireAdvisor</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
cp ../LICENSE "$bundle/Resources/LICENSE"
cp "$(go env GOROOT)/LICENSE" "$bundle/Resources/LICENSE-Go"
codesign --force --sign - "$bundle/.."
codesign --verify --strict "$bundle/.."
(cd "$stage" && /usr/bin/zip -q -r "$stage/mac.zip" 'SpireAdvisor Assistant.app')
GOOS=windows GOARCH=amd64 go build -trimpath -buildvcs=false -ldflags='-H=windowsgui -s -w' -o "$stage/Windows/SpireAdvisor-Assistant.exe" .
cp ../LICENSE "$stage/Windows/LICENSE"
cp "$(go env GOROOT)/LICENSE" "$stage/Windows/LICENSE-Go"
(cd "$stage/Windows" && /usr/bin/zip -q "$stage/windows.zip" SpireAdvisor-Assistant.exe LICENSE LICENSE-Go)
mv "$stage/mac.zip" "$out/SpireAdvisor-Assistant-Mac.zip"
mv "$stage/windows.zip" "$out/SpireAdvisor-Assistant-Windows.zip"
