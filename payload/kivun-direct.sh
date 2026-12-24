#!/bin/bash
# kivun-direct.sh — fallback runner used when Konsole cannot start.
# Invoked from kivun-terminal.bat's :run_direct path.
# $1 = Linux work directory (already wslpath-converted by the launcher)
# $2 = Claude system-prompt string (language-specific)
# $3 = Optional one-time --continue / --resume from the folder picker.
# KIVUN_CLAUDE_FLAGS (environment, through WSLENV) = CLAUDE_FLAGS from config.txt;
#      a flag text with quotes in it cannot travel inside a quoted argument.
#
# We resolve the claude binary explicitly. The Anthropic curl installer
# drops claude at ~/.local/bin/claude, which is NOT on the default PATH
# for non-interactive bash invocations - so a bare `claude` call from
# the .bat fallback would fail even when claude IS installed.
set -u

# v1.1.15: defense-in-depth root-user guard. The Windows .bat now passes
# --user <non-root-user> to wsl, so this script should never run as root
# in normal flow. But if upstream WSL changes break the .bat detection,
# OR someone invokes this script directly via `wsl --user root -- bash
# kivun-direct.sh`, refuse cleanly with the same fix-instructions that
# kivun-launch.sh shows. Claude Code refuses to start with
# --dangerously-skip-permissions when EUID==0; without this guard the
# user just sees that cryptic error.
if [ "${EUID:-$(id -u)}" -eq 0 ]; then
    echo ""
    echo "============================================================"
    echo " ERROR: Kivun direct-fallback is running as root."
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
    exit 1
fi

cd "$1" 2>/dev/null || cd "$HOME"

# Split into words below. If both are empty, no extra args reach claude.
EXTRA_FLAGS="${KIVUN_CLAUDE_FLAGS:-} ${3:-}"

# Resolve the claude binary once. The Anthropic curl installer drops it at
# ~/.local/bin/claude, which is NOT on the default non-interactive PATH.
if [ -x "$HOME/.local/bin/claude" ]; then
    CLAUDE_BIN="$HOME/.local/bin/claude"
elif [ -x "$HOME/.npm-global/bin/claude" ]; then
    CLAUDE_BIN="$HOME/.npm-global/bin/claude"
elif [ -x /usr/local/bin/claude ]; then
    CLAUDE_BIN="/usr/local/bin/claude"
elif command -v claude >/dev/null 2>&1; then
    CLAUDE_BIN="claude"
else
    echo "ERROR: claude binary not found in any of:" >&2
    echo "  \$HOME/.local/bin/claude" >&2
    echo "  \$HOME/.npm-global/bin/claude" >&2
    echo "  /usr/local/bin/claude" >&2
    echo "  PATH" >&2
    exit 127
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
kivun_split_flags "$EXTRA_FLAGS" "${2:-}"

run_claude_direct() {
    # `command` bypasses the claude() function defined for the post-exit shell
    # below, so this always runs the real binary (no recursion).
    command "$CLAUDE_BIN" --append-system-prompt "$KIVUN_PROMPT" ${KIVUN_ARGS[@]+"${KIVUN_ARGS[@]}"}
}

# Resume-flag safety net (v1.5.6): same logic as kivun-launch.sh. If the flags
# ask to resume (--continue / -c / --resume / -r) but this folder has no prior
# conversation, Claude exits immediately with "No conversation found to
# continue". Detect that fast failure and reopen a FRESH session rather than
# leaving the user with a closed terminal. Neither attempt uses exec any more, so
# after Claude ends we can drop to an interactive shell instead of closing.
#
# Spaces inside a word become _ here, so only whole words count as a flag.
case " ${KIVUN_ARGS[*]// /_} " in
    *" --continue "*|*" -c "*|*" --resume "*|*" -r "*|*" --resume="*) RESUMING=1 ;;
    *) RESUMING=0 ;;
esac

if [ "$RESUMING" = "1" ]; then
    START=$(date +%s 2>/dev/null || echo 0)
    run_claude_direct
    RC=$?
    END=$(date +%s 2>/dev/null || echo 0)
    if [ "$RC" -ne 0 ] && [ $(( END - START )) -lt 10 ]; then
        # Leave out the resume flags (and the id after --resume), one word per line.
        mapfile -t KIVUN_ARGS < <(printf '%s\n' "${KIVUN_ARGS[@]}" \
            | sed -E ':a; /^(--continue|-c|--resume=.*)$/d; /^(--resume|-r)$/{$d;N;/\n-/!d;s/^[^\n]*\n//;ba}')
        echo ""
        echo " No previous conversation found in this folder — starting fresh..."
        echo ""
        run_claude_direct
    fi
else
    run_claude_direct
fi

# Instead of exec-ing claude (which closed the window the moment Claude exited),
# drop to an interactive shell so the user can run commands and type 'claude' to
# come back. The rcfile's claude() re-runs the same invocation (with the resume
# flags already stripped above if the first attempt found no history).
echo ""
echo "==============================================="
echo " Type 'claude' to return to Claude, or 'exit' to close."
echo " הקלידו claude כדי לחזור, או exit כדי לסגור"
echo "==============================================="
# rcfile in the user's own cache folder (mode 700), as kivun-launch.sh does,
# not under a fixed name in the shared /tmp.
KIVUN_RUN_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/kivun-terminal"
if ! { mkdir -p "$KIVUN_RUN_DIR" && chmod 700 "$KIVUN_RUN_DIR"; } 2>/dev/null; then
    KIVUN_RUN_DIR="$(mktemp -d)"
fi
RC_TMP="$KIVUN_RUN_DIR/direct-rc.sh"
rm -f "$RC_TMP" 2>/dev/null
cat > "$RC_TMP" << RCEOF
[ -f "\$HOME/.bashrc" ] && . "\$HOME/.bashrc"
$(declare -p KIVUN_ARGS KIVUN_PROMPT)
claude() {
    command "$CLAUDE_BIN" --append-system-prompt "\$KIVUN_PROMPT" "\${KIVUN_ARGS[@]}" "\$@"
    echo ""
    echo " Type 'claude' to return, or 'exit' to close this window."
    echo " הקלידו claude כדי לחזור, או exit כדי לסגור"
}
RCEOF
exec bash --rcfile "$RC_TMP" -i
