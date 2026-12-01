#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'

# derive-catalog.sh -- write DIR/c/index.json from the root documents under DIR/p.
#
# Usage: scripts/derive-catalog.sh DIR     (DIR holds config.json and p/)
#
# The catalog is derived data: an announce writes only p/<repo>.json, so a committed c/index.json lags every root.
# Runs `ocx index regenerate` of the build pinned in scripts/ocx-sign.pin, on a scratch OCX_HOME.
#
# Environment:
#   SIGN_REGISTRY     registry the index serves (default e2e.ocx.sh)
#   DERIVE_OCX        an ocx executable to use instead of the pinned build (local runs)
#   OCX_SIGN_PIN_FILE pin file (default scripts/ocx-sign.pin)

[[ $# -eq 1 && -f "$1/config.json" && -d "$1/p" ]] || { echo "usage: derive-catalog.sh DIR (DIR holds config.json and p/)" >&2; exit 2; }
dir=$1
registry=${SIGN_REGISTRY:-e2e.ocx.sh}

if [[ -n "${DERIVE_OCX:-}" ]]; then
  ocx_bin=$DERIVE_OCX
else
  pin_file=${OCX_SIGN_PIN_FILE:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/ocx-sign.pin}
  pin=$(grep -v -e '^[[:space:]]*#' -e '^[[:space:]]*$' "$pin_file" | head -n1 || true)
  [[ "$pin" =~ ^ghcr\.io/ocx-sh/dev/cli@sha256:[0-9a-f]{64}$ ]] || { echo "derive-catalog.sh: $pin_file holds no usable pin (got '${pin:-<empty>}')" >&2; exit 1; }
  ocx_bin=$(ocx package exec "$pin" -- sh -c 'command -v ocx')
fi

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
tree="$scratch/home/index/$registry"
mkdir -p "$tree"
cp -r "$dir/config.json" "$dir/p" "$tree/"
printf '[registries."%s"]\nindex = "https://ocx-sh.github.io/e2e-index"\n' "$registry" >"$scratch/config.toml"

OCX_HOME="$scratch/home" OCX_CONFIG="$scratch/config.toml" "$ocx_bin" --offline index regenerate "$registry"
mkdir -p "$dir/c"
cp -f "$tree/c/index.json" "$dir/c/index.json"
