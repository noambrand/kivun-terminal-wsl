'use strict';
// Colors dropped on a right-to-left row must not be lost for the rows after it.
// Claude Code repaints by cursor position (ESC[row;colH, ESC[B), not by CR/LF.
const test = require('node:test');
const assert = require('node:assert');
const { Injector } = require('../lib/injector.js');

const run = (...chunks) => { const i = new Injector(); return chunks.map((c) => i.write(c)).join('') + i.end(); };
const HE = '\u05e9\u05dc\u05d5\u05dd';

test('a color set on an RTL row and still active is applied on the next LTR row', () => {
  const out = run(`${HE} \x1b[33m${HE}\x1b[5;1Hbar`);
  assert.ok(out.endsWith('\x1b[5;1H\x1b[0;33mbar'), JSON.stringify(out));
});
test('colors after a cursor move from an RTL row to an LTR row pass through', () => {
  const out = run(`${HE}\x1b[7;3H\x1b[33mWeekly\x1b[0m`);
  assert.ok(out.includes('\x1b[7;3H\x1b[0;33mWeekly\x1b[0m'), JSON.stringify(out));
});
test('block characters keep their color on a row that has no letters yet', () => {
  const out = run(`${HE}\x1b[7;3H\x1b[33m\u2588\u2588\x1b[0m`);
  assert.ok(out.includes('\x1b[0;33m\u2588\u2588'), JSON.stringify(out));
});
test('an RTL row reached by a cursor move has one color, that of its first letter', () => {
  const out = run(`Hi\x1b[9;1H\x1b[36m${HE}\x1b[39m ${HE}\x1b[1m!`);
  assert.deepStrictEqual(out.match(/\x1b\[[0-9;]*m/g), ['\x1b[0;36m'], JSON.stringify(out));
});
test('a color left over from a left-to-right row does not reach the next RTL row', () => {
  const out = run(`${HE}\x1b[2;1H\x1b[33mamber\x1b[4;1H\x1b[m${HE}`);
  assert.ok(out.includes(`\x1b[4;1H\x1b[0m${HE}`), JSON.stringify(out));
});
test('numbers on a Hebrew row reached by a cursor move get no direction brackets', () => {
  const out = run(`Latin line\x1b[7;1H  - ${HE}: 6,930\x1b[K`);
  assert.ok(!/[\u202b\u202c]/.test(out), JSON.stringify(out));
});
test('a bracketed run on a left-to-right row is closed before the cursor leaves it', () => {
  const out = run(`Latin ${HE}\x1b[7;1Hnext`);
  assert.ok(out.includes(`${HE}\u202c\x1b[7;1Hnext`), JSON.stringify(out));
});
test('a color reset dropped on an RTL row still ends the color', () => {
  const out = run(`\x1b[31mred\x1b[2;1H${HE}\x1b[0m\x1b[3;1Hplain`);
  assert.ok(/\x1b\[3;1H\x1b\[0m\u202c?plain$/.test(out), JSON.stringify(out));
});
test('a color that starts and ends inside an RTL row adds nothing afterwards', () => {
  const out = run(`${HE}\x1b[36m${HE}\x1b[39m\x1b[3;1Hplain`);
  assert.ok(out.endsWith(`${HE}\x1b[3;1Hplain`), JSON.stringify(out));
});
test('truecolor and bold survive together', () => {
  const out = run(`${HE}\x1b[1m\x1b[38;2;95;95;95m${HE}\n`, 'Next row\n');
  assert.ok(/\x1b\[0;1;38;2;95;95;95mNext row/.test(out), JSON.stringify(out));
});
test('sequences that only look like colors are never held or dropped', () => {
  const out = run(`${HE}\x1b[>4;2m${HE}\x1b[4;1H\x1b[?4m`);
  assert.ok(out.includes('\x1b[>4;2m') && out.includes('\x1b[?4m'), JSON.stringify(out));
});
test('a mark before the Hebrew text and the text share one color', () => {
  const out = run(`Hi\x1b[9;1H\x1b[36m\u276f \x1b[m${HE}`);
  assert.deepStrictEqual(out.match(/\x1b\[[0-9;]*m/g), ['\x1b[0;36m'], JSON.stringify(out));
});
test('erasing the rest of a Hebrew row does not paint a background left from another row', () => {
  const out = run(`Hi\x1b[3;1H\x1b[48;2;240;240;240m${HE}\x1b[m\x1b[K`);
  assert.ok(out.endsWith(`${HE}\x1b[0m\x1b[K`), JSON.stringify(out));
});
