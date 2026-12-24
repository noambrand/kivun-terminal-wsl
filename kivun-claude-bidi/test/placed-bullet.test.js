'use strict';
// The bullet before Claude's reply, placed by cursor position instead of after a line break (Claude Code 2.1.35x).
process.env.KIVUN_BIDI_STRIP_BULLET = 'on';
const test = require('node:test');
const assert = require('node:assert');
const { Injector } = require('../lib/injector.js');

const HE = '\u05e9\u05dc\u05d5\u05dd', DOT = '\u25cf';
const plain = (s) => { const i = new Injector(); return (i.write(s) + i.end()).replace(/[\u200f\u202b\u202c]/g, '').replace(/\x1b\[[0-9;]*m/g, ''); };

test('a bullet placed before Hebrew becomes a space, so the text keeps its column', () => {
  assert.strictEqual(plain(`x\x1b[5;1H\x1b[38;2;0;0;0m${DOT} \x1b[3G\x1b[m${HE}`), `x\x1b[5;1H  \x1b[3G${HE}`);
});
test('after CR and moves down, the space covers a bullet drawn earlier', () => {
  assert.strictEqual(plain(`x\r\x1b[B\x1b[K\x1b[B\x1b[38;2;0;0;0m${DOT} \x1b[3G\x1b[m${HE}`), `x\r\x1b[B\x1b[K\x1b[B  \x1b[3G${HE}`);
});
test('a bullet repainted alone does not come back', () => {
  assert.strictEqual(plain(`x\x1b[11H${DOT}\x1b[m\x1b[27;3H`), 'x\x1b[11H \x1b[27;3H');
});
test('a bullet before left-to-right text stays', () => {
  assert.strictEqual(plain(`x\x1b[5;1H${DOT} Bash(ls)`), `x\x1b[5;1H${DOT} Bash(ls)`);
});
test('a bullet in the middle of a row stays', () => {
  assert.strictEqual(plain(`x\x1b[5;1Habc ${DOT} ${HE}`), `x\x1b[5;1Habc ${DOT} ${HE}`);
});
test('a reply that opens with a list item is right to left too', () => {
  assert.strictEqual(plain(`x\x1b[5;1H${DOT} \x1b[m- ${HE}`), `x\x1b[5;1H  - ${HE}`);
  assert.strictEqual(plain(`x\x1b[5;1H${DOT} 3 files`), `x\x1b[5;1H${DOT} 3 files`);
});
