#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DERIVED_DATA="${DERIVED_DATA:-/tmp/MaccyMigemoDerivedData}"
SOURCE_PACKAGES="${SOURCE_PACKAGES:-/tmp/MaccySourcePackages}"
APP="$DERIVED_DATA/Build/Products/Debug/Maccy.app"
CMIGEMO_OUTPUT="${CMIGEMO_OUTPUT:-$ROOT/.build/cmigemo}"
CMIGEMO_LIB="$CMIGEMO_OUTPUT/lib/libmigemo.dylib"
CMIGEMO_TABLES="$CMIGEMO_OUTPUT/share/migemo/tables"
CMIGEMO_LICENSE="$CMIGEMO_OUTPUT/share/licenses/C-Migemo/LICENSE_MIT.txt"

CMIGEMO_OUTPUT="$CMIGEMO_OUTPUT" "$ROOT/scripts/prepare-cmigemo.sh"

cd "$ROOT"
DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}" \
  xcodebuild build -quiet \
    -project Maccy.xcodeproj \
    -scheme Maccy \
    -configuration Debug \
    -destination "platform=macOS,arch=arm64" \
    -derivedDataPath "$DERIVED_DATA" \
    -clonedSourcePackagesDirPath "$SOURCE_PACKAGES" \
    CODE_SIGNING_ALLOWED=NO

rm -rf "$APP/Contents/Resources/cmigemo"
mkdir -p \
  "$APP/Contents/Frameworks" \
  "$APP/Contents/Resources/cmigemo/tables" \
  "$APP/Contents/Resources/ThirdPartyLicenses/C-Migemo"
ditto "$CMIGEMO_LIB" "$APP/Contents/Frameworks/libmigemo.dylib"
ditto "$CMIGEMO_TABLES" "$APP/Contents/Resources/cmigemo/tables"
ditto "$CMIGEMO_LICENSE" "$APP/Contents/Resources/ThirdPartyLicenses/C-Migemo/LICENSE_MIT.txt"

codesign --force --sign - "$APP/Contents/Frameworks/libmigemo.dylib"
codesign --force --deep --sign - --entitlements Maccy/Maccy.entitlements "$APP"
codesign --verify --deep --strict "$APP"

echo "$APP"
