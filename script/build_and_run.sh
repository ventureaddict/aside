#!/usr/bin/env bash
set -euo pipefail
MODE="${1:-run}"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"
pkill -x Unfiltered >/dev/null 2>&1 || true
pkill -x Aside >/dev/null 2>&1 || true
swift build
APP_BUNDLE="$ROOT_DIR/dist/Aside.app"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"
cp "$ROOT_DIR/Assets/Aside.icns" "$APP_BUNDLE/Contents/Resources/Aside.icns"
cp "$(swift build --show-bin-path)/Aside" "$APP_BUNDLE/Contents/MacOS/Aside"
cat > "$APP_BUNDLE/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Aside</string>
<key>CFBundleIdentifier</key><string>com.jonbell.aside</string>
<key>CFBundleName</key><string>Aside</string>
<key>CFBundleIconFile</key><string>Aside.icns</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.1.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>NSPrincipalClass</key><string>NSApplication</string>
<key>NSScreenCaptureUsageDescription</key><string>Capture the region you select and attach your thoughts.</string>
</dict></plist>
PLIST
/usr/bin/codesign --force --sign - "$APP_BUNDLE"
case "$MODE" in
 run) /usr/bin/open -n "$APP_BUNDLE" ;;
 --verify) /usr/bin/open -n "$APP_BUNDLE"; sleep 1; pgrep -x Aside >/dev/null ;;
 --debug) lldb -- "$APP_BUNDLE/Contents/MacOS/Aside" ;;
 --logs) /usr/bin/open -n "$APP_BUNDLE"; /usr/bin/log stream --info --style compact --predicate 'process == "Aside"' ;;
 --telemetry) /usr/bin/open -n "$APP_BUNDLE"; /usr/bin/log stream --info --style compact --predicate 'subsystem == "com.jonbell.aside"' ;;
 *) echo "usage: $0 [run|--verify|--debug|--logs|--telemetry]" >&2; exit 2 ;;
esac
