#!/bin/bash
# Builds a Release "build/Ringtime.app" with Xcode, from the terminal.
# In Xcode itself, just press ⌘R.
set -euo pipefail
cd "$(dirname "$0")"

xcodebuild -project Ringtime.xcodeproj -scheme Ringtime -configuration Release \
  -destination "platform=macOS,arch=arm64" -derivedDataPath build/DerivedData -quiet build

rm -rf build/Ringtime.app
cp -R build/DerivedData/Build/Products/Release/Ringtime.app build/

echo "Done: $(pwd)/build/Ringtime.app"
