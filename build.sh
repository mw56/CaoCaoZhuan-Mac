#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
tmp=$(mktemp -d "$PWD/build/work.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT

version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
name="CaoCaoZhuan-Mac-$version-arm64.dmg"
app="$tmp/disk/CaoCaoZhuan Mac.app"
icons="$tmp/Launcher.iconset"
mkdir -p "$icons" "$app/Contents/MacOS" "$app/Contents/Resources"
cp Info.plist "$app/Contents/"
swift Tools/Icon.swift "$icons"
iconutil -c icns -o "$app/Contents/Resources/Launcher.icns" "$icons"
swiftc -O -target arm64-apple-macos13.0 -module-name CaoCaoZhuanMac \
  Sources/Launcher.swift Sources/main.swift -o "$app/Contents/MacOS/Launcher"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
ln -s /Applications "$tmp/disk/Applications"
cp LICENSE "$tmp/disk/LICENSE.txt"
hdiutil create -srcfolder "$tmp/disk" -fs HFS+ -format UDZO \
  -volname "CaoCaoZhuan Mac" "$tmp/$name"
hdiutil verify "$tmp/$name"
mv "$tmp/$name" "build/$name"
cd build
shasum -a 256 "$name" | tee "$name.sha256"
