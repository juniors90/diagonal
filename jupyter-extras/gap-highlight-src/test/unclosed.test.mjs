// Run with:  npm run build:lib && node --test test/
import test from 'node:test';
import assert from 'node:assert/strict';
import { findUnclosed } from '../lib/unclosed.js';

// the text of every range that is reported
const marked = text => findUnclosed(text).map(r => text.slice(r.from, r.to) + '@' + r.from);

test('balanced code has no errors', () => {
  const code = 'f := function(x)\n  local y;\n  if x > 0 then y := [1, 2]; fi;\n  for i in [1..3] do y := i; od;\n  repeat y := y + 1; until y > 3;\n  return rec(a := {1});\nend;;';
  assert.deepEqual(marked(code), []);
});

test('an open parenthesis is reported until it is closed', () => {
  assert.deepEqual(marked('Print("a"'), ['(@5']);
  assert.deepEqual(marked('Print("a")'), []);
});

test('every kind of bracket and block', () => {
  assert.deepEqual(marked('x := [1, 2'), ['[@5']);
  assert.deepEqual(marked('x := rec(a := {1'), ['(@8', '{@14']);
  assert.deepEqual(marked('if x then y := 1;'), ['if@0']);
  assert.deepEqual(marked('for i in l do Print(i);'), ['do@11']);
  assert.deepEqual(marked('repeat x := 1;'), ['repeat@0']);
  assert.deepEqual(marked('f := function(x) return x;'), ['function@5']);
});

test('an opener inside a block that is closed from outside is reported', () => {
  assert.deepEqual(marked('if x then Print(1; fi;'), ['(@15']);
  assert.deepEqual(marked('f := function(x) return [x; end;'), ['[@24']);
});

test('a closer that closes nothing is reported', () => {
  assert.deepEqual(marked('x := 1);'), [')@6']);
  assert.deepEqual(marked('if x then y := 1; fi; fi;'), ['fi@22']);
  assert.deepEqual(marked('od;'), ['od@0']);
});

test('strings, characters, comments and record components are ignored', () => {
  assert.deepEqual(marked('Print("( [ { if do function");'), []);
  assert.deepEqual(marked('Print("""( [ {\n if""");'), []);
  assert.deepEqual(marked("c := '(';"), []);
  assert.deepEqual(marked('x := 1; # ( [ if function\ny := 2;'), []);
  assert.deepEqual(marked('x := r.end + r.if;'), []);
  assert.deepEqual(marked('Print("a \\" ( b");'), []);
});

test('the result is sorted', () => {
  const found = findUnclosed('x := ([ if');
  assert.deepEqual(found.map(r => r.from), [...found.map(r => r.from)].sort((a, b) => a - b));
  assert.equal(found.length, 3);
});
