#!/bin/bash
# Package the existing signed iOS Release product without changing its signature.
set -euo pipefail
cd "$(dirname "$0")/.."
app=.build/DerivedData/Build/Products/Release-iphoneos/PineChess.app
test -f "$app/embedded.mobileprovision"
codesign --verify --deep --strict "$app"
mkdir -p Build
stage=$(mktemp -d .build/staging.XXXXXX)
mkdir "$stage/Payload"
ditto --norsrc --noextattr "$app" "$stage/Payload/PineChess.app"
(cd "$stage" && /usr/bin/zip -q -r -X PineChess-2.0.ipa Payload)
mv "$stage/PineChess-2.0.ipa" Build/
echo "Created Build/PineChess-2.0.ipa"
