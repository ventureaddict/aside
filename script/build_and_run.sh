#!/usr/bin/env bash
set -euo pipefail
MODE="${1:-run}"
case "$MODE" in
 run|--verify|--debug|--logs|--telemetry|--build-only) ;;
 *) echo "usage: $0 [run|--verify|--debug|--logs|--telemetry|--build-only]" >&2; exit 2 ;;
esac
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"
if [[ "$MODE" != "--build-only" ]]; then
  swift "$ROOT_DIR/script/stop_app.swift"
fi
swift build
APP_BUNDLE="${ASIDE_DIST_DIR:-$ROOT_DIR/dist}/Aside.app"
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
# Reuse an existing development identity so screen-access authorization can
# recognize later builds. No certificates or keychain settings are created.
ASIDE_BUILD_IDENTITY="${ASIDE_SIGNING_IDENTITY:-}"
if [[ -z "$ASIDE_BUILD_IDENTITY" ]]; then
  ASIDE_AVAILABLE_IDENTITIES="$(/usr/bin/security find-identity -v -p codesigning | /usr/bin/awk '/"Apple Development:/{print $2}')"
  ASIDE_IDENTITY_COUNT="$(/usr/bin/printf '%s\n' "$ASIDE_AVAILABLE_IDENTITIES" | /usr/bin/awk 'NF{n++} END{print n+0}')"
  if [[ "$ASIDE_IDENTITY_COUNT" == "1" ]]; then
    ASIDE_BUILD_IDENTITY="$ASIDE_AVAILABLE_IDENTITIES"
  else
    ASIDE_BUILD_IDENTITY="-"
    echo "Using ad-hoc signing; screen access may need authorizing after rebuilds. Set ASIDE_SIGNING_IDENTITY to an existing development identity for stable signing." >&2
  fi
fi
/usr/bin/codesign --force --sign "$ASIDE_BUILD_IDENTITY" "$APP_BUNDLE"
case "$MODE" in
 --build-only) echo "Built $APP_BUNDLE" ;;
 run) /usr/bin/open -n "$APP_BUNDLE" ;;
 --verify) /usr/bin/open -n "$APP_BUNDLE"; sleep 1; pgrep -x Aside >/dev/null ;;
 --debug) lldb -- "$APP_BUNDLE/Contents/MacOS/Aside" ;;
 --logs) /usr/bin/open -n "$APP_BUNDLE"; /usr/bin/log stream --info --style compact --predicate 'process == "Aside"' ;;
 --telemetry) /usr/bin/open -n "$APP_BUNDLE"; /usr/bin/log stream --info --style compact --predicate 'subsystem == "com.jonbell.aside"' ;;
esac
