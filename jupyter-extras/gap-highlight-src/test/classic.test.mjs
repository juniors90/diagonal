// Tests of the GAP mode and of the unclosed openers of the classic Notebook (CodeMirror 5):
// scripts/docker/notebook-custom.js is run here with a stand-in for CodeMirror.
// Run with:  node --test test/classic.test.mjs
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import vm from 'node:vm';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const candidates = [
  path.join(here, '..', '..', '..', 'scripts', 'docker', 'notebook-custom.js') // in the repository
];
const file = candidates.find(f => fs.existsSync(f));
assert.ok(file, 'notebook-custom.js not found');

// ---- stand-ins for CodeMirror and for the page --------------------------------------------
// load() runs notebook-custom.js; `stored` is what the browser remembers of the theme and
// options.storage the rest of what it remembers (the font sizes).
function load(stored, options = {}) {
  const modes = {};
  const mimes = {};
  const initHooks = [];
  const CodeMirror = {
    defineMode: (name, factory) => { modes[name] = factory; },
    defineMIME: (mime, name) => { mimes[mime] = name; },
    defineInitHook: hook => { initHooks.push(hook); }
  };
  const events = { on() {} };
  const log = { toggles: [], saved: [], removed: [], handlers: {}, appended: [], styles: {} };
  const bar = options.menuBar ? { appendChild: item => log.appended.push(item) } : null;
  const document = {
    readyState: 'complete',
    documentElement: { classList: { toggle: (name, on) => log.toggles.push([name, on]) } },
    body: { classList: { contains: name => name === 'rise-enabled' && !!options.slideshow } },
    head: {
      appendChild: element => {
        log.styles[element.id] = element;
        element.parentNode = { removeChild: () => { delete log.styles[element.id]; } };
      }
    },
    getElementById: id => log.styles[id] || null,
    querySelector: selector => (selector === '#menus ul.nav.navbar-nav' ? bar : null),
    querySelectorAll: () => [],
    createElement: () => {
      const element = { handlers: {}, addEventListener(name, fn) { element.handlers[name] = fn; log.handlers[name] = fn; } };
      return element;
    },
    addEventListener() {}
  };
  const window = {
    localStorage: {
      getItem: key => (key === 'diagonal.notebook.theme' ? stored : (options.storage || {})[key] ?? null),
      setItem: (key, value) => log.saved.push([key, value]),
      removeItem: key => log.removed.push(key)
    },
    addEventListener(name, fn) { log.handlers['window:' + name] = fn; }
  };
  vm.runInNewContext(fs.readFileSync(file, 'utf8'), {
    document,
    window,
    require: (deps, callback) => {
      if (deps[0] === 'codemirror/lib/codemirror') {
        callback(CodeMirror);
      } else {
        callback({ notebook: null }, events);
      }
    },
    setTimeout, clearTimeout
  });
  return { CodeMirror, modes, mimes, initHooks, log };
}
const { CodeMirror, modes, mimes, initHooks } = load(null);

// the part of the StringStream of CodeMirror 5 that the mode uses
class Stream {
  constructor(text) { this.string = text; this.pos = 0; this.start = 0; }
  eol() { return this.pos >= this.string.length; }
  peek() { return this.string.charAt(this.pos) || undefined; }
  next() { if (this.pos < this.string.length) { return this.string.charAt(this.pos++); } return undefined; }
  eat(m) {
    const ch = this.string.charAt(this.pos);
    const ok = typeof m === 'string' ? ch === m : m.test(ch);
    if (ok && ch) { this.pos++; return ch; }
    return undefined;
  }
  eatSpace() {
    const start = this.pos;
    while (/\s/.test(this.string.charAt(this.pos))) { this.pos++; }
    return this.pos > start;
  }
  skipToEnd() { this.pos = this.string.length; }
  match(pattern, consume) {
    if (typeof pattern === 'string') {
      if (this.string.substr(this.pos, pattern.length) === pattern) {
        if (consume !== false) { this.pos += pattern.length; }
        return true;
      }
      return null;
    }
    const m = this.string.slice(this.pos).match(pattern);
    if (!m || m.index > 0) { return null; }
    if (consume !== false) { this.pos += m[0].length; }
    return m;
  }
  current() { return this.string.slice(this.start, this.pos); }
}

// the tokens [text, style] of some lines (the state goes from one line to the next)
function tokens(...lines) {
  const mode = modes.gap({});
  const state = mode.startState();
  const out = [];
  for (const line of lines) {
    const stream = new Stream(line);
    while (!stream.eol()) {
      stream.start = stream.pos;
      const style = mode.token(stream, state);
      assert.ok(stream.pos > stream.start, 'the tokenizer must advance');
      if (style) { out.push([stream.current(), style]); }
    }
  }
  return out;
}

test('the mode is registered for the kernel of GAP', () => {
  assert.equal(typeof modes.gap, 'function');
  assert.equal(mimes['text/x-gap'], 'gap');
  assert.equal(initHooks.length, 1);
});

test('keywords, declarations, constants, numbers, comments', () => {
  assert.deepEqual(tokens('if x then y := 3.5; fi; # done'), [
    ['if', 'gap-control'], ['x', 'gap-variable'], ['then', 'gap-control'], ['y', 'gap-variable'],
    ['3.5', 'gap-number'], ['fi', 'gap-control'], ['# done', 'gap-comment']
  ]);
  assert.deepEqual(tokens('local a, b; end;'), [
    ['local', 'gap-storage'], ['a', 'gap-variable'], ['b', 'gap-variable'], ['end', 'gap-storage']
  ]);
  assert.deepEqual(tokens('x := true; y := fail;').filter(t => t[1] === 'gap-constant').map(t => t[0]),
    ['true', 'fail']);
});

test('functions, calls and record components', () => {
  assert.deepEqual(tokens('f := function(x) return x; end;').slice(0, 2), [['f', 'gap-call'], ['function', 'gap-storage']]);
  assert.deepEqual(tokens('Print(r.name);').slice(0, 1), [['Print', 'gap-call']]);
  assert.deepEqual(tokens('r.name').filter(t => t[1] === 'gap-variable'), [['r', 'gap-variable'], ['.name', 'gap-variable']]);
});

test('strings, also over several lines, and characters', () => {
  assert.deepEqual(tokens('s := "a # b";'), [['s', 'gap-variable'], ['"a # b"', 'gap-string']]);
  assert.deepEqual(tokens('t := """one', 'two # x""" ;').filter(t => t[1] === 'gap-string').map(t => t[0]),
    ['"""one', 'two # x"""']);
  assert.deepEqual(tokens("c := 'a';").filter(t => t[1] === 'gap-string'), [["'a'", 'gap-string']]);
});

test('the brackets are coloured by their nesting level', () => {
  const brackets = tokens('( [ { } ] )').map(t => t[1]);
  assert.deepEqual(brackets, ['gap-bracket0', 'gap-bracket1', 'gap-bracket2',
    'gap-bracket2', 'gap-bracket1', 'gap-bracket0']);
});

// ---- the openers that are never closed (same cases as test/unclosed.test.mjs) -------------
// (Array.from: the array comes from another realm, where the file is run)
const marked = text => Array.from(CodeMirror.gapFindUnclosed(text))
  .sort((a, b) => a.from - b.from)
  .map(r => text.slice(r.from, r.to) + '@' + r.from);

test('balanced code has no errors', () => {
  const code = 'f := function(x)\n  local y;\n  if x > 0 then y := [1, 2]; fi;\n  for i in [1..3] do y := i; od;\n  repeat y := y + 1; until y > 3;\n  return rec(a := {1});\nend;;';
  assert.deepEqual(marked(code), []);
});

test('openers that are not closed, and closers that close nothing', () => {
  assert.deepEqual(marked('Print("a"'), ['(@5']);
  assert.deepEqual(marked('x := rec(a := {1'), ['(@8', '{@14']);
  assert.deepEqual(marked('if x then y := 1;'), ['if@0']);
  assert.deepEqual(marked('for i in l do Print(i);'), ['do@11']);
  assert.deepEqual(marked('repeat x := 1;'), ['repeat@0']);
  assert.deepEqual(marked('f := function(x) return x;'), ['function@5']);
  assert.deepEqual(marked('if x then Print(1; fi;'), ['(@15']);
  assert.deepEqual(marked('x := 1);'), [')@6']);
  assert.deepEqual(marked('od;'), ['od@0']);
});

test('strings, characters, comments and record components are ignored', () => {
  assert.deepEqual(marked('Print("( [ { if do function");'), []);
  assert.deepEqual(marked('Print("""( [ {\n if""");'), []);
  assert.deepEqual(marked("c := '(';"), []);
  assert.deepEqual(marked('x := 1; # ( [ if function\ny := 2;'), []);
  assert.deepEqual(marked('x := r.end + r.if;'), []);
});

// ---- the menu Theme -----------------------------------------------------------------------
const lastToggle = log => log.toggles[log.toggles.length - 1];

test('the dark theme is the default', () => {
  assert.deepEqual(lastToggle(load(null).log), ['nb-light', false]);
  assert.deepEqual(lastToggle(load('dark').log), ['nb-light', false]);
});

test('the browser remembers the white theme', () => {
  assert.deepEqual(lastToggle(load('light').log), ['nb-light', true]);
});

test('a slideshow is always dark', () => {
  assert.deepEqual(lastToggle(load('light', { slideshow: true }).log), ['nb-light', false]);
});

test('the menu is added to the menu bar and a click chooses the theme', () => {
  const env = load(null, { menuBar: true });
  assert.equal(env.log.appended.length, 2); // Theme and Font
  const html = env.log.appended[0].innerHTML;
  assert.match(html, /data-nb-theme="dark"/);
  assert.match(html, /data-nb-theme="light"/);
  const click = theme => env.log.appended[0].handlers.click({
    target: { closest: () => ({ getAttribute: () => theme }) },
    preventDefault() {}
  });
  click('light');
  assert.deepEqual(env.log.saved.at(-1), ['diagonal.notebook.theme', 'light']);
  assert.deepEqual(lastToggle(env.log), ['nb-light', true]);
  click('dark');
  assert.deepEqual(env.log.saved.at(-1), ['diagonal.notebook.theme', 'dark']);
  assert.deepEqual(lastToggle(env.log), ['nb-light', false]);
});

test('another tab that changes the theme is followed', () => {
  const env = load('dark', { menuBar: true });
  assert.equal(typeof env.log.handlers['window:storage'], 'function');
});

// ---- font sizes ------------------------------------------------------------------------------
const CODE_KEY = 'diagonal.notebook.codeSize';
const TEXT_KEY = 'diagonal.notebook.textSize';
const sheet = env => (env.log.styles['nb-font-sizes'] || {}).textContent;

test('the stock sizes are left alone until the user changes one', () => {
  const env = load(null, { menuBar: true });
  assert.equal(sheet(env), undefined);
});

test('the font menu is added next to the theme menu, for the code and for the text', () => {
  const env = load(null, { menuBar: true });
  const html = env.log.appended[1].innerHTML;
  for (const item of ['code:1', 'code:-1', 'code:0', 'text:1', 'text:-1', 'text:0']) {
    assert.ok(html.includes('data-nb-size="' + item + '"'), item);
  }
  assert.match(html, /data-nb-size-label="code"/);
  assert.match(html, /data-nb-size-label="text"/);
});

test('the sizes that the browser remembers are applied, but not in a slideshow', () => {
  const env = load(null, { storage: { [CODE_KEY]: '18', [TEXT_KEY]: '17' } });
  const css = sheet(env);
  assert.match(css, /body:not\(\.rise-enabled\) \.code_cell \.CodeMirror[^{]*\{ font-size: 18px;/);
  assert.match(css, /body:not\(\.rise-enabled\) \.rendered_html[^{]*\{ font-size: 17px;/);
  assert.ok(!/(^|\n)[^b][^{]*\{ font-size/.test(css), 'every rule must exclude the slideshow');
});

test('only the size that was changed is overridden', () => {
  const css = sheet(load(null, { storage: { [CODE_KEY]: '16' } }));
  assert.match(css, /font-size: 16px/);
  assert.ok(!css.includes('.rendered_html,'), 'the text keeps its stock size');
});

test('values that make no sense are ignored', () => {
  for (const bad of ['abc', '3', '99', '-5', '']) {
    assert.equal(sheet(load(null, { storage: { [CODE_KEY]: bad, [TEXT_KEY]: bad } })), undefined, bad);
  }
});

test('the menu makes the sizes larger or smaller by one pixel and remembers them', () => {
  const env = load(null, { menuBar: true });
  const click = value => env.log.appended[1].handlers.click({
    target: { closest: () => ({ getAttribute: () => value }) },
    preventDefault() {},
    stopPropagation() {}
  });
  click('code:1');
  assert.deepEqual(env.log.saved.at(-1), [CODE_KEY, '15']);
  assert.match(sheet(env), /font-size: 15px/);
  click('text:-1');
  assert.deepEqual(env.log.saved.at(-1), [TEXT_KEY, '13']);
  click('code:0');
  assert.deepEqual(env.log.removed.at(-1), CODE_KEY);
  click('text:0');
  assert.deepEqual(env.log.removed.at(-1), TEXT_KEY);
  assert.equal(sheet(env), undefined, 'back to the stock sizes: no style sheet');
});

test('the sizes have limits', () => {
  const env = load(null, { menuBar: true });
  const click = value => env.log.appended[1].handlers.click({
    target: { closest: () => ({ getAttribute: () => value }) },
    preventDefault() {},
    stopPropagation() {}
  });
  for (let i = 0; i < 60; i++) { click('code:1'); }
  assert.deepEqual(env.log.saved.at(-1), [CODE_KEY, '40']);
  for (let i = 0; i < 60; i++) { click('code:-1'); }
  assert.deepEqual(env.log.saved.at(-1), [CODE_KEY, '8']);
});
