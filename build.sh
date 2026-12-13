#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p .build
flags=(-target "$(uname -m)-apple-macos14.0")
inc=$(dirname "$(xcrun -f swiftc)")/../include/swift
if grep -qs 'module SwiftBridging' "$inc/module.modulemap" && grep -qs 'module SwiftBridging' "$inc/bridging.modulemap"; then
  # Mask duplicate module declaration in mixed Command Line Tools installations.
  touch .build/empty
  echo "{ 'version': 0, 'roots': [{ 'type': 'file', 'name': '$(cd "$inc" && pwd -P)/module.modulemap', 'external-contents': '$PWD/.build/empty' }] }" > .build/overlay.yaml
  flags+=(-vfsoverlay "$PWD/.build/overlay.yaml")
fi
swiftc "${flags[@]}" Sources/Session.swift Tests/main.swift -o .build/tests
.build/tests
app=.build/Silo.app
mkdir -p "$app/Contents/MacOS"
cp Info.plist "$app/Contents/"
swiftc "${flags[@]}" Sources/*.swift -o "$app/Contents/MacOS/Silo"
mkdir -p "$app/Contents/Resources"
swiftc "${flags[@]}" Tools/Icon.swift -o .build/icon
.build/icon
iconutil -c icns .build/Silo.iconset -o "$app/Contents/Resources/Silo.icns"
codesign --force --sign - "$app"
