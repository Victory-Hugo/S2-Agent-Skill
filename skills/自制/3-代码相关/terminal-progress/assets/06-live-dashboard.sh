#!/usr/bin/env bash
set -euo pipefail
HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$HERE/progress-lib.sh"
# Demo dashboard: all counts/throughput/timing come from the demo loop itself.
# Integrate with real MCMC log readers for ESS/R-hat etc.; do not invent metrics.
progress_init
trap progress_done EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap progress_resize WINCH
TOTAL=80 PER_BATCH=1000
render() {
    local done=$1
    progress_stats "$((done * PER_BATCH))" "$((TOTAL * PER_BATCH))"
    progress_row Overall "$done" "$TOTAL"
    progress_frame \
        'Live iteration monitor (demo)' \
        "$PROGRESS_ROW" \
        "Iterations: $((done * PER_BATCH)) / $((TOTAL * PER_BATCH))" \
        "Throughput: $PROGRESS_RATE iterations/s" \
        "Elapsed: $PROGRESS_ELAPSED  ETA: $PROGRESS_ETA" \
        "Completed batches: $done / $TOTAL"
}
render 0
for ((i = 1; i <= TOTAL; i++)); do
    # PER_BATCH actual synthetic arithmetic iterations; checksum not displayed.
    checksum=0
    for ((j = 0; j < PER_BATCH; j++)); do checksum=$((checksum + j)); done
    sleep "${PROGRESS_DELAY:-0.045}"
    if ((i == TOTAL)) || progress_due || ((!PROGRESS_TTY && i % 20 == 0)); then render "$i"; fi
done
