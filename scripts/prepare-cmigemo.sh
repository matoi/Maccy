#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CMIGEMO_REVISION="${CMIGEMO_REVISION:-e0f6145f61e0b7058c3006f344e58571d9fdd83a}"
CMIGEMO_SOURCE="${CMIGEMO_SOURCE:-}"
OUTPUT="${CMIGEMO_OUTPUT:-$ROOT/.build/cmigemo}"
SOURCE_CACHE="$ROOT/.build/cmigemo-source/$CMIGEMO_REVISION"
ARCHS="${CMIGEMO_ARCHS:-$(uname -m)}"
MACOSX_DEPLOYMENT_TARGET="${MACOSX_DEPLOYMENT_TARGET:-14.0}"
TABLES=(roma2hira.dat hira2kata.dat han2zen.dat zen2han.dat)
SOURCES=(charset.c filename.c migemo.c mnode.c romaji.c rxgen.c wordbuf.c wordlist.c)

if [[ -z "$CMIGEMO_SOURCE" ]]; then
  if [[ ! -f "$SOURCE_CACHE/src/migemo.c" ]]; then
    archive="$ROOT/.build/cmigemo-source/$CMIGEMO_REVISION.tar.gz"
    mkdir -p "$(dirname "$SOURCE_CACHE")"
    curl --fail --location \
      "https://github.com/koron/cmigemo/archive/$CMIGEMO_REVISION.tar.gz" \
      --output "$archive"
    rm -rf "$SOURCE_CACHE"
    mkdir -p "$SOURCE_CACHE"
    tar -xzf "$archive" --strip-components=1 -C "$SOURCE_CACHE"
  fi
  CMIGEMO_SOURCE="$SOURCE_CACHE"
fi

if [[ ! -f "$CMIGEMO_SOURCE/src/migemo.c" || ! -f "$CMIGEMO_SOURCE/doc/LICENSE_MIT.txt" ]]; then
  echo "Invalid C/Migemo source: $CMIGEMO_SOURCE" >&2
  exit 1
fi

DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
export DEVELOPER_DIR
SDKROOT="$(xcrun --sdk macosx --show-sdk-path)"
BUILD="$ROOT/.build/cmigemo-build"
rm -rf "$BUILD" "$OUTPUT"
mkdir -p "$BUILD" "$OUTPUT/lib" "$OUTPUT/share/migemo/tables" "$OUTPUT/share/licenses/C-Migemo"

libraries=()
for arch in $ARCHS; do
  arch_build="$BUILD/$arch"
  mkdir -p "$arch_build"
  objects=()
  for source in "${SOURCES[@]}"; do
    object="$arch_build/${source%.c}.o"
    xcrun clang -arch "$arch" -isysroot "$SDKROOT" \
      -mmacosx-version-min="$MACOSX_DEPLOYMENT_TARGET" -O2 -DNDEBUG -fPIC \
      -Wno-pointer-sign -I"$CMIGEMO_SOURCE/src" \
      -c "$CMIGEMO_SOURCE/src/$source" -o "$object"
    objects+=("$object")
  done
  library="$arch_build/libmigemo.dylib"
  xcrun clang -dynamiclib -arch "$arch" -isysroot "$SDKROOT" \
    -mmacosx-version-min="$MACOSX_DEPLOYMENT_TARGET" \
    -install_name @rpath/libmigemo.dylib \
    -current_version 1.3.0 -compatibility_version 1.0.0 \
    -o "$library" "${objects[@]}"
  libraries+=("$library")
done

if [[ ${#libraries[@]} -eq 1 ]]; then
  ditto "${libraries[0]}" "$OUTPUT/lib/libmigemo.dylib"
else
  lipo -create "${libraries[@]}" -output "$OUTPUT/lib/libmigemo.dylib"
fi

for table in "${TABLES[@]}"; do
  iconv -f CP932 -t UTF-8 "$CMIGEMO_SOURCE/dict/$table" > "$OUTPUT/share/migemo/tables/$table"
done
ditto "$CMIGEMO_SOURCE/doc/LICENSE_MIT.txt" "$OUTPUT/share/licenses/C-Migemo/LICENSE_MIT.txt"

cat > "$OUTPUT/SOURCE.txt" <<EOF
C/Migemo: https://github.com/koron/cmigemo
Revision: $CMIGEMO_REVISION
Architectures: $ARCHS
macOS deployment target: $MACOSX_DEPLOYMENT_TARGET
EOF

echo "$OUTPUT"
