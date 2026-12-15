#!/usr/bin/env bash
# Run every example in order. PROGRESS_DELAY=0.01 speeds them up.
set -euo pipefail
HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
for example in "$HERE"/[0-9][0-9]-*.sh; do
    printf '\n=== %s ===\n' "${example##*/}" >&2
    bash "$example"
done
