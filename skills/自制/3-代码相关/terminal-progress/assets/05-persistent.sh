#!/usr/bin/env bash
set -euo pipefail
HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$HERE/progress-lib.sh"
# Reserve the bottom line using the ANSI scrolling region; logs scroll above it.
# Without a usable terminal it falls back to progress_log + progress_update.
# In production route all logs through the parent; do not mix uncontrolled TUI writers.
progress_init
ACTIVE=0; ROWS=0; RESIZE=0
restore() {
    if ((ACTIVE)); then
        printf '\033[r\033[%d;1H\033[2K\033[?25h' "$ROWS" >&2
        ACTIVE=0
    fi
    progress_done
}
setup() {
    local n=0
    if ((PROGRESS_TTY)) && command -v tput >/dev/null 2>&1; then
        n=$(tput lines 2>/dev/null) || n=0
    fi
    [[ $n =~ ^[0-9]+$ ]] || n=0
    if ((n >= 5)); then
        ROWS=$n; ACTIVE=1
        # Start at bottom of log region, leaving scrollback intact where supported.
        printf '\033[?25l\033[1;%dr\033[%d;1H\n' "$((ROWS - 1))" "$((ROWS - 1))" >&2
    fi
    progress_resize
    RESIZE=0
}
trap restore EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'RESIZE=1' WINCH
setup
TOTAL=30
for ((i = 1; i <= TOTAL; i++)); do
    sleep "${PROGRESS_DELAY:-0.1}"
    if ((RESIZE)); then restore; setup; fi
    printf -v msg '[INFO] Processed demo file %02d' "$i"
    if ((ACTIVE)); then
        printf '%s\n' "$msg" >&2
        progress_row Progress "$i" "$TOTAL"
        printf '\0337\033[%d;1H\033[2K\033[?7l%s\033[?7h\0338' "$ROWS" "$PROGRESS_ROW" >&2
    else
        progress_log "$msg"
        progress_update rich "$i" "$TOTAL" Progress file
    fi
done
restore
printf 'Completed: %d/%d files\n' "$TOTAL" "$TOTAL" >&2
