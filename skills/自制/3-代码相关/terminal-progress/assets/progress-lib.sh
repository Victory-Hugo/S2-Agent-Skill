#!/usr/bin/env bash
# Sourceable Bash progress library. Installs no traps and changes no shell options.
# Display goes to stderr. Bash 4+ required; Bash 5 adds millisecond timing.
# Functions return text in PROGRESS_* variables instead of stdout, so callers
# never need $(...) subshells in hot loops. Display functions always return 0
# (except progress_due), so they cannot break `set -e` scripts.

if ((BASH_VERSINFO[0] < 4)); then
    printf 'progress-lib.sh: Bash 4+ required (found %s)\n' "$BASH_VERSION" >&2
    return 1 2>/dev/null || exit 1
fi

# ---------- setup ----------

progress_init() {
    PROGRESS_LAST_DRAW_MS=-1 PROGRESS_LAST_PERCENT=-1
    PROGRESS_LINE_OPEN=0 PROGRESS_LINE='' PROGRESS_FRAME_LINES=0 PROGRESS_FRAME_TEXT=()
    PROGRESS_COLS=80 PROGRESS_COLS_MS=-100000 PROGRESS_WARNED=0
    PROGRESS_TTY=0 PROGRESS_COLOR=0 PROGRESS_UTF8=0
    PROGRESS_INTERVAL_MS=${PROGRESS_INTERVAL_MS:-100}
    [[ $PROGRESS_INTERVAL_MS =~ ^[0-9]+$ ]] || PROGRESS_INTERVAL_MS=100
    if [[ -t 2 && ${TERM:-dumb} != dumb ]]; then
        PROGRESS_TTY=1
        # NO_COLOR disables colour only when set to a non-empty value.
        [[ -n ${NO_COLOR:-} ]] || PROGRESS_COLOR=1
    fi
    local charset=${LC_ALL:-${LC_CTYPE:-${LANG:-}}}
    charset=${charset,,}
    if [[ $charset == *utf-8* || $charset == *utf8* ]]; then
        PROGRESS_UTF8=1
    elif command -v locale >/dev/null 2>&1 && [[ $(locale charmap 2>/dev/null) == UTF-8 ]]; then
        PROGRESS_UTF8=1
    fi
    _progress_now
    PROGRESS_START_MS=$PROGRESS_NOW_MS
    return 0
}

# Call from a WINCH trap (or any time) to re-read terminal width on next draw.
progress_resize() { PROGRESS_COLS_MS=-100000; return 0; }

# ---------- internal helpers ----------

_progress_ready() { [[ -n ${PROGRESS_START_MS:-} ]] || progress_init; }

_progress_warn() {
    if ((!PROGRESS_WARNED)); then printf 'progress-lib: %s\n' "$1" >&2; PROGRESS_WARNED=1; fi
    return 0
}

# Monotonic-enough wall clock in ms -> PROGRESS_NOW_MS. Handles "." or "," decimal marks.
_progress_now() {
    if [[ -n ${EPOCHREALTIME:-} ]]; then
        local t=$EPOCHREALTIME sec frac
        sec=${t%[.,]*} frac=${t#*[.,]}000
        PROGRESS_NOW_MS=$((10#$sec * 1000 + 10#${frac:0:3}))
    else
        PROGRESS_NOW_MS=$((SECONDS * 1000))
    fi
}

# Terminal width -> PROGRESS_COLS. Calls tput at most once per second.
_progress_columns() {
    _progress_now
    ((PROGRESS_NOW_MS - PROGRESS_COLS_MS >= 1000)) || return 0
    local cols=''
    if ((PROGRESS_TTY)) && command -v tput >/dev/null 2>&1; then
        cols=$(tput cols 2>/dev/null) || cols=''
    fi
    [[ $cols =~ ^[1-9][0-9]*$ ]] || cols=${COLUMNS:-80}
    [[ $cols =~ ^[1-9][0-9]*$ ]] || cols=80
    PROGRESS_COLS=$cols PROGRESS_COLS_MS=$PROGRESS_NOW_MS
}

# Approximate display width -> PROGRESS_STRWIDTH. Counts 3-/4-byte UTF-8
# characters (CJK, most emoji) as two columns; no external commands.
_progress_strwidth() {
    local s=$1 chars=${#1}
    local LC_ALL=C
    PROGRESS_STRWIDTH=$((chars + (${#s} - chars) / 2))
}

# n copies of a character -> PROGRESS_REPEAT.
_progress_repeat() {
    printf -v PROGRESS_REPEAT '%*s' "$2" ''
    PROGRESS_REPEAT=${PROGRESS_REPEAT// /"$1"}
}

# Bar width that fits "LABEL [BAR] SUFFIX" in one line -> PROGRESS_BAR_WIDTH (0 = no room).
_progress_bar_width() {
    local lw w=${PROGRESS_WIDTH:-30} max
    _progress_strwidth "$1"; lw=$PROGRESS_STRWIDTH
    _progress_strwidth "$2"
    _progress_columns
    [[ $w =~ ^[1-9][0-9]*$ ]] || w=30
    max=$((PROGRESS_COLS - 1 - lw - PROGRESS_STRWIDTH - 4)) # 2 spaces + 2 brackets
    ((w <= max)) || w=$max
    ((w >= 5)) || w=0
    PROGRESS_BAR_WIDTH=$w
}

# ---------- public helpers ----------

# Seconds -> PROGRESS_DURATION (HH:MM:SS).
progress_duration() {
    local s=$1
    printf -v PROGRESS_DURATION '%02d:%02d:%02d' "$((s / 3600))" "$((s / 60 % 60))" "$((s % 60))"
}

# Real statistics for CURRENT of TOTAL since progress_init. Sets
# PROGRESS_PERCENT, PROGRESS_RATE (per second, 1 decimal or --),
# PROGRESS_ELAPSED_MS, PROGRESS_ELAPSED and PROGRESS_ETA (HH:MM:SS or --).
progress_stats() {
    _progress_ready
    local current=$1 total=$2 el r10 remaining scale=1000 q r
    _progress_now
    el=$((PROGRESS_NOW_MS - PROGRESS_START_MS))
    ((el >= 0)) || el=0
    PROGRESS_ELAPSED_MS=$el
    progress_duration "$((el / 1000))"; PROGRESS_ELAPSED=$PROGRESS_DURATION
    PROGRESS_PERCENT=100
    ((total == 0)) || PROGRESS_PERCENT=$((100 * current / total))
    PROGRESS_RATE='--' PROGRESS_ETA='--'
    ((current < total)) || PROGRESS_ETA=00:00:00
    if ((current > 0 && el >= 100)); then
        r10=$((current * 10000 / el))
        printf -v PROGRESS_RATE '%d.%d' "$((r10 / 10))" "$((r10 % 10))"
        if ((current < total)); then
            remaining=$((total - current))
            # Switch to seconds after ~17 min to keep 64-bit arithmetic safe for byte counts.
            if ((el > 1000000)); then el=$((el / 1000)) scale=1; fi
            q=$((remaining / current)) r=$((remaining % current))
            progress_duration "$(((q * el + r * el / current) / scale))"
            PROGRESS_ETA=$PROGRESS_DURATION
        fi
    fi
    return 0
}

# Bar only -> PROGRESS_BAR. STYLE: parallel ascii tqdm unicode dots squares rich.
progress_bar() {
    _progress_ready
    local style=$1 current=$2 total=$3 width=$4
    local full blank left='' right='' extra='' filled empty part
    ((total > 0)) || { current=1; total=1; }
    ((current >= 0)) || current=0
    ((current <= total)) || current=$total
    ((width > 0)) || width=1
    ((PROGRESS_UTF8)) || style=ascii
    case $style in
        parallel) full='█' blank='░' left='[' right=']' ;;
        tqdm) full='█' blank=' ' left='|' right='|' ;;
        unicode) full='▓' blank='▒' ;;
        dots) full='●' blank='○' ;;
        squares) full='■' blank='□' ;;
        rich) full='━' blank='━'; ((PROGRESS_COLOR)) || blank='─' ;;
        *) style=ascii full='=' blank=' ' left='[' right=']' ;;
    esac
    filled=$((current * width / total)) empty=$((width - current * width / total))
    if [[ $style == tqdm ]] && ((empty > 0)); then
        local -a fractions=('' '▏' '▎' '▍' '▌' '▋' '▊' '▉')
        part=$((current * width * 8 / total % 8))
        if ((part > 0)); then extra=${fractions[part]} empty=$((empty - 1)); fi
    elif [[ $style == ascii ]] && ((current > 0 && empty > 0)); then
        extra='>' empty=$((empty - 1))
    fi
    _progress_repeat "$full" "$filled"; local a=$PROGRESS_REPEAT
    _progress_repeat "$blank" "$empty"; local b=$PROGRESS_REPEAT
    if [[ $style == rich ]] && ((PROGRESS_COLOR)); then
        local blue='\033[38;5;39m' # 256-colour fallback close to #28a5fd
        [[ ${COLORTERM:-} == truecolor || ${COLORTERM:-} == 24bit ]] && blue='\033[38;2;40;165;253m'
        printf -v PROGRESS_BAR "${blue}%s\033[90m%s\033[0m" "$a" "$b"
    else
        PROGRESS_BAR="$left$a$extra$b$right"
    fi
}

# ---------- single-line progress ----------

# progress_update STYLE CURRENT TOTAL [LABEL] [UNIT] [EXTRA]
# EXTRA is appended verbatim, e.g. "ok 95 fail 3 skip 2". Throttled to
# PROGRESS_INTERVAL_MS on a TTY, 10 % steps otherwise; the final state is always drawn.
progress_update() {
    _progress_ready
    local style=$1 current=$2 total=$3 label=${4:-Processing} unit=${5:-task} extra=${6:-}
    local final=0 percent=100 info line
    if [[ ! $current =~ ^[0-9]+$ || ! $total =~ ^[0-9]+$ ]]; then
        _progress_warn "progress_update: ignoring non-integer progress '$current/$total'"
        return 0
    fi
    current=$((10#$current)) total=$((10#$total))
    ((current <= total)) || current=$total
    ((current < total)) || final=1
    ((total == 0)) || percent=$((100 * current / total))
    if ((PROGRESS_TTY)); then
        _progress_now
        if ((!final && PROGRESS_LAST_DRAW_MS >= 0 &&
            PROGRESS_NOW_MS - PROGRESS_LAST_DRAW_MS < PROGRESS_INTERVAL_MS)); then
            return 0
        fi
        PROGRESS_LAST_DRAW_MS=$PROGRESS_NOW_MS
    else
        if ((!final && PROGRESS_LAST_PERCENT >= 0 && percent / 10 <= PROGRESS_LAST_PERCENT / 10)); then
            return 0
        fi
        PROGRESS_LAST_PERCENT=$percent
    fi
    progress_stats "$current" "$total"
    printf -v info '%3d%% %d/%d %s %s/s elapsed %s ETA %s' "$percent" "$current" "$total" \
        "$PROGRESS_RATE" "$unit" "$PROGRESS_ELAPSED" "$PROGRESS_ETA"
    [[ -z $extra ]] || info+=" $extra"
    if ((!PROGRESS_TTY)); then
        printf '%s: %s\n' "$label" "$info" >&2
        ((!final)) || PROGRESS_LAST_PERCENT=-1
        return 0
    fi
    _progress_bar_width "$label" "$info"
    if ((PROGRESS_BAR_WIDTH)); then
        progress_bar "$style" "$current" "$total" "$PROGRESS_BAR_WIDTH"
        line="$label $PROGRESS_BAR $info"
    else
        _progress_strwidth "$info"
        if ((PROGRESS_STRWIDTH < PROGRESS_COLS)); then line=$info; else printf -v line '%3d%% %d/%d' "$percent" "$current" "$total"; fi
    fi
    # Autowrap off while drawing: an over-wide line is clipped instead of wrapping.
    printf '\r\033[2K\033[?7l%s\033[?7h' "$line" >&2
    if ((final)); then
        printf '\n' >&2
        PROGRESS_LINE_OPEN=0 PROGRESS_LAST_DRAW_MS=-1
    else
        PROGRESS_LINE_OPEN=1 PROGRESS_LINE=$line
    fi
    return 0
}

# Print a log message without corrupting an active progress line or frame.
progress_log() {
    _progress_ready
    local msg="$*"
    if ((!PROGRESS_TTY)); then
        printf '%s\n' "$msg" >&2
    elif ((PROGRESS_FRAME_LINES > 0)); then
        local -a lines=("${PROGRESS_FRAME_TEXT[@]}")
        printf '\033[%dA\r\033[J%s\n' "$PROGRESS_FRAME_LINES" "$msg" >&2
        PROGRESS_FRAME_LINES=0
        progress_frame "${lines[@]}"
    elif ((PROGRESS_LINE_OPEN)); then
        printf '\r\033[2K%s\n\033[?7l%s\033[?7h' "$msg" "$PROGRESS_LINE" >&2
    else
        printf '%s\n' "$msg" >&2
    fi
    return 0
}

# Finish the display: end an open progress line (or erase it with --clear) and
# reset terminal attributes. Safe to call repeatedly; call it from your EXIT trap.
progress_done() {
    [[ -n ${PROGRESS_START_MS:-} ]] || return 0
    if ((PROGRESS_TTY)); then
        if ((PROGRESS_LINE_OPEN)); then
            if [[ ${1:-} == --clear ]]; then printf '\r\033[2K' >&2; else printf '\n' >&2; fi
        fi
        printf '\033[?7h\033[0m' >&2
    fi
    PROGRESS_LINE_OPEN=0 PROGRESS_FRAME_LINES=0 PROGRESS_LAST_DRAW_MS=-1 PROGRESS_LAST_PERCENT=-1
    return 0
}

# ---------- multi-line displays ----------

# One row for a multi-line display -> PROGRESS_ROW.
# progress_row LABEL CURRENT TOTAL [STYLE] [EXTRA]
progress_row() {
    _progress_ready
    local label=$1 current=$2 total=$3 style=${4:-rich} extra=${5:-} pct=100 suffix
    ((total == 0)) || pct=$((current * 100 / total))
    printf -v suffix '%3d%% %d/%d' "$pct" "$current" "$total"
    [[ -z $extra ]] || suffix+=" $extra"
    _progress_bar_width "$label" "$suffix"
    if ((PROGRESS_BAR_WIDTH)); then
        progress_bar "$style" "$current" "$total" "$PROGRESS_BAR_WIDTH"
        PROGRESS_ROW="$label $PROGRESS_BAR $suffix"
    else
        PROGRESS_ROW="$label $suffix"
    fi
}

# True (0) when a TTY redraw is due under PROGRESS_INTERVAL_MS; always false
# when not a TTY. Force the final redraw yourself: if ((done)) || progress_due; then ...
progress_due() {
    _progress_ready
    ((PROGRESS_TTY)) || return 1
    ((PROGRESS_LAST_DRAW_MS >= 0)) || return 0
    _progress_now
    ((PROGRESS_NOW_MS - PROGRESS_LAST_DRAW_MS >= PROGRESS_INTERVAL_MS))
}

# Repaint a block of lines in place (no alternate screen). Lines wider than the
# terminal are clipped, so the cursor-up count stays correct. In redirected
# output every call prints the lines once: call it only for milestones there.
progress_frame() {
    _progress_ready
    if ((!PROGRESS_TTY)); then
        (($# == 0)) || printf '%s\n' "$@" >&2
        return 0
    fi
    local buf='' line
    ((PROGRESS_FRAME_LINES == 0)) || printf -v buf '\033[%dA' "$PROGRESS_FRAME_LINES"
    buf+=$'\033[?7l'
    for line in "$@"; do buf+=$'\r\033[2K'"$line"$'\n'; done
    buf+=$'\033[J\033[?7h' # clear leftovers if the frame shrank
    printf '%s' "$buf" >&2
    PROGRESS_FRAME_LINES=$# PROGRESS_FRAME_TEXT=("$@")
    _progress_now
    PROGRESS_LAST_DRAW_MS=$PROGRESS_NOW_MS
    return 0
}
