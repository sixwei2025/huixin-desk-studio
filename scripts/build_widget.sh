#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_DIR="$HOME/Applications/HuixinDeskWidget.app"
CFG_DIR="$HOME/.config/huixin-desk-studio"

mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources" "$CFG_DIR"

if [ ! -f "$CFG_DIR/config.json" ]; then
  cp "$REPO_DIR/config.example.json" "$CFG_DIR/config.json"
  echo "已生成默认配置: $CFG_DIR/config.json"
fi

cp "$REPO_DIR/assets/AppIcon.icns" "$APP_DIR/Contents/Resources/AppIcon.icns"

cat > "$APP_DIR/Contents/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key>
  <string>HuixinDeskWidget</string>
  <key>CFBundleIdentifier</key>
  <string>com.huixin.deskwidget</string>
  <key>CFBundleName</key>
  <string>汇芯桌面组件</string>
  <key>CFBundleIconFile</key>
  <string>AppIcon</string>
  <key>CFBundleVersion</key>
  <string>1.0.0</string>
  <key>CFBundleShortVersionString</key>
  <string>1.0.0</string>
  <key>LSUIElement</key>
  <true/>
  <key>NSHighResolutionCapable</key>
  <true/>
</dict>
</plist>
EOF

pkill -f HuixinDeskWidget 2>/dev/null || true

swiftc -O -framework AppKit -framework Foundation \
  "$REPO_DIR/scripts/HuixinDeskWidget.swift" \
  -o "$APP_DIR/Contents/MacOS/HuixinDeskWidget"

touch "$APP_DIR"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$APP_DIR" 2>/dev/null || true

open -a "$APP_DIR"
echo "HuixinDeskWidget 已编译并启动: $APP_DIR"
