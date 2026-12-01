#!/bin/bash
set -euo pipefail
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
export CLANG_MODULE_CACHE_PATH=/private/tmp/kizashi-clang-cache
export SWIFT_MODULE_CACHE_PATH=/private/tmp/kizashi-swift-cache
HERE="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$HERE/artifacts" "$HERE/build"
SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
for ROLE in customer staff; do
  WORK="$HERE/build/ios-$ROLE"; APP="$WORK/Payload/Kizashi.app"; mkdir -p "$APP"
  if [ "$ROLE" = customer ]; then URL='https://kizashi-mika.mklmnv.chatgpt.site/customer.html'; NAME='キザシ'; ID='chat.mklmnv.kizashi.customer'; else URL='https://kizashi-mika.mklmnv.chatgpt.site/app?demo=1&view=today'; NAME='キザシ 支店'; ID='chat.mklmnv.kizashi.staff'; fi
  printf 'let START_URL = "%s"\n' "$URL" > "$WORK/Config.swift"
  sips -z 120 120 "$HERE/source/icon.png" --out "$APP/AppIcon60x60@2x.png" >/dev/null
  sips -z 180 180 "$HERE/source/icon.png" --out "$APP/AppIcon60x60@3x.png" >/dev/null
  sips -z 167 167 "$HERE/source/icon.png" --out "$APP/AppIcon83.5x83.5@2x.png" >/dev/null
  xcrun --sdk iphoneos swiftc -sdk "$SDK" -target arm64-apple-ios16.0 -parse-as-library "$HERE/source/ios.swift" "$WORK/Config.swift" -o "$APP/Kizashi" -framework UIKit -framework WebKit
  cat > "$APP/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd"><plist version="1.0"><dict><key>CFBundleExecutable</key><string>Kizashi</string><key>CFBundleIdentifier</key><string>$ID</string><key>CFBundleName</key><string>$NAME</string><key>CFBundleDisplayName</key><string>$NAME</string><key>CFBundleVersion</key><string>1</string><key>CFBundleShortVersionString</key><string>1.0</string><key>CFBundlePackageType</key><string>APPL</string><key>CFBundleSupportedPlatforms</key><array><string>iPhoneOS</string></array><key>CFBundleIcons</key><dict><key>CFBundlePrimaryIcon</key><dict><key>CFBundleIconFiles</key><array><string>AppIcon60x60</string></array></dict></dict><key>CFBundleIcons~ipad</key><dict><key>CFBundlePrimaryIcon</key><dict><key>CFBundleIconFiles</key><array><string>AppIcon60x60</string><string>AppIcon83.5x83.5</string></array></dict></dict><key>LSRequiresIPhoneOS</key><true/><key>MinimumOSVersion</key><string>16.0</string><key>UILaunchScreen</key><dict/><key>UIDeviceFamily</key><array><integer>1</integer><integer>2</integer></array><key>NSHumanReadableCopyright</key><string>Mika Limonova</string></dict></plist>
PLIST
  (cd "$WORK" && zip -qr "$HERE/artifacts/kizashi-$ROLE-ios-unsigned.ipa" Payload)
done
MACWORK="/private/tmp/kizashi-mac-build"; mkdir -p "$MACWORK"
APP="$MACWORK/Kizashi.app"; mkdir -p "$APP/Contents/MacOS"
xcrun --sdk macosx swiftc -target arm64-apple-macos12.0 -parse-as-library "$HERE/source/mac.swift" -o "$MACWORK/kizashi-arm64" -framework AppKit -framework WebKit
xcrun --sdk macosx swiftc -target x86_64-apple-macos12.0 -parse-as-library "$HERE/source/mac.swift" -o "$MACWORK/kizashi-x86_64" -framework AppKit -framework WebKit
xcrun lipo -create "$MACWORK/kizashi-arm64" "$MACWORK/kizashi-x86_64" -output "$APP/Contents/MacOS/Kizashi"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd"><plist version="1.0"><dict><key>CFBundleExecutable</key><string>Kizashi</string><key>CFBundleIdentifier</key><string>chat.mklmnv.kizashi.staff.mac.v2</string><key>CFBundleName</key><string>キザシ 支店</string><key>CFBundleVersion</key><string>1</string><key>CFBundleShortVersionString</key><string>1.0</string><key>CFBundlePackageType</key><string>APPL</string><key>NSHighResolutionCapable</key><true/><key>NSHumanReadableCopyright</key><string>Mika Limonova</string></dict></plist>
PLIST
ICONSET="$MACWORK/Kizashi.iconset"; mkdir -p "$ICONSET"
for pair in 16:icon_16x16 32:icon_16x16@2x 32:icon_32x32 64:icon_32x32@2x 128:icon_128x128 256:icon_128x128@2x 256:icon_256x256 512:icon_256x256@2x 512:icon_512x512 1024:icon_512x512@2x; do n="${pair%%:*}"; name="${pair#*:}"; sips -z "$n" "$n" "$HERE/source/icon.png" --out "$ICONSET/$name.png" >/dev/null; done
mkdir -p "$APP/Contents/Resources"
python3 - "$ICONSET" "$APP/Contents/Resources/Kizashi.icns" <<'PYICNS'
import pathlib,struct,sys
p=pathlib.Path(sys.argv[1]); items=[('icp4','icon_16x16.png'),('icp5','icon_32x32.png'),('icp6','icon_32x32@2x.png'),('ic07','icon_128x128.png'),('ic08','icon_256x256.png'),('ic09','icon_512x512.png'),('ic10','icon_512x512@2x.png')]; data=b''
for key,name in items:
 x=(p/name).read_bytes();data+=key.encode()+struct.pack('>I',len(x)+8)+x
pathlib.Path(sys.argv[2]).write_bytes(b'icns'+struct.pack('>I',len(data)+8)+data)
PYICNS
/usr/libexec/PlistBuddy -c 'Add :CFBundleIconFile string Kizashi' "$APP/Contents/Info.plist"
codesign --force --deep --sign - "$APP"
(cd "$MACWORK" && zip -qry "$HERE/artifacts/kizashi-staff-mac.zip" Kizashi.app)
