// configure-statusline.js
// Adds statusLine configuration to Claude Code settings.json
// Usage: node configure-statusline.js <path-to-statusline.mjs>

const fs = require('fs');
const path = require('path');

const statuslinePath = process.argv[2];
if (!statuslinePath) {
    process.exit(1);
}

const claudeDir = path.join(process.env.HOME || process.env.USERPROFILE, '.claude');
const settingsFile = path.join(claudeDir, 'settings.json');

// Ensure .claude directory exists
try { fs.mkdirSync(claudeDir, { recursive: true }); } catch(e) {}

// Read existing settings or start fresh. A file that exists but can't be read as
// a JSON object is left alone: it holds the user's own hooks, permissions and
// model choice (same rule as kivun-fast-updates.sh). Exit 1 makes the launcher
// log it; the status line still shows, through the launcher's --settings file.
let settings = {};
try {
    const text = fs.readFileSync(settingsFile, 'utf8').replace(/^\uFEFF/, '');
    if (text.trim() !== '') settings = JSON.parse(text);
} catch(e) {
    if (e.code !== 'ENOENT') process.exit(1);
}
if (settings === null || typeof settings !== 'object' || Array.isArray(settings)) process.exit(1);

// Set statusLine config: {type, command, lines, refreshInterval}.
//
// lines=2 reserves a second line of vertical space at the bottom of
// every Claude Code session, so statusline.mjs (which writes two lines:
// project/model/context on top, session/weekly usage bars below) can
// actually render both. Without this, Claude Code 2.1.x clips to a
// single line and silently drops the second `process.stdout.write`.
// Empirically verified against the sibling kivun-terminal project,
// which has used `lines: 2` since v2.x and renders both rows. Earlier
// experiments with `padding: 1` here did NOT work — `padding` is
// horizontal-only per Claude Code docs.
//
// refreshInterval=60 runs the script every minute while Claude is idle, so
// the reset countdowns and the session duration keep moving.
//
// SECURITY: a path containing `"` or `\` would break the old string-concat
// form `'node "' + p + '"'` and inject arbitrary shell into the command
// Claude Code runs at every render. Use JSON.stringify on the full
// command string — that produces a JSON-safe, shell-safe quoted string
// (`JSON.stringify('a"b')` → `'"a\\"b"'`). Claude Code's statusLine
// executes `command` via a shell, so we still have one quoting level to
// care about; JSON.stringify handles both.
const normalizedPath = statuslinePath.replace(/\\/g, '/');
const statusLine = {
    type: 'command',
    command: 'node ' + JSON.stringify(normalizedPath),
    lines: 2,
    refreshInterval: 60
};

// This runs on every launch, so write only when the block changed, and through a
// temp file: another tab, or Claude itself, never reads a half-written file. A
// symlinked settings.json stays a symlink, and the file keeps its permissions.
// A write that fails leaves settings.json as it was, and no temp file: it is a
// full copy of the settings, which can hold keys.
if (JSON.stringify(settings.statusLine) !== JSON.stringify(statusLine)) {
    settings.statusLine = statusLine;
    let target = settingsFile, mode = 0o666, tmp;
    try {
        if (fs.existsSync(settingsFile)) {
            target = fs.realpathSync(settingsFile);
            fs.accessSync(target, fs.constants.W_OK);   // a write-protected file stays as it is
            mode = fs.statSync(target).mode & 0o777;
        }
        tmp = target + '.kivun-' + process.pid + '.tmp';
        fs.writeFileSync(tmp, JSON.stringify(settings, null, 2) + '\n', { mode });
        fs.renameSync(tmp, target);
    } catch(e) {
        if (tmp) try { fs.unlinkSync(tmp); } catch(_) {}
        process.exit(1);
    }
}
