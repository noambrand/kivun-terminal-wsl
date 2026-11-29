// Lists every line of the repo's Windows batch files where a ( ... ) block ends early.
// Inside a block, cmd ends it at the first ")" that is neither quoted nor escaped as ^), even in
// the middle of an echo; text after it stops the script with ". was unexpected at this time."
// Usage: node tools/check-batch-blocks.js   (exit 1 when a line is found)
'use strict';
const fs = require('fs'), path = require('path');

// Reads a batch file the way cmd finds blocks: a "(" where a command starts (line start, after
// & or |, after an if condition, else or do) opens one; inside one, the first unquoted, unescaped
// ")" closes it. After a ")" only else, &, |, a redirection or another ")" may follow.
// Returns the lines where something else follows, and the depth left open at the end.
function blocks(text) {
  const bad = [];
  let depth = 0;
  text.split(/\r?\n/).forEach((line, n) => {
    if (/^\s*(@?rem(\s|$)|:)/i.test(line)) return;   // comments and labels
    let i = 0, state = 'cmd';
    const ws = () => { while (i < line.length && /[\s@]/.test(line[i])) i++; };
    const word = () => {
      const s = i; let q = false;
      while (i < line.length) {
        const c = line[i];
        if (c === '^' && !q) { i += 2; continue; }
        if (c === '"') q = !q;
        else if (!q && /[\s&|()<>]/.test(c)) break;
        i++;
      }
      return line.slice(s, i);
    };
    const skipTo = ch => {   // past the next unquoted, unescaped ch
      let q = false;
      while (i < line.length) {
        const c = line[i++];
        if (c === '^' && !q) { i++; continue; }
        if (c === '"') q = !q;
        else if (!q && c === ch) return true;
      }
      return false;
    };
    while (i < line.length) {
      if (state === 'cmd') {
        ws();
        if (i >= line.length) break;
        if (/^\d?[<>]/.test(line.slice(i))) { i = i + line.slice(i).match(/^\d?[<>]+&?/)[0].length; ws(); word(); continue; }   // > "file" ( ... )
        if (line[i] === '(') { depth++; i++; continue; }
        if (line[i] === ')') { if (depth === 0) { bad.push(n + 1); break; } depth--; i++; state = 'after'; continue; }
        const w = word().toLowerCase();
        if (w === 'if') {
          ws(); let t = word();
          if (/^\/i$/i.test(t)) { ws(); t = word(); }
          if (/^not$/i.test(t)) { ws(); t = word(); }
          if (/^(exist|defined|errorlevel|cmdextversion)$/i.test(t)) { ws(); word(); }
          else if (!t.includes('==')) {
            ws(); const op = word();
            if (op === '==' || /^(equ|neq|lss|leq|gtr|geq)$/i.test(op)) { ws(); word(); }
          }
          continue;
        }
        if (w === 'for') { skipTo('('); skipTo(')'); ws(); word(); continue; }   // the set, then "do"
        if (w === 'else') continue;
        if (w === 'rem') break;
        state = 'args';
        continue;
      }
      if (state === 'args') {
        let q = false;
        while (i < line.length) {
          const c = line[i];
          if (c === '^' && !q) { i += 2; continue; }
          if (c === '"') { q = !q; i++; continue; }
          if (!q && (c === '&' || c === '|') && !/[<>]$/.test(line.slice(0, i))) { i++; if (line[i] === c) i++; state = 'cmd'; break; }
          if (!q && c === ')' && depth > 0) { depth--; i++; state = 'after'; break; }
          i++;
        }
        if (state === 'args') break;
        continue;
      }
      // state === 'after': just past a ")" that closed a block
      const rest = line.slice(i);
      const m = /^\s*(else\b|&&?|\|\|?)/i.exec(rest);
      if (m) { i += m[0].length; state = 'cmd'; continue; }
      if (/^\s*\)/.test(rest) && depth > 0) { i += rest.indexOf(')') + 1; depth--; continue; }
      if (!/^\s*($|\d?[<>])/.test(rest)) bad.push(n + 1);
      break;
    }
  });
  return { bad, depth };
}

// The reader itself: the unescaped form ends the block early, the ^) form doesn't.
const selfTest = [
  ['if 1==2 (echo FAILED (step). & goto :eof)', [1]],
  ['if 1==2 (echo FAILED ^(step^). & goto :eof)', []],
  ['if errorlevel 1 (\r\n  echo failed (code 5). See log\r\n  exit /b 1\r\n)', [2, 4]],
];
for (const [text, want] of selfTest) {
  const got = blocks(text).bad;
  if (JSON.stringify(got) !== JSON.stringify(want)) { console.error('FAIL: reader self-test', JSON.stringify(text), got); process.exit(1); }
}

const ROOT = path.resolve(__dirname, '..');
const walk = d => fs.readdirSync(d, { withFileTypes: true }).flatMap(e =>
  e.isDirectory() ? (/^(\.git|node_modules|bin|obj)$/.test(e.name) ? [] : walk(path.join(d, e.name)))
                  : (/\.(cmd|bat)$/i.test(e.name) ? [path.join(d, e.name)] : []));
const found = [];
for (const f of walk(ROOT)) {
  const rel = path.relative(ROOT, f).split(path.sep).join('/');
  const r = blocks(fs.readFileSync(f, 'utf8'));
  for (const n of r.bad) found.push(rel + ':' + n);
  if (r.depth !== 0) found.push(rel + ': ' + r.depth + ' block(s) left open');
}
if (found.length) { console.log('FAIL: a ( ... ) block ends before its last ")" (escape it as ^) ) at:'); for (const l of found) console.log('  ' + l); process.exit(1); }
console.log('PASS: no ( ... ) block in a batch file ends early');
