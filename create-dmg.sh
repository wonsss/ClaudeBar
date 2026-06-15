#!/bin/zsh
# notarized ClaudeBar.app → 드래그 설치 UX가 있는 .dmg
# 의존: brew install create-dmg
# 사용: ./create-dmg.sh [--skip-notarize]
set -e
cd "$(dirname "$0")"

APP_NAME="ClaudeBar"
VERSION="0.1.1"
APP="${APP_NAME}.app"
DMG="${APP_NAME}-${VERSION}.dmg"

if [[ "${1}" != "--skip-notarize" ]]; then
  echo "→ 빌드 + 노타라이즈…"
  ./notarize.sh
fi

if ! command -v create-dmg &>/dev/null; then
  echo "✗ create-dmg 없음. 설치: brew install create-dmg"; exit 1
fi

echo "→ DMG 생성…"
rm -f "$DMG"
create-dmg \
  --volname "${APP_NAME}" \
  --volicon "${APP_NAME}.icns" \
  --window-pos 200 120 \
  --window-size 600 380 \
  --icon-size 100 \
  --icon "${APP}" 160 185 \
  --hide-extension "${APP}" \
  --app-drop-link 430 185 \
  --no-internet-enable \
  "$DMG" \
  "$APP"

DEV_ID_HASH=$(security find-identity -v -p codesigning 2>/dev/null \
  | grep "Developer ID Application" | head -1 | awk '{print $2}' || true)
if [[ -n "$DEV_ID_HASH" ]]; then
  codesign --force --sign "$DEV_ID_HASH" "$DMG"
  KEYCHAIN_PROFILE="${APP_NAME}-notarize"
  if xcrun notarytool history --keychain-profile "$KEYCHAIN_PROFILE" &>/dev/null; then
    echo "→ DMG 노타라이즈 제출…"
    xcrun notarytool submit "$DMG" --keychain-profile "$KEYCHAIN_PROFILE" --wait
    xcrun stapler staple "$DMG"
    echo "✓ DMG 노타라이즈 완료"
  else
    echo "⚠ Keychain 프로파일 없음 — DMG만 생성. 먼저 ./notarize.sh --store-credentials"
  fi
fi

echo "✓ $DMG 생성 완료 ($(du -sh "$DMG" | awk '{print $1}'))"
