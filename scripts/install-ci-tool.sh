#!/usr/bin/env bash
# Download one release asset, verify its sha256, and install the named binary.
#
# Usage:
#   scripts/install-ci-tool.sh <url> <sha256> <binary> <dest-dir>
#
# For CI, in place of piping an install script into a shell. Accepts .tar.gz,
# .tar.xz, .zip, or a bare binary. To bump a tool, change its version and take
# the sha256 digest GitHub lists for the release asset.
set -euo pipefail

[ $# -eq 4 ] || {
  echo "usage: $0 <url> <sha256> <binary> <dest-dir>" >&2
  exit 2
}
url="$1" want="$2" binary="$3" dest="$4"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
asset="$work/asset"
mkdir "$work/out"

curl -fsSL --retry 3 -o "$asset" "$url"

got="$(openssl dgst -sha256 -r "$asset" | cut -d' ' -f1)"
if [ "$got" != "$want" ]; then
  echo "!! sha256 mismatch for $url" >&2
  echo "   expected: $want" >&2
  echo "   got:      $got" >&2
  exit 1
fi

case "$url" in
*.tar.gz) tar -xzf "$asset" -C "$work/out" ;;
*.tar.xz) tar -xJf "$asset" -C "$work/out" ;;
*.zip) unzip -q "$asset" -d "$work/out" ;;
*) cp "$asset" "$work/out/$binary" ;;
esac

found="$(find "$work/out" -type f -name "$binary")"
[ -f "$found" ] || {
  echo "!! expected exactly one file named $binary in $url" >&2
  exit 1
}
mkdir -p "$dest"
install -m 0755 "$found" "$dest/$binary"
echo ">> installed $binary (sha256 verified)"
