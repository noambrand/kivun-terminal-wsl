// configure-sound-hooks.js
// Installs the Claude Code voice-alert system for the current user:
//   1. Deploys the bundled sounds toolkit (including the regular/ and funny/ clip
//      sets) to ~/.claude/sounds — user-writable, so the on/off + mode switches and
//      the nag lock-file can be written at runtime. An existing config.json and any
//      clip already there are kept, so the user's choices and own recordings survive.
//   2. Merges the hooks into ~/.claude/settings.json, idempotently — re-running
//      replaces only OUR hooks and leaves every other setting untouched. A file that
//      is not valid JSON is never written (exit 1):
//        PermissionRequest -> permission (the numbered confirm; interactive only)
//        Notification(idle) -> waiting + arm the (off-by-default) repeat reminder
//        UserPromptSubmit / PostToolUse -> disarm the reminder
//      'done' and 'save' are intentionally NOT bound to any event — they are on-demand
//      (the assistant plays them). 'Stop' fires at the end of every turn, not at true
//      task completion, so binding 'done' there made it announce on every turn.
//
// Usage: node configure-sound-hooks.js
//   Run it from the bundled copy; it deploys into ~/.claude/sounds and wires the
//   hooks to point there. Kivun runs it on every start. Never needs admin.

const fs = require('fs');
const path = require('path');

const home = process.env.HOME || process.env.USERPROFILE;
const claudeDir = path.join(home, '.claude');
const destDir = path.join(claudeDir, 'sounds');
const settingsFile = path.join(claudeDir, 'settings.json');
const srcDir = __dirname;

try { fs.mkdirSync(destDir, { recursive: true }); } catch (e) {}

// --- 1. Deploy bundle -> ~/.claude/sounds (recursive: top files + regular/ funny/) --
function copyInto(src, dst) {
  try { fs.mkdirSync(dst, { recursive: true }); } catch (e) {}
  for (const name of fs.readdirSync(src)) {
    if (name === '.nag.lock') continue;
    const sp = path.join(src, name);
    const dp = path.join(dst, name);
    let st;
    try { st = fs.statSync(sp); } catch (e) { continue; }
    if (st.isDirectory()) {
      copyInto(sp, dp);
    } else if (st.isFile()) {
      // Preserve the user's saved settings across upgrades.
      if (name === 'config.json' && fs.existsSync(dp)) continue;
      // A clip that is already there may be the user's own recording.
      if (/\.wav$/i.test(name) && fs.existsSync(dp) && fs.statSync(dp).size > 0) continue;
      try { fs.copyFileSync(sp, dp); } catch (e) {}
    }
  }
}
if (path.resolve(srcDir) !== path.resolve(destDir)) copyInto(srcDir, destDir);

// --- 2. Merge hooks into ~/.claude/settings.json (idempotent) ---------------------
const soundsDir = destDir.replace(/\\/g, '/'); // forward slashes work in every shell

// The settings as an object; {} when the file is missing or empty; null when it holds
// anything else we can't read as one.
function readSettings() {
  let text;
  try { text = fs.readFileSync(settingsFile, 'utf8'); } catch (e) { return e.code === 'ENOENT' ? {} : null; }
  text = text.replace(/^\uFEFF/, ''); // a byte-order mark some editors add
  if (!text.trim()) return {};
  try {
    const s = JSON.parse(text);
    return s && typeof s === 'object' && !Array.isArray(s) ? s : null;
  } catch (e) {
    return null;
  }
}

// Written to a temporary file first, then renamed over settings.json, so a failed write
// leaves the old file. A settings.json that is a link stays one: its target is replaced.
function writeSettings(s) {
  let target = settingsFile;
  let mode = 0o666; // the default for a file that isn't there yet
  if (fs.existsSync(settingsFile)) {
    target = fs.realpathSync(settingsFile);
    fs.accessSync(target, fs.constants.W_OK); // a write-protected file stays as it is
    mode = fs.statSync(target).mode & 0o777;
  }
  const tmp = target + '.kivun-' + process.pid + '.tmp';
  try {
    fs.writeFileSync(tmp, JSON.stringify(s, null, 2) + '\n', { mode });
    fs.renameSync(tmp, target);
  } catch (e) {
    try { fs.unlinkSync(tmp); } catch (_) { /* never written */ }
    throw e;
  }
}

const settings = readSettings();
if (settings === null) {
  // The file's text stays out of the message: it may hold keys, and this goes to a log.
  console.error(settingsFile + ' could not be read as JSON, so it was left as it is and the voice alerts were not connected. ' +
    'Fix the file, then run: node "' + soundsDir + '/configure-sound-hooks.js"');
  process.exit(1);
}
const before = JSON.stringify(settings);

const node = (script, arg) => ({
  type: 'command',
  command: 'node "' + soundsDir + '/' + script + '" ' + arg,
  timeout: 10,
  async: true,
});

// A group is "ours" if any command invokes our sound scripts — the Node play.js /
// reminder.js, OR a legacy Python notify.py / reminder.py from an earlier hand-install.
// Purging BOTH makes this idempotent: repeat installs (and a Python->Node switch) always
// collapse to a single Node hook set instead of stacking duplicates that double every alert.
const isOurs = (group) =>
  Array.isArray(group.hooks) &&
  group.hooks.some(
    (h) => typeof h.command === 'string' && /[\\/](play|reminder|notify)\.(js|py)"/.test(h.command)
  );

settings.hooks = settings.hooks || {};
['Stop', 'PermissionRequest', 'Notification', 'UserPromptSubmit', 'PostToolUse'].forEach(
  (ev) => {
    settings.hooks[ev] = (settings.hooks[ev] || []).filter((g) => !isOurs(g));
  }
);

// NOTE: 'done' and 'save' are on-demand only — the assistant runs `node play.js done` /
// `node play.js save` when it has genuinely finished or needs you to act by hand. They are
// deliberately NOT wired to a hook: 'Stop' fires at the end of EVERY turn, not at true task
// completion, so binding 'done' there made it announce constantly. 'Stop' is still purged
// above, so upgrading from an older build that wired it removes that stale hook.
// permission — the numbered confirm; fires only on a real interactive prompt
settings.hooks.PermissionRequest.push({ hooks: [node('play.js', 'permission')] });
// waiting — ~60s idle / you stepped away; also arms the (off-by-default) repeat reminder.
// matcher "idle_prompt" keeps this off the permission notification (that's PermissionRequest).
settings.hooks.Notification.push({
  matcher: 'idle_prompt',
  hooks: [node('play.js', 'waiting'), node('reminder.js', 'arm')],
});
// stop the nag the moment the user responds...
settings.hooks.UserPromptSubmit.push({ hooks: [node('reminder.js', 'disarm')] });
// ...or as soon as Claude runs another tool
settings.hooks.PostToolUse.push({ matcher: '', hooks: [node('reminder.js', 'disarm')] });

// Drop any event we emptied (e.g. Stop, now that 'done' is on-demand) so we never leave a
// bare "Stop": [] behind. Events we still use keep their freshly-pushed groups; any other
// hooks the user had on these events were preserved by the "ours"-only filter above.
['Stop', 'PermissionRequest', 'Notification', 'UserPromptSubmit', 'PostToolUse'].forEach(
  (ev) => {
    if (Array.isArray(settings.hooks[ev]) && settings.hooks[ev].length === 0)
      delete settings.hooks[ev];
  }
);

// Usually nothing changed since the last start: then the file is not touched.
if (JSON.stringify(settings) !== before) writeSettings(settings);
console.log('Voice alerts installed -> ' + destDir);
