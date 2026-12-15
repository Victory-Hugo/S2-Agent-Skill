#!/usr/bin/env bash
set -euo pipefail
HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$HERE/progress-lib.sh"
# Stages have unequal task counts. Overall progress is task-count weighted.
progress_init
trap progress_done EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap progress_resize WINCH
names=('QC' 'Alignment' 'Variant calling' 'Phylogenetics')
totals=(12 25 35 18); counts=(0 0 0 0)
all=0; finished=0
for n in "${totals[@]}"; do all=$((all + n)); done
render() {
    local i; local -a rows
    progress_row Overall "$finished" "$all"; rows=("$PROGRESS_ROW")
    for ((i = 0; i < 4; i++)); do
        progress_row "  ${names[i]}" "${counts[i]}" "${totals[i]}"; rows+=("$PROGRESS_ROW")
    done
    progress_frame "${rows[@]}"
}
render
for ((stage = 0; stage < 4; stage++)); do
    for ((i = 1; i <= totals[stage]; i++)); do
        sleep "${PROGRESS_DELAY:-0.045}" # replace with real stage task
        counts[stage]=$i; finished=$((finished + 1))
        if ((i == totals[stage])) || progress_due; then render; fi
    done
done
