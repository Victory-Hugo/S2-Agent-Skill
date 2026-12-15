#!/usr/bin/env bash
set -euo pipefail
HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$HERE/progress-lib.sh"
# Wrap any command: bash 04-spinner.sh -- command arg ...
# Child stdout/stderr are captured to prevent animation/log collision, then replayed.
# For commands with large or live logs use the persistent approach instead.
progress_init
if [[ ${1:-} == -- ]]; then shift; fi
if (($# == 0)); then set -- sleep "${PROGRESS_SPINNER_SECONDS:-3}"; fi
work=$(mktemp -d); child=''; spinning=0
cleanup() {
    if [[ -n $child ]]; then kill "$child" 2>/dev/null || :; wait "$child" 2>/dev/null || :; fi
    if ((spinning)); then printf '\r\033[2K\033[?7h' >&2; fi
    rm -rf -- "$work"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
# If the command launches its own child processes, its own signal handling is needed.
"$@" >"$work/stdout" 2>"$work/stderr" & child=$!
frames=('|' '/' '-' '\')
if ((PROGRESS_UTF8)); then frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏'); fi
i=0
if ((PROGRESS_TTY)); then spinning=1; else printf 'Running: %s\n' "$*" >&2; fi
while kill -0 "$child" 2>/dev/null; do
    if ((spinning)); then
        progress_stats 0 1
        printf '\r\033[2K\033[?7l%s Running... elapsed %s\033[?7h' "${frames[i % ${#frames[@]}]}" "$PROGRESS_ELAPSED" >&2
    fi
    i=$((i + 1)); sleep "${PROGRESS_DELAY:-0.1}"
done
rc=0; wait "$child" || rc=$?; child=''
if ((spinning)); then printf '\r\033[2K' >&2; spinning=0; fi
cat "$work/stdout"; cat "$work/stderr" >&2
progress_stats 1 1
if ((rc == 0)); then printf 'Completed in %s\n' "$PROGRESS_ELAPSED" >&2
else printf 'Failed (exit %d) after %s\n' "$rc" "$PROGRESS_ELAPSED" >&2; fi
exit "$rc"
