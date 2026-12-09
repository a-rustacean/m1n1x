#!/bin/bash
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd -P)
repo=$(cd "$here/../.." && pwd -P)
if [[ $# != 1 || $1 != *.app || -e $1 ]]; then
  echo 'Usage: build.sh path/to/new-m1n1x-installer.app' >&2
  exit 2
fi
output=$1
revision=f258b8ccae20993832f7d03b9472dd57e3ee80a4
archive_sha=844e512ba1f87a4c8e1d19bec52bad536cf104318711f35605a1fc74b464cbee

work=$(mktemp -d "${TMPDIR:-/tmp}/m1n1x-gui.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
curl --fail --location --silent --show-error --retry 3 --proto '=https' --proto-redir '=https' \
  "https://codeload.github.com/GravityLinux/installer/tar.gz/$revision" -o "$work/gravity.tar.gz"
printf '%s  %s\n' "$archive_sha" "$work/gravity.tar.gz" | shasum -a 256 -c --quiet

upstream="$work/gravity"
mkdir "$upstream"
tar -xzf "$work/gravity.tar.gz" --strip-components=1 -C "$upstream"
patch --batch --forward -d "$upstream" -p1 < "$here/0001-adapt-gravity-theme.patch"
theme="$upstream/Sources/GravityInstaller/InstallerTheme.swift"
app="$work/m1n1x Installer.app"
resources="$app/Contents/Resources"
mkdir -p "$app/Contents/MacOS" "$resources/Source"
xcrun swiftc -target arm64-apple-macosx26.0 -O -parse-as-library \
  "$here/InstallerApp.swift" "$theme" -o "$app/Contents/MacOS/m1n1x-installer"

cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "https://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>m1n1x Installer</string>
  <key>CFBundleIdentifier</key><string>com.github.a-rustacean.m1n1x.installer</string>
  <key>CFBundleExecutable</key><string>m1n1x-installer</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$(cat "$upstream/VERSION")</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>26.0</string>
  <key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
cp "$upstream/LICENSE" "$resources/Source/LICENSE"
cp -R "$upstream/Resources/fonts" "$resources/fonts"
cp "$here/InstallerApp.swift" "$theme" "$here/build.sh" "$here/0001-adapt-gravity-theme.patch" "$resources/Source/"
printf 'Gravity Installer source: https://github.com/GravityLinux/installer/tree/%s\n' "$revision" > "$resources/Source/Gravity.txt"
cp "$repo/install.sh" "$resources/download-kit.sh"
cp "$repo/pkgs/kit/preflight.command" "$resources/preflight.command"

plutil -lint "$app/Contents/Info.plist"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
mkdir -p "$(dirname "$output")"
ditto "$app" "$output"
