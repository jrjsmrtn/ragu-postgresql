#!/usr/bin/env bash
# Check that the OCI base-image labels match the image in FROM.
#
# Usage:
#   test/check-base-label.sh [Dockerfile]
#
# org.opencontainers.image.base.{name,digest} are literal text, so bumping FROM
# does not update them. v0.3.2 shipped with the previous base's digest.
set -euo pipefail

FILE="${1:-Dockerfile}"

from="$(sed -nE 's/^FROM +([^ ]+).*/\1/p' "$FILE")"
name="$(sed -nE 's/.*image\.base\.name="([^"]*)".*/\1/p' "$FILE")"
digest="$(sed -nE 's/.*image\.base\.digest="([^"]*)".*/\1/p' "$FILE")"

if [[ ! "$from" =~ ^[^[:space:]@]+@sha256:[0-9a-f]{64}$ ]]; then
  echo "!! expected one digest-pinned FROM in $FILE, found: ${from:-none}" >&2
  exit 1
fi

label="${name}@${digest}"
if [ "$label" != "docker.io/$from" ]; then
  echo "!! base-image labels do not match FROM in $FILE" >&2
  echo "   FROM:   docker.io/$from" >&2
  echo "   labels: $label" >&2
  exit 1
fi
echo ">> OK — base-image labels match FROM"
