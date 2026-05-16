#!/bin/bash
set -euo pipefail

APP_NAME="Copycat"
BUNDLE_ID="com.copycat.app"
LAUNCH_AGENT_DIR="$HOME/Library/LaunchAgents"
LAUNCH_AGENT_PATH="$LAUNCH_AGENT_DIR/$BUNDLE_ID.plist"
APP_DST="/Applications/$APP_NAME.app"

echo "==> Building release bundle..."
cd "$(dirname "$0")"
./build-app.sh

echo "==> Installing to /Applications..."
rm -rf "$APP_DST"
cp -R "$APP_NAME.app" "$APP_DST"

echo "==> Setting permissions on database directory..."
DB_DIR="$HOME/Library/Application Support/ClipStack"
mkdir -p "$DB_DIR"
chmod 0700 "$DB_DIR"

echo "==> Installing LaunchAgent for auto-start at login..."
mkdir -p "$LAUNCH_AGENT_DIR"

cat > "$LAUNCH_AGENT_PATH" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
 "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$BUNDLE_ID</string>
    <key>ProgramArguments</key>
    <array>
        <string>/usr/bin/open</string>
        <string>$APP_DST</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <false/>
    <key>ProcessType</key>
    <string>Interactive</string>
</dict>
</plist>
EOF

chmod 0644 "$LAUNCH_AGENT_PATH"

echo "==> Loading LaunchAgent..."
launchctl load "$LAUNCH_AGENT_PATH" 2>/dev/null || true

echo ""
echo "Done. $APP_NAME is installed and will launch automatically at login."
echo "To start now: open /Applications/$APP_NAME.app"
