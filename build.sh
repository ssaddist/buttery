#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
ARGS=" $* "

echo "→ тесты логики"
tmpt=$(mktemp -d)
swiftc Shared/Language.swift Shared/Config.swift Shared/Policy.swift Tests/main.swift -o "$tmpt/tests" 2>&1 | grep -E "error" && exit 1
"$tmpt/tests" | tail -1
rm -rf "$tmpt"
[[ "$ARGS" == *" --test "* ]] && exit 0

APP=build/Buttery.app
ICNS=Resources/AppIcon.icns

if [[ "$ARGS" == *" --icon "* || ! -f "$ICNS" || ! -f Resources/Assets.car ]]; then
  echo "→ иконка"
  tmp=$(mktemp -d)
  xcrun actool Resources/AppIcon.icon --compile "$tmp" --app-icon AppIcon --platform macosx \
    --minimum-deployment-target 14.0 --output-partial-info-plist "$tmp/icon.plist" >/dev/null
  cp "$tmp/AppIcon.icns" "$tmp/Assets.car" Resources/
  rm -rf "$tmp"
fi

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
echo "let buildID = \"$(date +%Y%m%d%H%M%S)\"" > Shared/BuildInfo.swift

echo "→ помощник butteryd"
swiftc -O Shared/*.swift Daemon/main.swift -framework IOKit \
  -target arm64-apple-macos14 -o "$APP/Contents/Resources/butteryd"

echo "→ приложение Buttery"
swiftc -O -parse-as-library Shared/*.swift App/*.swift \
  -framework IOKit -framework SwiftUI -framework AppKit -framework ServiceManagement \
  -target arm64-apple-macos14 -o "$APP/Contents/MacOS/Buttery"

cp Resources/Info.plist "$APP/Contents/"
cp Resources/com.buttery.daemon.plist Resources/Assets.car "$ICNS" "$APP/Contents/Resources/"
codesign --force --sign - "$APP/Contents/Resources/butteryd"
codesign --force --sign - "$APP"
echo "Готово: $APP"

if [[ "$ARGS" == *" --install "* ]]; then
  pkill -x Buttery 2>/dev/null || true
  rm -rf /Applications/Buttery.app
  cp -R "$APP" /Applications/
  echo "Установлено: /Applications/Buttery.app"
  open /Applications/Buttery.app
fi

if [[ "$ARGS" == *" --dmg "* ]]; then
  VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Resources/Info.plist)
  DMG="build/Buttery-$VERSION.dmg"
  stage=$(mktemp -d)
  cp -R "$APP" "$stage/"
  rm -f "$DMG"
  if command -v create-dmg >/dev/null; then
    swiftc -O Tools/MakeDMGBackground.swift -o "$stage/../makebg"
    "$stage/../makebg" "$stage/../bg.png" 1
    "$stage/../makebg" "$stage/../bg@2x.png" 2
    tiffutil -cathidpicheck "$stage/../bg.png" "$stage/../bg@2x.png" -out "$stage/../bg.tiff" 2>/dev/null
    create-dmg --volname Buttery --volicon "$ICNS" --background "$stage/../bg.tiff" \
      --window-pos 200 120 --window-size 660 400 --icon-size 128 --text-size 13 \
      --icon Buttery.app 170 190 --hide-extension Buttery.app --app-drop-link 490 190 \
      --no-internet-enable "$stage/../Buttery.dmg" "$stage" >/dev/null
    mv "$stage/../Buttery.dmg" "$DMG"
    rm -f "$stage/../makebg" "$stage/../bg.png" "$stage/../bg@2x.png" "$stage/../bg.tiff"
  else
    ln -s /Applications "$stage/Applications"
    hdiutil create -quiet -srcfolder "$stage" -volname Buttery -fs HFS+ -format UDZO -imagekey zlib-level=9 -o "$DMG"
  fi
  rm -rf "$stage"
  echo "Образ: $DMG"
fi
