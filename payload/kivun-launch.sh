#!/bin/bash
# Kivun Terminal - Bash Launcher (WSL side)
# Handles Konsole profile, colors, RTL/BiDi, title, maximize.
# Called by kivun-terminal.bat with:
#   bash kivun-launch.sh <wsl_path> <claude_prompt> <primary_language> <legacy_arg4> <log_file> <text_dir> [primary_monitor]
#
# primary_monitor format: "X Y W H" (Windows primary-monitor bounds, passed
# in from the Windows launcher via PowerShell). When provided, Konsole is
# sized/positioned to fit that monitor instead of spanning all displays.

WSL_PATH="${1:-~}"
CLAUDE_PROMPT="$2"
PRIMARY_LANG="${3:-hebrew}"
# $4 is a legacy positional arg (was USE_VCXSRV). VcXsrv support was removed;
# it is kept only so $5-$9 below stay at their established positions.
USE_VCXSRV="${4:-false}"
LOG_FILE="${5:-/tmp/kivun-bash-launch.log}"
TEXT_DIR="${6:-rtl}"
PRIMARY_MON="${7:-}"
# v1.2.7: extra Claude flags from config.txt CLAUDE_FLAGS=. Empty by
# default; users edit config.txt to set --continue / --model opus / etc.
# They arrive in the KIVUN_CLAUDE_FLAGS environment variable (through WSLENV),
# because a flag text with quotes in it cannot travel inside a quoted argument.
# $8 carries only the picker's one-time --continue / --resume. Keep the variable
# set: the cold-start retry at the end of this script runs it again from the top.
CLAUDE_FLAGS="${KIVUN_CLAUDE_FLAGS:-} ${8:-}"
STARTUP_CMDS_FILE="${9:-}"

# v1.1.5: read product version from the VERSION file the .bat ships next
# to this script. Single source of truth -- previously the bash log
# header had a hardcoded "v1.0.6" string that drifted four releases out
# of date and caused a user to ask "is this really 1.0.6?". $0 may be
# absolute (when the .bat invokes us with "%INST_WSL%kivun-launch.sh")
# or via PATH; resolve it before reading the sibling VERSION file.
SCRIPT_DIR_FOR_VERSION="$(cd "$(dirname "$0")" 2>/dev/null && pwd || echo /tmp)"
PRODUCT_VERSION="unknown"
if [ -r "$SCRIPT_DIR_FOR_VERSION/VERSION" ]; then
    PRODUCT_VERSION="$(tr -d '\r\n' < "$SCRIPT_DIR_FOR_VERSION/VERSION")"
fi

mkdir -p "$(dirname "$LOG_FILE")" 2>/dev/null

{
    echo "========================================"
    echo "KIVUN BASH LAUNCHER LOG (v$PRODUCT_VERSION)"
    echo "========================================"
    echo "Date: $(date '+%Y-%m-%d %H:%M:%S')"
    echo "User: $USER"
    echo "Working Directory: $(pwd)"
    echo "Log File: $LOG_FILE"
    echo "========================================"
    echo ""
} >> "$LOG_FILE"

log() {
    echo "[$(date '+%H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

log "START - Bash launcher started (Kivun Terminal v$PRODUCT_VERSION)"
log "INFO - Parameters received:"
log "  WSL_PATH=$WSL_PATH"
log "  PRIMARY_LANG=$PRIMARY_LANG"
log "  LOG_FILE=$LOG_FILE"
log "  TEXT_DIR=$TEXT_DIR"

# v1.1.14: defense-in-depth root-user guard. The Windows .bat already
# tries to find a non-root user when WSLg is root-owned, but if some
# upstream WSL/distro change defeats that detection (or someone runs
# this script directly via `wsl --user root -- bash kivun-launch.sh`),
# we still need to refuse cleanly. Claude Code refuses to start with
# --dangerously-skip-permissions when running as root, and the user
# sees a cryptic "Claude exited with code 1" without context.
if [ "${EUID:-$(id -u)}" -eq 0 ]; then
    log "ERROR - Running as root (EUID=0). Claude Code refuses to start as root."
    {
        echo ""
        echo "============================================================"
        echo " ERROR: Kivun launcher is running as root."
        echo "============================================================"
        echo " Claude Code refuses --dangerously-skip-permissions when"
        echo " running as root for security reasons."
        echo ""
        echo " Fix: create a non-root user in Ubuntu and set it as the"
        echo " default. From Windows cmd or PowerShell:"
        echo ""
        echo "   wsl -d Ubuntu --user root -- adduser yourname"
        echo "   wsl -d Ubuntu --user root -- usermod -aG sudo yourname"
        echo "   ubuntu config --default-user yourname"
        echo "   wsl --terminate Ubuntu"
        echo ""
        echo " Then re-launch Kivun Terminal."
        echo "============================================================"
    }
    exit 1
fi

MY_UID="$(id -u)"
# NOTE: we intentionally do NOT kill the user's existing Konsole windows.
# Earlier versions ran `pkill -x -u $MY_UID konsole` here to clear zombie
# windows left by failed launches — but it also closed LIVE sessions, so
# opening a second project silently killed the first. We now keep existing
# windows and, when one is open, add a new TAB to it instead (see the launch
# branch further below). Stale-window confusion is avoided by matching the
# specific WM_CLASS `kivun-terminal` and activating the existing window.

log "INFO - Checking XDG_RUNTIME_DIR for WSLg sockets"
# WSLg puts its Wayland/D-Bus/PulseAudio sockets in /mnt/wslg/runtime-dir.
# That dir is world-writable (777) so any user can use it, even if owned
# by a different UID. Previously we replaced it with /tmp/runtime-$UID
# whenever we weren't the owner, which broke Konsole's display discovery.
# Now we only fall back to /tmp if the WSLg dir is missing OR unwritable.
WSLG_DIR="/mnt/wslg/runtime-dir"
if [ -d "$WSLG_DIR" ] && [ -w "$WSLG_DIR" ] && [ -S "$WSLG_DIR/wayland-0" ]; then
  export XDG_RUNTIME_DIR="$WSLG_DIR"
  # Qt's QStandardPaths rejects XDG_RUNTIME_DIR unless perms are 0700.
  # WSLg ships it as 0777. If we're the owner, tighten it — otherwise
  # Konsole (a Qt app) fails to locate its display/D-Bus sockets and
  # the window never renders visibly.
  if [ -O "$WSLG_DIR" ]; then
    chmod 700 "$WSLG_DIR" 2>/dev/null && log "INFO - Tightened WSLg dir perms to 0700 for Qt"
  fi
  log "SUCCESS - Using WSLg runtime dir: $XDG_RUNTIME_DIR"
else
  export XDG_RUNTIME_DIR="/tmp/runtime-$(id -u)"
  mkdir -p "$XDG_RUNTIME_DIR"
  chmod 700 "$XDG_RUNTIME_DIR"
  log "WARNING - WSLg runtime dir unavailable, using fallback: $XDG_RUNTIME_DIR"
fi

# Konsole is not Windows Terminal. When Kivun is started from a Windows Terminal
# tab, that terminal's markers travel into WSL (its WSLENV lists them). Claude
# Code then reorders right-to-left text itself, Konsole orders it a second time,
# and every Hebrew or Arabic line comes out backwards (seen with 2.1.358).
unset WT_SESSION WT_PROFILE_ID

# Ensure DISPLAY / WAYLAND_DISPLAY are set (they should already be, but
# some shells drop them when the launcher is invoked via 'wsl bash' from
# Windows, where the environment is partially sanitized).
[ -z "$DISPLAY" ] && export DISPLAY=":0"
[ -z "$WAYLAND_DISPLAY" ] && export WAYLAND_DISPLAY="wayland-0"
log "INFO - Display env: DISPLAY=$DISPLAY, WAYLAND_DISPLAY=$WAYLAND_DISPLAY"

# --- Managed per-user D-Bus session bus -----------------------------------
# WSLg does not provide a D-Bus *session* bus, but `konsole --new-tab` needs
# one so a fresh launch can find an already-open Kivun window and add a tab to
# it instead of opening a separate window. dbus-daemon ships with Ubuntu, so we
# run a tiny reusable session bus ourselves and persist its address — every
# launch is a separate `wsl` invocation, so they must rendezvous on a known
# socket. Best-effort: if the bus can't start we just fall back to windows.
KIVUN_BUS_SOCK="$XDG_RUNTIME_DIR/kivun-bus"
KIVUN_BUS_ADDR_FILE="$XDG_RUNTIME_DIR/kivun-dbus-address"
kivun_bus_alive() {
    # $1 = dbus address; succeeds only if it names a live unix socket.
    case "$1" in
        unix:path=*) ;;
        *) return 1 ;;
    esac
    local p="${1#unix:path=}"; p="${p%%,*}"
    [ -S "$p" ]
}
if [ -f "$KIVUN_BUS_ADDR_FILE" ]; then
    DBUS_SESSION_BUS_ADDRESS="$(cat "$KIVUN_BUS_ADDR_FILE" 2>/dev/null)"
fi
if kivun_bus_alive "$DBUS_SESSION_BUS_ADDRESS"; then
    log "INFO - Reusing managed D-Bus session bus: $DBUS_SESSION_BUS_ADDRESS"
elif command -v dbus-daemon >/dev/null 2>&1; then
    rm -f "$KIVUN_BUS_SOCK" 2>/dev/null
    setsid dbus-daemon --session \
        --address="unix:path=$KIVUN_BUS_SOCK" \
        --nofork --nopidfile >/dev/null 2>&1 &
    DBUS_SESSION_BUS_ADDRESS="unix:path=$KIVUN_BUS_SOCK"
    for _ in 1 2 3 4 5 6 7 8 9 10; do
        kivun_bus_alive "$DBUS_SESSION_BUS_ADDRESS" && break
        sleep 0.2
    done
    if kivun_bus_alive "$DBUS_SESSION_BUS_ADDRESS"; then
        echo "$DBUS_SESSION_BUS_ADDRESS" > "$KIVUN_BUS_ADDR_FILE"
        log "INFO - Started managed D-Bus session bus: $DBUS_SESSION_BUS_ADDRESS"
    else
        log "WARNING - Managed D-Bus session bus did not come up; tabs disabled this launch"
        DBUS_SESSION_BUS_ADDRESS=""
    fi
else
    log "WARNING - dbus-daemon not found; cannot share a window (tabs disabled)"
    DBUS_SESSION_BUS_ADDRESS=""
fi
[ -n "$DBUS_SESSION_BUS_ADDRESS" ] && export DBUS_SESSION_BUS_ADDRESS

log "INFO - Setting up keyboard layout for $PRIMARY_LANG"
# Map RESPONSE_LANGUAGE → xkb layout code. Languages without a real
# xkb layout fall back to "il" (Hebrew) — they share RTL semantics and
# most users of those scripts already know Hebrew keyboards.
case "$PRIMARY_LANG" in
  english)     KBD_PRIMARY="us" ;;
  hebrew)      KBD_PRIMARY="il" ;;
  arabic)      KBD_PRIMARY="ara" ;;
  persian)     KBD_PRIMARY="ir" ;;
  urdu)        KBD_PRIMARY="pk" ;;
  kurdish)     KBD_PRIMARY="iq" ;;
  pashto)      KBD_PRIMARY="af" ;;
  sindhi)      KBD_PRIMARY="pk" ;;
  yiddish)     KBD_PRIMARY="il" ;;
  syriac)      KBD_PRIMARY="sy" ;;
  dhivehi)     KBD_PRIMARY="il" ;;  # no xkb; RTL fallback
  nko)         KBD_PRIMARY="ml" ;;  # Niger-area fallback
  adlam)       KBD_PRIMARY="ml" ;;  # Fulani, Niger/Sahel
  mandaic)     KBD_PRIMARY="il" ;;  # no xkb; RTL fallback
  samaritan)   KBD_PRIMARY="il" ;;  # Samaritan Hebrew
  dari)        KBD_PRIMARY="af" ;;
  uyghur)      KBD_PRIMARY="cn" ;;
  balochi)     KBD_PRIMARY="pk" ;;
  kashmiri)    KBD_PRIMARY="in" ;;
  shahmukhi)   KBD_PRIMARY="pk" ;;
  azeri-south) KBD_PRIMARY="ir" ;;  # Southern Azeri uses Persian script
  jawi)        KBD_PRIMARY="my" ;;
  turoyo)      KBD_PRIMARY="sy" ;;
  azerbaijani) KBD_PRIMARY="az" ;;  # legacy key from older config
  *)           KBD_PRIMARY="il" ;;
esac
log "SUCCESS - Keyboard layout mapped to: $KBD_PRIMARY"

# --- Keyboard: US English + the primary RTL script as two xkb groups, with
# Alt+Shift to toggle. Open in whatever language the user is CURRENTLY using
# instead of always forcing the RTL script: WSLg forwards the active Windows
# keyboard layout into the X server, so `setxkbmap -query` (read BEFORE we
# override anything) tells us what they're on, and we put that layout first.
# Defined as a function so it runs once now AND again once the Konsole window
# exists — the early apply can be dropped by WSLg before the window grabs
# focus, which was the "stuck on Hebrew, first Alt+Shift does nothing"
# symptom. Detection is best-effort; on anything unexpected we open
# English-first so the terminal is immediately ready for commands and paths.
KIVUN_KBD_LAYOUTS=""
# Key that toggles layouts. Default Alt+Shift matches Windows, but Alt+Shift is
# ALSO Windows' own "switch input language" hotkey, so on some PCs Windows eats
# it before Konsole sees it. Override in config.txt (KIVUN_KBD_TOGGLE), e.g.
# grp:caps_toggle, to switch with a non-colliding key.
KIVUN_KBD_TOGGLE="grp:alt_shift_toggle"
# Match the terminal's Alt+Shift cycle to ALL the user's Windows input languages,
# in Windows' own order, so one Alt+Shift inside Kivun steps through them exactly
# like Windows. Fixes the multi-language desync ("Windows shows Hebrew but English
# types / had to press Alt+Shift several times") that hits when Windows cycles N
# languages but the terminal cycled only 2. off = classic English+PRIMARY pair.
KIVUN_KBD_MATCH_WINDOWS="on"

# Map a Windows LANGID (the low 4 hex of an 8-hex KLID) to an xkb base layout.
# Emits ONLY widely-shipped base layouts; the detector re-checks each one exists in
# /usr/share/X11/xkb/symbols, so a wrong/absent code is SKIPPED rather than killing
# the whole setxkbmap call. Unknown -> "". RTL targets mirror the PRIMARY_LANG case.
kivun_langid_to_xkb() {
    case "$1" in
        0409|0c09|1409|2009|2409|2809|2c09|3009|3409|3809|3c09|4009|4409|4809) echo us ;;
        0809) echo gb ;; 1009) echo ca ;; 1809) echo ie ;; 1c09) echo za ;;
        040d|043d|0465|0c00|041c) echo il ;;
        0401|0801|0c01|1001|1401|1801|2001|2401|2801|2c01|3001|3401|3801|3c01|4001|045f) echo ara ;;
        0429) echo ir ;; 048c|0463) echo af ;; 0420|0859|0846) echo pk ;;
        0492) echo iq ;; 045a) echo sy ;; 0480) echo cn ;;
        0419|0444) echo ru ;; 0422) echo ua ;; 0423) echo by ;; 0402) echo bg ;;
        040c|140c|180c) echo fr ;; 080c|0813) echo be ;; 0c0c) echo ca ;; 100c|0807|0810|1407) echo ch ;;
        0407|0c07|1007) echo de ;; 0410) echo it ;;
        040a|0c0a) echo es ;; 080a|100a|140a|180a|1c0a|200a|240a|280a|2c0a|300a|340a|380a|3c0a|400a|440a|480a|4c0a|500a|540a) echo latam ;;
        0416) echo br ;; 0816) echo pt ;; 041f) echo tr ;; 0408) echo gr ;;
        0405) echo cz ;; 040e) echo hu ;; 0415) echo pl ;;
        041d|081d) echo se ;; 0414|0814) echo no ;; 0406) echo dk ;; 040b) echo fi ;; 0413) echo nl ;;
        040f) echo is ;; 0425) echo ee ;; 0426) echo lv ;; 0427) echo lt ;;
        0418) echo ro ;; 041b) echo sk ;; 0424) echo si ;; 041a) echo hr ;; 081a|0c1a) echo rs ;;
        0411) echo jp ;; 0412) echo kr ;; 041e) echo th ;; 042a) echo vn ;;
        0439|0445|0449|044a|044b|044c|044e|0447|0446|0457) echo in ;;
        0437) echo ge ;; 042b) echo am ;; 043f) echo kz ;; 0440) echo kg ;; 0443|0843) echo uz ;;
        042c|082c) echo az ;; 0450) echo mn ;; 043a) echo mt ;; 0438) echo fo ;; 0452) echo gb ;;
        *) echo "" ;;
    esac
}

# Emit (on STDOUT ONLY — this is the return value) a comma list of xkb layouts
# matching the user's Windows input languages in Preload order, or "" to fall back
# to the classic English+PRIMARY pair. WSL-only (reads the Windows registry via
# reg.exe over interop). All human notes go straight to the LOG FILE, never via
# log() (whose tee writes to stdout and would corrupt this captured value).
kivun_detect_windows_layouts() {
    local primary="$1" preload klid langid xk out="" unmapped="" xkbdir="/usr/share/X11/xkb/symbols"
    command -v reg.exe >/dev/null 2>&1 || { printf '' ; return 0 ; }
    # Hard-killed query: a wedged WSL interop can ignore SIGTERM, so -k forces a
    # SIGKILL — the launch can never hang here (~3s worst case, run once + cached).
    preload=$(timeout -k 2 3 reg.exe query 'HKCU\Keyboard Layout\Preload' 2>/dev/null \
        | grep -iE 'REG_SZ' | sort -n | sed -E 's/.*REG_SZ[[:space:]]+//' | tr -d '\r')
    [ -n "$preload" ] || { printf '' ; return 0 ; }
    while IFS= read -r klid; do
        klid=$(printf '%s' "$klid" | tr -d '\r[:space:]'); [ -n "$klid" ] || continue
        langid=$(printf '%s' "$klid" | tr 'A-Z' 'a-z'); langid=${langid: -4}
        xk=$(kivun_langid_to_xkb "$langid")
        if [ -z "$xk" ] || [ ! -f "$xkbdir/$xk" ]; then unmapped="$unmapped $klid"; continue; fi
        out="$out${out:+,}$xk"
    done <<KIVUN_PRELOAD_EOF
$preload
KIVUN_PRELOAD_EOF
    # Guarantee English (so commands/paths are ALWAYS typeable) and the configured
    # language are in the cycle, even if Windows lists neither / lists them last.
    case ",$out," in *",us,"*) : ;; *) [ -n "$out" ] && out="us,$out" || out="us" ;; esac
    if [ -n "$primary" ] && [ "$primary" != "us" ]; then
        case ",$out," in *",$primary,"*) : ;; *) out="$out,$primary" ;; esac
    fi
    # XKB cycles AT MOST 4 groups. Cap, GUARANTEEING us + the configured language
    # survive, preserving Windows order among the kept set (distinct codes only).
    local n; n=$(printf '%s' "$out" | tr ',' '\n' | grep -c . )
    if [ "$n" -gt 4 ]; then
        local capped
        capped=$(printf '%s' "$out" | tr ',' '\n' | awk -v pri="$primary" '
            { item[NR]=$0 }
            END{
                sel["us"]=1; if(pri!="") sel[pri]=1; c=0; for(k in sel) c++;
                for(i=1;i<=NR && c<4;i++){ if(!(item[i] in sel)){ sel[item[i]]=1; c++ } }
                o=""; for(i=1;i<=NR;i++){ if((item[i] in sel) && !(item[i] in seen)){ seen[item[i]]=1; o=o (o==""?"":",") item[i] } }
                print o
            }')
        printf '%s\n' "INFO - Keyboard: Windows has more languages than XKB's 4-group max; cycling '$capped' (English + your language kept first); full list was '$out'" >> "$LOG_FILE" 2>/dev/null
        out="$capped"
    fi
    [ -n "$unmapped" ] && printf '%s\n' "INFO - Keyboard: Windows languages with no Linux layout (skipped):$unmapped" >> "$LOG_FILE" 2>/dev/null
    # Need >=2 layouts to be worth a cycle; otherwise let the caller use the pair.
    n=$(printf '%s' "$out" | tr ',' '\n' | grep -c . )
    [ "$n" -ge 2 ] || { printf '' ; return 0 ; }
    printf '%s' "$out"
}

apply_kivun_keyboard() {
    # Under the xcb/XWayland backend Konsole is an X11 client, so the Alt+Shift
    # Hebrew/English toggle is driven by setxkbmap (package x11-xkb-utils) on the
    # X server rather than by WSLg. If the tool is missing the toggle can't work
    # — surface that loudly (not a silent no-op) so Diagnostics catches it.
    # Re-running the Kivun installer installs x11-xkb-utils.
    if ! command -v setxkbmap >/dev/null 2>&1; then
        log "WARNING - setxkbmap not found; Alt+Shift Hebrew/English toggle disabled. Re-run the Kivun installer (installs x11-xkb-utils) to restore layout switching."
        return 0
    fi
    if [ -z "$KIVUN_KBD_LAYOUTS" ]; then
        # Optional config overrides (KIVUN_KBD_TOGGLE + KIVUN_KBD_MATCH_WINDOWS).
        # Read once; SCRIPT_DIR is set before this function is first called.
        if [ -f "${SCRIPT_DIR:-}/config.txt" ]; then
            _kbt=$(grep -E '^[[:space:]]*KIVUN_KBD_TOGGLE[[:space:]]*=' "$SCRIPT_DIR/config.txt" 2>/dev/null | tail -1 \
                | sed -e 's/^[[:space:]]*KIVUN_KBD_TOGGLE[[:space:]]*=[[:space:]]*//' -e 's/\r$//' -e 's/[[:space:]]*$//')
            [ -n "$_kbt" ] && KIVUN_KBD_TOGGLE="$_kbt"
            _kbmw=$(grep -E '^[[:space:]]*KIVUN_KBD_MATCH_WINDOWS[[:space:]]*=' "$SCRIPT_DIR/config.txt" 2>/dev/null | tail -1 \
                | sed -e 's/^[[:space:]]*KIVUN_KBD_MATCH_WINDOWS[[:space:]]*=[[:space:]]*//' -e 's/\r$//' -e 's/[[:space:]]*$//')
            [ -n "$_kbmw" ] && KIVUN_KBD_MATCH_WINDOWS="$_kbmw"
        fi
        # 1) Preferred: cycle ALL the user's Windows input languages, in Windows'
        #    order, so the terminal's Alt+Shift == Windows' Alt+Shift (fixes the
        #    "many presses / tray says Hebrew but English types" desync). Returns
        #    "" (then we fall through) when off, non-WSL, or interop is unavailable.
        if [ "${KIVUN_KBD_MATCH_WINDOWS:-on}" = "on" ]; then
            _detected=$(kivun_detect_windows_layouts "$KBD_PRIMARY")
            if [ -n "$_detected" ]; then
                KIVUN_KBD_LAYOUTS="$_detected"
                log "INFO - Keyboard: matching Windows input languages -> '${KIVUN_KBD_LAYOUTS}' (${KIVUN_KBD_TOGGLE} cycles them in Windows order)"
            fi
        fi
        # 2) Classic fallback (verbatim pre-v1.5.17 behavior): English + the one
        #    configured RTL language. Used when match-Windows is off/unavailable.
        if [ -z "$KIVUN_KBD_LAYOUTS" ]; then
            if [ "$KBD_PRIMARY" = "us" ]; then
                setxkbmap -layout us 2>/dev/null || true   # English: nothing to toggle
                return 0
            fi
            _kb_cur=$(setxkbmap -query 2>/dev/null | sed -n 's/^layout:[[:space:]]*//p' | cut -d, -f1)
            case "$_kb_cur" in
                "$KBD_PRIMARY") KIVUN_KBD_LAYOUTS="${KBD_PRIMARY},us" ;;
                *)              KIVUN_KBD_LAYOUTS="us,${KBD_PRIMARY}" ;;
            esac
            log "INFO - Keyboard: current='${_kb_cur:-unknown}' -> '${KIVUN_KBD_LAYOUTS}' (${KIVUN_KBD_TOGGLE} toggles)"
        fi
    fi
    setxkbmap -layout "$KIVUN_KBD_LAYOUTS" -option "" -option "$KIVUN_KBD_TOGGLE" 2>/dev/null || true
}

# --- Statusline setup ---
# Copy statusline.mjs into ~/.local/share/kivun-terminal/ and register it
# in Claude Code's settings. Complication: on this user's machine, Claude
# in WSL also walks up from cwd (/mnt/c/Users/<user>/) and picks up
# %USERPROFILE%/.claude/settings.json — which has a Windows-path
# statusline command that Linux node can't execute, SILENTLY breaking our
# registration. Fix: write a settings.local.json override at the PROJECT
# level (higher precedence than project settings.json) with a Linux-valid
# command. Also keep the user-level settings.json for redundancy.
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
if [ -f "$SCRIPT_DIR/statusline.mjs" ] && [ -f "$SCRIPT_DIR/configure-statusline.js" ]; then
  KT_HOME="$HOME/.local/share/kivun-terminal"
  mkdir -p "$KT_HOME"
  cp "$SCRIPT_DIR/statusline.mjs" "$KT_HOME/statusline.mjs" 2>/dev/null
  sed -i 's/\r$//' "$KT_HOME/statusline.mjs" 2>/dev/null
  if command -v node >/dev/null 2>&1; then
    # 1. User-level registration (~/.claude/settings.json)
    node "$SCRIPT_DIR/configure-statusline.js" "$KT_HOME/statusline.mjs" \
      && log "SUCCESS - Statusline registered: $KT_HOME/statusline.mjs" \
      || log "WARNING - configure-statusline.js failed"

    # 2. Write a WSL-only settings file at $KT_HOME/settings.json. The
    # tmp launch script passes this to claude via --settings. The
    # outputStyle/verbosity knobs suppress tool-call spam and compact the
    # transcript — matching the config the user runs on Windows Terminal.
    # lines=2 reserves a SECOND line of vertical space for the
    # statusline. statusline.mjs writes two lines (project/model/context
    # on top, session/weekly usage bars on bottom); without lines>=2,
    # Claude Code 2.1.x clips to one line and silently drops the second
    # process.stdout.write. NOTE: padding is horizontal-only — using it
    # here as a vertical-reserve was a false lead.
    #
    # The user-level configure-statusline.js sets this in
    # ~/.claude/settings.json, but --settings overrides that file — so
    # this per-session settings.json must set lines itself. The same goes for
    # refreshInterval=60, which keeps the reset countdowns moving while idle.
    # kivun_fit_theme (below, once the background color is known) adds "theme".
    #
    # We DELIBERATELY do not include outputStyle/transcriptVerbosity/
    # showToolCalls/showCommandOutput/showCommand/showCode here. The
    # sibling kivun-terminal (Windows Terminal) project — which renders
    # the 2-line statusline correctly — has only `statusLine` in its
    # settings.json. When this file also had the verbosity keys, the
    # second statusline row failed to render in WSL/Konsole, even with
    # lines:2 set. Matching the sibling's minimal config restored
    # 2-line rendering. Adding any of those keys back risks the same
    # collapse — re-test with this exact minimal payload before adding
    # any verbosity tuning.
    cat > "$KT_HOME/settings.json" <<EOF
{
  "statusLine": {
    "type": "command",
    "command": "node \\"$KT_HOME/statusline.mjs\\"",
    "lines": 2,
    "refreshInterval": 60
  }
}
EOF
    log "SUCCESS - Wrote WSL-only settings: $KT_HOME/settings.json"
  else
    log "WARNING - node not in PATH, skipping statusline registration"
  fi
else
  log "INFO - statusline.mjs not found in install dir, skipping"
fi

# --- Voice alerts setup ---
# Deploy the sounds toolkit to ~/.claude/sounds and register the Stop/Notification
# hooks. Playback inside WSL is best-effort (paplay/aplay via WSLg; see
# sounds/README.md) and silent-safe — it never blocks or breaks a session.
if [ -f "$SCRIPT_DIR/sounds/configure-sound-hooks.js" ] && command -v node >/dev/null 2>&1; then
  node "$SCRIPT_DIR/sounds/configure-sound-hooks.js" \
    && log "SUCCESS - Voice alerts registered (~/.claude/sounds)" \
    || log "WARNING - configure-sound-hooks.js failed"
fi

# Display + keyboard: always WSLg. VcXsrv support was removed because modern
# Windows 11 + WSL2 WSLg handles X11 display and Alt+Shift layout switching on
# its own. DISPLAY already defaults to :0 earlier in this script.
log "INFO - WSLg mode (default)"
apply_kivun_keyboard
log "SUCCESS - Keyboard layout configured (WSLg mode)"
echo "Keyboard: Alt+Shift switches layouts (opens in your current language)"

# Terminal background color (v1.6.0). Read TERMINAL_COLOR from config.txt the
# same way KIVUN_TABBED etc. are read. Accepts named themes (kivun/dark/black/
# white), "default" (keep Konsole's own look), or a custom #RRGGBB / #RGB hex.
# The text color is chosen automatically by luminance (dark text on a light
# background, light on a dark one). "default"/unrecognized -> no custom scheme.
TERMINAL_COLOR="kivun"
if [ -f "$SCRIPT_DIR/config.txt" ]; then
    val=$(grep -E '^[[:space:]]*TERMINAL_COLOR[[:space:]]*=' "$SCRIPT_DIR/config.txt" 2>/dev/null | tail -1 \
        | sed -e 's/^[[:space:]]*TERMINAL_COLOR[[:space:]]*=[[:space:]]*//' -e 's/\r$//' -e 's/[[:space:]]*$//')
    [ -n "$val" ] && TERMINAL_COLOR="$val"
fi

kivun_resolve_color() {
    # Sets KIVUN_USE_SCHEME (0/1) and, when 1, KIVUN_BG_RGB / KIVUN_FG_RGB as
    # "R,G,B" decimal triples (the format Konsole .colorscheme files use).
    local v hexbody r g b lum
    v=$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')
    case "$v" in
        ''|default) KIVUN_USE_SCHEME=0; return ;;
        kivun) KIVUN_BG_RGB="200,230,255"; KIVUN_FG_RGB="12,12,12";   KIVUN_USE_SCHEME=1; return ;;
        dark)  KIVUN_BG_RGB="30,30,30";   KIVUN_FG_RGB="242,242,242"; KIVUN_USE_SCHEME=1; return ;;
        black) KIVUN_BG_RGB="12,12,12";   KIVUN_FG_RGB="242,242,242"; KIVUN_USE_SCHEME=1; return ;;
        white) KIVUN_BG_RGB="255,255,255"; KIVUN_FG_RGB="12,12,12";   KIVUN_USE_SCHEME=1; return ;;
    esac
    if [[ "$v" =~ ^#([0-9a-f]{6}|[0-9a-f]{3})$ ]]; then
        hexbody="${v#\#}"
        if [ ${#hexbody} -eq 3 ]; then
            hexbody="${hexbody:0:1}${hexbody:0:1}${hexbody:1:1}${hexbody:1:1}${hexbody:2:1}${hexbody:2:1}"
        fi
        r=$((16#${hexbody:0:2})); g=$((16#${hexbody:2:2})); b=$((16#${hexbody:4:2}))
        lum=$(( (299 * r + 587 * g + 114 * b) / 1000 ))
        KIVUN_BG_RGB="$r,$g,$b"
        if [ "$lum" -ge 128 ]; then KIVUN_FG_RGB="12,12,12"; else KIVUN_FG_RGB="242,242,242"; fi
        KIVUN_USE_SCHEME=1
        return
    fi
    log "WARNING - Unrecognized TERMINAL_COLOR '$1'; keeping Konsole default theme"
    KIVUN_USE_SCHEME=0
}
kivun_resolve_color "$TERMINAL_COLOR"
if [ "$KIVUN_USE_SCHEME" = "1" ]; then
    KIVUN_SCHEME_LINE="ColorScheme=ColorSchemeNoam"
    log "INFO - TERMINAL_COLOR=$TERMINAL_COLOR -> bg $KIVUN_BG_RGB / fg $KIVUN_FG_RGB"
else
    KIVUN_SCHEME_LINE="# ColorScheme unset (TERMINAL_COLOR=default) - Konsole default look"
    log "INFO - TERMINAL_COLOR=$TERMINAL_COLOR -> Konsole default theme (no custom scheme)"
fi

# Claude Code's own colors have to fit Kivun's background: its "dark" theme (the
# usual saved choice) is almost unreadable on the light blue default. The theme
# goes into Kivun's own settings file only (the one passed with --settings); the
# user's settings are read here, never written. Left as the user chose: a theme
# that already fits, "auto", a custom theme, and TERMINAL_COLOR=default.
# KEEP IN EXACT SYNC with linux/kivun-launch.sh (tools/test-statusline.js compares them).
kivun_fit_theme() {
    local want="" file="$HOME/.local/share/kivun-terminal/settings.json"
    [ -f "$file" ] && command -v node >/dev/null 2>&1 || return 0
    if [ "$KIVUN_USE_SCHEME" = "1" ]; then
        # kivun_resolve_color gives a light background dark text (12,12,12).
        if [ "$KIVUN_FG_RGB" = "12,12,12" ]; then want="light"; else want="dark"; fi
    fi
    node - "$file" "$want" >> "$LOG_FILE" 2>&1 <<'THEMEEOF' || log "WARNING - could not fit Claude's theme to the background"
const fs = require('fs');
const [file, want] = process.argv.slice(2);
const savedIn = f => {
  try { return JSON.parse(fs.readFileSync(process.env.HOME + f, 'utf8').replace(/^\uFEFF/, '')).theme; } catch (e) {}
};
const saved = String(savedIn('/.claude/settings.json') || savedIn('/.claude.json') || '');
const keep = !want || saved.split('-')[0] === want || saved === 'auto' || saved.startsWith('custom:');
const variant = /^(?:light|dark)(-daltonized|-ansi)$/.exec(saved);
const theme = keep ? undefined : want + (variant ? variant[1] : '');
console.log('INFO - Claude theme: saved=' + (saved || 'none') + ', this session=' + (theme || 'as saved'));
const settings = JSON.parse(fs.readFileSync(file, 'utf8'));
if (settings.theme !== theme) {
  settings.theme = theme;   // undefined: JSON.stringify leaves the key out
  fs.writeFileSync(file + '.' + process.pid, JSON.stringify(settings, null, 2) + '\n');
  fs.renameSync(file + '.' + process.pid, file);
}
THEMEEOF
}
kivun_fit_theme

log "INFO - Deploying Konsole profile and color scheme"
mkdir -p ~/.local/share/konsole

if [ "$TEXT_DIR" = "rtl" ]; then
    BIDI_ENABLED="true"
    BIDI_LINE_LTR="false"
    log "INFO - BiDi enabled, line direction auto-detect (Hebrew right-aligned, English left-aligned)"
else
    BIDI_ENABLED="false"
    BIDI_LINE_LTR="true"
    log "INFO - BiDi disabled, lines forced to LTR"
fi

# Default to Miriam Mono CLM (Hebrew-first monospace, from Culmus); fall back
# to the always-present FreeMono if Miriam Mono CLM is not installed.
if fc-list 2>/dev/null | grep -qiE "miriam *mono *clm"; then
    KIVUN_FONT="Miriam Mono CLM"
else
    KIVUN_FONT="FreeMono"
fi
cat > ~/.local/share/konsole/KivunTerminal.profile << PROFEOF
[Appearance]
$KIVUN_SCHEME_LINE
Font=$KIVUN_FONT,12,-1,5,50,0,0,0,0,0

[Cursor Options]
CursorShape=0
CustomCursorColor=0,80,200
UseCustomCursorColor=true

[General]
Name=Kivun Terminal
Parent=FALLBACK/
# %d = current directory basename, so each tab/window is named by its project
# folder (e.g. "gvSIG") instead of a static "Kivun Terminal". %D would be the
# full path; %n the program name.
LocalTabTitleFormat=%d
RemoteTabTitleFormat=%d

[Scrolling]
HistorySize=10000
ScrollBarPosition=1
# No colored bar at the left edge beside lines that just scrolled in: Claude
# redraws all the time, so it would flash on every reply.
HighlightScrolledLines=false

[Terminal Features]
BlinkingCursorEnabled=true
BidiEnabled=$BIDI_ENABLED
BidiLineLTR=$BIDI_LINE_LTR
PROFEOF

# Only write the custom scheme when a color is in use. For TERMINAL_COLOR=default
# the profile above omits ColorScheme=, so Konsole shows its own default look and
# a stale scheme file (if any) is simply never referenced.
if [ "$KIVUN_USE_SCHEME" = "1" ]; then
# Yellow and grey text has to stay readable on the chosen background as well:
# a dark amber on a light background, a mid grey on a dark one.
if [ "$KIVUN_FG_RGB" = "12,12,12" ]; then
    KIVUN_YELLOW_RGB="128,98,0"; KIVUN_YELLOW2_RGB="110,84,0"; KIVUN_GREY_RGB="0,0,0"
else
    KIVUN_YELLOW_RGB="193,156,0"; KIVUN_YELLOW2_RGB="171,138,0"; KIVUN_GREY_RGB="130,130,130"
fi
cat > ~/.local/share/konsole/ColorSchemeNoam.colorscheme << CSEOF
[Background]
Color=$KIVUN_BG_RGB

[BackgroundFaint]
Color=$KIVUN_BG_RGB

[BackgroundIntense]
Color=$KIVUN_BG_RGB

[Color0]
Color=12,12,12

[Color0Faint]
Color=12,12,12

[Color0Intense]
Color=$KIVUN_GREY_RGB

[Color1]
Color=197,15,31

[Color1Faint]
Color=197,15,31

[Color1Intense]
Color=255,19,40

[Color2]
Color=19,161,14

[Color2Faint]
Color=19,161,14

[Color2Intense]
Color=15,128,11

[Color3]
Color=$KIVUN_YELLOW_RGB

[Color3Faint]
Color=$KIVUN_YELLOW_RGB

[Color3Intense]
Color=$KIVUN_YELLOW2_RGB

[Color4]
Color=0,0,160

[Color4Faint]
Color=0,0,160

[Color4Intense]
Color=0,0,120

[Color5]
Color=136,23,152

[Color5Faint]
Color=136,23,152

[Color5Intense]
Color=105,18,117

[Color6]
Color=0,90,160

[Color6Faint]
Color=0,90,160

[Color6Intense]
Color=0,60,140

[Color7]
Color=204,204,204

[Color7Faint]
Color=204,204,204

[Color7Intense]
Color=94,94,94

[Foreground]
Color=$KIVUN_FG_RGB

[ForegroundFaint]
Color=$KIVUN_FG_RGB

[ForegroundIntense]
Color=$KIVUN_FG_RGB

[General]
Anchor=0.5,0.5
Blur=false
ColorRandomization=false
Description=Color Scheme Noam
FillStyle=Tile
Opacity=1
Wallpaper=
WallpaperFlipType=NoFlip
WallpaperOpacity=1

[Selection]
Color=50,255,241
CSEOF
fi

log "SUCCESS - Profile and color scheme deployed"

# v1.4.36: make "Kivun Terminal" the DEFAULT Konsole profile.
# We launch the first window with `konsole --profile KivunTerminal`, but that
# flag only governs THAT session — new tabs/windows the user opens (the +
# button, Ctrl+Shift+T, "New Window") fall back to Konsole's configured default
# profile (Built-in: black background, BiDi off). Users hit exactly this:
# the first window was blue + right-aligned, every new tab came up black + LTR,
# and they had to right-click -> Switch Profile every time. Konsole reads the
# default from DefaultProfile= under [Desktop Entry] in ~/.config/konsolerc.
# Write it idempotently, preserving any other keys the user already has.
KONSOLERC="$HOME/.config/konsolerc"
mkdir -p "$(dirname "$KONSOLERC")"
if [ -f "$KONSOLERC" ]; then
    if grep -q '^DefaultProfile=' "$KONSOLERC"; then
        sed -i 's#^DefaultProfile=.*#DefaultProfile=KivunTerminal.profile#' "$KONSOLERC"
    elif grep -q '^\[Desktop Entry\]' "$KONSOLERC"; then
        sed -i '/^\[Desktop Entry\]/a DefaultProfile=KivunTerminal.profile' "$KONSOLERC"
    else
        printf '[Desktop Entry]\nDefaultProfile=KivunTerminal.profile\n' >> "$KONSOLERC"
    fi
    log "SUCCESS - Set DefaultProfile=KivunTerminal.profile in existing konsolerc"
else
    printf '[Desktop Entry]\nDefaultProfile=KivunTerminal.profile\n' > "$KONSOLERC"
    log "SUCCESS - Created konsolerc with DefaultProfile=KivunTerminal.profile"
fi

log "INFO - Changing directory to: $WSL_PATH"
cd "$WSL_PATH" 2>/dev/null || cd ~
log "SUCCESS - Current directory: $(pwd)"

log "INFO - Checking BiDi wrapper config (KIVUN_BIDI_WRAPPER)"
# Parent .bat doesn't pass this key, so read it directly from the
# config.txt deployed next to this script. Default-when-absent is "on"
# so users upgrading from v1.0.6 (whose config.txt predates this key)
# get the wrapper activated without needing a config edit.
KIVUN_BIDI_WRAPPER="on"
if [ -f "$SCRIPT_DIR/config.txt" ]; then
    val=$(grep -E '^[[:space:]]*KIVUN_BIDI_WRAPPER[[:space:]]*=' "$SCRIPT_DIR/config.txt" 2>/dev/null | tail -1 \
        | sed -e 's/^[[:space:]]*KIVUN_BIDI_WRAPPER[[:space:]]*=[[:space:]]*//' -e 's/\r$//' -e 's/[[:space:]]*$//')
    [ -n "$val" ] && KIVUN_BIDI_WRAPPER="$val"
fi

# Tabbed mode: when a Kivun window is already open, add a new tab to it
# instead of opening a separate window (lets you run several projects side by
# side). Default "on". Set KIVUN_TABBED=off in config.txt for a separate
# window per launch — either way the existing window is never closed.
KIVUN_TABBED="on"
if [ -f "$SCRIPT_DIR/config.txt" ]; then
    val=$(grep -E '^[[:space:]]*KIVUN_TABBED[[:space:]]*=' "$SCRIPT_DIR/config.txt" 2>/dev/null | tail -1 \
        | sed -e 's/^[[:space:]]*KIVUN_TABBED[[:space:]]*=[[:space:]]*//' -e 's/\r$//' -e 's/[[:space:]]*$//')
    [ -n "$val" ] && KIVUN_TABBED="$val"
fi
log "INFO - KIVUN_TABBED=$KIVUN_TABBED"

# Bullet-strip on Hebrew lines. ON by default after a v1.1.8 user-confirmed
# fix: Konsole 23.x (Ubuntu 24.04 default) classifies the leading ● as
# LTR-anchoring and refuses to flip the line RTL even with RLM at start.
# Stripping the bullet means the first visible char is Hebrew and BiDi
# flips the line RTL automatically. Set to "off" in config.txt to keep
# bullet markers visible (alignment will revert to broken on Konsole 23.x;
# Konsole 24.04+ is unaffected and may not need this).
KIVUN_BIDI_STRIP_BULLET="on"
if [ -f "$SCRIPT_DIR/config.txt" ]; then
    val=$(grep -E '^[[:space:]]*KIVUN_BIDI_STRIP_BULLET[[:space:]]*=' "$SCRIPT_DIR/config.txt" 2>/dev/null | tail -1 \
        | sed -e 's/^[[:space:]]*KIVUN_BIDI_STRIP_BULLET[[:space:]]*=[[:space:]]*//' -e 's/\r$//' -e 's/[[:space:]]*$//')
    [ -n "$val" ] && KIVUN_BIDI_STRIP_BULLET="$val"
fi
export KIVUN_BIDI_STRIP_BULLET
log "INFO - KIVUN_BIDI_STRIP_BULLET=$KIVUN_BIDI_STRIP_BULLET"

# Strip-incoming bidi controls. Default "auto" — wrapper strips silently
# but logs a single line to ~/.local/state/kivun-terminal/bidi-strip.log
# the first time it sees an embedding/isolate control char in the upstream
# stream. Lets us answer "is Claude actually emitting these?" from real-
# user data without spamming. See KIVUN_BIDI_STRIP_INCOMING in injector.js
# for the full mode breakdown (off/auto/on).
KIVUN_BIDI_STRIP_INCOMING="auto"
if [ -f "$SCRIPT_DIR/config.txt" ]; then
    val=$(grep -E '^[[:space:]]*KIVUN_BIDI_STRIP_INCOMING[[:space:]]*=' "$SCRIPT_DIR/config.txt" 2>/dev/null | tail -1 \
        | sed -e 's/^[[:space:]]*KIVUN_BIDI_STRIP_INCOMING[[:space:]]*=[[:space:]]*//' -e 's/\r$//' -e 's/[[:space:]]*$//')
    [ -n "$val" ] && KIVUN_BIDI_STRIP_INCOMING="$val"
fi
export KIVUN_BIDI_STRIP_INCOMING
log "INFO - KIVUN_BIDI_STRIP_INCOMING=$KIVUN_BIDI_STRIP_INCOMING"

# Raw upstream byte dump. Off by default — debug-only feature for cases
# where the strip log alone isn't enough to diagnose a render bug. When
# on, every chunk Claude sends is appended to
# ~/.local/state/kivun-terminal/bidi-raw-dump.bin BEFORE strip-incoming
# touches it. File auto-rotates to .old at 5 MiB to bound growth.
KIVUN_BIDI_DUMP_RAW="off"
if [ -f "$SCRIPT_DIR/config.txt" ]; then
    val=$(grep -E '^[[:space:]]*KIVUN_BIDI_DUMP_RAW[[:space:]]*=' "$SCRIPT_DIR/config.txt" 2>/dev/null | tail -1 \
        | sed -e 's/^[[:space:]]*KIVUN_BIDI_DUMP_RAW[[:space:]]*=[[:space:]]*//' -e 's/\r$//' -e 's/[[:space:]]*$//')
    [ -n "$val" ] && KIVUN_BIDI_DUMP_RAW="$val"
fi
export KIVUN_BIDI_DUMP_RAW
log "INFO - KIVUN_BIDI_DUMP_RAW=$KIVUN_BIDI_DUMP_RAW"

# Flatten ANSI SGR (color/style) sequences inside RTL lines. ON by default
# (v1.1.10). Konsole 23.x's BiDi only spans continuous-attribute regions;
# any color change splits the run and Qt mis-positions the resulting LTR
# fragments to the visual left instead of their UAX #9 logical position.
# Stripping SGR escapes from RTL lines makes the whole line one attribute
# run and gets correct positioning -- at the cost of syntax color on
# Hebrew lines. Turn off if you'd rather keep colors at the cost of
# broken positioning.
KIVUN_BIDI_FLATTEN_COLORS_RTL="on"
if [ -f "$SCRIPT_DIR/config.txt" ]; then
    val=$(grep -E '^[[:space:]]*KIVUN_BIDI_FLATTEN_COLORS_RTL[[:space:]]*=' "$SCRIPT_DIR/config.txt" 2>/dev/null | tail -1 \
        | sed -e 's/^[[:space:]]*KIVUN_BIDI_FLATTEN_COLORS_RTL[[:space:]]*=[[:space:]]*//' -e 's/\r$//' -e 's/[[:space:]]*$//')
    [ -n "$val" ] && KIVUN_BIDI_FLATTEN_COLORS_RTL="$val"
fi
export KIVUN_BIDI_FLATTEN_COLORS_RTL
log "INFO - KIVUN_BIDI_FLATTEN_COLORS_RTL=$KIVUN_BIDI_FLATTEN_COLORS_RTL"

# Per-run RLE/PDF bracketing of Hebrew runs INSIDE RTL paragraphs.
# Default OFF in v1.1.11+ — Konsole 23.x's BiDi treats per-run RLE/PDF
# pairs as attribute-region boundaries and mispositions LTR fragments
# (English/code) inside Hebrew sentences. Skipping per-run bracketing
# means line-start RLM + Konsole's UAX #9 handle direction without
# extra region boundaries. Hebrew runs inside LTR paragraphs still
# get bracketed (the Hebrew is the exception in an LTR flow).
# Set to "on" if you want the legacy v1.1.0 - v1.1.10 behavior back.
KIVUN_BIDI_BRACKET_RTL_RUNS="off"
if [ -f "$SCRIPT_DIR/config.txt" ]; then
    val=$(grep -E '^[[:space:]]*KIVUN_BIDI_BRACKET_RTL_RUNS[[:space:]]*=' "$SCRIPT_DIR/config.txt" 2>/dev/null | tail -1 \
        | sed -e 's/^[[:space:]]*KIVUN_BIDI_BRACKET_RTL_RUNS[[:space:]]*=[[:space:]]*//' -e 's/\r$//' -e 's/[[:space:]]*$//')
    [ -n "$val" ] && KIVUN_BIDI_BRACKET_RTL_RUNS="$val"
fi
export KIVUN_BIDI_BRACKET_RTL_RUNS
log "INFO - KIVUN_BIDI_BRACKET_RTL_RUNS=$KIVUN_BIDI_BRACKET_RTL_RUNS"

# RTL cost optimizer (EXPERIMENT, issue #98). Off by default. When on,
# PIPED stdin prompts are normalized and scaffold-wrapped locally before
# reaching Claude — the user's full request is always carried verbatim.
# MEASURED (post-v1.4.27): NO token saving, even for Hebrew-reply users;
# the scaffold ADDS input tokens. Leave off — see PR #102 / #84.
# Interactive TUI typing is NEVER touched.
KIVUN_RTL_COST_OPTIMIZER="off"
if [ -f "$SCRIPT_DIR/config.txt" ]; then
    val=$(grep -E '^[[:space:]]*KIVUN_RTL_COST_OPTIMIZER[[:space:]]*=' "$SCRIPT_DIR/config.txt" 2>/dev/null | tail -1 \
        | sed -e 's/^[[:space:]]*KIVUN_RTL_COST_OPTIMIZER[[:space:]]*=[[:space:]]*//' -e 's/\r$//' -e 's/[[:space:]]*$//')
    [ -n "$val" ] && KIVUN_RTL_COST_OPTIMIZER="$val"
fi
export KIVUN_RTL_COST_OPTIMIZER
log "INFO - KIVUN_RTL_COST_OPTIMIZER=$KIVUN_RTL_COST_OPTIMIZER"

# Optimizer sub-knobs (only consulted when the master switch is on).
KIVUN_RTL_COST_OPTIMIZER_SCAFFOLD="on"
if [ -f "$SCRIPT_DIR/config.txt" ]; then
    val=$(grep -E '^[[:space:]]*KIVUN_RTL_COST_OPTIMIZER_SCAFFOLD[[:space:]]*=' "$SCRIPT_DIR/config.txt" 2>/dev/null | tail -1 \
        | sed -e 's/^[[:space:]]*KIVUN_RTL_COST_OPTIMIZER_SCAFFOLD[[:space:]]*=[[:space:]]*//' -e 's/\r$//' -e 's/[[:space:]]*$//')
    [ -n "$val" ] && KIVUN_RTL_COST_OPTIMIZER_SCAFFOLD="$val"
fi
export KIVUN_RTL_COST_OPTIMIZER_SCAFFOLD

KIVUN_RTL_COST_OPTIMIZER_SHOW_PREVIEW="on"
if [ -f "$SCRIPT_DIR/config.txt" ]; then
    val=$(grep -E '^[[:space:]]*KIVUN_RTL_COST_OPTIMIZER_SHOW_PREVIEW[[:space:]]*=' "$SCRIPT_DIR/config.txt" 2>/dev/null | tail -1 \
        | sed -e 's/^[[:space:]]*KIVUN_RTL_COST_OPTIMIZER_SHOW_PREVIEW[[:space:]]*=[[:space:]]*//' -e 's/\r$//' -e 's/[[:space:]]*$//')
    [ -n "$val" ] && KIVUN_RTL_COST_OPTIMIZER_SHOW_PREVIEW="$val"
fi
export KIVUN_RTL_COST_OPTIMIZER_SHOW_PREVIEW

KIVUN_RTL_COST_OPTIMIZER_SHOW_ESTIMATE="on"
if [ -f "$SCRIPT_DIR/config.txt" ]; then
    val=$(grep -E '^[[:space:]]*KIVUN_RTL_COST_OPTIMIZER_SHOW_ESTIMATE[[:space:]]*=' "$SCRIPT_DIR/config.txt" 2>/dev/null | tail -1 \
        | sed -e 's/^[[:space:]]*KIVUN_RTL_COST_OPTIMIZER_SHOW_ESTIMATE[[:space:]]*=[[:space:]]*//' -e 's/\r$//' -e 's/[[:space:]]*$//')
    [ -n "$val" ] && KIVUN_RTL_COST_OPTIMIZER_SHOW_ESTIMATE="$val"
fi
export KIVUN_RTL_COST_OPTIMIZER_SHOW_ESTIMATE

KIVUN_RTL_COST_OPTIMIZER_AUDIT="on"
if [ -f "$SCRIPT_DIR/config.txt" ]; then
    val=$(grep -E '^[[:space:]]*KIVUN_RTL_COST_OPTIMIZER_AUDIT[[:space:]]*=' "$SCRIPT_DIR/config.txt" 2>/dev/null | tail -1 \
        | sed -e 's/^[[:space:]]*KIVUN_RTL_COST_OPTIMIZER_AUDIT[[:space:]]*=[[:space:]]*//' -e 's/\r$//' -e 's/[[:space:]]*$//')
    [ -n "$val" ] && KIVUN_RTL_COST_OPTIMIZER_AUDIT="$val"
fi
export KIVUN_RTL_COST_OPTIMIZER_AUDIT

# Auto-continue after a rate-limit reset (opt-in, default off). When true, the
# BiDi wrapper watches claude's output for the 5h usage-limit block and, once
# the real reset time has passed, types "continue" once so unattended work
# resumes. Reads the reset epoch from the statusline state file, else parses the
# time from the block message, else waits AUTO_CONTINUE_FALLBACK_MIN. Capped by
# AUTO_CONTINUE_MAX per session; never injects during AUTO_CONTINUE_QUIET hours.
AUTO_CONTINUE="false"
if [ -f "$SCRIPT_DIR/config.txt" ]; then
    val=$(grep -E '^[[:space:]]*AUTO_CONTINUE[[:space:]]*=' "$SCRIPT_DIR/config.txt" 2>/dev/null | tail -1 \
        | sed -e 's/^[[:space:]]*AUTO_CONTINUE[[:space:]]*=[[:space:]]*//' -e 's/\r$//' -e 's/[[:space:]]*$//')
    [ -n "$val" ] && AUTO_CONTINUE="$val"
fi
AUTO_CONTINUE_MAX="5"
if [ -f "$SCRIPT_DIR/config.txt" ]; then
    val=$(grep -E '^[[:space:]]*AUTO_CONTINUE_MAX[[:space:]]*=' "$SCRIPT_DIR/config.txt" 2>/dev/null | tail -1 \
        | sed -e 's/^[[:space:]]*AUTO_CONTINUE_MAX[[:space:]]*=[[:space:]]*//' -e 's/\r$//' -e 's/[[:space:]]*$//')
    [ -n "$val" ] && AUTO_CONTINUE_MAX="$val"
fi
AUTO_CONTINUE_FALLBACK_MIN="300"
if [ -f "$SCRIPT_DIR/config.txt" ]; then
    val=$(grep -E '^[[:space:]]*AUTO_CONTINUE_FALLBACK_MIN[[:space:]]*=' "$SCRIPT_DIR/config.txt" 2>/dev/null | tail -1 \
        | sed -e 's/^[[:space:]]*AUTO_CONTINUE_FALLBACK_MIN[[:space:]]*=[[:space:]]*//' -e 's/\r$//' -e 's/[[:space:]]*$//')
    [ -n "$val" ] && AUTO_CONTINUE_FALLBACK_MIN="$val"
fi
AUTO_CONTINUE_QUIET=""
if [ -f "$SCRIPT_DIR/config.txt" ]; then
    val=$(grep -E '^[[:space:]]*AUTO_CONTINUE_QUIET[[:space:]]*=' "$SCRIPT_DIR/config.txt" 2>/dev/null | tail -1 \
        | sed -e 's/^[[:space:]]*AUTO_CONTINUE_QUIET[[:space:]]*=[[:space:]]*//' -e 's/\r$//' -e 's/[[:space:]]*$//')
    [ -n "$val" ] && AUTO_CONTINUE_QUIET="$val"
fi
AUTO_CONTINUE_SAFE_RESUME="true"
if [ -f "$SCRIPT_DIR/config.txt" ]; then
    val=$(grep -E '^[[:space:]]*AUTO_CONTINUE_SAFE_RESUME[[:space:]]*=' "$SCRIPT_DIR/config.txt" 2>/dev/null | tail -1 \
        | sed -e 's/^[[:space:]]*AUTO_CONTINUE_SAFE_RESUME[[:space:]]*=[[:space:]]*//' -e 's/\r$//' -e 's/[[:space:]]*$//')
    [ -n "$val" ] && AUTO_CONTINUE_SAFE_RESUME="$val"
fi
KIVUN_AUTO_CONTINUE="off"
[ "$AUTO_CONTINUE" = "true" ] && KIVUN_AUTO_CONTINUE="on"
export KIVUN_AUTO_CONTINUE
export KIVUN_AUTO_CONTINUE_MAX="$AUTO_CONTINUE_MAX"
export KIVUN_AUTO_CONTINUE_FALLBACK_MIN="$AUTO_CONTINUE_FALLBACK_MIN"
export KIVUN_AUTO_CONTINUE_QUIET="$AUTO_CONTINUE_QUIET"
export KIVUN_AUTO_CONTINUE_SAFE_RESUME="$AUTO_CONTINUE_SAFE_RESUME"
log "INFO - AUTO_CONTINUE=$AUTO_CONTINUE (KIVUN_AUTO_CONTINUE=$KIVUN_AUTO_CONTINUE, MAX=$AUTO_CONTINUE_MAX, FALLBACK_MIN=$AUTO_CONTINUE_FALLBACK_MIN, QUIET=$AUTO_CONTINUE_QUIET, SAFE_RESUME=$AUTO_CONTINUE_SAFE_RESUME)"

# Copy the wrapper source out of /mnt/c into a WSL-native path, run npm
# install once, and return the absolute path to the wrapper binary. Called
# only when KIVUN_BIDI_WRAPPER=on. Side effects: creates
# ~/.local/share/kivun-terminal/kivun-claude-bidi/ and node_modules inside
# it on first run. Subsequent runs skip npm install unless package.json has
# been updated.
deploy_bidi_wrapper() {
    local src="$SCRIPT_DIR/kivun-claude-bidi"
    local dst="$HOME/.local/share/kivun-terminal/kivun-claude-bidi"

    if [ ! -d "$src" ]; then
        log "WARNING - Wrapper source not found at $src (installer may be outdated)"
        return 1
    fi

    mkdir -p "$dst"
    log "INFO - Syncing wrapper: $src -> $dst"
    (cd "$src" && tar --exclude=node_modules --exclude=.git -cf - .) \
        | (cd "$dst" && tar xf -) >> "$LOG_FILE" 2>&1

    # Installer files come from Windows and may have CRLF even if the repo
    # itself is LF-clean (git autocrlf on checkout). Strip CR from the
    # handful of text files the wrapper actually sources at runtime.
    find "$dst" -type f \( -name '*.js' -o -name '*.cjs' -o -name '*.json' -o -name '*.sh' \) \
        -exec sed -i 's/\r$//' {} + 2>/dev/null
    [ -f "$dst/bin/kivun-claude-bidi" ] && sed -i 's/\r$//' "$dst/bin/kivun-claude-bidi" 2>/dev/null
    chmod +x "$dst/bin/kivun-claude-bidi" 2>/dev/null

    # npm install guard: reinstall only if node_modules is missing or the
    # shipped package.json is newer than our install stamp.
    local stamp="$dst/node_modules/.kivun-install-stamp"
    if [ ! -f "$stamp" ] || [ "$dst/package.json" -nt "$stamp" ]; then
        if command -v npm >/dev/null 2>&1; then
            log "INFO - Installing wrapper dependencies (npm install --production)"
            (cd "$dst" && npm install --production --no-audit --no-fund) >> "$LOG_FILE" 2>&1
            local rc=$?
            if [ $rc -ne 0 ]; then
                log "ERROR - npm install failed (exit $rc); wrapper will not work"
                return 1
            fi
            mkdir -p "$(dirname "$stamp")"
            touch "$stamp"
            log "SUCCESS - Wrapper dependencies installed"
        else
            log "ERROR - npm not found in WSL; install Node.js first (apt install nodejs npm)"
            return 1
        fi
    else
        log "INFO - Wrapper dependencies up to date"
    fi

    return 0
}

# [v1.7.0] Auto-continue lives inside the BiDi wrapper (it owns claude's pty —
# the only place that can see the limit line and type "continue"). So if
# AUTO_CONTINUE is on but the BiDi transform is off, force the wrapper path in
# PASSTHROUGH mode: bytes relay untouched (no BiDi transform), only the
# auto-continue watcher runs. An LTR user thus keeps a plain terminal.
if [ "$AUTO_CONTINUE" = "true" ] && [ "$KIVUN_BIDI_WRAPPER" != "on" ]; then
    KIVUN_BIDI_WRAPPER="on"
    export KIVUN_BIDI_PASSTHROUGH=1
    log "INFO - AUTO_CONTINUE=true forces BiDi wrapper ON in passthrough mode (KIVUN_BIDI_PASSTHROUGH=1; no BiDi transform)"
fi

CLAUDE_EXEC="claude"
if [ "$KIVUN_BIDI_WRAPPER" = "on" ]; then
    if deploy_bidi_wrapper; then
        WRAPPER_BIN="$HOME/.local/share/kivun-terminal/kivun-claude-bidi/bin/kivun-claude-bidi"
        if [ -x "$WRAPPER_BIN" ]; then
            CLAUDE_EXEC="$WRAPPER_BIN"
            log "SUCCESS - BiDi wrapper active: $CLAUDE_EXEC"
        else
            log "WARNING - Wrapper binary missing after deploy; using unwrapped claude"
        fi
    else
        log "WARNING - Wrapper deploy failed; using unwrapped claude (see log above)"
    fi
else
    log "INFO - BiDi wrapper off (KIVUN_BIDI_WRAPPER=$KIVUN_BIDI_WRAPPER)"
fi

# Split the flag text into words the way a shell does: spaces separate words, and
# "..." or '...' keeps a value with spaces in one piece (\" is a quote character).
# Nothing is evaluated: $(...), backticks, * and \ stay plain text. If a quote is
# never closed, the text is split at spaces only.
# Each --append-system-prompt value goes to KIVUN_PROMPT, after the language
# prompt, so Claude gets one prompt that holds both.
# KEEP IN EXACT SYNC in payload/kivun-launch.sh, payload/kivun-direct.sh and
# linux/kivun-launch.sh (tools/test-launch-flags.sh compares them).
kivun_split_flags() {
    # $1 = flag text, $2 = language prompt. Sets KIVUN_ARGS and KIVUN_PROMPT.
    local text="$1" c quote="" word="" open="" i
    local -a words=()
    for (( i = 0; i < ${#text}; i++ )); do
        c="${text:i:1}"
        if [ "$c" = '\' ] && [ "${text:i+1:1}" = '"' ] && [ "$quote" != "'" ]; then
            word+='"'; open=1; i=$((i + 1))
        elif [ -n "$quote" ]; then
            if [ "$c" = "$quote" ]; then quote=""; else word+="$c"; fi
        else
            case "$c" in
                '"'|"'") quote="$c"; open=1 ;;
                ' '|$'\t'|$'\r'|$'\n')
                    [ -n "$open" ] && words+=("$word")
                    word=""; open="" ;;
                *) word+="$c"; open=1 ;;
            esac
        fi
    done
    [ -n "$open" ] && words+=("$word")
    [ -n "$quote" ] && read -r -a words <<< "$text"

    KIVUN_ARGS=()
    KIVUN_PROMPT="$2"
    for (( i = 0; i < ${#words[@]}; i++ )); do
        case "${words[i]}" in
            --append-system-prompt)   i=$((i + 1)); word="${words[i]:-}" ;;
            --append-system-prompt=*) word="${words[i]#*=}" ;;
            *) KIVUN_ARGS+=("${words[i]}"); continue ;;
        esac
        [ -n "$word" ] && KIVUN_PROMPT+="${KIVUN_PROMPT:+$'\n'}$word"
    done
    return 0
}
kivun_split_flags "$CLAUDE_FLAGS" "$CLAUDE_PROMPT"

log "INFO - Creating temporary launch script"
# Both scripts live in the user's own cache folder (mode 700), the same place
# linux/kivun-launch.sh uses, not under a fixed name in the shared /tmp: only
# this user can create or change them before Konsole runs them. A per-user
# folder also means a stale file from another UID can't block us with EPERM.
# If the cache folder can't be created, a fresh private mktemp -d folder is used.
KIVUN_RUN_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/kivun-terminal"
if ! { mkdir -p "$KIVUN_RUN_DIR" && chmod 700 "$KIVUN_RUN_DIR"; } 2>/dev/null; then
    KIVUN_RUN_DIR="$(mktemp -d)"
fi
LAUNCH_TMP="$KIVUN_RUN_DIR/claude-launch.sh"
# Companion rcfile for the interactive shell the user lands in after Claude
# exits (so the window stays open and `claude` brings them back).
RC_TMP="$KIVUN_RUN_DIR/claude-rc.sh"
rm -f "$LAUNCH_TMP" 2>/dev/null
cat > "$LAUNCH_TMP" << LAUNCHEOF
#!/bin/bash -l
echo "==============================================="
echo " Kivun Terminal - Starting Claude Code"
echo "==============================================="
echo ""

if ! command -v "$CLAUDE_EXEC" >/dev/null 2>&1; then
    echo "ERROR: '$CLAUDE_EXEC' not found / not executable."
    echo "PATH: \$PATH"
    echo ""
    echo "If 'claude' is missing, install it with:"
    echo "  curl -fsSL https://claude.ai/install.sh | bash"
    echo ""
    echo "Press Enter to close."
    read
    exit 1
fi

echo "Claude binary: \$(command -v "$CLAUDE_EXEC")"
echo "Working directory: \$(pwd)"
echo ""

# Use --settings to point Claude at our WSL-only settings file. This is
# needed because when cwd is under /mnt/c/Users/<user>/ Claude walks up
# and finds %USERPROFILE%/.claude/settings.json which has a Windows-path
# statusLine command that Linux node cannot execute.
KT_SETTINGS="\$HOME/.local/share/kivun-terminal/settings.json"

# Resume-flag safety net (v1.5.6). When the flags ask to resume a previous
# conversation (--continue / -c / --resume / -r) but THIS folder has no prior
# session, Claude Code prints "No conversation found to continue" and exits
# immediately. The user-visible result was a terminal that opened and died on
# its own — exactly what the picker's "Continue last" option, or a pinned
# CLAUDE_FLAGS=--continue in config.txt, triggers on a fresh folder. Instead of
# leaving a dead window, we detect that fast non-zero exit and reopen a FRESH
# session with the resume flag stripped. The retry runs at most once.
#
# The flags (one array entry per word) and the prompt, as kivun_split_flags in
# kivun-launch.sh set them. \`declare -p\` writes them quoted, so nothing in
# them runs as a command.
$(declare -p KIVUN_ARGS KIVUN_PROMPT)
KIVUN_FRESH=0

run_claude() {
    # \$1 = 1: leave out the resume flags (and the id after --resume). One word
    # per line, so a quoted value that only mentions such a flag stays whole.
    if [ "\$1" = "1" ]; then
        mapfile -t KIVUN_ARGS < <(printf '%s\n' "\${KIVUN_ARGS[@]}" \
            | sed -E ':a; /^(--continue|-c|--resume=.*)\$/d; /^(--resume|-r)\$/{\$d;N;/\n-/!d;s/^[^\n]*\n//;ba}')
    fi
    if [ -n "\$KIVUN_PROMPT" ]; then
        $CLAUDE_EXEC --settings "\$KT_SETTINGS" --append-system-prompt "\$KIVUN_PROMPT" "\${KIVUN_ARGS[@]}"
    else
        $CLAUDE_EXEC --settings "\$KT_SETTINGS" "\${KIVUN_ARGS[@]}"
    fi
}

# Spaces inside a word become _ here, so only whole words count as a flag.
case " \${KIVUN_ARGS[*]// /_} " in
    *" --continue "*|*" -c "*|*" --resume "*|*" -r "*|*" --resume="*) KIVUN_RESUMING=1 ;;
    *) KIVUN_RESUMING=0 ;;
esac

KIVUN_START=\$(date +%s 2>/dev/null || echo 0)
run_claude "\$KIVUN_FRESH"
EXIT_CODE=\$?
KIVUN_END=\$(date +%s 2>/dev/null || echo 0)

# Only retry when we actually asked to resume, Claude failed, and it failed
# FAST (<10s) — i.e. it never became an interactive session. A real session the
# user worked in and then quit lasts longer than that and is never retried.
if [ "\$EXIT_CODE" -ne 0 ] && [ "\$KIVUN_RESUMING" = "1" ] && [ \$(( KIVUN_END - KIVUN_START )) -lt 10 ]; then
    KIVUN_FRESH=1
    echo ""
    echo "==============================================="
    echo " No previous conversation found in this folder."
    echo " Starting a fresh Claude session instead..."
    echo "==============================================="
    echo ""
    run_claude "\$KIVUN_FRESH"
    EXIT_CODE=\$?
fi

echo ""
echo "==============================================="
echo " Claude exited with code \$EXIT_CODE"
echo " Type 'claude' to return to Claude, or 'exit' to close."
echo " הקלידו claude כדי לחזור, או exit כדי לסגור"
echo "==============================================="
# Drop to an interactive shell instead of closing the window, so the user can
# run commands (updates, git, etc.) and type 'claude' to come back. The rcfile
# defines a claude() that re-runs the SAME wrapped invocation (BiDi wrapper +
# --settings redirect + language prompt + flags).
exec bash --rcfile "$RC_TMP" -i
LAUNCHEOF
chmod +x "$LAUNCH_TMP"
log "SUCCESS - Launch script created: $LAUNCH_TMP (prompt length: ${#KIVUN_PROMPT}, flag words: ${#KIVUN_ARGS[@]})"

# Companion rcfile sourced by that interactive shell. Unquoted heredoc: bake in
# $CLAUDE_EXEC, the prompt and the flags now (the same declare -p lines as in the
# launch script); \$KT_SETTINGS and \$@ resolve at runtime in the child shell. `command`
# calls the real binary so the claude() function can't recurse into itself when
# CLAUDE_EXEC is the bare name "claude".
rm -f "$RC_TMP" 2>/dev/null
cat > "$RC_TMP" << RCEOF
[ -f "\$HOME/.bashrc" ] && . "\$HOME/.bashrc"
KT_SETTINGS="\$HOME/.local/share/kivun-terminal/settings.json"
$(declare -p KIVUN_ARGS KIVUN_PROMPT)
claude() {
    if [ -n "\$KIVUN_PROMPT" ]; then
        command $CLAUDE_EXEC --settings "\$KT_SETTINGS" --append-system-prompt "\$KIVUN_PROMPT" "\${KIVUN_ARGS[@]}" "\$@"
    else
        command $CLAUDE_EXEC --settings "\$KT_SETTINGS" "\${KIVUN_ARGS[@]}" "\$@"
    fi
    echo ""
    echo " Type 'claude' to return, or 'exit' to close this window."
    echo " הקלידו claude כדי לחזור, או exit כדי לסגור"
}
RCEOF
chmod +x "$RC_TMP" 2>/dev/null
log "SUCCESS - RC script created: $RC_TMP"

# v1.1.17: WSLg picks the Windows-side taskbar icon by matching a
# launched window's WM_CLASS (or Wayland app_id) against installed
# .desktop files' StartupWMClass entries. Setting _NET_WM_ICON via
# python-xlib (the v1.1.7 path below) works under VcXsrv but is
# ignored by WSLg's RDP icon channel — so users on the default
# (USE_VCXSRV=false) configuration saw a blank title-bar/taskbar icon.
#
# Fix: register a kivun-terminal.desktop in ~/.local/share/applications/
# pointing to our PNG, then launch Konsole with --name kivun-terminal
# so its WM_CLASS becomes "kivun-terminal". WSLg matches that class
# against the .desktop StartupWMClass and uses our PNG for the icon.
#
# Newer Konsole (Qt6, e.g. Ubuntu "questing"/"resolute" under Wayland) removed
# the X11 --name option and aborts with "Unknown option 'name'" — which made
# the terminal window never open at all. Probe once and only pass --name where
# this Konsole accepts it; without it we lose the custom WM_CLASS (taskbar icon
# grouping) but the window opens, which matters far more.
# DISPLAY BACKEND — XWayland (xcb) is the default. It is REQUIRED for keyboard
# switching, AND it fixes the "window only in the taskbar / minimized" bug.
#
# Hard-won lesson (v1.5.9 -> v1.5.15, verified live on real machines): plain
# WSLg/Wayland CANNOT do live keyboard-layout switching — the window shows but
# Alt+Shift does nothing (confirmed TWICE from a clean state). Switching only
# works when Konsole is an X11 client (xcb) so the launcher's setxkbmap us,<rtl>
# + Alt+Shift toggle applies. The last v1.4 "just worked" because older Ubuntu
# ran Konsole on X11 BY DEFAULT; newer Ubuntu defaults Qt6 to Wayland — THAT is
# the real regression. Forcing xcb also lets xdotool/wmctrl find + un-minimize
# the window. NOTE: v1.5.14 wrongly flipped this to Wayland after a test that was
# contaminated by leftover X-server state (and a tabbed-into old window). Only
# trust a CLEAN test: reset WSLg (wsl --shutdown) AND close every Konsole window.
#   auto (default) - force xcb when the probe passes (safe fallback if missing)
#   on             - force xcb without probing
#   off            - plain Wayland; window may hide and Alt+Shift will NOT switch
KIVUN_FORCE_XCB="auto"
if [ -f "$SCRIPT_DIR/config.txt" ]; then
    val=$(grep -E '^[[:space:]]*KIVUN_FORCE_XCB[[:space:]]*=' "$SCRIPT_DIR/config.txt" 2>/dev/null | tail -1 \
        | sed -e 's/^[[:space:]]*KIVUN_FORCE_XCB[[:space:]]*=[[:space:]]*//' -e 's/\r$//' -e 's/[[:space:]]*$//')
    [ -n "$val" ] && KIVUN_FORCE_XCB="$val"
fi
if [ "$KIVUN_FORCE_XCB" = "off" ]; then
    log "INFO - KIVUN_FORCE_XCB=off; plain Wayland backend (Alt+Shift switching will NOT work)"
elif [ "$KIVUN_FORCE_XCB" = "on" ]; then
    export QT_QPA_PLATFORM=xcb
    log "INFO - KIVUN_FORCE_XCB=on; forcing Konsole onto Xwayland (xcb)"
elif timeout 10 env QT_QPA_PLATFORM=xcb konsole --version >/dev/null 2>&1; then
    export QT_QPA_PLATFORM=xcb
    log "SUCCESS - Konsole on Xwayland (xcb): window visible/manageable + Alt+Shift switching works"
else
    log "WARNING - xcb plugin unavailable; keeping Wayland (window may hide, Alt+Shift won't switch)"
fi

KIVUN_NAME_OPT="--name kivun-terminal"
if ! timeout 10 konsole --name kivun-terminal --version >/dev/null 2>&1; then
    KIVUN_NAME_OPT=""
    log "INFO - Konsole rejects --name (Qt6/Wayland); launching without it"
fi

# v1.5.10: Konsole FORKS by default. On WSLg (confirmed, Konsole 25.12 + Ubuntu
# 25.10/26.04) the launched process hands the window off to a forked/daemon
# instance — so the window we find+size+raise at launch is destroyed moments
# later and replaced by an UNMANAGED window that comes up minimized/never
# presented. --nofork keeps the real window owned by the launched pid so our
# size/raise/activate sticks to the window that survives. --separate forces a
# fresh instance (window mode never wants to join a daemon). Both are probed so
# a Konsole build that lacks either flag still launches.
KIVUN_KONSOLE_OPTS=""
if timeout 10 konsole --nofork --version >/dev/null 2>&1; then
    KIVUN_KONSOLE_OPTS="--nofork"
    log "INFO - Konsole supports --nofork; using it so the managed window survives (no fork hand-off)"
fi
if timeout 10 konsole --separate --version >/dev/null 2>&1; then
    KIVUN_KONSOLE_OPTS="$KIVUN_KONSOLE_OPTS --separate"
    log "INFO - Konsole supports --separate; using it so a fresh instance owns the window"
fi
ICON_PNG_DEPLOY="$(dirname "$0")/kivun-icon.png"
if [ -f "$ICON_PNG_DEPLOY" ]; then
    DESKTOP_DIR="$HOME/.local/share/applications"
    mkdir -p "$DESKTOP_DIR"
    cat > "$DESKTOP_DIR/kivun-terminal.desktop" <<DESKEOF
[Desktop Entry]
Type=Application
Name=Kivun Terminal
Comment=Claude Code with full RTL/BiDi rendering
Exec=konsole $KIVUN_NAME_OPT --profile KivunTerminal
Icon=$ICON_PNG_DEPLOY
Terminal=false
Categories=Utility;TerminalEmulator;
StartupWMClass=kivun-terminal
DESKEOF
    # Refresh the desktop-database cache so WSLg's xdg lookup sees
    # the new entry. Best-effort: the binary may not be installed,
    # in which case the entry is still discoverable via plain file
    # scan (slower but works).
    if command -v update-desktop-database >/dev/null 2>&1; then
        update-desktop-database "$DESKTOP_DIR" >> "$LOG_FILE" 2>&1
    fi
    log "SUCCESS - .desktop registered: $DESKTOP_DIR/kivun-terminal.desktop"
else
    log "WARNING - kivun-icon.png missing; cannot register .desktop entry"
fi

# Decide: open a NEW WINDOW, or add a TAB to an existing Kivun window?
# Tab mode needs the managed bus AND a Konsole already registered on it (one
# we can drive over D-Bus). We detect that by asking the bus for an
# org.kde.konsole-<pid> service — not just pgrep — so we never try to tab into
# a konsole that isn't reachable (e.g. one started before this version, or on
# a different bus); those just get a fresh window.
KIVUN_MODE="window"
KIVUN_SVC=""
if [ "$KIVUN_TABBED" = "on" ] && [ -n "$DBUS_SESSION_BUS_ADDRESS" ] \
   && command -v dbus-send >/dev/null 2>&1; then
    KIVUN_SVC="$(dbus-send --session --print-reply --dest=org.freedesktop.DBus \
        /org/freedesktop/DBus org.freedesktop.DBus.ListNames 2>/dev/null \
        | grep -oE 'org\.kde\.konsole-[0-9]+' | head -1)"
    [ -n "$KIVUN_SVC" ] && KIVUN_MODE="tab"
fi

# setsid detaches Konsole into a new session so it survives the parent bash
# dying (e.g. user closes the cmd.exe window or the wsl bridge exits). Without
# it, closing the launcher's console window sent SIGHUP to Konsole and killed
# the live Claude session. --name kivun-terminal sets WM_CLASS res_name (Qt
# arg); combined with the kivun-terminal.desktop StartupWMClass above, WSLg
# uses kivun-icon.png as the taskbar icon.
if [ "$KIVUN_MODE" = "tab" ]; then
    log "INFO - Existing Konsole on bus ($KIVUN_SVC) — adding a new tab via D-Bus (KIVUN_TABBED=on)"
    # Konsole's `--new-tab` flag does NOT reliably attach to a running instance
    # under WSLg (it falls back to a new window). The reliable path is Konsole's
    # D-Bus API: create a session (tab) in the window with our profile + the
    # chosen working directory, then exec the launch script inside it. $PWD is
    # the already-resolved target folder (we cd'd to $WSL_PATH earlier).
    #
    # NOTE: the profile arg here is the profile's *Name* ("Kivun Terminal"),
    # NOT the filename ("KivunTerminal"). The CLI `--profile` matches the
    # filename, but Konsole's D-Bus newSession matches the Name= field; passing
    # the filename silently falls back to the black Built-in profile.
    KIVUN_SID="$(dbus-send --session --print-reply --dest="$KIVUN_SVC" /Windows/1 \
        org.kde.konsole.Window.newSession string:"Kivun Terminal" string:"$PWD" 2>/dev/null \
        | awk '/int32/{print $NF}')"
    if [ -n "$KIVUN_SID" ]; then
        log "SUCCESS - Created tab session $KIVUN_SID in $KIVUN_SVC (dir: $PWD)"
        # Focus the new tab (best-effort).
        dbus-send --session --dest="$KIVUN_SVC" /Windows/1 \
            org.kde.konsole.Window.setCurrentSession int32:"$KIVUN_SID" >/dev/null 2>&1
        # Give the tab's shell a moment to come up, then exec the launch script
        # in it (runCommand types+runs it; --print-reply makes dbus-send wait).
        sleep 2
        dbus-send --session --print-reply --dest="$KIVUN_SVC" /Sessions/"$KIVUN_SID" \
            org.kde.konsole.Session.runCommand string:"exec \"$LAUNCH_TMP\"" >/dev/null 2>&1
        KPID=0
    else
        log "WARNING - D-Bus newSession failed; falling back to a new window"
        KIVUN_MODE="window"
    fi
fi

if [ "$KIVUN_MODE" = "window" ]; then
    log "INFO - Launching Konsole with KivunTerminal profile (WM_CLASS=kivun-terminal)"
    log "INFO - Command: setsid konsole $KIVUN_KONSOLE_OPTS $KIVUN_NAME_OPT --profile KivunTerminal -e $LAUNCH_TMP"
    # $KIVUN_KONSOLE_OPTS (--nofork --separate) keeps the window owned by THIS pid
    # so the size/raise/activate below sticks (see the probe above). Without it
    # Konsole forks and the window we manage is replaced by an unmanaged one.

    # WSLg cold-start guard (v1.6.1). On a cold or long-idle WSLg the X display
    # (Xwayland, which Konsole uses via xcb) can take a moment to answer, and
    # launching Konsole before it is ready is a known cause of a window that
    # opens then dies within ~30s on the first few tries (confirmed from a field
    # log). Wait — bounded, ~10s max — for the display to answer once, then
    # launch. Only runs when a probe tool is present, and always falls through
    # after the timeout so a healthy launch is never delayed for long.
    if command -v xdpyinfo >/dev/null 2>&1 || command -v xset >/dev/null 2>&1; then
        # Short by design: a ready display answers in well under a second (common
        # case = instant break). If it's still down after ~6s we launch anyway and
        # let the auto-retry below catch a window that then dies. timeout 1 keeps a
        # hung probe from stalling the launch.
        _kd_i=0
        while [ $_kd_i -lt 12 ]; do
            if { command -v xdpyinfo >/dev/null 2>&1 && DISPLAY="$DISPLAY" timeout 1 xdpyinfo >/dev/null 2>&1; } \
               || { command -v xset >/dev/null 2>&1 && DISPLAY="$DISPLAY" timeout 1 xset q >/dev/null 2>&1; }; then
                log "INFO - WSLg display ready (cold-start guard, ${_kd_i} probes)"
                break
            fi
            sleep 0.4
            _kd_i=$((_kd_i + 1))
        done
        [ $_kd_i -ge 12 ] && log "WARNING - WSLg display not confirmed ready in ~6s; launching anyway (auto-retry will cover a fast death)"
    fi

    setsid konsole $KIVUN_KONSOLE_OPTS $KIVUN_NAME_OPT --profile KivunTerminal -e "$LAUNCH_TMP" </dev/null >> "$LOG_FILE" 2>&1 &
    KPID=$!
    KIVUN_LAUNCH_T0=$(date +%s 2>/dev/null || echo 0)
    if [ $KPID -gt 0 ]; then
        log "SUCCESS - Konsole started with PID: $KPID"
    else
        log "ERROR - Failed to start Konsole!"
        log "ERROR - Check if konsole is installed: command -v konsole"
        command -v konsole >> "$LOG_FILE" 2>&1
        exit 1
    fi
fi

if [ "$KIVUN_MODE" = "tab" ]; then
    # Tab mode: the window already exists and is sized/iconed/named. Just
    # bring it to the front so the new tab is visible. Skip all geometry.
    log "INFO - Tab mode: activating existing Kivun window, skipping geometry/icon"
    sleep 1
    if command -v xdotool >/dev/null 2>&1; then
        WID=$(xdotool search --class kivun-terminal 2>/dev/null | head -1)
        [ -z "$WID" ] && WID=$(xdotool search --class konsole 2>/dev/null | head -1)
        if [ -n "$WID" ]; then
            # A reused window is frequently MINIMIZED (the user minimized it, or
            # WSLg mapped it minimized). windowactivate ALONE does not un-minimize
            # it, so the new tab lands in an invisible window — the field-confirmed
            # "reopen shows nothing" bug. Run the SAME un-hide/map/raise sequence
            # the cold-start path uses (remove,hidden + windowmap + activate --sync
            # + raise + wmctrl -a) so the window actually comes back to the front.
            # NOTE: a truly WSLg-"wedged" window cannot be recovered by any X call
            # (verified: every call reports success yet the window stays hidden) —
            # that case still needs the one-click "Repair Kivun Display"
            # (wsl --shutdown). This only fixes the ordinary-minimized reuse case.
            command -v wmctrl >/dev/null 2>&1 && wmctrl -i -r "$WID" -b remove,hidden 2>/dev/null
            xdotool windowmap "$WID" 2>/dev/null
            xdotool windowactivate --sync "$WID" 2>/dev/null
            xdotool windowraise "$WID" 2>/dev/null
            command -v wmctrl >/dev/null 2>&1 && wmctrl -i -a "$WID" 2>/dev/null
            log "SUCCESS - Reused Kivun window un-minimized + raised (ID: $WID)"
        else
            log "WARNING - Could not find existing Kivun window to activate"
        fi
    fi
else
log "INFO - Waiting 3 seconds for Konsole window to appear"
sleep 3

# --- Determine target geometry for Konsole ---
# Priority:
#   1. PRIMARY_MON arg from Windows ("X Y W H") — most accurate, Windows knows
#      the real primary monitor and taskbar.
#   2. xrandr with "connected primary" tag — works on WSLg (single virtual
#      screen), sometimes on VcXsrv.
#   3. Xinerama head #0 — VcXsrv exposes this with per-Windows-monitor info.
#   4. Fall back to 100% 100% / 0,0 (legacy behavior — spans all monitors).
TARGET_X=""; TARGET_Y=""; TARGET_W=""; TARGET_H=""
if [ -n "$PRIMARY_MON" ]; then
  read -r TARGET_X TARGET_Y TARGET_W TARGET_H <<< "$PRIMARY_MON"
  log "INFO - Using Windows primary monitor bounds: ${TARGET_W}x${TARGET_H} at +${TARGET_X}+${TARGET_Y}"
elif command -v xrandr >/dev/null 2>&1; then
  GEOM=$(xrandr --query 2>/dev/null | awk '
    / connected primary / {
      for (i=1; i<=NF; i++) {
        if ($i ~ /^[0-9]+x[0-9]+\+[0-9]+\+[0-9]+$/) { print $i; exit }
      }
    }')
  if [ -n "$GEOM" ]; then
    TARGET_W=${GEOM%%x*}; rest=${GEOM#*x}
    TARGET_H=${rest%%+*}; rest=${rest#*+}
    TARGET_X=${rest%%+*}; TARGET_Y=${rest#*+}
    log "INFO - Using xrandr primary: ${TARGET_W}x${TARGET_H} at +${TARGET_X}+${TARGET_Y}"
  fi
fi
if [ -z "$TARGET_W" ] && command -v xdpyinfo >/dev/null 2>&1; then
  # VcXsrv Xinerama fallback. Each "head #N: WxH @ X,Y" line is a monitor.
  # On Windows, the primary monitor is always at coord (0,0) — prefer that
  # head over head #0, since Xinerama head-ordering is VcXsrv-internal and
  # doesn't always map head #0 to primary.
  PRIMARY_HEAD=$(xdpyinfo -ext XINERAMA 2>/dev/null | awk '
    /head #[0-9]+:/ {
      # $3 = "WIDTHxHEIGHT", $5 = "X,Y"
      if ($5 == "0,0") { print $3, $5; exit }
    }')
  if [ -z "$PRIMARY_HEAD" ]; then
    PRIMARY_HEAD=$(xdpyinfo -ext XINERAMA 2>/dev/null | awk '/head #0:/ {print $3, $5; exit}')
  fi
  if [ -n "$PRIMARY_HEAD" ]; then
    SIZE=${PRIMARY_HEAD% *}
    POS=${PRIMARY_HEAD#* }
    TARGET_W=${SIZE%%x*}
    TARGET_H=${SIZE#*x}
    TARGET_X=${POS%%,*}
    TARGET_Y=${POS#*,}
    log "INFO - Using Xinerama primary: ${TARGET_W}x${TARGET_H} at +${TARGET_X}+${TARGET_Y}"
  fi
fi

if command -v wmctrl >/dev/null 2>&1; then
  log "INFO - Using wmctrl for window management"
  wmctrl -r "Konsole" -N "Kivun Terminal" 2>/dev/null
  # Skip wmctrl's own maximize — it maximizes across the virtual screen
  # (spanning all monitors). We size/position manually via xdotool below.
  log "SUCCESS - Window renamed via wmctrl"
else
  log "WARNING - wmctrl not available"
fi

if command -v xdotool >/dev/null 2>&1; then
  log "INFO - Using xdotool for window management"
  # Find the window that ACTUALLY SURVIVES. With --nofork, KPID owns the real
  # window, so search by --pid first (most reliable; immune to the fork hand-off
  # that left a stale class match on WSLg). Retry briefly because the window can
  # take a moment to map. Fall back to the kivun-terminal class, then konsole.
  # Retry for ~15s: Kivun's window can take longer to map than a trivial X app
  # on a cold start (npm install + BiDi wrapper + Claude TUI spin up first), per
  # the v1.5.10 field verification. Cheap — the loop exits as soon as it's found.
  WID=""
  for _try in $(seq 1 15); do
    [ -n "$KPID" ] && WID=$(xdotool search --pid "$KPID" 2>/dev/null | tail -1)
    [ -z "$WID" ] && WID=$(xdotool search --class kivun-terminal 2>/dev/null | tail -1)
    [ -z "$WID" ] && WID=$(xdotool search --class konsole 2>/dev/null | tail -1)
    [ -n "$WID" ] && break
    sleep 1
  done
  if [ -n "$WID" ]; then
    log "SUCCESS - Found Konsole window (ID: $WID)"
    xdotool set_window --name "Kivun Terminal" "$WID" 2>/dev/null

    # Re-apply the keyboard layout now that the window actually exists. The
    # early setxkbmap (run before Konsole opened) can be dropped by WSLg
    # before the window grabs focus, leaving the first Alt+Shift doing
    # nothing ("stuck on Hebrew"). Focus the window, then re-apply so the
    # toggle is reliable from the first keystroke.
    xdotool windowactivate "$WID" 2>/dev/null
    apply_kivun_keyboard

    # Override the X server's default window icon (VcXsrv shows its own
    # X if the client doesn't set _NET_WM_ICON; Konsole sets only an
    # empty NAME). Best-effort: silently skip if python deps or icon
    # file are missing — the launcher already works without it.
    ICON_DIR="$(dirname "$0")"
    ICON_PNG="${ICON_DIR}/kivun-icon.png"
    ICON_PY="${ICON_DIR}/kivun-set-icon.py"
    if [ -f "$ICON_PNG" ] && [ -f "$ICON_PY" ] && command -v python3 >/dev/null 2>&1; then
      if python3 -c "import Xlib, PIL" 2>/dev/null; then
        if python3 "$ICON_PY" "$WID" "$ICON_PNG" >> "$LOG_FILE" 2>&1; then
          log "SUCCESS - Window icon set from $ICON_PNG"
        else
          log "WARNING - Setting window icon failed (see log above)"
        fi
      else
        log "INFO - Skipping icon override (python3-xlib + python3-pil not installed)"
      fi
    else
      log "INFO - Skipping icon override (icon assets not deployed)"
    fi

    if [ -n "$TARGET_W" ]; then
      # Unmaximize first so size/move take effect reliably
      wmctrl -i -r "$WID" -b remove,maximized_vert,maximized_horz 2>/dev/null
      # Size window to 80% of primary monitor and center it within that
      # monitor's bounds. Integer math via shell arithmetic expansion.
      WIN_W=$(( TARGET_W * 80 / 100 ))
      WIN_H=$(( TARGET_H * 80 / 100 ))
      WIN_X=$(( TARGET_X + (TARGET_W - WIN_W) / 2 ))
      WIN_Y=$(( TARGET_Y + (TARGET_H - WIN_H) / 2 ))
      xdotool windowmove "$WID" "$WIN_X" "$WIN_Y" 2>/dev/null
      xdotool windowsize "$WID" "$WIN_W" "$WIN_H" 2>/dev/null
      log "SUCCESS - Konsole sized to ${WIN_W}x${WIN_H} at +${WIN_X}+${WIN_Y} (80% of primary ${TARGET_W}x${TARGET_H})"
    else
      # No monitor info: instead of trusting WSLg's default placement (which on
      # some PCs maps the window minimized or off-screen — "it's in the taskbar
      # but I can't make it appear"), put it at a guaranteed-on-screen spot.
      xdotool windowmove "$WID" 60 60 2>/dev/null
      xdotool windowsize "$WID" 1100 720 2>/dev/null
      log "INFO - No monitor info; placed Konsole at a safe on-screen default (60,60 1100x720)"
    fi

    # Force the window to a visibly-mapped, foreground state. Symptom this
    # fixes (reported on multiple PCs): the Konsole window shows in the Windows
    # taskbar but comes up MINIMIZED/hidden and won't restore on click. WSLg can
    # map a new window minimized; un-hide it, map it, then raise+activate (with
    # --sync so activation completes) so it actually appears. All best-effort.
    command -v wmctrl >/dev/null 2>&1 && wmctrl -i -r "$WID" -b remove,hidden 2>/dev/null
    xdotool windowmap "$WID" 2>/dev/null
    xdotool windowactivate --sync "$WID" 2>/dev/null
    xdotool windowraise "$WID" 2>/dev/null
    command -v wmctrl >/dev/null 2>&1 && wmctrl -i -a "$WID" 2>/dev/null
    log "INFO - Forced Konsole window visible (un-minimized, mapped, raised, activated)"

    # v1.5.13 — the actual cure for "the new version won't switch Hebrew/English
    # on first launch". v1.5.12 installs setxkbmap (the package was missing), but
    # applying the layout *before* the window has focus doesn't stick: WSLg drops
    # it as the new window grabs focus and while Claude's TUI is still spinning up
    # (cold start). The early applies above run too soon. Verified live on the
    # resolute box: re-applying setxkbmap against the *focused* window a few
    # seconds in fixes it instantly. Do that here in the background so the session
    # isn't delayed — re-focus + re-apply a few times over the first ~10s, and
    # STOP as soon as the RTL group is actually loaded (so we don't keep resetting
    # the active group once the toggle works and the user is typing).
    # xcb-only: on plain Wayland (the v1.5.14 default) WSLg drives the Alt+Shift
    # toggle and xdotool can't manage the window anyway, so this X11 re-apply is
    # neither needed nor possible. Only run it when xcb was explicitly forced.
    if [ "${QT_QPA_PLATFORM:-}" = "xcb" ] && command -v setxkbmap >/dev/null 2>&1 \
       && case "$KIVUN_KBD_LAYOUTS" in *,*) true ;; *) [ "$KBD_PRIMARY" != "us" ] ;; esac; then
      # v1.5.18 — arm the layout the INSTANT the window is focusable, with NO
      # pre-sleep. The old loop slept 2s before its first re-apply, so between the
      # window appearing (and accepting keystrokes) and that first apply there was
      # a ~2s dead zone: the focus-grab had already dropped the early layout, so
      # Alt+Shift in that window did nothing ("had to press it a few times before
      # it switched"). Now we apply immediately, then poll on a short interval and
      # re-apply ONLY when the layout was actually dropped — re-applying resets the
      # active group to the first (English), so once the cycle is loaded we must
      # NOT keep re-applying or we'd yank a typing user back to English. Stop once
      # the FULL intended cycle (order + count) has stayed loaded for a few polls
      # in a row: that survives a late cold-start drop (TUI still spinning up)
      # without resetting the user's group, and a multi-language cycle that XKB
      # silently shortened keeps retrying instead of falsely claiming success.
      (
        xdotool windowactivate "$WID" 2>/dev/null
        apply_kivun_keyboard
        _kb_stable=0; _kbtry=0
        while [ "$_kbtry" -lt 24 ]; do
          _kbtry=$((_kbtry + 1))
          _kb_loaded=$(setxkbmap -query 2>/dev/null | sed -n 's/^layout:[[:space:]]*//p' | tr -d '[:space:]')
          if [ -n "$KIVUN_KBD_LAYOUTS" ] && [ "$_kb_loaded" = "$KIVUN_KBD_LAYOUTS" ]; then
            _kb_stable=$((_kb_stable + 1))
            [ "$_kb_stable" -ge 3 ] && break
          else
            xdotool windowactivate "$WID" 2>/dev/null
            apply_kivun_keyboard
            _kb_stable=0
          fi
          sleep 0.25
        done
        # Phase 2 (v1.6.3) — the fast settle above locks the layout in the first
        # ~6s then EXITS. But on a COLD start Claude's TUI keeps spinning up for
        # 15-60s (npm + BiDi wrapper + init), and WSLg can DROP the layout again
        # when the TUI grabs the terminal / re-syncs the keyboard — with nothing
        # left to re-arm it, the toggle went "dead for up to a minute" until the
        # user mashed the switch key. Keep a LOW-COST watch running through the
        # cold-start window: poll ~1s and re-apply ONLY when the cycle was actually
        # dropped (an intact layout is never touched, so a typing user is never
        # yanked back to English). ~90s total covers the slowest first-run TUI
        # spin-up; steady state does not drop, so we then stop.
        if [ -n "$KIVUN_KBD_LAYOUTS" ]; then
          _kbwatch=0
          while [ "$_kbwatch" -lt 84 ]; do
            _kbwatch=$((_kbwatch + 1))
            sleep 1
            _kb_loaded=$(setxkbmap -query 2>/dev/null | sed -n 's/^layout:[[:space:]]*//p' | tr -d '[:space:]')
            [ "$_kb_loaded" = "$KIVUN_KBD_LAYOUTS" ] && continue
            xdotool windowactivate "$WID" 2>/dev/null
            apply_kivun_keyboard
          done
        fi
      ) >> "$LOG_FILE" 2>&1 &
      log "INFO - Keyboard: scheduled post-focus layout re-apply (cold-start settle + ~90s watch, xcb)"
    fi
  else
    log "WARNING - Could not find Konsole window with xdotool"
  fi
else
  log "WARNING - xdotool not available"
fi
fi  # end window-mode geometry/icon block (skipped in tab mode)

# v1.4.0: type any startup slash commands the HTA picker recorded into
# the running Konsole/Claude window. Background subshell so the main
# launcher continues to wait on Konsole. Best-effort — silently skips
# if xdotool is missing, the file is gone, or the Konsole window can't
# be found.
TYPER_PID=""
if [ -n "$STARTUP_CMDS_FILE" ] && [ -f "$STARTUP_CMDS_FILE" ] && command -v xdotool >/dev/null 2>&1; then
  log "INFO - Startup commands file: $STARTUP_CMDS_FILE — will type after Claude is ready"
  (
    # Wait for Claude to be ready for input. 5s is the empirical lower
    # bound on a warm WSL2; on a cold start the user will see the
    # commands type a second or two after the Claude prompt appears.
    sleep 5
    # Type only into the Konsole THIS launch opened, found by its process id:
    # window mode -> $KPID (Konsole runs --nofork, so it owns its window);
    # tab mode -> the pid in the D-Bus name org.kde.konsole-<pid> we added the
    # tab to. A class match alone returns the first Kivun/Konsole window,
    # which can be another project's window. Retry like the raise loop above
    # (a cold-start window can take a few seconds to map).
    _typer_pid="$KPID"
    [ "$KIVUN_MODE" = "tab" ] && _typer_pid="${KIVUN_SVC##*-}"
    KIVUN_WID=""
    case "$_typer_pid" in
      ''|0|*[!0-9]*) ;;
      *) for _try in $(seq 1 10); do
           KIVUN_WID=$(xdotool search --pid "$_typer_pid" 2>/dev/null | tail -1)
           [ -n "$KIVUN_WID" ] && break
           sleep 1
         done ;;
    esac
    # No pid match: use a class match only when it is the ONLY such window.
    if [ -z "$KIVUN_WID" ]; then
      for _cls in kivun-terminal konsole; do
        _ids=$(xdotool search --class "$_cls" 2>/dev/null)
        if [ "$(printf '%s\n' "$_ids" | grep -c .)" = "1" ]; then
          KIVUN_WID="$_ids"; break
        fi
      done
    fi
    if [ -n "$KIVUN_WID" ]; then
      while IFS= read -r line; do
        [ -z "$line" ] && continue
        log "INFO - Typing startup command: $line"
        xdotool type --window "$KIVUN_WID" --delay 25 "$line" 2>/dev/null
        xdotool key --window "$KIVUN_WID" Return 2>/dev/null
        sleep 1
      done < "$STARTUP_CMDS_FILE"
    else
      log "WARNING - Could not find this launch's Konsole window for startup commands (not typed)"
    fi
    # One-shot: clear the file so the next launch starts fresh unless
    # the user re-enters commands in the picker.
    rm -f "$STARTUP_CMDS_FILE" 2>/dev/null
  ) &
  TYPER_PID=$!
fi

if [ "$KIVUN_MODE" = "window" ]; then
    log "INFO - Waiting for Konsole process to complete"
    wait $KPID
    KIVUN_ALIVE=$(( $(date +%s 2>/dev/null || echo 0) - ${KIVUN_LAUNCH_T0:-0} ))
    log "COMPLETE - Bash launcher finished (Konsole process ended after ${KIVUN_ALIVE}s)"
    # WSLg cold-start auto-retry (v1.6.1). Since v1.6.0 a healthy Kivun window
    # NEVER closes on its own — when Claude ends it drops to an interactive shell
    # and waits for 'exit'. So a Konsole that DIES within KIVUN_COLD_GUARD seconds
    # of launching is a WSLg cold-start flake, not the user quitting. Relaunch
    # (bounded, via a clean re-exec of this same script) so the launcher rides out
    # the cold start instead of the user retrying by hand. Field log: early
    # windows died ~30s in and stabilized by the ~5th try. The retry counter is
    # carried in the environment so it can never loop forever.
    KIVUN_COLD_GUARD=45
    KIVUN_COLD_MAX=3
    KIVUN_COLD_RETRY="${KIVUN_COLD_RETRY:-0}"
    # Guard on a real, positive launch timestamp so a broken clock (date -> 0)
    # can never read as a 0s "flake" and spuriously relaunch.
    if [ "${KIVUN_LAUNCH_T0:-0}" -gt 0 ] && [ "$KIVUN_ALIVE" -ge 0 ] && [ "$KIVUN_ALIVE" -lt "$KIVUN_COLD_GUARD" ] && [ "$KIVUN_COLD_RETRY" -lt "$KIVUN_COLD_MAX" ]; then
        KIVUN_COLD_RETRY=$((KIVUN_COLD_RETRY + 1))
        log "WARNING - Konsole died in ${KIVUN_ALIVE}s (<${KIVUN_COLD_GUARD}s): WSLg cold-start flake. Auto-relaunch ${KIVUN_COLD_RETRY}/${KIVUN_COLD_MAX}"
        sleep 2
        export KIVUN_COLD_RETRY
        exec bash "$0" "$@"
    fi
else
    # Tab mode: the tab belongs to the already-running Konsole, so there is no
    # window of ours to wait on. Let any startup-command typing finish before
    # the launcher (and its WSL bridge) exits — otherwise the bridge closing
    # could SIGHUP the typist mid-type — then return promptly.
    [ -n "$TYPER_PID" ] && wait "$TYPER_PID" 2>/dev/null
    log "COMPLETE - Bash launcher finished (tab dispatched to existing window)"
fi
