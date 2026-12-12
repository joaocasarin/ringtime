#!/bin/bash
# Builds a Release build/Ringtime.app for Apple Silicon and Intel.
# With a version (./build.sh 0.2.0) it is stamped into the app, and the app is zipped for a release.
# The release workflow runs this same script; BUILD_NUMBER sets the build number.
set -euo pipefail
cd "$(dirname "$0")"

version="${1:-}"
fail() { echo "error: $*" >&2; exit 1; }

settings=()
if [ -n "$version" ]; then
  [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "version must look like 1.2.3, got '$version'"
  settings=(MARKETING_VERSION="$version" CURRENT_PROJECT_VERSION="${BUILD_NUMBER:-1}")
fi

xcodebuild -project Ringtime.xcodeproj -scheme Ringtime -configuration Release \
  -destination "generic/platform=macOS" -derivedDataPath build/DerivedData -quiet \
  build ${settings[@]+"${settings[@]}"}

app=build/Ringtime.app
rm -rf "$app"
ditto build/DerivedData/Build/Products/Release/Ringtime.app "$app"

archs=$(lipo -archs "$app/Contents/MacOS/Ringtime")
[[ "$archs" == *arm64* && "$archs" == *x86_64* ]] || fail "expected arm64 and x86_64, got '$archs'"
codesign --verify --deep --strict "$app" || fail "the app's signature is broken"

if [ -n "$version" ]; then
  shown=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" "$app/Contents/Info.plist")
  [ "$shown" = "$version" ] || fail "the app says version '$shown', expected '$version'"

  # Extended attributes are left out: stored as ._ files, they break the signature for most unzip tools.
  zip="Ringtime-$version.zip"
  rm -f "build/$zip" "build/$zip.sha256"
  ditto -c -k --norsrc --noextattr --keepParent "$app" "build/$zip"
  (cd build && shasum -a 256 "$zip" > "$zip.sha256")
  echo "Done: $(pwd)/build/$zip"
else
  echo "Done: $(pwd)/$app"
fi
