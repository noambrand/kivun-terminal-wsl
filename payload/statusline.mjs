#!/usr/bin/env node

// Claude Code Status Line — 2-Line Layout with Usage Bars
// [UPDATED] v2.2 — effort level on line 1 (default); cost/cache/tpm opt-in via env vars

import fs from 'fs';
import path from 'path';
import os from 'os';

const C = {
  g: '\x1b[32m',
  y: '\x1b[33m',
  r: '\x1b[31m',
  c: '\x1b[36m',
  d: '\x1b[90m',
  b: '\x1b[34m',
  m: '\x1b[35m',
  n: '\x1b[0m'
};

// ── Env-var opt-in flags (parsed once per invocation) ──
const truthy = v => /^(1|true|yes|on)$/i.test(String(v || ''));
const SHOW_COST  = truthy(process.env.KIVUN_SL_COST);
const SHOW_CACHE = truthy(process.env.KIVUN_SL_CACHE);
const SHOW_TPM   = truthy(process.env.KIVUN_SL_TPM);

// ── Effort source resolver ────────────
// Resolution order:
//   1) d.effort.level from stdin JSON (Anthropic issue #40261 — open as of 2026-05)
//   2) env CLAUDE_CODE_EFFORT_LEVEL
//   3) effortLevel in ~/.claude/settings.json (stale on mid-session /effort overrides)
// Returns null when no source available → field is hidden.
function readEffort(d) {
  const fromJson = d.effort?.level;
  if (fromJson) return String(fromJson);
  const fromEnv = process.env.CLAUDE_CODE_EFFORT_LEVEL;
  if (fromEnv) return String(fromEnv);
  try {
    const settingsPath = path.join(os.homedir(), '.claude', 'settings.json');
    const s = JSON.parse(fs.readFileSync(settingsPath, 'utf8'));
    if (s.effortLevel) return String(s.effortLevel);
  } catch {}
  return null;
}

// ── Progress Bar Builder ──────────────
function makeBar(pct, width = 10) {
  const filled = Math.min(width, Math.max(0, Math.round((pct / 100) * width)));   // 105% must not make repeat() throw
  const empty = width - filled;
  let color = C.g;
  if (pct >= 80) color = C.r;
  else if (pct >= 50) color = C.y;
  return `${color}${'█'.repeat(filled)}${C.d}${'░'.repeat(empty)}${C.n}`;
}

// ── Reset Countdown ───────────────────
function resetIn(epochSec) {
  if (!epochSec) return '';
  const diffMs = epochSec * 1000 - Date.now();
  if (diffMs <= 0) return 'now';
  const totalMin = Math.floor(diffMs / 60000);
  const h = Math.floor(totalMin / 60);
  const m = totalMin % 60;
  if (h >= 24) {
    const d = Math.floor(h / 24);
    const rh = h % 24;
    return `${d}d${rh}h`;
  }
  return h > 0 ? `${h}h${String(m).padStart(2, '0')}m` : `${m}m`;
}

// ── Exact Reset Date ──────────────────
// Local time, with fixed English names so no right-to-left text enters the bar: "4d4h (Tue Nov 10 01:30)".
const DAYS = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
function resetLabel(epochSec) {
  const rst = resetIn(epochSec);
  if (!rst || rst === 'now') return rst;
  const t = new Date(epochSec * 1000);
  const hhmm = `${String(t.getHours()).padStart(2, '0')}:${String(t.getMinutes()).padStart(2, '0')}`;
  return `${rst} (${DAYS[t.getDay()]} ${MONTHS[t.getMonth()]} ${t.getDate()} ${hhmm})`;
}

// ── Model ─────────────────────────────
function fieldModel(d) {
  const name = d.model?.display_name || '?';
  const color = /opus/i.test(name) ? C.g : C.y;
  return `${color}${name}${C.n}`;
}

// ── Context Used ──────────────────────
function fieldContextUsed(d) {
  const used = Math.round(d.context_window?.used_percentage || 0);
  return `Context ${makeBar(used)} ${used}%`;
}

// ── Project Folder ────────────────────
function fieldProject(d) {
  const dir = d.workspace?.current_dir || d.cwd || '';
  const folder = dir.split(/[/\\]/).filter(Boolean).pop() || '~';
  return `${C.c}${folder}${C.n}`;
}

// ── Token Counts: main conversation and helper agents ──
// Under 1,000 as is, then whole thousands (284K), from 1,000,000 with one decimal (1.2M).
function fmtTokens(n) {
  if (n >= 1_000_000) return (n / 1_000_000).toFixed(1) + 'M';
  if (n >= 1_000) return Math.round(n / 1_000) + 'K';
  return String(n);
}

// The main conversation's size at Claude's last reply, as Claude Code sends it: input (with cache reads
// and writes) plus that reply's output. Not a running sum: it drops after /compact. Hidden at 0.
function fieldTokens(d) {
  const total = (d.context_window?.total_input_tokens || 0) + (d.context_window?.total_output_tokens || 0);
  if (!total) return '';
  return `${C.y}main: ${fmtTokens(total)} tokens${C.n}`;
}

// One helper agent: its last reply's input + cache writes + cache reads + output, for a helper that finishes
// the number Claude Code prints then; withOutput false leaves the output out (a workflow's helper, see
// workflowTokens). The file is read from its end: 64 KB, and more of it only when the last reply lies further
// back. Lines Claude Code writes without calling the model (<synthetic>) are skipped.
// 0 when there is no reply yet or the file can't be read.
const TAIL_BYTES = 64 * 1024;
function lastCallTokens(file, withOutput = true) {
  let fd;
  try {
    fd = fs.openSync(file, 'r');
    const size = fs.fstatSync(fd).size;
    for (let len = Math.min(size, TAIL_BYTES); ; len = Math.min(size, len * 8)) {
      const buf = Buffer.alloc(len);
      fs.readSync(fd, buf, 0, len, size - len);
      const lines = buf.toString('utf8').split('\n');
      if (len < size) lines.shift();                 // the first line may be cut
      for (let i = lines.length - 1; i >= 0; i--) {
        if (!lines[i].includes('"usage"')) continue;
        let o;
        try { o = JSON.parse(lines[i]); } catch { continue; }
        const u = o?.type === 'assistant' ? o.message?.usage : null;
        if (!u || o.message.model === '<synthetic>') continue;
        return (u.input_tokens || 0) + (u.cache_creation_input_tokens || 0) +
          (u.cache_read_input_tokens || 0) + (withOutput ? u.output_tokens || 0 : 0);
      }
      if (len >= size) return 0;
    }
  } catch {
    return 0;
  } finally {
    if (fd !== undefined) try { fs.closeSync(fd); } catch {}
  }
}

// The helper files (agent-<id>.jsonl) directly in dir, added up. 0 when there is none.
function helperTokens(dir, withOutput) {
  let sum = 0;
  try {
    for (const f of fs.readdirSync(dir)) {
      if (/^agent-.*\.jsonl$/i.test(f)) sum += lastCallTokens(path.join(dir, f), withOutput);
    }
  } catch {}
  return sum;
}

// The total Claude Code saved for a workflow run when it ended (workflows/<run>.json, "totalTokens"), the number
// it shows for that run. undefined when the file is missing, damaged or holds no whole number of 0 or more.
function savedRunTokens(file) {
  try {
    const t = JSON.parse(fs.readFileSync(file, 'utf8'))?.totalTokens;
    return Number.isSafeInteger(t) && t >= 0 ? t : undefined;
  } catch {
    return undefined;
  }
}

// Every workflow run of this session. Claude Code keeps a run's helpers in subagents/workflows/<run>/ and,
// once the run ends, saves its total in workflows/<run>.json. A run counts that saved total; a run still
// working (no saved total yet) counts its helpers' last replies without their output, the way Claude Code
// counts a workflow's helpers.
function workflowTokens(base) {
  const savedDir = path.join(base, 'workflows'), runsDir = path.join(base, 'subagents', 'workflows');
  const runs = new Set();
  try {
    for (const e of fs.readdirSync(savedDir, { withFileTypes: true })) {
      if (!e.isDirectory() && /\.json$/i.test(e.name)) runs.add(e.name.slice(0, -'.json'.length));
    }
  } catch {}
  try {
    for (const e of fs.readdirSync(runsDir, { withFileTypes: true })) if (e.isDirectory()) runs.add(e.name);
  } catch {}
  let sum = 0;
  for (const run of runs) {
    sum += savedRunTokens(path.join(savedDir, run + '.json')) ?? helperTokens(path.join(runsDir, run), false);
  }
  return sum;
}

// Every helper agent of this session. Claude Code keeps each one's transcript as agent-<id>.jsonl in
// <transcript_path without .jsonl>/subagents (its sub-agents page), and a workflow's helpers one folder deeper.
// 0 when there is none.
function agentTokens(base) {
  return helperTokens(path.join(base, 'subagents'), true) + workflowTokens(base);
}

// Shown from the start of every session, "agents: 0 tokens" until a helper runs. Hidden only when Claude Code
// sends no session transcript path, since then the helpers can't be found.
function fieldAgentTokens(d) {
  const t = d.transcript_path;
  if (typeof t !== 'string' || !/\.jsonl$/i.test(t)) return '';
  return `${C.y}agents: ${fmtTokens(agentTokens(t.slice(0, -'.jsonl'.length)))} tokens${C.n}`;
}

// ── Duration ──────────────────────────
function fieldDuration(d) {
  const ms = d.cost?.total_duration_ms || 0;
  const totalMin = Math.floor(ms / 60000);
  const hrs = Math.floor(totalMin / 60);
  const mins = totalMin % 60;
  const fmt = hrs > 0
    ? `${hrs}:${String(mins).padStart(2, '0')}`
    : `${totalMin}m`;
  return `${C.d}duration:${fmt}${C.n}`;
}

// ── Full Path ─────────────────────────
function fieldFullPath(d) {
  const dir = d.workspace?.current_dir || d.cwd || '';
  if (!dir) return '';
  return `${C.d}${dir}${C.n}`;
}

// ── Effort Level (default-on, hides if unresolved) ──
function fieldEffort(d) {
  const level = readEffort(d);
  if (!level) return '';
  return `${C.m}effort:${level}${C.n}`;
}

// ── Session Cost (opt-in: KIVUN_SL_COST=1) ──
function fieldCost(d) {
  if (!SHOW_COST) return '';
  const usd = d.cost?.total_cost_usd;
  if (usd == null) return '';
  return `${C.g}$${Number(usd).toFixed(2)}${C.n}`;
}

// ── Cache Tokens (opt-in: KIVUN_SL_CACHE=1) ──
function fieldCache(d) {
  if (!SHOW_CACHE) return '';
  const cu = d.context_window?.current_usage;
  if (!cu) return '';
  const cache = (cu.cache_read_input_tokens || 0) + (cu.cache_creation_input_tokens || 0);
  if (cache <= 0) return '';
  return `${C.b}cache:${fmtTokens(cache)}${C.n}`;
}

// ── Tokens / Minute (opt-in: KIVUN_SL_TPM=1) ──
function fieldTpm(d) {
  if (!SHOW_TPM) return '';
  const ms = d.cost?.total_duration_ms || 0;
  if (ms < 5000) return '';
  const out = d.context_window?.total_output_tokens || 0;
  const tpm = Math.round(out / (ms / 60000));
  if (!tpm) return '';
  return `${C.c}tpm:${tpm}${C.n}`;
}

// ── 5-Hour Usage ──────────────────────
// [v1.7.0] Also persists the five_hour {pct,resets_at} to a shared state file
// so the auto-continue watcher knows the exact reset epoch. Statusline refreshes
// at turn end — which is precisely when a rate-limit block registers — and every
// 60 s after that (refreshInterval), with the figures of the tab's last reply.
// All tabs share the file, so an idle tab whose reset time has passed must not
// replace one that is still ahead. The write is atomic (tmp+rename) and errors
// are swallowed so the statusline can never break or block on it.
function writeRateLimitState(pct, resetsAt) {
  try {
    const base = process.env.XDG_STATE_HOME || path.join(os.homedir(), '.local', 'state');
    const dir = path.join(base, 'kivun-terminal');
    fs.mkdirSync(dir, { recursive: true });
    const target = path.join(dir, 'rate-limit.json');
    const ahead = sec => typeof sec === 'number' && sec * 1000 > Date.now();
    if (!ahead(resetsAt)) {
      let stored;
      try { stored = JSON.parse(fs.readFileSync(target, 'utf8')).five_hour.resets_at; } catch {}
      if (ahead(stored)) return;
    }
    const payload = JSON.stringify({ five_hour: { pct, resets_at: resetsAt }, ts: Date.now() });
    const tmp = target + '.' + process.pid;
    fs.writeFileSync(tmp, payload);
    fs.renameSync(tmp, target);
  } catch {}
}

// When the weekly reset comes before the session's own reset, the Session bar shows the weekly
// reset time. Display only: writeRateLimitState() still gives auto-continue the session's own time.
function sessionResetAt(d) {
  const s = d.rate_limits?.five_hour?.resets_at;
  const w = d.rate_limits?.seven_day?.resets_at;
  return (typeof s === 'number' && typeof w === 'number' && w > 0 && w < s) ? w : s;
}

// Claude Code sends no figures before the first reply of a session: "--" until then. Verified Ultra accounts
// have no 5-hour limit, so for them that figure never comes and the Session part says so.
function fieldUsage5h(d) {
  const rl = d.rate_limits?.five_hour;
  if (!rl) return `Session ${planLabel(readAccount()) === 'Ultra' ? C.g + 'unlimited' : C.d + '--'}${C.n}`;
  const pct = Math.round(rl.used_percentage || 0);
  writeRateLimitState(pct, rl.resets_at);
  const rst = resetLabel(sessionResetAt(d));
  return `Session ${makeBar(pct)} ${pct}%${rst ? C.d + ' resets in ' + rst + C.n : ''}`;
}

// ── 7-Day Usage ───────────────────────
function fieldUsage7d(d) {
  const rl = d.rate_limits?.seven_day;
  if (!rl) return `Weekly ${C.d}--${C.n}`;
  const pct = Math.round(rl.used_percentage || 0);
  const rst = resetLabel(rl.resets_at);
  return `Weekly ${makeBar(pct)} ${pct}%${rst ? C.d + ' resets in ' + rst + C.n : ''}`;
}

// ── Plan and Claude Code version (end of line 2) ──
// Last on the line, so a narrow window cuts these and not the limits.
// Claude Code keeps the signed-in account in .claude.json (in CLAUDE_CONFIG_DIR when set, else the home
// folder). Undocumented: when the fields are missing the plan is left out. Read once per render.
let accountCache;
function readAccount() {
  if (accountCache !== undefined) return accountCache;
  accountCache = null;
  for (const dir of [process.env.CLAUDE_CONFIG_DIR, os.homedir()].filter(Boolean)) {
    try {
      const acct = JSON.parse(fs.readFileSync(path.join(dir, '.claude.json'), 'utf8')).oauthAccount;
      if (acct && typeof acct === 'object') { accountCache = acct; break; }
    } catch {}
  }
  return accountCache;
}

// "Pro", "Max", "Ultra", "Team" from organizationType and organizationRateLimitTier. Anthropic renamed Max 20x
// to Ultra and Max 5x to Max; Claude Code still stores the old tier ids.
function planLabel(acct) {
  const type = String(acct?.organizationType || '').replace(/^claude_/, '');
  if (!type) return '';
  const tierId = String(acct.organizationRateLimitTier || '');
  if (type === 'max') return /_20x$/.test(tierId) ? 'Ultra' : 'Max';
  const name = type.charAt(0).toUpperCase() + type.slice(1);
  const tier = /_(\d+x)$/.exec(tierId);
  return tier ? `${name} ${tier[1]}` : name;
}

function fieldPlan() {
  const plan = planLabel(readAccount());
  return plan ? `${C.d}${plan}${C.n}` : '';
}

function fieldVersion(d) {
  return d.version ? `${C.d}v${d.version}${C.n}` : '';
}

// ── Line 1: session info ──────────────
const LINE1 = [
  fieldProject,
  fieldModel,
  fieldEffort,
  fieldContextUsed,
  fieldTokens,
  fieldAgentTokens,
  fieldCache,
  fieldTpm,
  fieldCost,
  fieldDuration,
  fieldFullPath
];

// ── Line 2: usage bars, plan, version ──
const LINE2 = [
  fieldUsage5h,
  fieldUsage7d,
  fieldPlan,
  fieldVersion
];

// ── Input / Output ────────────────────
let raw = '';
process.stdin.setEncoding('utf8');
process.stdin.on('data', chunk => { raw += chunk; });
process.stdin.on('end', () => {
  try {
    const data = JSON.parse(raw);
    const sep = `${C.d}|${C.n}`;
    const top = LINE1.map(fn => fn(data)).filter(Boolean).join(` ${sep} `);
    const bot = LINE2.map(fn => fn(data)).filter(Boolean).join(`  ${sep}  `);
    process.stdout.write(top + '\n');
    if (bot) process.stdout.write(bot + '\n');
  } catch {
    process.stdout.write('statusline: parse error\n');
  }
});
