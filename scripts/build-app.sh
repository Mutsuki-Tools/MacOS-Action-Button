#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="MacOSActionButton"
BUNDLE_ID="com.yorutsuki.MacOSActionButton"
VERSION="1.0.0"
BUILD_NUMBER="1"
DIST_DIR="$ROOT_DIR/dist"
APP_BUNDLE="$DIST_DIR/$APP_NAME.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

INSTALL_APP=false
BUILD_CONFIG="release"

for arg in "$@"; do
  case "$arg" in
    --install)
      INSTALL_APP=true
      ;;
    --debug)
      BUILD_CONFIG="debug"
      ;;
    *)
      echo "未知參數：$arg" >&2
      echo "用法：$0 [--debug] [--install]" >&2
      exit 1
      ;;
  esac
done

echo "▶ 正在以 $BUILD_CONFIG 模式建置 $APP_NAME..."
cd "$ROOT_DIR"
# shellcheck disable=SC2086
swift build -c "$BUILD_CONFIG" --product "$APP_NAME" ${SWIFT_BUILD_ARGS:-}

# shellcheck disable=SC2086
BIN_DIR="$(swift build -c "$BUILD_CONFIG" --show-bin-path ${SWIFT_BUILD_ARGS:-})"
EXECUTABLE="$BIN_DIR/$APP_NAME"

if [[ ! -f "$EXECUTABLE" ]]; then
  echo "✖ 找不到建置後的執行檔：$EXECUTABLE" >&2
  exit 1
fi

echo "▶ 正在封裝 $APP_BUNDLE..."
rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"
cp "$EXECUTABLE" "$MACOS_DIR/$APP_NAME"
chmod +x "$MACOS_DIR/$APP_NAME"

cat > "$CONTENTS_DIR/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key>
  <string>zh_TW</string>
  <key>CFBundleExecutable</key>
  <string>$APP_NAME</string>
  <key>CFBundleIdentifier</key>
  <string>$BUNDLE_ID</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleName</key>
  <string>$APP_NAME</string>
  <key>CFBundleDisplayName</key>
  <string>$APP_NAME</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>$VERSION</string>
  <key>CFBundleVersion</key>
  <string>$BUILD_NUMBER</string>
  <key>LSMinimumSystemVersion</key>
  <string>14.0</string>
  <key>LSUIElement</key>
  <true/>
  <key>NSHighResolutionCapable</key>
  <true/>
  <key>NSPrincipalClass</key>
  <string>NSApplication</string>
</dict>
</plist>
EOF

SIGN_IDENTITY="${CODESIGN_IDENTITY:--}"
echo "▶ 正在進行簽章（${SIGN_IDENTITY}）..."
codesign --force --deep --sign "$SIGN_IDENTITY" --identifier "$BUNDLE_ID" "$APP_BUNDLE"
codesign --verify --deep --strict "$APP_BUNDLE"

echo "✔ 已成功封裝：$APP_BUNDLE"

if [[ "$INSTALL_APP" == true ]]; then
  TARGET="/Applications/$APP_NAME.app"
  echo "▶ 正在關閉執行中的 $APP_NAME..."
  pkill -x "$APP_NAME" 2>/dev/null || true
  echo "▶ 正在安裝至 $TARGET..."
  rm -rf "$TARGET"
  cp -R "$APP_BUNDLE" "$TARGET"
  if [[ "$SIGN_IDENTITY" == "-" ]]; then
    echo "▶ 正在清除舊版 ad-hoc 簽章的輔助使用權限快取..."
    tccutil reset Accessibility "$BUNDLE_ID" >/dev/null 2>&1 || true
  fi
  echo "✔ 已安裝至 $TARGET"
fi
