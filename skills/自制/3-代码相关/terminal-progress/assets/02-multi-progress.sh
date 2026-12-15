#!/usr/bin/env bash
set -euo pipefail
HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$HERE/progress-lib.sh"
# Demo: real background workers report completed synthetic tasks through a FIFO.
# Only the parent draws. In production replace sleep with actual work.
progress_init
work=$(mktemp -d)
pids=()
cleanup() {
    local p
    progress_done
    for p in "${pids[@]}"; do kill "$p" 2>/dev/null || :; done
    for p in "${pids[@]}"; do wait "$p" 2>/dev/null || :; done
    rm -rf -- "$work"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap progress_resize WINCH
mkfifo "$work/events"
# Open FIFO read/write in parent; workers inherit the descriptor.
exec 3<>"$work/events"
counts=(0 0 0 0); totals=(20 28 36 44)
worker() {
    local index=$1 i
    for ((i = 1; i <= totals[index]; i++)); do
        if ! sleep "${PROGRESS_DELAY:-0.09}"; then
            printf '%d fail\n' "$index" >&3; return 1
        fi
        printf '%d %d\n' "$index" "$i" >&3
    done
}
render() {
    local i; local -a rows=('Parallel workers (demo)')
    for ((i = 0; i < 4; i++)); do
        progress_row "Worker $((i + 1))" "${counts[i]}" "${totals[i]}"
        rows+=("$PROGRESS_ROW")
    done
    progress_frame "${rows[@]}"
}
for ((k = 0; k < 4; k++)); do worker "$k" & pids+=("$!"); done
completed=0
render
while ((completed < 4)); do
    if ! read -r -t 2 -u 3 index n; then
        # A worker can exit unexpectedly without reporting its final event.
        for ((k = 0; k < 4; k++)); do
            if ((counts[k] < totals[k])) && ! kill -0 "${pids[k]}" 2>/dev/null; then
                progress_log "Worker $((k + 1)) exited before completion"; exit 1
            fi
        done
        continue
    fi
    if [[ $n == fail ]]; then progress_log "Worker $((index + 1)) failed"; exit 1; fi
    counts[index]=$n
    if ((n == totals[index])); then completed=$((completed + 1)); fi
    if ((completed == 4)) || progress_due; then render; fi
done
for pid in "${pids[@]}"; do wait "$pid"; done
pids=()
exec 3>&-
