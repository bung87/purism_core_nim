#!/bin/sh
# Regenerate the vendored PurismCoreBundle.h from an upstream checkout.
# Usage: scripts/update-bundle.sh [/path/to/PurismCore] [ref]
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
src_dir=${1:-}
ref=${2:-v1.1.0}
tmpdir=""

cleanup() {
  if [ -n "$tmpdir" ]; then rm -rf "$tmpdir"; fi
}
trap cleanup EXIT INT TERM

if [ -z "$src_dir" ]; then
  tmpdir=$(mktemp -d)
  git clone --depth 1 --branch "$ref" \
    https://github.com/SakuraMotion/PurismCore "$tmpdir/PurismCore"
  src_dir="$tmpdir/PurismCore"
fi

(
  cd "$src_dir"
  ./scripts/bundle.sh > "$root/src/purismcore/wrapper/PurismCoreBundle.h"
  cp LICENSE "$root/src/purismcore/wrapper/LICENSE"
)
c_file="$root/src/purismcore/wrapper/purismcore.c"
sed "s/#define PSM_GIT_HASH \"[^\"]*\"/#define PSM_GIT_HASH \"$ref\"/" "$c_file" > "$c_file.tmp"
mv "$c_file.tmp" "$c_file"
echo "Updated PurismCoreBundle.h from $src_dir ($ref)"
