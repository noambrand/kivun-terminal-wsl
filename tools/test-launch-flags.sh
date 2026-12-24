#!/bin/bash
# Proves that CLAUDE_FLAGS reaches Claude whole: quoted values stay in one piece,
# nothing in them runs as a command, and a failed --continue opens a fresh session.
#
#   bash tools/test-launch-flags.sh
#
# Needs only bash (Git Bash or Linux): no WSL, no Konsole, no Claude. A stand-in
# `claude` writes down the arguments it gets, one per line.
#   payload/kivun-launch.sh  the part that builds the two run scripts is cut out
#                            of the file, run, and then the scripts are run
#   payload/kivun-direct.sh  run as it is
#   linux/kivun-launch.sh    run as it is, with a stand-in `konsole`
#   payload/kivun-terminal.bat  only on Windows: the part that reads the flags is
#                            cut out of the file and run in cmd
set -u
unset XDG_CACHE_HOME WSLENV KIVUN_CLAUDE_FLAGS KIVUN_COLD_RETRY DISPLAY 2>/dev/null
export USER="${USER:-tester}"

REPO="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)" || exit 1
WORK="$(cd "$WORK" && pwd)" || exit 1    # /c/... and not C:/...: a colon splits PATH below
trap 'rm -rf "$WORK"' EXIT
FAIL=0; COUNT=0

mkdir -p "$WORK/bin" "$WORK/project"
cat > "$WORK/bin/claude" <<'EOF'
#!/bin/bash
{
    echo "== claude"
    for a in "$@"; do printf '%s\n' "${a//$'\n'/ <newline> }"; done
} >> "$HOME/calls.txt"
[ -e "$HOME/claude-always-fails" ] && exit 1
if [ -e "$HOME/no-conversation" ]; then
    for a in "$@"; do
        case "$a" in --continue|-c|--resume|-r|--resume=*) exit 1 ;; esac
    done
fi
exit 0
EOF
# Konsole gets: --profile X --workdir DIR -e SCRIPT
cat > "$WORK/bin/konsole" <<'EOF'
#!/bin/bash
exec bash "${@: -1}" < /dev/null
EOF
chmod +x "$WORK/bin/claude" "$WORK/bin/konsole"
export PATH="$WORK/bin:$PATH"

check() {
    # $1 = what, $2 = expected text, $3 = text we got
    COUNT=$((COUNT + 1))
    if [ "$2" = "$3" ]; then
        echo "ok   $1"
    else
        FAIL=$((FAIL + 1))
        echo "FAIL $1"
        echo "--- expected"; printf '%s\n' "$2"
        echo "--- got";      printf '%s\n' "$3"
    fi
}

new_home() {
    HOME="$WORK/home$((++HOMES))"; export HOME
    mkdir -p "$HOME/.local/bin" "$HOME/.config/kivun-terminal"
    cp "$WORK/bin/claude" "$HOME/.local/bin/claude"
    for f in "$@"; do touch "$HOME/$f"; done
}
HOMES=0
calls() { sed "s|$HOME|~|g" "$HOME/calls.txt" 2>/dev/null; }

# ---------------------------------------------------------------- the three runs

# payload/kivun-launch.sh: line that reads the flags + everything from the
# splitter to the end of the rc file. It runs twice (exec), like the cold-start
# retry, and the scripts it builds run WITHOUT the KIVUN_CLAUDE_FLAGS variable,
# like a tab in a Konsole that an earlier launch opened.
{
    echo 'log() { :; }'
    echo 'CLAUDE_PROMPT="$2"; CLAUDE_EXEC=claude; SCRIPT_DIR=.'
    grep -E '^CLAUDE_FLAGS=' "$REPO/payload/kivun-launch.sh"
    sed -n '/^# Split the flag text into words/,/^chmod +x "\$RC_TMP"/p' "$REPO/payload/kivun-launch.sh"
    echo 'if [ -z "${KIVUN_COLD_RETRY:-}" ]; then export KIVUN_COLD_RETRY=1; exec bash "$0" "$@"; fi'
} | tr -d '\r' > "$WORK/launch-part.sh"

run_launch() {
    # $1 = config flags, $2 = one-shot flag from the picker, $3 = language prompt
    KIVUN_CLAUDE_FLAGS="$1" bash "$WORK/launch-part.sh" "$WORK/project" "$3" hebrew false log rtl "" "$2" ""
    ( cd "$WORK/project" && printf 'claude back "again now"\nexit\n' \
        | bash "$HOME/.cache/kivun-terminal/claude-launch.sh" > "$HOME/screen.txt" 2>&1 )
}

run_direct() {
    ( cd "$WORK/project" && printf 'claude back "again now"\nexit\n' \
        | KIVUN_CLAUDE_FLAGS="$1" bash "$WORK/direct.sh" "$WORK/project" "$3" "$2" > "$HOME/screen.txt" 2>&1 )
}
tr -d '\r' < "$REPO/payload/kivun-direct.sh" > "$WORK/direct.sh"

mkdir -p "$WORK/linux" "$WORK/payload"
tr -d '\r' < "$REPO/linux/kivun-launch.sh" > "$WORK/linux/kivun-launch.sh"
tr -d '\r' < "$REPO/payload/languages.sh" > "$WORK/payload/languages.sh"
run_linux() {
    # $1 = config flags, $3 = RESPONSE_LANGUAGE (its prompt comes from languages.sh)
    printf 'RESPONSE_LANGUAGE=%s\nKIVUN_BIDI_WRAPPER=off\nCLAUDE_FLAGS=%s\n' "$3" "$1" \
        > "$HOME/.config/kivun-terminal/config.txt"
    bash "$WORK/linux/kivun-launch.sh" "$WORK/project" > "$HOME/screen.txt" 2>&1 < /dev/null
}

# expect: the arguments, one per line. The settings file and the prompt come
# first, then the flags, then what the user typed after `claude` in the shell.
args() { printf '== claude'; for a in "$@"; do printf '\n%s' "$a"; done; }
S=(--settings "~/.local/share/kivun-terminal/settings.json")
P=--append-system-prompt
BACK=(back "again now")

# case NAME CONFIG_FLAGS EXPECTED_PROMPT EXPECTED_FLAG_WORDS...
flag_case() {
    local name="$1" flags="$2" extra="$3"; shift 3
    local he="Always respond in Hebrew (write 'א b')." ar="Always respond in Arabic."
    new_home; run_launch "$flags" "" "$he"
    check "launch: $name" "$(args "${S[@]}" $P "$he$extra" "$@"; echo; args "${S[@]}" $P "$he$extra" "$@" "${BACK[@]}")" "$(calls)"
    new_home; run_direct "$flags" "" "$he"
    check "direct: $name" "$(args $P "$he$extra" "$@"; echo; args $P "$he$extra" "$@" "${BACK[@]}")" "$(calls)"
    new_home; run_linux "$flags" "" arabic
    check "linux:  $name" "$(args $P "$ar$extra" "$@")" "$(calls)"
}

flag_case "no flags"                      '' ''
flag_case "one flag"                      '--verbose' '' --verbose
flag_case "a quoted Hebrew instruction"   '--model opus --append-system-prompt "ענה תמיד בעברית, בקצרה"' \
    ' <newline> ענה תמיד בעברית, בקצרה' --model opus
flag_case "two quoted flags"              '--append-system-prompt "be concise; keep it short" --disallowedTools "Edit Write MultiEdit"' \
    ' <newline> be concise; keep it short' --disallowedTools "Edit Write MultiEdit"
flag_case "quotes, = and an inner quote"  "--allowedTools \"Bash(git:*) Edit\" --settings=a=b --append-system-prompt=\"say \\\"hi\\\" & go\" --x '{\"a\": 1}' \"\"" \
    ' <newline> say "hi" & go' --allowedTools "Bash(git:*) Edit" --settings=a=b --x '{"a": 1}' ""
# None of this may run, expand, or list the files of the folder.
flag_case "text that looks like commands" '--name $(touch ran) `touch ran` * $HOME a\b ;touch ran' '' \
    --name '$(touch' 'ran)' '`touch' 'ran`' '*' '$HOME' 'a\b' ';touch' ran
check "nothing in the flags was run" "" "$(ls "$WORK/project")"
flag_case "a quote that is never closed"  "--name don't --model opus" '' --name "don't" --model opus

new_home; run_launch '--append-system-prompt "one two" --verbose' '' ''
check "launch: no language prompt" "$(args "${S[@]}" $P 'one two' --verbose; echo; args "${S[@]}" $P 'one two' --verbose "${BACK[@]}")" "$(calls)"
new_home; run_launch '--verbose' '' ''
check "launch: no prompt at all" "$(args "${S[@]}" --verbose; echo; args "${S[@]}" --verbose "${BACK[@]}")" "$(calls)"

# ---------------------------------------------------------------- failed resume

RM='Bash(rm -r *)'
new_home no-conversation; run_launch "--disallowedTools \"$RM\" --effort high" " --continue" L
check "launch: Continue last, no conversation -> fresh" \
    "$(args "${S[@]}" $P L --disallowedTools "$RM" --effort high --continue; echo
       args "${S[@]}" $P L --disallowedTools "$RM" --effort high; echo
       args "${S[@]}" $P L --disallowedTools "$RM" --effort high --continue "${BACK[@]}")" "$(calls)"
new_home no-conversation; run_direct "--disallowedTools \"$RM\" --effort high" " --continue" L
check "direct: Continue last, no conversation -> fresh" \
    "$(args $P L --disallowedTools "$RM" --effort high --continue; echo
       args $P L --disallowedTools "$RM" --effort high; echo
       args $P L --disallowedTools "$RM" --effort high "${BACK[@]}")" "$(calls)"
new_home no-conversation; run_linux "--continue --disallowedTools \"$RM\"" "" english
check "linux:  --continue, no conversation -> fresh" \
    "$(args --continue --disallowedTools "$RM"; echo; args --disallowedTools "$RM")" "$(calls)"
new_home no-conversation; run_linux "--resume 1234-ab --verbose" "" english
check "linux:  --resume with an id -> fresh, id left out" \
    "$(args --resume 1234-ab --verbose; echo; args --verbose)" "$(calls)"
new_home no-conversation; run_linux "--continue" "" english
check "linux:  --continue alone -> fresh with no flags" "$(args --continue; echo; args)" "$(calls)"
new_home; run_linux "--continue" "" english
check "linux:  --continue that works runs once" "$(args --continue)" "$(calls)"

# A failure without a resume flag is not run again, also when a quoted value
# only mentions one.
new_home claude-always-fails; run_linux "--disallowedTools \"$RM\"" "" english
check "linux:  other failure runs once" "$(args --disallowedTools "$RM")" "$(calls)"
new_home claude-always-fails; run_launch "--disallowedTools \"$RM\"" "" L
check "launch: other failure runs once" \
    "$(args "${S[@]}" $P L --disallowedTools "$RM"; echo; args "${S[@]}" $P L --disallowedTools "$RM" "${BACK[@]}")" "$(calls)"

# ---------------------------------------------------------------- same splitter

splitter() { tr -d '\r' < "$REPO/$1" | sed -n '/^kivun_split_flags() {/,/^}/p'; }
check "splitter in kivun-direct.sh equals kivun-launch.sh" "$(splitter payload/kivun-launch.sh)" "$(splitter payload/kivun-direct.sh)"
check "splitter in linux/ equals payload/"                 "$(splitter payload/kivun-launch.sh)" "$(splitter linux/kivun-launch.sh)"

# ---------------------------------------------------------------- Windows side

if command -v cmd.exe >/dev/null 2>&1 && command -v node >/dev/null 2>&1; then
    new_home
    BAT="$REPO/payload/kivun-terminal.bat"
    W="$WORK/win"; mkdir -p "$W/Kivun-WSL"
    printf 'process.stdout.write(JSON.stringify([process.argv.slice(2), process.env.KIVUN_CLAUDE_FLAGS || "", process.env.WSLENV || ""]) + "\\n");\n' > "$W/show.js"
    {
        printf '@echo off\nchcp 65001 >nul 2>&1\n'
        printf 'set "LOG_FILE=%%~dp0log.txt"\nset "PRIMARY_LANGUAGE=hebrew"\nset "USE_VCXSRV=false"\n'
        printf 'set "STARTUP_CMDS_WSL=/mnt/c/start up.txt"\nset "CLAUDE_PROMPT=Lang prompt."\n'
        tr -d '\r' < "$BAT" | sed -n '/^REM Extra Claude flags, in two variables/,/^echo Language: /p'
        echo 'set "PICKER_INVOKED=1"'
        tr -d '\r' < "$BAT" | sed -n '/^REM Re-read CLAUDE_FLAGS from config.txt/,/^:conv_done/p'
        # The real launch line, with the program that shows its arguments in place of wsl.
        tr -d '\r' < "$BAT" | grep '^start "Kivun Bash" /B wsl ' \
            | sed 's|^start "Kivun Bash" /B wsl -d %DISTRO% %WSL_USER_FLAG% bash "[^"]*"|node "%~dp0show.js"|'
        echo 'exit /b 0'
        tr -d '\r' < "$BAT" | sed -n '/^:LOG$/,/^exit \/b %KIVUN_LOG_RC%/p'
    } | sed 's/$/\r/' > "$W/part.bat"

    bat_case() {
        # $1 = name, $2 = config line, $3 = expected value (JSON), $4 = one-shot flag, $5 = WSLENV before
        printf 'FOLDER_PICKER=false\r\nCLAUDE_FLAGS=%s\r\nTEXT_DIRECTION=rtl\r\n' "$2" > "$W/config.txt"
        [ -n "$4" ] && printf '%s' "$4" > "$W/Kivun-WSL/kivun-conv-once.txt"
        local got
        # show.js prints a line that starts with "[["; log lines start with "[time]".
        got="$(WSLENV="$5" LOCALAPPDATA="$(cygpath -w "$W")" MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*' \
            cmd.exe /d /c "$(cygpath -w "$W/part.bat")" < /dev/null 2>&1 | tr -d '\r' | grep -v '^\[[0-9 ]\|^Language: ')"
        check "bat:    $1" "[[\"\",\"Lang prompt.\",\"hebrew\",\"false\",\"\",\"rtl\",\"\",\"${4:+ $4}\",\"/mnt/c/start up.txt\"],$3,\"${5:+$5:}KIVUN_CLAUDE_FLAGS\"]" "$got"
    }
    bat_case "no flags"          ''                         '""' '' ''
    bat_case "one-shot resume"   '--model opus'             '"--model opus"' '--continue' 'MY_KEY'
    bat_case "the config.txt example" '--allowedTools "Bash(git:*) Edit"' '"--allowedTools \"Bash(git:*) Edit\""' '' ''
    bat_case "Hebrew, = and cmd characters" '--settings=a=b --append-system-prompt "ענה בעברית & קצר | (100%) ^ <b> !x!"' \
        '"--settings=a=b --append-system-prompt \"ענה בעברית & קצר | (100%) ^ <b> !x!\""' '--resume' ''
else
    echo "skip the kivun-terminal.bat part (needs Windows and Node)"
fi

echo
if [ "$FAIL" -eq 0 ]; then echo "PASS: $COUNT checks"; else echo "FAIL: $FAIL of $COUNT checks"; exit 1; fi
