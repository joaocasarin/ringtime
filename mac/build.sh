#!/bin/bash
# Builds a Release build/Ringtime.app for Apple Silicon and Intel.
# With a version (./build.sh 0.2.0) it is stamped into the app, and the app is packed into a .dmg for a release.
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

# A plain build signs the app with com.apple.security.get-task-allow, for the debugger. That lets other processes
# take over the app and use its Screen Recording permission, so the app built here goes without it, as an archive does.
xcodebuild -project Ringtime.xcodeproj -scheme Ringtime -configuration Release \
  -destination "generic/platform=macOS" -derivedDataPath build/DerivedData -quiet \
  build CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO ${settings[@]+"${settings[@]}"}

app=build/Ringtime.app
rm -rf "$app"
ditto build/DerivedData/Build/Products/Release/Ringtime.app "$app"

archs=$(lipo -archs "$app/Contents/MacOS/Ringtime")
[[ "$archs" == *arm64* && "$archs" == *x86_64* ]] || fail "expected arm64 and x86_64, got '$archs'"
codesign --verify --deep --strict "$app" || fail "the app's signature is broken"
for arch in arm64 x86_64; do
  entitlements=$(codesign -d --entitlements - --xml --arch "$arch" "$app" 2>/dev/null) \
    || fail "could not read the $arch app's entitlements"
  [[ "$entitlements" != *com.apple.security.get-task-allow* ]] \
    || fail "the $arch app is signed with com.apple.security.get-task-allow, which lets other processes take it over"
done

if [ -n "$version" ]; then
  shown=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" "$app/Contents/Info.plist")
  [ "$shown" = "$version" ] || fail "the app says version '$shown', expected '$version'"

  # The disk image shows the app next to a shortcut to Applications, to drag one onto the other.
  dmg="Ringtime-$version.dmg"
  stage=$(mktemp -d)
  mount=$(mktemp -d)
  trap 'hdiutil detach -quiet "$mount" 2>/dev/null || true; rm -rf "$stage" "$mount"' EXIT
  ditto "$app" "$stage/Ringtime.app"
  ln -s /Applications "$stage/Applications"
  rm -f "build/$dmg.sha256"
  # hdiutil sometimes fails with "Resource busy" on CI machines, at times for a while; retries spaced out get through.
  # Not -quiet: that hides why it failed.
  for attempt in 1 2 3 4 5; do
    rm -f "build/$dmg"
    hdiutil create -volname "Ringtime $version" -srcfolder "$stage" -fs HFS+ -format UDZO "build/$dmg" > /dev/null && break
    [ "$attempt" -lt 5 ] || fail "hdiutil could not create the disk image"
    sleep $((attempt * 10))
  done

  hdiutil attach -quiet -readonly -nobrowse -mountpoint "$mount" "build/$dmg"
  codesign --verify --deep --strict "$mount/Ringtime.app" || fail "the app inside the disk image has a broken signature"
  [ "$(readlink "$mount/Applications")" = /Applications ] || fail "the disk image has no Applications shortcut"
  hdiutil detach -quiet "$mount"

  (cd build && shasum -a 256 "$dmg" > "$dmg.sha256")
  echo "Done: $(pwd)/build/$dmg"
else
  echo "Done: $(pwd)/$app"
fi
