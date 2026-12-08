#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
python3 tools/make_project.py
mkdir -p build/artifacts
xcodebuild -project Emulsion.xcodeproj -scheme Emulsion -configuration Release \
  -sdk iphoneos -destination 'generic/platform=iOS' -derivedDataPath build/device \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY='' build > build/device-build.log 2>&1 || {
    tail -160 build/device-build.log; exit 1;
  }
APP="build/device/Build/Products/Release-iphoneos/Emulsion.app"
test -f "$APP/Emulsion"
file "$APP/Emulsion"
lipo "$APP/Emulsion" -verify_arch arm64
mkdir -p build/package/Payload
ditto "$APP" build/package/Payload/Emulsion.app
ditto -c -k --keepParent build/package/Payload build/artifacts/Emulsion-iPad-unsigned.ipa
shasum -a 256 build/artifacts/Emulsion-iPad-unsigned.ipa > build/artifacts/SHA256SUMS.txt
python3 tools/verify_ipa.py build/artifacts/Emulsion-iPad-unsigned.ipa
