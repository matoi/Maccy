#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
DERIVED_DATA="${DERIVED_DATA:-/tmp/MaccyMigemoVerifyDerivedData}"
SOURCE_PACKAGES="${SOURCE_PACKAGES:-/tmp/MaccySourcePackages}"
MACCY_BUNDLE_ID="${MACCY_BUNDLE_ID:-com.example.MaccyMigemo}"
CONFIGURATION="${CONFIGURATION:-Debug}"
EVIDENCE_BASE="$ROOT/.verify-evidence"

MODE="feature"
FEATURE="all"

usage() {
  cat <<'EOF'
Usage: verify.sh [--doctor | --gate-only | --cleanup | --feature <unit|bundle|migemo-dylib|all>]
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --doctor) MODE="doctor"; shift ;;
    --gate-only) MODE="gate-only"; shift ;;
    --cleanup) MODE="cleanup"; shift ;;
    --feature)
      MODE="feature"
      FEATURE="${2:-}"
      shift 2
      ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
done

fail_with_tail() {
  local label="$1"
  local logfile="$2"
  echo "[FAIL] $label (see $logfile)" >&2
  if [[ -f "$logfile" ]]; then
    echo "--- tail -n 30 $logfile ---" >&2
    tail -n 30 "$logfile" >&2
  fi
  exit 1
}

read_pbxproj_setting() {
  local key="$1"
  sed -nE "s/^[[:space:]]*${key} = ([^;]+);/\1/p" "$ROOT/Maccy.xcodeproj/project.pbxproj" | head -n 1
}

run_doctor() {
  local ok=0
  for cmd in xcodebuild swift codesign /usr/libexec/PlistBuddy; do
    if command -v "$cmd" >/dev/null 2>&1 || [[ -x "$cmd" ]]; then
      echo "[OK] tool: $cmd"
    else
      echo "[FAIL] missing tool: $cmd" >&2
      ok=1
    fi
  done
  for path in "$ROOT/Maccy.xcodeproj" "$ROOT/scripts/build-migemo-app.sh" "$ROOT/Maccy/Info.plist"; do
    if [[ -e "$path" ]]; then
      echo "[OK] path: ${path#"$ROOT/"}"
    else
      echo "[FAIL] missing path: $path" >&2
      ok=1
    fi
  done
  echo "[INFO] $(DEVELOPER_DIR="$DEVELOPER_DIR" xcodebuild -version | tr '\n' ' ')"
  echo "[INFO] $(swift --version | head -n 1)"
  exit "$ok"
}

run_cleanup() {
  rm -rf /tmp/MaccyMigemoVerifyTmp.*
  echo "[OK] cleaned temporary verification directories (preserved $EVIDENCE_BASE)"
}

run_unit() {
  local logfile="$1"
  cd "$ROOT"
  if ! DEVELOPER_DIR="$DEVELOPER_DIR" xcodebuild test \
    -project Maccy.xcodeproj \
    -scheme Maccy \
    -configuration "$CONFIGURATION" \
    -destination "platform=macOS" \
    -only-testing:MaccyTests \
    -derivedDataPath "$DERIVED_DATA" \
    -clonedSourcePackagesDirPath "$SOURCE_PACKAGES" \
    "MACCY_BUNDLE_ID=$MACCY_BUNDLE_ID" \
    CODE_SIGNING_ALLOWED=YES \
    CODE_SIGN_STYLE=Manual \
    CODE_SIGN_IDENTITY="-" \
    DEVELOPMENT_TEAM="" >"$logfile" 2>&1; then
    fail_with_tail "unit (MaccyTests)" "$logfile"
  fi
  local summary
  summary="$(grep -E 'Test run with [0-9]+ tests' "$logfile" | tail -n 1 || echo "TEST SUCCEEDED")"
  echo "[PASS] unit: $summary ($logfile)"
}

run_bundle() {
  local logfile="$1"
  local plist_out="$2"
  local app="$DERIVED_DATA/Build/Products/$CONFIGURATION/Maccy.app"
  local expected_marketing expected_build expected_uttype expected_feed
  expected_marketing="$(read_pbxproj_setting MARKETING_VERSION)"
  expected_build="$(read_pbxproj_setting CURRENT_PROJECT_VERSION)"
  expected_uttype="${MACCY_BUNDLE_ID}.pin-reorder"
  expected_feed="https://raw.githubusercontent.com/matoi/Maccy/feature/migemo-search/appcast.xml"

  cd "$ROOT"
  if ! MACCY_INSTALL_APP="" \
    MACCY_BUNDLE_ID="$MACCY_BUNDLE_ID" \
    CODESIGN_IDENTITY="-" \
    DEVELOPMENT_TEAM="" \
    CONFIGURATION="$CONFIGURATION" \
    DERIVED_DATA="$DERIVED_DATA" \
    SOURCE_PACKAGES="$SOURCE_PACKAGES" \
    DEVELOPER_DIR="$DEVELOPER_DIR" \
    "$ROOT/scripts/build-migemo-app.sh" >"$logfile" 2>&1; then
    fail_with_tail "bundle build" "$logfile"
  fi

  local plist="$app/Contents/Info.plist"
  {
    echo "CFBundleIdentifier=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$plist")"
    echo "CFBundleShortVersionString=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$plist")"
    echo "CFBundleVersion=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$plist")"
    echo "SUFeedURL=$(/usr/libexec/PlistBuddy -c 'Print :SUFeedURL' "$plist")"
    echo "UTTypeIdentifier=$(/usr/libexec/PlistBuddy -c 'Print :UTExportedTypeDeclarations:0:UTTypeIdentifier' "$plist")"
  } >"$plist_out"

  local actual_id actual_marketing actual_build actual_feed actual_uttype
  actual_id="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$plist")"
  actual_marketing="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$plist")"
  actual_build="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$plist")"
  actual_feed="$(/usr/libexec/PlistBuddy -c 'Print :SUFeedURL' "$plist")"
  actual_uttype="$(/usr/libexec/PlistBuddy -c 'Print :UTExportedTypeDeclarations:0:UTTypeIdentifier' "$plist")"

  (
    [[ "$actual_id" == "$MACCY_BUNDLE_ID" ]] || { echo "CFBundleIdentifier mismatch: $actual_id != $MACCY_BUNDLE_ID"; exit 1; }
    [[ "$actual_marketing" == "$expected_marketing" ]] || { echo "CFBundleShortVersionString mismatch: $actual_marketing != $expected_marketing"; exit 1; }
    [[ "$actual_build" == "$expected_build" ]] || { echo "CFBundleVersion mismatch: $actual_build != $expected_build"; exit 1; }
    [[ "$actual_feed" == "$expected_feed" ]] || { echo "SUFeedURL mismatch: $actual_feed != $expected_feed"; exit 1; }
    [[ "$actual_uttype" == "$expected_uttype" ]] || { echo "UTTypeIdentifier mismatch: $actual_uttype != $expected_uttype"; exit 1; }

    for rel in \
      "Contents/Frameworks/libmigemo.dylib" \
      "Contents/Resources/cmigemo/tables/roma2hira.dat" \
      "Contents/Resources/cmigemo/tables/hira2kata.dat" \
      "Contents/Resources/cmigemo/tables/han2zen.dat" \
      "Contents/Resources/cmigemo/tables/zen2han.dat" \
      "Contents/Resources/ThirdPartyLicenses/C-Migemo/LICENSE_MIT.txt"; do
      [[ -f "$app/$rel" ]] || { echo "Missing bundled file: $rel"; exit 1; }
    done

    codesign --verify --deep --strict "$app"
  ) >>"$logfile" 2>&1 || fail_with_tail "bundle verification" "$logfile"

  echo "[PASS] bundle: $actual_id $actual_marketing ($actual_build), UTType=$actual_uttype, codesign OK ($plist_out)"
}

run_migemo_dylib() {
  local logfile="$1"
  local app="$DERIVED_DATA/Build/Products/$CONFIGURATION/Maccy.app"
  local dylib="$app/Contents/Frameworks/libmigemo.dylib"
  local tables="$app/Contents/Resources/cmigemo/tables"

  if [[ ! -f "$dylib" || ! -d "$tables" ]]; then
    run_bundle "${logfile%.log}-autobuild.log" "${logfile%.log}-autobuild-plist.txt"
  fi

  local tmpdir
  tmpdir="$(mktemp -d /tmp/MaccyMigemoVerifyTmp.XXXXXX)"
  trap 'rm -rf "$tmpdir"' RETURN
  cp "$tables"/*.dat "$tmpdir/"
  printf 'にほん\t日本\t二本\nとうきょう\t東京\n' >"$tmpdir/migemo-dict"

  if ! MIGEMO_DYLIB="$dylib" MIGEMO_DICT="$tmpdir/migemo-dict" swift -e '
import Darwin
import Foundation

typealias MigemoOpen = @convention(c) (UnsafePointer<CChar>?) -> OpaquePointer?
typealias MigemoClose = @convention(c) (OpaquePointer?) -> Void
typealias MigemoQuery = @convention(c) (OpaquePointer?, UnsafePointer<UInt8>?) -> UnsafeMutablePointer<UInt8>?
typealias MigemoRelease = @convention(c) (OpaquePointer?, UnsafeMutablePointer<UInt8>?) -> Void
typealias MigemoIsEnable = @convention(c) (OpaquePointer?) -> Int32

let env = ProcessInfo.processInfo.environment
guard let dylib = env["MIGEMO_DYLIB"], let dict = env["MIGEMO_DICT"] else {
  fputs("Missing env\n", stderr); exit(1)
}
guard let handle = dlopen(dylib, RTLD_LOCAL | RTLD_NOW) else {
  fputs("dlopen failed: \(String(cString: dlerror()))\n", stderr); exit(1)
}
defer { dlclose(handle) }
func sym<T>(_ name: String, as type: T.Type) -> T {
  guard let p = dlsym(handle, name) else { fputs("missing symbol \(name)\n", stderr); exit(1) }
  return unsafeBitCast(p, to: type)
}
let mOpen = sym("migemo_open", as: MigemoOpen.self)
let mClose = sym("migemo_close", as: MigemoClose.self)
let mQuery = sym("migemo_query", as: MigemoQuery.self)
let mRelease = sym("migemo_release", as: MigemoRelease.self)
let mIsEnable = sym("migemo_is_enable", as: MigemoIsEnable.self)

guard let obj = dict.withCString({ mOpen($0) }), mIsEnable(obj) != 0 else {
  fputs("migemo_open failed\n", stderr); exit(1)
}
defer { mClose(obj) }
var bytes = Array("nihon".utf8) + [0]
guard let ptr = bytes.withUnsafeBufferPointer({ mQuery(obj, $0.baseAddress) }) else {
  fputs("migemo_query returned nil\n", stderr); exit(1)
}
defer { mRelease(obj, ptr) }
let pattern = String(cString: ptr)
let regex = try NSRegularExpression(pattern: pattern, options: [.caseInsensitive])
let sample = "日本の天気"
let full = NSRange(sample.startIndex..<sample.endIndex, in: sample)
guard let m = regex.firstMatch(in: sample, range: full), m.range.length > 0 else {
  fputs("Pattern \(pattern) did not match \(sample)\n", stderr); exit(1)
}
print("pattern=\(pattern) matched=\(sample)")
' >"$logfile" 2>&1; then
    fail_with_tail "migemo-dylib" "$logfile"
  fi

  echo "[PASS] migemo-dylib: $(cat "$logfile") ($logfile)"
}

case "$MODE" in
  doctor)
    run_doctor
    ;;
  cleanup)
    run_cleanup
    ;;
  gate-only)
    tmp_gate_log="$(mktemp /tmp/MaccyMigemoGate.XXXXXX.log)"
    trap 'rm -f "$tmp_gate_log"' EXIT
    run_unit "$tmp_gate_log"
    ;;
  feature)
    run_dir="$EVIDENCE_BASE/$(date +%Y%m%d-%H%M%S)"
    mkdir -p "$run_dir"
    case "$FEATURE" in
      unit)
        run_unit "$run_dir/unit.log"
        ;;
      bundle)
        run_bundle "$run_dir/bundle.log" "$run_dir/bundle-plist.txt"
        ;;
      migemo-dylib)
        run_migemo_dylib "$run_dir/migemo-dylib.log"
        ;;
      all)
        run_unit "$run_dir/unit.log"
        run_bundle "$run_dir/bundle.log" "$run_dir/bundle-plist.txt"
        run_migemo_dylib "$run_dir/migemo-dylib.log"
        ;;
      *)
        echo "Unknown feature: $FEATURE" >&2
        usage >&2
        exit 2
        ;;
    esac
    echo "[EVIDENCE] $run_dir"
    ;;
esac
