#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CONFIGURATION="${CONFIGURATION:-Debug}"
DERIVED_DATA="${DERIVED_DATA:-/tmp/MaccyMigemoDerivedData}"
SOURCE_PACKAGES="${SOURCE_PACKAGES:-/tmp/MaccySourcePackages}"
APP="$DERIVED_DATA/Build/Products/$CONFIGURATION/Maccy.app"
INSTALL_APP="${MACCY_INSTALL_APP-$HOME/Applications/Maccy Migemo.app}"
CMIGEMO_OUTPUT="${CMIGEMO_OUTPUT:-$ROOT/.build/cmigemo}"
CMIGEMO_LIB="$CMIGEMO_OUTPUT/lib/libmigemo.dylib"
CMIGEMO_TABLES="$CMIGEMO_OUTPUT/share/migemo/tables"
CMIGEMO_LICENSE="$CMIGEMO_OUTPUT/share/licenses/C-Migemo/LICENSE_MIT.txt"
LOCAL_CONFIG="${LOCAL_CONFIG:-$ROOT/Config/Local.xcconfig}"
MACCY_ARCHS="${MACCY_ARCHS:-$(uname -m)}"

read_local_setting() {
  local key="$1"
  sed -nE "s/^[[:space:]]*${key}[[:space:]]*=[[:space:]]*(.*[^[:space:]])[[:space:]]*$/\\1/p" \
    "$LOCAL_CONFIG" | sed -E \
      's/[[:space:]]*(\/\/|#|;).*//; s/^[[:space:]]+//; s/[[:space:]]+$//' | \
    tail -n 1
}

if [[ -z "${MACCY_BUNDLE_ID:-}" && -f "$LOCAL_CONFIG" ]]; then
  MACCY_BUNDLE_ID="$(read_local_setting MACCY_BUNDLE_ID)"
fi
if [[ -z "${CODESIGN_IDENTITY+x}" && -f "$LOCAL_CONFIG" ]]; then
  CODESIGN_IDENTITY="$(read_local_setting CODESIGN_IDENTITY)"
fi
if [[ -z "${DEVELOPMENT_TEAM+x}" && -f "$LOCAL_CONFIG" ]]; then
  DEVELOPMENT_TEAM="$(read_local_setting DEVELOPMENT_TEAM)"
fi
CODESIGN_IDENTITY="${CODESIGN_IDENTITY:--}"
DEVELOPMENT_TEAM="${DEVELOPMENT_TEAM:-}"

if [[ -z "${MACCY_BUNDLE_ID:-}" ]]; then
  echo "MACCY_BUNDLE_ID is required." >&2
  echo "Set it in the environment or copy Config/Local.xcconfig.example to Config/Local.xcconfig and edit it." >&2
  exit 1
fi

if [[ ! "$MACCY_BUNDLE_ID" =~ ^[A-Za-z0-9][A-Za-z0-9.-]*\.[A-Za-z0-9.-]+$ ]]; then
  echo "Invalid MACCY_BUNDLE_ID: $MACCY_BUNDLE_ID" >&2
  exit 1
fi

if [[ -n "$INSTALL_APP" && ( "$INSTALL_APP" != /* || "$INSTALL_APP" != *.app ) ]]; then
  echo "MACCY_INSTALL_APP must be empty or an absolute path ending in .app: $INSTALL_APP" >&2
  exit 1
fi

if [[ "$CODESIGN_IDENTITY" != "-" ]] && \
  ! security find-identity -v -p codesigning | grep -Fq "$CODESIGN_IDENTITY"; then
  echo "Code-signing identity not found: $CODESIGN_IDENTITY" >&2
  exit 1
fi

CMIGEMO_OUTPUT="$CMIGEMO_OUTPUT" CMIGEMO_ARCHS="$MACCY_ARCHS" \
  "$ROOT/scripts/prepare-cmigemo.sh"

cd "$ROOT"
build_settings=(
  "MACCY_BUNDLE_ID=$MACCY_BUNDLE_ID"
  "ARCHS=$MACCY_ARCHS"
  "ONLY_ACTIVE_ARCH=NO"
  "CODE_SIGNING_ALLOWED=YES"
  "CODE_SIGN_STYLE=Manual"
  "CODE_SIGN_IDENTITY=$CODESIGN_IDENTITY"
)
if [[ -n "$DEVELOPMENT_TEAM" ]]; then
  build_settings+=("DEVELOPMENT_TEAM=$DEVELOPMENT_TEAM")
fi

DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}" \
  xcodebuild build -quiet \
  -project Maccy.xcodeproj \
  -scheme Maccy \
  -configuration "$CONFIGURATION" \
  -destination "platform=macOS" \
  -derivedDataPath "$DERIVED_DATA" \
  -clonedSourcePackagesDirPath "$SOURCE_PACKAGES" \
  "${build_settings[@]}"

rm -rf "$APP/Contents/Resources/cmigemo"
mkdir -p \
  "$APP/Contents/Frameworks" \
  "$APP/Contents/Resources/cmigemo/tables" \
  "$APP/Contents/Resources/ThirdPartyLicenses/C-Migemo"
ditto "$CMIGEMO_LIB" "$APP/Contents/Frameworks/libmigemo.dylib"
ditto "$CMIGEMO_TABLES" "$APP/Contents/Resources/cmigemo/tables"
ditto "$CMIGEMO_LICENSE" "$APP/Contents/Resources/ThirdPartyLicenses/C-Migemo/LICENSE_MIT.txt"

sign_options=(--force --sign "$CODESIGN_IDENTITY")
if [[ "$CODESIGN_IDENTITY" == "Developer ID Application:"* ]]; then
  sign_options+=(--options runtime --timestamp)
else
  sign_options+=(--timestamp=none)
fi

expanded_entitlements="$(mktemp "${TMPDIR:-/tmp}/MaccyMigemo.entitlements.XXXXXX")"
trap 'rm -f "$expanded_entitlements"' EXIT
MACCY_BUNDLE_ID="$MACCY_BUNDLE_ID" perl -pe \
  's/\$\(PRODUCT_BUNDLE_IDENTIFIER\)/$ENV{MACCY_BUNDLE_ID}/g' \
  Maccy/Maccy.entitlements > "$expanded_entitlements"

codesign "${sign_options[@]}" "$APP/Contents/Frameworks/libmigemo.dylib"
codesign "${sign_options[@]}" --entitlements "$expanded_entitlements" "$APP"
codesign --verify --deep --strict --verbose=2 "$APP"

if [[ -z "$INSTALL_APP" ]]; then
  echo "$APP"
  exit 0
fi

install_parent="$(dirname "$INSTALL_APP")"
mkdir -p "$install_parent"
install_stage="$(mktemp -d "$install_parent/.MaccyMigemo.install.XXXXXX")"
trap 'rm -f "$expanded_entitlements"; rm -rf "$install_stage"' EXIT
staged_app="$install_stage/Maccy Migemo.app"
ditto "$APP" "$staged_app"
codesign --verify --deep --strict --verbose=2 "$staged_app"

rm -rf "$INSTALL_APP"
mv "$staged_app" "$INSTALL_APP"
codesign --verify --deep --strict --verbose=2 "$INSTALL_APP"

echo "$INSTALL_APP"
