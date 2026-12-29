#!/bin/bash
# Builds Dark Roast.app. Needs Xcode 26 or newer.
#   ./build.sh          build/Dark Roast.app
#   ./build.sh install  the same, copied to /Applications and started
#   ./build.sh dmg      build/Dark-Roast.dmg, checked by Apple
#
# Signed for this Mac only, unless SIGN_IDENTITY names a certificate. `dmg` needs a Developer ID one, and an App Store
# Connect key for Apple's check: NOTARY_KEY (file), NOTARY_KEY_ID, NOTARY_ISSUER.
set -euo pipefail
cd "$(dirname "$0")"

VERSION=1.0.1
BUILD="${BUILD:-$(git rev-list --count HEAD 2>/dev/null || echo 1)}"
SCRATCH="${SCRATCH:-$PWD/.build}"
SIGN_IDENTITY="${SIGN_IDENTITY:--}"
NAME="Dark Roast"
APP="build/$NAME.app"
DMG=build/Dark-Roast.dmg

app() {
  local swift=(swift build -c release --arch arm64 --arch x86_64 --scratch-path "$SCRATCH")
  "${swift[@]}"
  rm -rf "$APP"
  mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
  # SwiftPM notes macOS 14 as the SDK as well, and the app would get the look of that time.
  vtool -set-build-version macos 14.0 "$(xcrun --sdk macosx --show-sdk-version)" -replace \
    -output "$APP/Contents/MacOS/DarkRoast" "$("${swift[@]}" --show-bin-path)/DarkRoast"
  strip -x "$APP/Contents/MacOS/DarkRoast"
  sed -e "s/@VERSION@/$VERSION/; s/@BUILD@/$BUILD/" Info.plist > "$APP/Contents/Info.plist"
  xcrun actool "$PWD/AppIcon.icon" --compile "$PWD/$APP/Contents/Resources" --platform macosx --minimum-deployment-target 14.0 \
    --app-icon AppIcon --output-partial-info-plist "$SCRATCH/actool.plist" > "$SCRATCH/actool.log" 2>&1
  [ -f "$APP/Contents/Resources/Assets.car" ] || { cat "$SCRATCH/actool.log" >&2; exit 1; }
  # For macOS versions that do not read the other one.
  cp AppIcon.icns "$APP/Contents/Resources/"
  local stamp=--timestamp
  [ "$SIGN_IDENTITY" = - ] && stamp=--timestamp=none
  codesign --force --options runtime "$stamp" --sign "$SIGN_IDENTITY" "$APP"
  codesign --verify --strict "$APP"
  echo "built $APP $VERSION ($BUILD)"
}

ask_apple() {
  local answer
  answer="$(xcrun notarytool submit "$1" --key "$NOTARY_KEY" --key-id "$NOTARY_KEY_ID" --issuer "$NOTARY_ISSUER" --wait --timeout 40m)" || true
  grep -q "status: Accepted" <<< "$answer" || { echo "$answer" >&2; echo "error: Apple did not accept $1" >&2; exit 1; }
}

dmg() {
  [ "$SIGN_IDENTITY" != - ] || { echo "error: set SIGN_IDENTITY to a Developer ID certificate" >&2; exit 1; }
  : "${NOTARY_KEY:?}" "${NOTARY_KEY_ID:?}" "${NOTARY_ISSUER:?}"
  app
  # The app carries Apple's answer itself, so that it also opens where Apple cannot be asked.
  ditto -c -k --keepParent "$APP" build/app.zip
  ask_apple build/app.zip
  rm build/app.zip
  xcrun stapler staple -q "$APP"
  rm -rf build/dmg "$DMG"
  mkdir build/dmg
  cp -R "$APP" build/dmg/
  ln -s /Applications build/dmg/Applications
  cp packaging/DS_Store build/dmg/.DS_Store
  hdiutil create -quiet -volname "$NAME" -srcfolder build/dmg -fs HFS+ -format ULFO "$DMG"
  rm -rf build/dmg
  codesign --timestamp --sign "$SIGN_IDENTITY" "$DMG"
  ask_apple "$DMG"
  xcrun stapler staple -q "$DMG"
  spctl --assess --type execute -v "$APP"
  spctl --assess --type open --context context:primary-signature -v "$DMG"
  echo "built $DMG $VERSION ($BUILD), $(du -h "$DMG" | cut -f1)"
}

install_app() {
  app
  pkill -x DarkRoast 2>/dev/null || true
  for _ in {1..20}; do pgrep -x DarkRoast > /dev/null || break; sleep 0.1; done
  rm -rf "/Applications/$NAME.app"
  cp -R "$APP" /Applications/
  open "/Applications/$NAME.app"
}

mkdir -p "$SCRATCH"
case "${1:-app}" in
  app | dmg) "${1:-app}" ;;
  install) install_app ;;
  *) sed -n '2,8p' "$0"; exit 2 ;;
esac
