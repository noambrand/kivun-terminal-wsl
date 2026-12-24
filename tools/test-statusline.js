// Checks the status line, the script that registers it, and the Claude theme the launchers pick for the
// background, all against a throwaway home folder. Real settings are never touched.
// Usage: node tools/test-statusline.js   (exit 1 when a check fails)
'use strict';
const test = require('node:test');
const assert = require('node:assert');
const fs = require('fs'), os = require('os'), path = require('path');
const { spawnSync } = require('child_process');

const REPO = path.resolve(__dirname, '..');
const ROOT = fs.mkdtempSync(path.join(os.tmpdir(), 'kivun-statusline-'));
test.after(() => fs.rmSync(ROOT, { recursive: true, force: true }));
let homes = 0;

// A new empty home. files = { path in the home: text, or an object to write as JSON }.
function newHome(files) {
  const home = path.join(ROOT, 'home' + ++homes);
  fs.mkdirSync(home, { recursive: true });
  for (const [f, body] of Object.entries(files || {})) {
    fs.mkdirSync(path.dirname(path.join(home, f)), { recursive: true });
    fs.writeFileSync(path.join(home, f), typeof body === 'string' ? body : JSON.stringify(body));
  }
  return home;
}
function envFor(home) {
  const env = Object.assign({}, process.env, { HOME: home, USERPROFILE: home, XDG_STATE_HOME: path.join(home, 'state'), TZ: 'UTC' });
  for (const k of ['CLAUDE_CONFIG_DIR', 'CLAUDE_CODE_EFFORT_LEVEL', 'KIVUN_SL_COST', 'KIVUN_SL_CACHE', 'KIVUN_SL_TPM']) delete env[k];
  return env;
}

// ---------------------------------------------------------------- statusline.mjs

const NOW = Math.floor(Date.now() / 1000);
const FAR = Date.UTC(2099, 0, 6, 23, 5) / 1000;   // Tue Jan 6 2099 23:05, so the dates never pass
const LIMITS = { five_hour: { used_percentage: 42.6, resets_at: FAR - 3600 }, seven_day: { used_percentage: 20, resets_at: FAR } };
const plan = (organizationType, organizationRateLimitTier) => ({ '.claude.json': { oauthAccount: { organizationType, organizationRateLimitTier } } });
const ULTRA = plan('claude_max', 'default_claude_max_20x');

// Runs the bar the way Claude Code does. Returns its two lines without colors.
function render(input, home) {
  home = home || newHome();
  const r = spawnSync(process.execPath, [path.join(REPO, 'payload', 'statusline.mjs')],
    { input: JSON.stringify(input), env: envFor(home), encoding: 'utf8' });
  assert.strictEqual(r.status, 0, r.stderr);
  assert.ok(!/undefined|NaN|null|parse error/.test(r.stdout), r.stdout);
  const lines = r.stdout.replace(/\x1b\[\d+m/g, '').split('\n');
  return { line1: lines[0], line2: lines[1], home };
}
const stateOf = home => path.join(home, 'state', 'kivun-terminal', 'rate-limit.json');

test('before the first reply: a calm placeholder, no main count', () => {
  const { line1, line2, home } = render({ model: { display_name: 'Opus 5.5' }, version: '2.1.334',
    context_window: { total_input_tokens: 0, total_output_tokens: 0, used_percentage: null } });
  assert.strictEqual(line2, 'Session --  |  Weekly --  |  v2.1.334');
  assert.ok(!/main/.test(line1), line1);
  assert.ok(!fs.existsSync(stateOf(home)));
});

test('an empty object still gives two lines', () => {
  assert.strictEqual(render({}).line2, 'Session --  |  Weekly --');
});

test('normal: exact day and hour of each reset, plan and version last', () => {
  const { line2 } = render({ rate_limits: LIMITS, version: '2.1.334' }, newHome(plan('claude_max', 'default_claude_max_5x')));
  assert.match(line2, /^Session ████░░░░░░ 43% resets in \d+d\d+h \(Tue Jan 6 22:05\)  \|  Weekly ██░░░░░░░░ 20% resets in \d+d\d+h \(Tue Jan 6 23:05\)  \|  Max  \|  v2\.1\.334$/);
});

test('105% and more, and a negative figure, never break the line', () => {
  const at = pct => render({ rate_limits: { five_hour: { used_percentage: pct, resets_at: FAR } } }).line2;
  assert.match(at(105), /^Session ██████████ 105% resets in /);
  assert.match(at(250), /^Session ██████████ 250% resets in /);
  assert.match(at(-3), /^Session ░░░░░░░░░░ -3% resets in /);
});

test('Ultra: no 5-hour figure reads "unlimited", a temporary one shows the bar', () => {
  const weekly = { seven_day: LIMITS.seven_day };
  assert.match(render({ rate_limits: weekly, version: '2.1.334' }, newHome(ULTRA)).line2, /^Session unlimited  \|  Weekly .* 20% resets in .*\|  Ultra  \|  v2\.1\.334$/);
  assert.match(render({ rate_limits: LIMITS }, newHome(ULTRA)).line2, /^Session \S+ 43% /);
  assert.match(render({ rate_limits: weekly }, newHome(plan('claude_pro', 'default_claude_ai'))).line2, /^Session --  \|  Weekly .*\|  Pro$/);
});

test('weekly reset before the session reset: Session shows the weekly time, auto-continue keeps its own', () => {
  const session = NOW + 4 * 3600, weekly = NOW + 3600 + 30;
  const { line2, home } = render({ rate_limits: { five_hour: { used_percentage: 10, resets_at: session }, seven_day: { used_percentage: 90, resets_at: weekly } } });
  const times = line2.match(/resets in \S+ \([^)]*\)/g);
  assert.strictEqual(times.length, 2);
  assert.strictEqual(times[0], times[1]);
  assert.strictEqual(JSON.parse(fs.readFileSync(stateOf(home), 'utf8')).five_hour.resets_at, session);
});

test('an idle tab whose reset time has passed never replaces one that is still ahead', () => {
  const home = newHome();
  const five = resets_at => render({ rate_limits: { five_hour: { used_percentage: 50, resets_at } } }, home);
  const stored = () => JSON.parse(fs.readFileSync(stateOf(home), 'utf8')).five_hour.resets_at;
  five(NOW - 7200);
  assert.strictEqual(stored(), NOW - 7200);   // nothing better is known
  five(NOW + 3600);
  five(NOW - 60);
  five(undefined);
  assert.strictEqual(stored(), NOW + 3600);
  five(NOW + 9000);
  assert.strictEqual(stored(), NOW + 9000);
});

test('main and agents token counts', () => {
  const reply = (id, input, write, read, output, model) => JSON.stringify({ type: 'assistant', message: { id, model: model || 'claude-opus-5-5',
    usage: { input_tokens: input, cache_creation_input_tokens: write, cache_read_input_tokens: read, output_tokens: output } } }) + '\n';
  const home = newHome({
    'p/s1.jsonl': reply('m1', 9000, 0, 0, 9000).repeat(3),        // one reply on three lines: never added up
    'p/s1/subagents/agent-a.jsonl': reply('a1', 1, 0, 0, 1) + reply('a2', 1, 400, 7000, 50) + JSON.stringify({ type: 'user', x: 'y'.repeat(100 * 1024) }) + '\n',   // 7,451
    'p/s1/subagents/agent-b.jsonl': reply('b1', 10, 0, 0, 2539) + reply('b2', 0, 0, 0, 0, '<synthetic>') + '{"type":"assistant","message":{"usage":{"input',   // 2,549
    'p/s1/subagents/workflows/run1/agent-c.jsonl': reply('c1', 5, 0, 0, 900000),   // ended: its saved total counts
    'p/s1/workflows/run1.json': { totalTokens: 1000 },
    'p/s1/subagents/workflows/run2/agent-d.jsonl': reply('d1', 2000, 0, 0, 900000),   // still working: without its output
  });
  const input = { transcript_path: path.join(home, 'p', 's1.jsonl'), context_window: { total_input_tokens: 200000, total_output_tokens: 84000 } };
  assert.match(render(input, home).line1, /\| main: 284K tokens \| agents: 13K tokens \| duration:0m/);
  assert.match(render({ transcript_path: path.join(home, 'none.jsonl') }, home).line1, /% \| agents: 0 tokens \| duration:0m/);
});

// ---------------------------------------------------------------- configure-statusline.js

const SETTINGS = path.join('.claude', 'settings.json');
const SCRIPT_PATH = '/home/me/.local/share/kivun-terminal/statusline.mjs';
const configure = (home, p) => spawnSync(process.execPath, [path.join(REPO, 'payload', 'configure-statusline.js'), p || SCRIPT_PATH], { env: envFor(home), encoding: 'utf8' }).status;
const BLOCK = { type: 'command', command: 'node "' + SCRIPT_PATH + '"', lines: 2, refreshInterval: 60 };

test('settings.json that is not a JSON object is left untouched', () => {
  for (const text of ['{\n  "model": "opus",\n}\n', '{"permissions":', '[]', 'null', '"x"']) {
    const home = newHome({ [SETTINGS]: text });
    assert.strictEqual(configure(home), 1, text);
    assert.strictEqual(fs.readFileSync(path.join(home, SETTINGS), 'utf8'), text);
    assert.deepStrictEqual(fs.readdirSync(path.join(home, '.claude')), ['settings.json']);
  }
});

test('no file, an empty file and a byte-order mark all work, and the user\'s keys stay', () => {
  for (const text of [undefined, '', '\uFEFF{"model":"opus","hooks":{"Stop":[]}}']) {
    const home = newHome(text === undefined ? {} : { [SETTINGS]: text });
    assert.strictEqual(configure(home), 0);
    const s = JSON.parse(fs.readFileSync(path.join(home, SETTINGS), 'utf8'));
    assert.deepStrictEqual(s.statusLine, BLOCK);
    if (text) assert.deepStrictEqual([s.model, s.hooks], ['opus', { Stop: [] }]);
    assert.deepStrictEqual(fs.readdirSync(path.join(home, '.claude')), ['settings.json']);   // no temp file left
  }
});

test('a second run writes nothing, whatever the file\'s layout', () => {
  const text = JSON.stringify({ statusLine: BLOCK, theme: 'dark' });   // one line, no newline at the end
  const home = newHome({ [SETTINGS]: text }), file = path.join(home, SETTINGS);
  fs.utimesSync(file, 1e9, 1e9);
  assert.strictEqual(configure(home), 0);
  assert.strictEqual(fs.readFileSync(file, 'utf8'), text);
  assert.strictEqual(fs.statSync(file).mtimeMs, 1e12);
});

test('a write that fails leaves the settings as they were, and no copy of them', () => {
  const text = '{"env":{"KEY":"secret"}}', home = newHome({ [SETTINGS]: text, 'fail.js': 'require("fs").renameSync = () => { throw new Error("EPERM"); };' });
  const r = spawnSync(process.execPath, ['-r', path.join(home, 'fail.js'), path.join(REPO, 'payload', 'configure-statusline.js'), SCRIPT_PATH], { env: envFor(home), encoding: 'utf8' });
  assert.strictEqual(r.status, 1);
  assert.strictEqual(fs.readFileSync(path.join(home, SETTINGS), 'utf8'), text);
  assert.deepStrictEqual(fs.readdirSync(path.join(home, '.claude')), ['settings.json']);
});

test('a write-protected settings.json stays as it is', { skip: process.getuid && process.getuid() === 0 && 'root can write to it' }, () => {
  const text = '{"model":"opus"}', home = newHome({ [SETTINGS]: text }), file = path.join(home, SETTINGS);
  fs.chmodSync(file, 0o444);
  const status = configure(home), after = fs.readFileSync(file, 'utf8');
  fs.chmodSync(file, 0o644);
  assert.strictEqual(status, 1);
  assert.strictEqual(after, text);
  assert.deepStrictEqual(fs.readdirSync(path.join(home, '.claude')), ['settings.json']);
});

test('an older status line block gets the 60-second refresh', () => {
  const { refreshInterval, ...old } = BLOCK;
  const home = newHome({ [SETTINGS]: { statusLine: old } });
  assert.strictEqual(configure(home), 0);
  assert.strictEqual(JSON.parse(fs.readFileSync(path.join(home, SETTINGS), 'utf8')).statusLine.refreshInterval, 60);
});

test('a quote in the path stays quoted for the shell', () => {
  const home = newHome();
  configure(home, '/home/a"b/statusline.mjs');
  assert.strictEqual(JSON.parse(fs.readFileSync(path.join(home, SETTINGS), 'utf8')).statusLine.command, 'node "/home/a\\"b/statusline.mjs"');
});

test('a symlinked settings.json stays a symlink, and the file keeps its permissions', t => {
  const home = newHome({ 'dotfiles/settings.json': '{"model":"opus"}', '.claude/x': '' });
  const real = path.join(home, 'dotfiles', 'settings.json'), link = path.join(home, SETTINGS);
  try { fs.symlinkSync(real, link); } catch (e) { return t.skip('this account cannot create symlinks'); }
  fs.chmodSync(real, 0o600);
  assert.strictEqual(configure(home), 0);
  assert.ok(fs.lstatSync(link).isSymbolicLink());
  assert.deepStrictEqual(JSON.parse(fs.readFileSync(real, 'utf8')), { model: 'opus', statusLine: BLOCK });
  if (process.platform !== 'win32') assert.strictEqual(fs.statSync(real).mode & 0o777, 0o600);
});

// ---------------------------------------------------------------- the launchers

const LAUNCHERS = ['payload/kivun-launch.sh', 'linux/kivun-launch.sh'];
const text = f => fs.readFileSync(path.join(REPO, f), 'utf8');
function shellFunction(file, name) {
  const m = new RegExp('^' + name + '\\(\\) \\{\\n[\\s\\S]*?^\\}$', 'm').exec(text(file).replace(/<<'THEMEEOF'[\s\S]*?^THEMEEOF$/m, s => s.replace(/^\}/gm, '\u0001}')));
  assert.ok(m, file + ' has no ' + name);
  return m[0].replace(/\u0001/g, '');
}
// On Windows only Git Bash's own bash (its SHELL): a bare "bash" could be the one that starts WSL.
const BASH = process.platform === 'win32' ? process.env.SHELL : 'bash';

test('both launchers pick the theme with the same code', () => {
  const [a, b] = LAUNCHERS.map(f => shellFunction(f, 'kivun_fit_theme'));
  assert.strictEqual(a, b);
  for (const f of LAUNCHERS) assert.match(text(f), /^kivun_fit_theme$/m);
});

test('the Claude theme fits the background, and the user\'s own choice is respected', { skip: !BASH && 'no bash' }, () => {
  const KT = '.local/share/kivun-terminal/settings.json';
  for (const file of LAUNCHERS) {
    const script = 'set -u\nlog() { echo "$1" >> "$LOG_FILE"; }\n' + shellFunction(file, 'kivun_resolve_color') + '\n' + shellFunction(file, 'kivun_fit_theme') +
      '\nLOG_FILE="$HOME/log.txt"\nkivun_resolve_color "$1"\nkivun_fit_theme\n';
    // [TERMINAL_COLOR, theme in ~/.claude/settings.json, theme in ~/.claude.json, theme expected in Kivun's file]
    const cases = [
      ['kivun', 'dark', undefined, 'light'],
      ['kivun', undefined, undefined, 'light'],
      ['kivun', undefined, 'dark', 'light'],
      ['kivun', 'dark-daltonized', undefined, 'light-daltonized'],
      ['white', 'dark-ansi', undefined, 'light-ansi'],
      ['kivun', 'light', 'dark', undefined],
      ['kivun', 'light-daltonized', undefined, undefined],
      ['kivun', 'auto', undefined, undefined],
      ['kivun', 'custom:mine', undefined, undefined],
      ['dark', 'dark', undefined, undefined],
      ['dark', 'light', undefined, 'dark'],
      ['black', 'light-daltonized', undefined, 'dark-daltonized'],
      ['#ffeedd', 'dark', undefined, 'light'],
      ['#123', 'light', undefined, 'dark'],
      ['default', 'dark', undefined, undefined],
      ['nonsense', 'dark', undefined, undefined],
    ];
    // The code is the same in both launchers (checked above): the second one gets the first three cases.
    for (const [color, user, legacy, want] of file === LAUNCHERS[0] ? cases : cases.slice(0, 3)) {
      const label = [file, color, user, legacy].join(' ');
      const userText = JSON.stringify({ theme: user, model: 'opus' });
      const home = newHome({ [SETTINGS]: userText, '.claude.json': { theme: legacy },
        [KT]: { statusLine: BLOCK, theme: 'left-from-last-time' } });
      const r = spawnSync(BASH, ['-c', script, 'x', color], { env: envFor(home), encoding: 'utf8' });
      assert.strictEqual(r.status, 0, label + r.stderr);
      const kt = JSON.parse(fs.readFileSync(path.join(home, KT), 'utf8'));
      assert.strictEqual(kt.theme, want, label);
      assert.ok(want || !('theme' in kt), label);
      assert.deepStrictEqual(kt.statusLine, BLOCK);
      assert.strictEqual(fs.readFileSync(path.join(home, SETTINGS), 'utf8'), userText);
      assert.match(fs.readFileSync(path.join(home, 'log.txt'), 'utf8'), /INFO - Claude theme: saved=/);
      assert.deepStrictEqual(fs.readdirSync(path.dirname(path.join(home, KT))), ['settings.json']);
    }
  }
});

test('the settings file passed with --settings holds the status line block and nothing else', () => {
  for (const [f, dirVar] of [['payload/kivun-launch.sh', 'KT_HOME'], ['linux/install.sh', 'KT_SHARE']]) {
    const m = new RegExp('cat > "\\$' + dirVar + '/settings\\.json" <<EOF\\n([\\s\\S]*?)\\nEOF\\n').exec(text(f));
    assert.ok(m, f);
    // What an unquoted heredoc does to this text: \\ becomes \, $VAR its value.
    const body = m[1].replace(/\\\\/g, '\\').replace('$' + dirVar, '/home/me/.local/share/kivun-terminal');
    assert.deepStrictEqual(JSON.parse(body), { statusLine: BLOCK }, f);
  }
});

test('every generated Konsole profile turns the scrolled-lines bar off, under [Scrolling]', () => {
  for (const f of [...LAUNCHERS, 'linux/install.sh']) {
    assert.match(text(f), /^\[Scrolling\]\n(?!\[)(?:[^[\n].*\n)*HighlightScrolledLines=false\n/m, f);
  }
});
