// Checks the folder picker without a window: the real script of payload/folder-picker.html runs in Node
// with a stand-in page, file system and shell. Nothing is started and no file is written.
// Usage: node tools/test-picker.js   (exit 1 when a check fails)
'use strict';
const test = require('node:test');
const assert = require('node:assert');
const fs = require('fs'), path = require('path'), vm = require('vm');

const REPO = path.resolve(__dirname, '..');
const PAGE = fs.readFileSync(path.join(REPO, 'payload', 'folder-picker.html'), 'utf8').replace(/\r/g, '');
const SHIM = path.join(REPO, 'payload', 'webview-shim.js');
const CFG = 'C:\\App\\config.txt', DIR = 'C:\\LAD\\Kivun-WSL', PROFILES = DIR + '\\profiles.json';
const profile = (name, folder) => ({ name, folder, model: 'opus', conv: '', customFlags: '', startupCmds: '', envVars: '' });

// Opens the picker. o.distro = the DISTRO variable of the launcher, o.active = the profile that is open.
function openPicker(o) {
  o = o || {};
  const files = {
    [CFG]: 'RESPONSE_LANGUAGE=hebrew\r\nCLAUDE_FLAGS=\r\nTERMINAL_COLOR=kivun\r\n',
    [PROFILES]: JSON.stringify({ version: 1, active: o.active || 'Work', profiles: [profile('Default', 'C:\\A')].concat(o.nothingSaved ? [] : [Object.assign(profile('Work', 'C:\\B'), o.work)]) }),
  };
  const env = { LOCALAPPDATA: 'C:\\LAD', USERPROFILE: 'C:\\Users\\u' };
  if (o.distro !== undefined) env.DISTRO = o.distro;
  const p = { files, runs: [], waits: [], timers: [], asked: [], browse: null, prompt: null, closed: false };
  const objects = {
    'WScript.Shell': () => ({
      ExpandEnvironmentStrings: s => s.replace(/%(\w+)%/g, (all, k) => (k in env ? env[k] : all)),
      Run: (cmd, style, wait) => { p.runs.push(cmd); if (wait) p.waits.push(cmd); return 0; },
    }),
    'Scripting.FileSystemObject': () => ({
      FileExists: f => f in files, FolderExists: () => true, CreateFolder: () => {}, DeleteFile: f => { delete files[f]; },
    }),
    'Shell.Application': () => ({ BrowseForFolder: () => (p.browse ? { Self: { Path: p.browse } } : null) }),
    'ADODB.Stream': () => ({
      text: '', Open() {}, Close() {}, WriteText(t) { this.text += t; }, ReadText() { return this.text; },
      CopyTo(to) { to.text = this.text; }, LoadFromFile(f) { this.text = files[f]; }, SaveToFile(f) { files[f] = this.text; },
    }),
  };
  const els = {};
  const el = id => els[id] || (els[id] = { value: '', innerText: '', innerHTML: '', className: '', style: {}, focus() {}, getElementsByTagName: () => [] });
  const radios = {};
  for (const m of PAGE.matchAll(/<input type="radio" name="([^"]+)" value="([^"]*)"[^>]*?(checked)? \/>/g))
    (radios[m[1]] = radios[m[1]] || []).push(new Proxy({ value: m[2], checked: !!m[3], group: m[1] }, {
      set(t, k, v) { if (k === 'checked' && v) radios[t.group].forEach(r => { r.checked = false; }); t[k] = v; return true; },
    }));
  const window = {
    __APP_DIR__: 'C:\\App', screen: { availWidth: 1920, availHeight: 1040 }, resizeTo() {}, moveTo() {}, setTimeout: (fn, ms) => { p.timers.push({ fn, ms }); },
    prompt: (text, suggestion) => { p.asked.push([text, suggestion]); return p.prompt; }, confirm: text => { p.asked.push([text]); return true; }, close: () => { p.closed = true; },
  };
  const ctx = vm.createContext({
    window, setTimeout() {}, ActiveXObject: function (id) { return objects[id](); },
    document: { getElementById: el, getElementsByName: n => radios[n] || [], body: { scrollHeight: 0 } },
  });
  vm.runInContext(/<script>([\s\S]*?)<\/script>/.exec(PAGE)[1], ctx, { filename: 'folder-picker.html' });
  ctx.init();
  assert.strictEqual(el('err').innerText, '', 'the picker opened without an error');
  p.ctx = ctx; p.el = el;
  p.saved = name => JSON.parse(files[PROFILES]).profiles.find(x => x.name === name);
  p.type = v => { el('path').value = v; ctx.updateFolderSaveButton(); };
  p.saveShown = () => el('save-folder-btn').style.display !== 'none';
  p.click = id => { assert.ok(PAGE.includes('id="' + id + '"'), id + ' is on the page'); el(id).onclick(); };
  return p;
}

// ---------------------------------------------------------------- profile folder

test('a launch in another folder uses it, and the named profile keeps its own', () => {
  const p = openPicker();
  assert.strictEqual(p.el('path').value, 'C:\\B');
  p.type('C:\\Other');
  p.el('flag-custom').value = '--verbose';
  p.ctx.ok();
  assert.ok(p.closed);
  assert.strictEqual(p.files[DIR + '\\kivun-workdir.txt'], 'C:\\Other');
  assert.strictEqual(p.saved('Work').folder, 'C:\\B');
  assert.strictEqual(p.saved('Work').customFlags, '--verbose', 'the rest of the profile is saved on launch');
});

test('switching profiles after browsing keeps the saved folder', () => {
  const p = openPicker();
  p.browse = 'C:\\Other';
  p.ctx.browseFolder();
  assert.ok(p.saveShown());
  p.ctx.switchToProfile('Default');
  assert.strictEqual(p.el('path').value, 'C:\\A');
  assert.ok(!p.saveShown());
  p.ctx.switchToProfile('Work');
  assert.strictEqual(p.el('path').value, 'C:\\B');
});

test('Save folder shows only while the box differs, and saves only the folder', () => {
  const p = openPicker();
  assert.ok(!p.saveShown());
  for (const same of ['c:\\b', '  C:\\B ', '"C:\\B"', 'C:\\B\\']) { p.type(same); assert.ok(!p.saveShown(), same); }
  p.type('C:\\Other');
  assert.ok(p.saveShown());
  p.el('flag-custom').value = '--verbose';
  p.ctx.saveFolderToProfile();
  assert.strictEqual(p.saved('Work').folder, 'C:\\Other');
  assert.strictEqual(p.saved('Work').customFlags, '');
  assert.ok(!p.saveShown());
});

test('Default keeps the folder of its last launch; + New saves the folder in the box', () => {
  const d = openPicker({ active: 'Default' });
  d.type('C:\\Other');
  assert.ok(!d.saveShown());
  d.ctx.ok();
  assert.strictEqual(d.saved('Default').folder, 'C:\\Other');
  const n = openPicker();
  n.type('C:\\Other');
  n.prompt = 'Fresh';
  n.ctx.saveProfileAs();
  assert.strictEqual(n.saved('Fresh').folder, 'C:\\Other');
  assert.strictEqual(n.saved('Work').folder, 'C:\\B');
  assert.ok(!n.saveShown());
});

test('renaming Default gives the new profile the folder in the box', () => {
  for (const start of ['C:\\A', '']) {
    const p = openPicker({ active: 'Default' });
    p.ctx.profilesState.profiles[0].folder = start;
    p.type('C:\\MyProject');
    p.prompt = 'MyProject';
    p.ctx.renameProfile();
    assert.strictEqual(p.saved('MyProject').folder, 'C:\\MyProject', 'saved by the rename itself');
    assert.ok(!p.saveShown());
    p.ctx.ok();
    assert.strictEqual(p.saved('MyProject').folder, 'C:\\MyProject');
  }
});

test('renaming a named profile keeps its folder, and Save folder still offers the one in the box', () => {
  const p = openPicker();
  p.type('C:\\Other');
  p.prompt = 'Work 2';
  p.ctx.renameProfile();
  assert.strictEqual(p.saved('Work 2').folder, 'C:\\B');
  assert.ok(p.saveShown());
});

// ---------------------------------------------------------------- what the window asks (docs/specs/PICKER.md)

const TOP = PAGE.slice(PAGE.indexOf('<body'), PAGE.indexOf('id="advanced-toggle"')), ADV = PAGE.slice(PAGE.indexOf('id="advanced-body"'), PAGE.indexOf('<!-- /advanced-body -->'));
const titles = html => [...html.matchAll(/<span class="opt-num">(\d+)<\/span>\s*([^<:]+)/g)].map(m => m[1] + ' ' + m[2].replace(' (optional)', '').trim());

test('two steps in view, each says why; the rest under Advanced options, numbered on', () => {
  assert.deepStrictEqual(titles(TOP), ['1 Choose your project folder', '2 Choose how Claude works']);
  assert.deepStrictEqual([...TOP.matchAll(/<span class="why">([^<]+)</g)].map(m => m[1]), ['Claude works on the files in this folder.', 'Ready for most work. Change only what you want.']);
  assert.ok(TOP.includes('name="flag-model"') && TOP.includes('name="flag-conv"'), 'the model and the conversation are in step 2');
  assert.deepStrictEqual(titles(ADV).map(x => x[0]).join(''), '345678');
  assert.ok(ADV.includes('editConfig()') && ADV.includes('id="chip-plan"') && ADV.includes('id="flag-custom"'));
});

test('a new user sees no list of projects; Save as a project offers the folder name and brings the list', () => {
  const p = openPicker({ nothingSaved: true, active: 'Default' });
  assert.strictEqual(p.el('saved-row').style.display, 'none');
  assert.strictEqual(p.el('save-hint').style.display, '');
  p.type('C:\\Work\\Monthly reports\\');
  p.prompt = 'reports';
  p.ctx.saveProfileAs();
  assert.strictEqual(p.asked[0][1], 'Monthly reports');
  assert.strictEqual(p.saved('reports').folder, 'C:\\Work\\Monthly reports\\');
  assert.strictEqual(p.el('saved-row').style.display, '');
  assert.strictEqual(p.el('save-hint').style.display, 'none');
});

test('Remove says the files stay, never removes Default, and after the last one the list is gone', () => {
  const p = openPicker();
  p.ctx.deleteProfile();
  assert.match(p.asked[0][0], /Work[\s\S]*folder and its files stay/);
  assert.strictEqual(p.saved('Work'), undefined);
  assert.strictEqual(p.el('saved-row').style.display, 'none');
  p.ctx.deleteProfile();
  assert.match(p.el('err').innerText, /^Default can't be removed/);
  assert.strictEqual(p.asked.length, 1);
});

test('Advanced options starts closed; a project brings its model and conversation into step 2', () => {
  const p = openPicker({ work: { model: 'sonnet', conv: '--continue', customFlags: '--verbose' } });
  assert.doesNotMatch(p.el('advanced-body').className, /open/);
  assert.strictEqual(p.ctx.getRadioValue('flag-model'), 'sonnet');
  assert.strictEqual(p.ctx.getRadioValue('flag-conv'), '--continue');
});

test('opening the window wakes Ubuntu without waiting; its sound settings are read when Advanced options first opens', () => {
  const p = openPicker({ distro: 'Ubuntu-24.04' });
  assert.ok(p.timers.every(x => x.ms >= 500), 'nothing slow starts before the window has its size');
  for (const x of p.timers.splice(0)) if (x.fn.name !== 'checkForUpdate') x.fn();
  assert.deepStrictEqual(p.waits, []);
  assert.deepStrictEqual(p.runs, ['wsl.exe -d Ubuntu-24.04 -- true']);
  p.ctx.toggleAdvanced();
  p.timers.splice(0).forEach(x => x.fn());
  assert.strictEqual(p.waits.length, 1);
  assert.match(p.waits[0], /sounds\/config\.json/);
  p.ctx.toggleAdvanced(); p.ctx.toggleAdvanced();
  p.timers.splice(0).forEach(x => x.fn());
  assert.strictEqual(p.waits.length, 1, 'once');
});

test('nothing the person reads says "profile", and the window is titled Kivun Terminal', () => {
  const page = PAGE.slice(PAGE.indexOf('<body')).replace(/<!--[\s\S]*?-->/g, '');
  const texts = [...page.matchAll(/>([^<]+)</g)].map(m => m[1]).concat([...page.matchAll(/(?:title|placeholder)="([^"]*)"/g)].map(m => m[1]));
  assert.deepStrictEqual(texts.filter(x => /profile/i.test(x)), []);
  assert.doesNotMatch(openPicker().el('profile-chips').innerHTML.replace(/class="[^"]*"|onclick="[^"]*"/g, ''), /profile/i);
  assert.match(PAGE, /<title>Kivun Terminal<\/title>/);
  assert.match(fs.readFileSync(path.join(REPO, 'picker-app', 'Program.cs'), 'utf8'), /Text = "Kivun Terminal";/);
  const exe = fs.readFileSync(path.join(REPO, 'payload', 'KivunPicker.exe'));
  assert.ok(!exe.includes(Buffer.from('Kivun Terminal - Pick Folder', 'utf16le')), 'the shipped program has the new title');
});

// ---------------------------------------------------------------- quick options

test('Plan first, Auto, Extra high and Max replace the earlier mode or effort', () => {
  const p = openPicker(), box = p.el('flag-custom');
  p.click('chip-plan');
  assert.strictEqual(box.value, '--permission-mode plan');
  p.click('chip-effort-high'); p.click('chip-auto');
  assert.strictEqual(box.value, '--effort high --permission-mode auto');
  p.click('chip-effort-xhigh');
  assert.strictEqual(box.value, '--permission-mode auto --effort xhigh');
  p.click('chip-effort-max'); p.click('chip-acceptedits');
  assert.strictEqual(box.value, '--effort max --permission-mode acceptEdits');
});

test('flags are written to config.txt exactly as typed', () => {
  const p = openPicker(), flags = '--append-system-prompt "costs $& and $$5, $1" --allowedTools "Bash(git:*) Edit"';
  p.el('flag-custom').value = flags;
  p.ctx.ok();
  assert.strictEqual(p.files[CFG], 'RESPONSE_LANGUAGE=hebrew\r\nCLAUDE_FLAGS=--model opus ' + flags + '\r\nTERMINAL_COLOR=kivun\r\n');
});

// ---------------------------------------------------------------- sound section

test('the sound section uses the distro the launcher found, and only a plain name', () => {
  const distro = o => { const p = openPicker(o); p.ctx.testSounds(); return /^wsl\.exe -d (.*?) -- /.exec(p.runs.pop())[1]; };
  assert.strictEqual(distro({ distro: 'Ubuntu-24.04' }), 'Ubuntu-24.04');
  assert.strictEqual(distro({ distro: 'Ubuntu' }), 'Ubuntu');
  assert.strictEqual(distro({}), 'Ubuntu', 'started without the launcher');
  assert.strictEqual(distro({ distro: 'x & calc' }), 'Ubuntu');
});

test('Test Sounds plays the four alerts by name', () => {
  const p = openPicker();
  p.ctx.testSounds();
  const cmd = p.runs.pop();
  assert.deepStrictEqual([...cmd.matchAll(/voice\.js test (\w+)/g)].map(m => m[1]), ['done', 'permission', 'waiting', 'save']);
  assert.strictEqual(cmd.replace('$HOME', '').indexOf('$'), -1, 'no shell variable but HOME');
});

// ---------------------------------------------------------------- window size at 125% and 150%

// The shim in a stand-in page. hostScale = what the host multiplies by (1 = it reads 96 DPI).
function shimPage(dpr, hostScale, laidOut, lag) {
  const calls = [], timers = [];
  const win = { devicePixelRatio: dpr, innerWidth: 0, innerHeight: 0, setTimeout: fn => timers.push(fn) };
  const host = { SizeAndCenter: (w, h) => { calls.push([w, h]); if (laidOut !== false && !(lag && calls.length > 1)) { win.innerWidth = Math.round(w * hostScale / dpr); win.innerHeight = Math.round(h * hostScale / dpr); } } };
  win.window = win;
  win.chrome = { webview: { hostObjects: { sync: { host } } } };
  vm.runInContext(fs.readFileSync(SHIM, 'utf8'), vm.createContext({ window: win, chrome: win.chrome }));
  return { win, calls, tick: () => timers.splice(0).forEach(fn => fn()) };
}

test('at 125% and 150% the window is asked for again at full size, once', () => {
  for (const [dpr, w, h, later] of [[1.25, 1300, 863, 1000], [1.5, 1560, 1035, 1200]]) {
    const p = shimPage(dpr, 1);
    p.win.resizeTo(1040, 690); p.tick();
    p.win.resizeTo(1040, 800); p.tick();
    assert.deepStrictEqual(p.calls, [[1040, 690], [w, h], [w, later]]);
  }
});

test('a host that converts, and a screen at 100%, are left alone', () => {
  for (const [dpr, hostScale] of [[1.25, 1.25], [1, 1]]) {
    const p = shimPage(dpr, hostScale);
    p.win.resizeTo(1040, 690); p.tick();
    p.win.resizeTo(1040, 800); p.tick();
    assert.deepStrictEqual(p.calls, [[1040, 690], [1040, 800]]);
  }
});

test('a page with no height yet decides at the next resize', () => {
  const p = shimPage(1.25, 1, false);
  p.win.resizeTo(1040, 690); p.tick();
  assert.deepStrictEqual(p.calls, [[1040, 690]]);
  p.win.innerWidth = 832; p.win.innerHeight = 552;
  p.win.resizeTo(1040, 690); p.tick();
  assert.deepStrictEqual(p.calls[2], [1300, 863]);
});

test('the scale is found while the page still shows an earlier height', () => {
  const p = shimPage(1.25, 1, true, true);
  p.win.resizeTo(1040, 690); p.win.resizeTo(1040, 500); p.tick();
  assert.deepStrictEqual(p.calls[2], [1300, 625]);
});

test('both copies of webview-shim.js are the same file', () => {
  assert.ok(fs.readFileSync(SHIM).equals(fs.readFileSync(path.join(REPO, 'picker-app', 'webview-shim.js'))));
});
