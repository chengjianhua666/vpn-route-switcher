#!/bin/bash
set -e

APP_NAME="VPNRouteSwitcher"
BUILD_DIR="./build"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app/Contents"
SOURCES_DIR="./VPNRouteSwitcher/VPNRouteSwitcher"

echo "Building $APP_NAME..."

mkdir -p "$APP_BUNDLE/MacOS"
mkdir -p "$APP_BUNDLE/Resources"

SWIFT_FILES=(
    "$SOURCES_DIR/Models/VPNConfig.swift"
    "$SOURCES_DIR/Models/RouteRule.swift"
    "$SOURCES_DIR/Utils/AppPaths.swift"
    "$SOURCES_DIR/Utils/AppLogger.swift"
    "$SOURCES_DIR/Utils/ShellExecutor.swift"
    "$SOURCES_DIR/Utils/GlassEffect.swift"
    "$SOURCES_DIR/Services/PrivilegedHelperManager.swift"
    "$SOURCES_DIR/Services/RouteManager.swift"
    "$SOURCES_DIR/Services/VPNManager.swift"
    "$SOURCES_DIR/Services/ConfigManager.swift"
    "$SOURCES_DIR/Services/RouteAutoManager.swift"
    "$SOURCES_DIR/VPNRouteSwitcherApp.swift"
)

echo "Compiling Swift files..."
swiftc \
    -target arm64-apple-macosx13.0 \
    -o "$APP_BUNDLE/MacOS/$APP_NAME" \
    "${SWIFT_FILES[@]}" \
    -framework AppKit \
    -framework SwiftUI \
    -framework SystemConfiguration \
    -framework Network

cp "$SOURCES_DIR/Info.plist" "$APP_BUNDLE/Info.plist"
cp "$SOURCES_DIR/Resources/routes.json" "$APP_BUNDLE/Resources/routes.json"

if [ -f "$SOURCES_DIR/AppIcon.icns" ]; then
    cp "$SOURCES_DIR/AppIcon.icns" "$APP_BUNDLE/Resources/AppIcon.icns"
    echo "Icon installed: AppIcon.icns"
fi

cat > "$APP_BUNDLE/PkgInfo" << EOF
APPL????
EOF

echo "Removing quarantine attribute..."
xattr -cr "$BUILD_DIR/$APP_NAME.app" 2>/dev/null || true

echo "Ad-hoc code signing..."
codesign --force --deep --sign - "$BUILD_DIR/$APP_NAME.app" 2>/dev/null || true

echo ""
echo "Build complete!"
echo "App location: $APP_BUNDLE/../.."
echo ""
echo "To run: open $BUILD_DIR/$APP_NAME.app"
echo ""
echo "If macOS reports 'app is damaged', run:"
echo "  xattr -cr $BUILD_DIR/$APP_NAME.app"
echo ""
echo "If macOS reports 'app is damaged', run:"
echo "  xattr -cr $BUILD_DIR/$APP_NAME.app"
echo ""
echo "If macOS reports 'app is damaged', run:"
echo "  xattr -cr $BUILD_DIR/$APP_NAME.app"
