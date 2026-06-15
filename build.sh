#!/bin/zsh
# ClaudeBar 빌드 + 서명 (SwiftPM executable → .app 번들).
# 기본은 빌드 후 /Applications 설치. --no-install 로 번들만 생성.
set -e
cd "$(dirname "$0")"

APP_NAME="ClaudeBar"
BUNDLE_ID="io.github.wonsss.claudebar"
VERSION="0.1.1"
APP="${APP_NAME}.app"

# 아이콘 생성(점자 테마)
if [[ -f generate_icon.swift ]]; then
  swift generate_icon.swift
  iconutil -c icns "${APP_NAME}.iconset" -o "${APP_NAME}.icns"
  rm -rf "${APP_NAME}.iconset"
fi

echo "→ swift build (release)…"
swift build -c release
BIN=$(swift build -c release --show-bin-path)/${APP_NAME}

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/${APP_NAME}"
[[ -f "${APP_NAME}.icns" ]] && cp "${APP_NAME}.icns" "$APP/Contents/Resources/${APP_NAME}.icns"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>${APP_NAME}</string>
  <key>CFBundleDisplayName</key><string>${APP_NAME}</string>
  <key>CFBundleIdentifier</key><string>${BUNDLE_ID}</string>
  <key>CFBundleExecutable</key><string>${APP_NAME}</string>
  <key>CFBundleIconFile</key><string>${APP_NAME}</string>
  <key>CFBundleVersion</key><string>${VERSION}</string>
  <key>CFBundleShortVersionString</key><string>${VERSION}</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>LSUIElement</key><true/>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>NSAppleEventsUsageDescription</key>
  <string>ClaudeBar는 Ghostty 터미널의 Claude Code 세션 상태를 읽고 탭으로 이동하기 위해 자동화 권한이 필요합니다.</string>
  <key>NSHumanReadableCopyright</key><string>© 2026 Wonseok Jang. MIT License.</string>
</dict>
</plist>
PLIST

# 코드 서명: Developer ID 있으면 그걸로, 없으면 ad-hoc.
# 하드닝 런타임에서 Ghostty로 Apple Event를 보내려면 entitlements 필수.
ENT="${APP_NAME}.entitlements"
DEV_ID_HASH=$(security find-identity -v -p codesigning 2>/dev/null \
  | grep "Developer ID Application" | head -1 | awk '{print $2}' || true)
if [[ -n "$DEV_ID_HASH" ]]; then
  echo "→ Developer ID 서명 ($DEV_ID_HASH)"
  codesign --force --deep --options runtime --entitlements "$ENT" --sign "$DEV_ID_HASH" "$APP"
else
  echo "→ Developer ID 없음 — ad-hoc 서명 (로컬 전용)"
  codesign --force --deep --entitlements "$ENT" --sign - "$APP"
fi

if [[ "${1}" != "--no-install" ]]; then
  rm -rf "/Applications/$APP"
  cp -R "$APP" /Applications/
  [[ -n "$DEV_ID_HASH" ]] && codesign --force --deep --options runtime --entitlements "$ENT" --sign "$DEV_ID_HASH" "/Applications/$APP"
  echo "✓ built + installed → /Applications/$APP"
else
  echo "✓ built → $(pwd)/$APP"
fi
