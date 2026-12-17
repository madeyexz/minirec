#!/bin/bash
# Builds build/MiniRec.pkg for the Mac App Store: a sandboxed MiniRec without the updater
# and without the ⇧⌘5 setting (see Settings.isAppStore).
# VERSION sets the app version. BUILD_NUMBER sets the build number (default: VERSION); every
# upload to App Store Connect needs a new one.
# PROFILE is the Mac App Store provisioning profile for com.ianhsiao.minirec. The keychain needs
# the "Apple Distribution" and "3rd Party Mac Developer Installer" identities of the same team.
# UPLOAD=1 uploads the package to App Store Connect with an App Store Connect API key in
# ASC_KEY_PATH, ASC_KEY_ID, and ASC_ISSUER_ID.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${VERSION:?Set VERSION, such as 0.6.0}"
: "${PROFILE:?Set PROFILE to the Mac App Store provisioning profile}"

BUILD=(swift build -c release -Xswiftc -DAPP_STORE --build-path .build/app-store)
"${BUILD[@]}"
BIN="$("${BUILD[@]}" --show-bin-path)/MiniRec"

APP=build/app-store/MiniRec.app
rm -rf build/app-store build/MiniRec.pkg
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/MiniRec"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp "$PROFILE" "$APP/Contents/embedded.provisionprofile"
# Installed profiles are often private to their owner. App Store Connect refuses files only root can read.
chmod 644 "$APP/Contents/embedded.provisionprofile"
plutil -replace CFBundleShortVersionString -string "$VERSION" "$APP/Contents/Info.plist"
plutil -replace CFBundleVersion -string "${BUILD_NUMBER:-$VERSION}" "$APP/Contents/Info.plist"

codesign --force --timestamp --entitlements Resources/MiniRec-AppStore.entitlements \
  --sign "Apple Distribution" "$APP"
productbuild --component "$APP" /Applications --sign "3rd Party Mac Developer Installer" build/MiniRec.pkg

if [ "${UPLOAD:-}" = 1 ]; then
  xcrun altool --upload-package build/MiniRec.pkg --type macos \
    --api-key "$ASC_KEY_ID" --api-issuer "$ASC_ISSUER_ID" --p8-file-path "$ASC_KEY_PATH"
fi

echo "Built build/MiniRec.pkg"
