#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'

# derive-catalog.sh -- write DIR/c/index.json from the root documents under DIR/p.
#
# Usage: scripts/derive-catalog.sh DIR     (DIR holds config.json and p/)
#
# The catalog is derived data: an announce writes only p/<repo>.json, so a committed c/index.json lags every root.
# Runs `ocx index regenerate` of the ocx build in DERIVE_OCX (the workflow builds the commit in scripts/ocx-sign.pin), on a scratch OCX_HOME.
#
# Environment:
#   SIGN_REGISTRY     registry the index serves (default e2e.ocx.sh)
#   DERIVE_OCX        an ocx executable with `index regenerate` (required)

[[ $# -eq 1 && -f "$1/config.json" && -d "$1/p" ]] || { echo "usage: derive-catalog.sh DIR (DIR holds config.json and p/)" >&2; exit 2; }
dir=$1
registry=${SIGN_REGISTRY:-e2e.ocx.sh}

[[ -n "${DERIVE_OCX:-}" && -x "$DERIVE_OCX" ]] || { echo "derive-catalog.sh: set DERIVE_OCX to an ocx executable that has \`index regenerate\`" >&2; exit 2; }
ocx_bin=$DERIVE_OCX

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
tree="$scratch/home/index/$registry"
mkdir -p "$tree"
cp -r "$dir/config.json" "$dir/p" "$tree/"
printf '[registries."%s"]\nindex = "https://ocx-sh.github.io/e2e-index"\n' "$registry" >"$scratch/config.toml"

OCX_HOME="$scratch/home" OCX_CONFIG="$scratch/config.toml" "$ocx_bin" --offline index regenerate "$registry"
mkdir -p "$dir/c"
cp -f "$tree/c/index.json" "$dir/c/index.json"
