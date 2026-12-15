#!/usr/bin/env bash
# Usage: bash 01-bar-styles.sh [STYLE ...]   (default: every style in turn)
# STYLE: parallel ascii tqdm unicode dots squares rich
# Demo only: replace sleep with real work and update after each finished item.
set -euo pipefail
HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$HERE/progress-lib.sh"
trap progress_done EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
styles=("$@")
((${#styles[@]})) || styles=(parallel ascii tqdm unicode dots squares rich)
TOTAL=100
for style in "${styles[@]}"; do
    progress_init
    progress_update "$style" 0 "$TOTAL" "$style" file
    for ((i = 1; i <= TOTAL; i++)); do
        sleep "${PROGRESS_DELAY:-0.02}"
        progress_update "$style" "$i" "$TOTAL" "$style" file
    done
done
