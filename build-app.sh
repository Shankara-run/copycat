#!/bin/bash
set -euo pipefail

APP_NAME="Copycat"
BUNDLE_ID="com.copycat.app"
BUILD_DIR=".build/release"
BINARY_NAME="copycat"

echo "Building project..."
swift build -c release

echo "Creating .app bundle..."
APP_BUNDLE="${APP_NAME}.app"
rm -rf "$APP_BUNDLE"

mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

cp "$BUILD_DIR/$BINARY_NAME" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
cp "Resources/Info.plist" "$APP_BUNDLE/Contents/Info.plist"
cp "Resources/copycatlogo.png" "$APP_BUNDLE/Contents/Resources/copycatlogo.png"
cp "Resources/copycatlogo.icns" "$APP_BUNDLE/Contents/Resources/copycatlogo.icns"

echo "Bundle created: $APP_BUNDLE"
echo ""
echo "To run: open $APP_BUNDLE"
echo "Or:     ./$APP_BUNDLE/Contents/MacOS/$APP_NAME"
