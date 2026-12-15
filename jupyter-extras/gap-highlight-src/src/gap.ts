// A CodeMirror 6 stream parser for the GAP language (https://www.gap-system.org).
// Highlighted: comments (#), strings ("..." and """..."""), characters ('a'), numbers,
// keywords, the constants true/false/fail, operators, record fields and function names.
import { StreamParser, StringStream } from '@codemirror/language';
import { Tag } from '@lezer/highlight';

// Own tags (the theme of JupyterLab does not know them), so that the colours of GAP can follow
// the palette of Visual Studio Code. They are coloured in index.ts.
export const gapTags = {
  control: Tag.define('gapControl'),
  storage: Tag.define('gapStorage'),
  constant: Tag.define('gapConstant'),
  call: Tag.define('gapCall'),
  variable: Tag.define('gapVariable'),
  string: Tag.define('gapString'),
  comment: Tag.define('gapComment'),
  number: Tag.define('gapNumber'),
  // brackets are coloured by their nesting level, as in Visual Studio Code
  bracket: [Tag.define('gapBracket0'), Tag.define('gapBracket1'), Tag.define('gapBracket2')]
};

// if, then, return, ...: control flow
const CONTROL = new Set([
  'break', 'continue', 'do', 'elif', 'else', 'fi', 'for', 'if', 'in', 'od', 'quit', 'QUIT',
  'repeat', 'return', 'then', 'until', 'while'
]);
// function, local, end, ...: declarations
const STORAGE = new Set(['atomic', 'end', 'function', 'local', 'rec', 'readonly', 'readwrite']);
// and, or, not, mod: operators written as words (plain text colour)
const WORD_OPERATORS = new Set(['and', 'mod', 'not', 'or']);
const CONSTANTS = new Set(['true', 'false', 'fail']);

interface GapState {
  // 0: normal, 1: inside "...", 2: inside """..."""
  inString: number;
  // nesting depth of the brackets
  depth: number;
}

function stringBody(stream: StringStream, state: GapState): string {
  if (state.inString === 2) {
    while (!stream.eol()) {
      if (stream.match('"""')) {
        state.inString = 0;
        return 'gapString';
      }
      stream.next();
    }
    return 'gapString';
  }
  while (!stream.eol()) {
    const ch = stream.next();
    if (ch === '\\') {
      stream.next();
    } else if (ch === '"') {
      state.inString = 0;
      return 'gapString';
    }
  }
  // A "..." string may continue on the next line with a trailing backslash only.
  return 'gapString';
}

export const gapParser: StreamParser<GapState> = {
  name: 'gap',
  startState: () => ({ inString: 0, depth: 0 }),
  copyState: (s: GapState) => ({ inString: s.inString, depth: s.depth }),
  token(stream: StringStream, state: GapState): string | null {
    if (state.inString) {
      return stringBody(stream, state);
    }
    if (stream.eatSpace()) {
      return null;
    }
    if (stream.peek() === '#') {
      stream.skipToEnd();
      return 'gapComment';
    }
    if (stream.match('"""')) {
      state.inString = 2;
      return stringBody(stream, state);
    }
    if (stream.eat('"')) {
      state.inString = 1;
      return stringBody(stream, state);
    }
    if (stream.peek() === "'") {
      stream.next();
      while (!stream.eol()) {
        const ch = stream.next();
        if (ch === '\\') {
          stream.next();
        } else if (ch === "'") {
          break;
        }
      }
      return 'gapString';
    }
    // numbers: 12, 3.5, 1e10, 1/2 is an expression and is left to the operator rule
    if (stream.match(/^\d+(\.\d+)?([eE][+-]?\d+)?/)) {
      return 'gapNumber';
    }
    // record components and attributes: rec.name, obj!.name
    if (stream.match(/^!?\.(?=[A-Za-z_])/)) {
      stream.match(/^[A-Za-z_][A-Za-z0-9_@]*/);
      return 'gapVariable';
    }
    if (stream.match(/^[A-Za-z_][A-Za-z0-9_@]*/)) {
      const word = stream.current();
      if (CONTROL.has(word)) {
        return 'gapControl';
      }
      if (STORAGE.has(word)) {
        return 'gapStorage';
      }
      if (WORD_OPERATORS.has(word)) {
        return null;
      }
      if (CONSTANTS.has(word)) {
        return 'gapConstant';
      }
      // name := function(...)  is the definition of a function, and a name followed by "(" is
      // a call: both get the colour of a function
      if (stream.match(/^\s*:=\s*function\b/, false) || stream.match(/^\s*\(/, false)) {
        return 'gapCall';
      }
      return 'gapVariable';
    }
    // operators keep the plain text colour
    if (stream.match(/^(:=|->|<>|<=|>=|\.\.|=|<|>|\+|-|\*|\/|\^|~|\\)/)) {
      return null;
    }
    if (stream.match(/^[([{]/)) {
      return 'gapBracket' + (state.depth++ % 3);
    }
    if (stream.match(/^[)\]}]/)) {
      state.depth = Math.max(0, state.depth - 1);
      return 'gapBracket' + (state.depth % 3);
    }
    stream.next();
    return null;
  },
  tokenTable: {
    gapControl: gapTags.control,
    gapStorage: gapTags.storage,
    gapConstant: gapTags.constant,
    gapCall: gapTags.call,
    gapVariable: gapTags.variable,
    gapString: gapTags.string,
    gapComment: gapTags.comment,
    gapNumber: gapTags.number,
    gapBracket0: gapTags.bracket[0],
    gapBracket1: gapTags.bracket[1],
    gapBracket2: gapTags.bracket[2]
  },
  languageData: {
    commentTokens: { line: '#' },
    closeBrackets: { brackets: ['(', '[', '{', '"'] },
    indentOnInput: /^\s*(end|fi|od|else|elif|until)\b/
  }
};
