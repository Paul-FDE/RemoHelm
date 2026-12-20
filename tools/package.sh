#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
out="${1:-$HOME/Downloads}"
build="${HELM_BUILD_DIR:-$HOME/Library/Caches/RemoHelmBuild}"
mkdir -p "$out"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
app="$work/RemoHelm.app"
res="$app/Contents/Resources"
icon="$work/AppIcon.iconset"
mkdir -p "$app/Contents/MacOS" "$res" "$icon"
plutil -lint Resources/Info.plist Resources/*.lproj/*.strings
cp Resources/Info.plist "$app/Contents/"
cp -R Resources/*.lproj "$res/"
cp LICENSE.md COPYRIGHT*.md LOGO-LICENSE*.md THIRD_PARTY_NOTICES.md NOTICE.md "$res/"
swift tools/icon.swift "$work/Icon.png"
for n in 16 32 128 256 512; do
  sips -z "$n" "$n" "$work/Icon.png" --out "$icon/icon_${n}x${n}.png" >/dev/null
  sips -z "$((2*n))" "$((2*n))" "$work/Icon.png" --out "$icon/icon_${n}x${n}@2x.png" >/dev/null
done
iconutil -c icns "$icon" -o "$res/AppIcon.icns"
args=(swift build -c release --scratch-path "$build" -j 5 -Xswiftc -gnone -Xswiftc -file-prefix-map -Xswiftc "$PWD=." -Xcc "-ffile-prefix-map=$PWD=.")
"${args[@]}"
bin="$("${args[@]}" --show-bin-path)/RemoteMic"
exe="$app/Contents/MacOS/RemoHelm"
cp "$bin" "$exe"
strip -S "$exe"
codesign --force --sign - --identifier net.dpbing.RemoHelm --timestamp=none "$app"
codesign --verify --deep --strict "$app"
version="$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)"
name="RemoHelm-$version-macOS-$(uname -m).zip"
mkdir "$work/Release"
mv "$app" "$work/Release/RemoHelm.app"
cp "docs/遥舵-快速上手.txt" "$work/Release/"
ditto -c -k --norsrc "$work/Release" "$work/$name"
mv "$work/$name" "$out/$name"
(cd "$out" && shasum -a 256 "$name" > "$name.sha256" && cat "$name.sha256")
