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
swiftc "${flags[@]}" Sources/Session.swift Sources/Playback.swift Sources/Placement.swift Tests/main.swift -o .build/tests
.build/tests
app=.build/Silo.app
if [[ ${1:-} == --dmg ]]; then
  stage=$(mktemp -d .build/release.XXXXXX)
  trap 'rm -rf "$stage"' EXIT
  app="$stage/Silo.app"
fi
mkdir -p "$app/Contents/MacOS"
cp Info.plist "$app/Contents/"
binary="$app/Contents/MacOS/Silo"
if [[ ${1:-} == --dmg ]]; then
  for arch in arm64 x86_64; do
    swiftc "${flags[@]:2}" -target "$arch-apple-macos14.0" -O Sources/*.swift -o ".build/Silo-$arch"
  done
  lipo -create .build/Silo-arm64 .build/Silo-x86_64 -output "$binary"
else
  swiftc "${flags[@]}" Sources/*.swift -o "$binary"
fi
mkdir -p "$app/Contents/Resources"
swiftc "${flags[@]}" Tools/Icon.swift -o .build/icon
.build/icon
iconutil -c icns .build/Silo.iconset -o "$app/Contents/Resources/Silo.icns"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
if [[ ${1:-} == --dmg ]]; then
  ln -s /Applications "$stage/Applications"
  hdiutil create -ov -volname Silo -srcfolder "$stage" -fs HFS+ -format UDZO .build/Silo.dmg
  hdiutil verify .build/Silo.dmg
  (cd .build && shasum -a 256 Silo.dmg > Silo.dmg.sha256)
fi
