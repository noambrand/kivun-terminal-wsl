// Checks the voice alerts in payload/sounds against a throwaway home folder:
//   1. configure-sound-hooks.js never replaces a clip the user recorded.
//   2. "Attention required" (and its repeat reminder) only when Claude's last reply asks something.
//   3. ~/.claude/settings.json: left alone when it can't be read as JSON, written only when it changes.
// No sound is played: the alerts are switched off in the throwaway config, and where they have to
// be on (the reminder) the clip is removed first. Real settings are never touched.
// Usage: node tools/test-sounds.js   (exit 1 when a check fails)
'use strict';
const fs = require('fs'), os = require('os'), path = require('path');
const { spawnSync } = require('child_process');

const SRC = path.resolve(__dirname, '..', 'payload', 'sounds');
const ROOT = fs.mkdtempSync(path.join(os.tmpdir(), 'kivun-sounds-'));
let failed = 0, homes = 0;

function check(name, ok, got) {
  if (!ok) failed++;
  console.log((ok ? 'PASS: ' : 'FAIL: ') + name + (ok || got === undefined ? '' : '  (got: ' + got + ')'));
}

// A new empty home. settings = the text of its ~/.claude/settings.json, or null for none.
function newHome(settings) {
  const home = path.join(ROOT, 'home' + ++homes);
  fs.mkdirSync(path.join(home, '.claude'), { recursive: true });
  if (settings !== null) fs.writeFileSync(path.join(home, '.claude', 'settings.json'), settings);
  return home;
}
const inHome = (home, ...p) => path.join(home, '.claude', ...p);
const read = (f) => fs.readFileSync(f, 'utf8');

function run(home, script, args, input) {
  const env = Object.assign({}, process.env, { HOME: home, USERPROFILE: home, REMIND_INTERVAL: '5' });
  return spawnSync(process.execPath, [script, ...args], { env, input: input || '', encoding: 'utf8' });
}
const install = (home) => run(home, path.join(SRC, 'configure-sound-hooks.js'), []);

// --- 1. The user's own recordings -------------------------------------------------
{
  const home = newHome(null);
  install(home);
  const clip = inHome(home, 'sounds', 'funny', 'done.wav');
  const bundled = fs.readFileSync(path.join(SRC, 'funny', 'done.wav'));
  check('first run copies the bundled clips', fs.existsSync(clip) && bundled.equals(fs.readFileSync(clip)));

  fs.writeFileSync(clip, 'my own recording');
  fs.writeFileSync(inHome(home, 'sounds', 'play.js'), '// an older version\n');
  install(home);
  check('own recording survives the next start', read(clip) === 'my own recording');
  check('the scripts are still updated', read(inHome(home, 'sounds', 'play.js')) === read(path.join(SRC, 'play.js')));

  fs.unlinkSync(clip);
  install(home);
  check('a deleted recording brings the bundled clip back', fs.existsSync(clip) && bundled.equals(fs.readFileSync(clip)));

  fs.writeFileSync(clip, '');
  install(home);
  check('an empty clip is replaced', bundled.equals(fs.readFileSync(clip)));
}

// --- 2. "Attention required" only after a question ----------------------------------
{
  const home = newHome(null);
  install(home);
  const sounds = (...p) => inHome(home, 'sounds', ...p);
  const setConfig = (c) => fs.writeFileSync(sounds('config.json'), JSON.stringify(c));
  const line = (type, content) => JSON.stringify({ type, message: { role: type, content } }) + '\n';
  const text = (t) => [{ type: 'text', text: t }];
  let n = 0;
  const transcript = (body) => {
    const f = path.join(home, 'transcript' + ++n + '.jsonl');
    fs.writeFileSync(f, body);
    return f;
  };
  const idle = (file) => JSON.stringify({ hook_event_name: 'Notification', notification_type: 'idle_prompt',
    message: 'Claude is waiting for your input', session_id: 'test', cwd: home, transcript_path: file });
  const lastLog = () => read(sounds('alerts.log')).trim().split('\n').pop();
  const NOT_ASKED = '(no question in the last reply - not played)', REACHED = '(sound OFF - not played: waiting.wav)';

  setConfig({ enabled: false });
  const cases = [
    ['a reply with no question', line('assistant', text('Done. The tests pass.')), NOT_ASKED],
    ['a usage-limit message', line('assistant', text("You've hit your session limit · resets 3:45pm")), NOT_ASKED],
    ['a question the user already answered', line('assistant', text('Which one?')) + line('user', 'The first?') +
      line('assistant', text('Done.')), NOT_ASKED],
    ['a Hebrew question', line('assistant', text('סיימתי. להמשיך לשלב הבא?')), REACHED],
    ['an Arabic question', line('assistant', text('هل أتابع؟')), REACHED],
    ['a question followed by a tool call', line('assistant', text('Shall I go on?')) +
      line('assistant', [{ type: 'tool_use', name: 'Bash', input: {} }]) + line('user', 'x'), REACHED],
    ['a transcript with no reply in it', line('user', 'hello'), REACHED],
  ];
  for (const [name, body, want] of cases) {
    run(home, sounds('play.js'), ['waiting'], idle(transcript(body)));
    check('waiting alert, ' + name + ': ' + want, lastLog().includes(want), lastLog());
  }
  run(home, sounds('play.js'), ['waiting'], idle(path.join(home, 'missing.jsonl')));
  check('waiting alert, transcript missing: ' + REACHED, lastLog().includes(REACHED), lastLog());

  const quiet = transcript(line('assistant', text('Done.')));
  run(home, sounds('play.js'), ['permission'], JSON.stringify({ hook_event_name: 'PermissionRequest',
    tool_name: 'AskUserQuestion', session_id: 'test', cwd: home, transcript_path: quiet }));
  check('a question box plays with no question mark in the reply', lastLog().includes(REACHED), lastLog());
  run(home, sounds('play.js'), ['waiting']);
  check('node play.js waiting, run by hand, plays', lastLog().includes(REACHED), lastLog());

  // The reminder: with the alerts on it leaves .nag.lock behind when it starts repeating.
  setConfig({ enabled: true, repeat_enabled: true });
  for (const set of ['regular', 'funny']) fs.unlinkSync(sounds(set, 'waiting.wav'));
  const armed = () => {
    const yes = fs.existsSync(sounds('.nag.lock'));
    run(home, sounds('reminder.js'), ['disarm']);
    return yes;
  };
  run(home, sounds('reminder.js'), ['arm'], idle(quiet));
  check('reminder stays off after a reply with no question', !armed());
  run(home, sounds('reminder.js'), ['arm'], idle(transcript(line('assistant', text('Shall I go on?')))));
  check('reminder starts after a question', armed());
  run(home, sounds('reminder.js'), ['arm']);
  check('reminder starts when nothing is known about the reply', armed());
}

// --- 3. ~/.claude/settings.json ------------------------------------------------------
{
  const hooked = (s) => !!(s.hooks && s.hooks.PermissionRequest && s.hooks.Notification && s.hooks.UserPromptSubmit && s.hooks.PostToolUse);
  const leftovers = (home) => fs.readdirSync(inHome(home)).filter((f) => f !== 'settings.json' && f !== 'sounds').join(', ');

  for (const [name, bad] of [
    ['a trailing comma', '{\n  "model": "keep-me",\n  "env": { "TOKEN": "keep-secret", },\n}\n'],
    ['a list instead of an object', '["keep-me"]\n'],
    ['only null in it', 'null\n'],
  ]) {
    const home = newHome(bad);
    const r = install(home);
    check('settings.json with ' + name + ': unchanged', read(inHome(home, 'settings.json')) === bad);
    check('settings.json with ' + name + ': exit code 1 and a message', r.status === 1 && /settings\.json/.test(r.stderr), r.status + ' ' + r.stderr);
    check('settings.json with ' + name + ': its text is not printed', !/keep-/.test(r.stdout + r.stderr));
    check('settings.json with ' + name + ': the clips are copied', fs.existsSync(inHome(home, 'sounds', 'regular', 'done.wav')));
  }

  for (const [name, none] of [['no settings.json', null], ['an empty settings.json', '']]) {
    const home = newHome(none);
    const r = install(home);
    check(name + ': created with the hooks', r.status === 0 && hooked(JSON.parse(read(inHome(home, 'settings.json')))), r.stderr);
  }

  {
    const own = { hooks: [{ type: 'command', command: 'echo mine' }] };
    const home = newHome('\uFEFF' + JSON.stringify({ model: 'keep-me', hooks: { Stop: [own], PermissionRequest: [own] } }));
    const r = install(home);
    const s = JSON.parse(read(inHome(home, 'settings.json')).replace(/^\uFEFF/, ''));
    check('byte-order mark, own settings and own hooks: kept, alerts added', r.status === 0 && s.model === 'keep-me' && hooked(s) &&
      JSON.stringify(s.hooks.Stop) === JSON.stringify([own]) && JSON.stringify(s.hooks.PermissionRequest[0]) === JSON.stringify(own) &&
      s.hooks.PermissionRequest.length === 2, JSON.stringify(s));

    const file = inHome(home, 'settings.json');
    const mine = JSON.stringify(s, null, 4);   // the user's own spacing, no newline at the end
    fs.writeFileSync(file, mine);
    fs.utimesSync(file, 1000000000, 1000000000);
    const again = install(home);
    check('nothing to change: the file is not written', again.status === 0 && read(file) === mine && fs.statSync(file).mtimeMs === 1000000000000);
    check('no temporary file is left behind', leftovers(home) === '', leftovers(home));
  }

  {
    const home = newHome(null);
    const target = path.join(home, 'dotfiles-settings.json');
    fs.writeFileSync(target, '{"model":"keep-me"}\n', { mode: 0o600 });
    let linked = true;
    try { fs.symlinkSync(target, inHome(home, 'settings.json'), 'file'); } catch (e) { linked = false; }
    if (!linked) {
      console.log('SKIP: settings.json as a symbolic link (this account may not create one)');
    } else {
      const r = install(home);
      const s = JSON.parse(read(target));
      check('a linked settings.json stays a link and its target is updated', r.status === 0 && s.model === 'keep-me' && hooked(s) &&
        fs.lstatSync(inHome(home, 'settings.json')).isSymbolicLink(), r.stderr);
      if (process.platform !== 'win32') {
        check('the file keeps its permissions', (fs.statSync(target).mode & 0o777) === 0o600, (fs.statSync(target).mode & 0o777).toString(8));
      }
    }
  }
}

try { fs.rmSync(ROOT, { recursive: true, force: true }); } catch (e) { /* the OS clears its temp folder */ }
if (failed) { console.log('FAIL: ' + failed + ' check(s) on the voice alerts'); process.exit(1); }
console.log('PASS: voice alerts');
