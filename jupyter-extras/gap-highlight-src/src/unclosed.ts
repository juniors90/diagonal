// Finds the brackets and the blocks of GAP code that are opened and never closed (and the
// closers that close nothing). The editor paints them red: an opening ( [ { function if do
// repeat is red until its ) ] } end fi od until has been typed.
//
// This file does not depend on CodeMirror, so that it can be tested alone.

export interface Range {
  from: number;
  to: number;
}

interface Opener extends Range {
  closer: string;
}

// opening word -> the word that closes it (for ... do ... od and while ... do ... od included)
const OPENING_WORDS: { [word: string]: string } = {
  function: 'end',
  if: 'fi',
  do: 'od',
  repeat: 'until'
};
const CLOSING_WORDS = new Set(['end', 'fi', 'od', 'until']);
const OPENING_BRACKETS: { [bracket: string]: string } = { '(': ')', '[': ']', '{': '}' };
const CLOSING_BRACKETS = new Set([')', ']', '}']);

const WORD = /[A-Za-z_][A-Za-z0-9_@]*/y;
const NUMBER = /\d+(\.\d+)?([eE][+-]?\d+)?/y;

export function findUnclosed(text: string): Range[] {
  const errors: Range[] = [];
  const stack: Opener[] = [];
  const n = text.length;

  const close = (closer: string, from: number, to: number): void => {
    let k = stack.length - 1;
    while (k >= 0 && stack[k].closer !== closer) {
      k--;
    }
    if (k < 0) {
      errors.push({ from, to }); // a closer that closes nothing
      return;
    }
    for (let j = stack.length - 1; j > k; j--) {
      errors.push({ from: stack[j].from, to: stack[j].to }); // opened inside, never closed
    }
    stack.length = k;
  };

  let i = 0;
  while (i < n) {
    const c = text[i];
    if (c === '#') {
      while (i < n && text[i] !== '\n') {
        i++;
      }
    } else if (text.startsWith('"""', i)) {
      const end = text.indexOf('"""', i + 3);
      i = end < 0 ? n : end + 3;
    } else if (c === '"') {
      i++;
      while (i < n && text[i] !== '"' && text[i] !== '\n') {
        i += text[i] === '\\' ? 2 : 1;
      }
      i++;
    } else if (c === "'") {
      i += text[i + 1] === '\\' ? 3 : 2;
      if (text[i] === "'") {
        i++;
      }
    } else if (c === '\\') {
      i += 2;
    } else if (c >= '0' && c <= '9') {
      NUMBER.lastIndex = i;
      const m = NUMBER.exec(text);
      i += m ? m[0].length : 1;
    } else if (/[A-Za-z_]/.test(c)) {
      WORD.lastIndex = i;
      const word = (WORD.exec(text) as RegExpExecArray)[0];
      const to = i + word.length;
      const isComponent = text[i - 1] === '.' && text[i - 2] !== '.'; // record.name
      if (!isComponent) {
        if (CLOSING_WORDS.has(word)) {
          close(word, i, to);
        } else if (word in OPENING_WORDS) {
          stack.push({ from: i, to, closer: OPENING_WORDS[word] });
        }
      }
      i = to;
    } else if (c in OPENING_BRACKETS) {
      stack.push({ from: i, to: i + 1, closer: OPENING_BRACKETS[c] });
      i++;
    } else if (CLOSING_BRACKETS.has(c)) {
      close(c, i, i + 1);
      i++;
    } else {
      i++;
    }
  }
  for (const opener of stack) {
    errors.push({ from: opener.from, to: opener.to });
  }
  return errors.sort((a, b) => a.from - b.from);
}
