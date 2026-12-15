// Theme menu and GAP highlighting for the classic Jupyter Notebook.
//
// 1. The classic Notebook has no theme setting. custom.css holds a dark theme (the default)
//    that applies as long as <html> does not carry the class "nb-light"; this file adds the
//    menu "Theme" (a menu of the menu bar, or a button next to "Logout" on the file list) that
//    switches between the dark and the white theme. The browser remembers the choice (it is
//    kept per address, so it is the same for every notebook served at 127.0.0.1:8889).
//    A slideshow (RISE) is always dark, whatever the theme of the page is.
// 2. The menu "Font" changes the size of the code (cells, outputs and prompts) and of the text
//    (markdown and HTML outputs), as JupyterLab does; the browser remembers it too.
// 3. It also defines the CodeMirror mode "gap", which the classic Notebook lacks, so that GAP
//    cells are coloured, and paints in red the openers ( [ { function if do repeat that have
//    not been closed yet, as the JupyterLab extension of the project does. The colours are in
//    custom.css (classes cm-gap-* and gap-unclosed). Keep the tokenizer in step with
//    jupyter-extras/gap-highlight-src/src/gap.ts and unclosed.ts.
(function () {
  'use strict';

  var KEY = 'diagonal.notebook.theme';
  var THEMES = [
    { id: 'dark', label: 'Dark (Visual Studio Code)' },
    { id: 'light', label: 'Light (classic)' }
  ];

  function readTheme() {
    try {
      return window.localStorage.getItem(KEY) === 'light' ? 'light' : 'dark';
    } catch (error) {
      return 'dark';
    }
  }

  var theme = readTheme();

  // ---- font sizes: the stock size of the classic Notebook is 14 px for both ----------------
  var DEFAULT_SIZE = 14;
  var MIN_SIZE = 8;
  var MAX_SIZE = 40;
  var SIZE_KEYS = { code: 'diagonal.notebook.codeSize', text: 'diagonal.notebook.textSize' };
  var sizes = { code: readSize('code'), text: readSize('text') };

  function readSize(kind) {
    try {
      var value = parseInt(window.localStorage.getItem(SIZE_KEYS[kind]), 10);
      return value >= MIN_SIZE && value <= MAX_SIZE ? value : DEFAULT_SIZE;
    } catch (error) {
      return DEFAULT_SIZE;
    }
  }

  // The style sheet for the sizes that differ from the stock ones ('' when there is none).
  // A slideshow keeps its own sizes.
  function fontCss(code, text) {
    var base = 'body:not(.rise-enabled) ';
    var rules = [];
    if (text !== DEFAULT_SIZE) {
      var table = Math.round(text * 12 / 14 * 10) / 10;
      rules.push(
        base + '.rendered_html, ' + base + 'div.text_cell_render, ' + base + '.text_cell .CodeMirror, ' +
        base + '.text_cell .CodeMirror pre { font-size: ' + text + 'px; line-height: 1.4286; }',
        base + '.rendered_html table { font-size: ' + table + 'px; }');
    }
    if (code !== DEFAULT_SIZE) {
      rules.push(
        base + '.code_cell .CodeMirror, ' + base + '.code_cell .CodeMirror pre, ' + base + 'div.output_area pre, ' +
        base + 'div.output_subarea pre, ' + base + 'div.prompt, ' + base + 'div#pager pre, ' +
        base + '.rendered_html pre, ' + base + '.rendered_html pre code { font-size: ' + code + 'px; line-height: 1.21429; }');
    }
    return rules.join('\n');
  }

  function applyFonts() {
    var style = document.getElementById('nb-font-sizes');
    var css = fontCss(sizes.code, sizes.text);
    if (!css) {
      if (style && style.parentNode) {
        style.parentNode.removeChild(style);
      }
    } else {
      if (!style) {
        style = document.createElement('style');
        style.id = 'nb-font-sizes';
        document.head.appendChild(style);
      }
      style.textContent = css;
    }
    var labels = document.querySelectorAll('#nb-font-menu [data-nb-size-label]');
    Array.prototype.forEach.call(labels, function (label) {
      var kind = label.getAttribute('data-nb-size-label');
      label.textContent = (kind === 'code' ? 'Code' : 'Text') + ': ' + sizes[kind] + ' px';
    });
    // CodeMirror measures the characters: it has to measure them again
    setTimeout(function () {
      var notebook = window.Jupyter && window.Jupyter.notebook;
      if (notebook && notebook.get_cells) {
        notebook.get_cells().forEach(function (cell) {
          if (cell.code_mirror) {
            cell.code_mirror.refresh();
          }
        });
      }
    }, 60);
  }

  function changeSize(kind, change) {
    var value = change === 0 ? DEFAULT_SIZE : sizes[kind] + change;
    sizes[kind] = Math.max(MIN_SIZE, Math.min(MAX_SIZE, value));
    try {
      if (sizes[kind] === DEFAULT_SIZE) {
        window.localStorage.removeItem(SIZE_KEYS[kind]);
      } else {
        window.localStorage.setItem(SIZE_KEYS[kind], String(sizes[kind]));
      }
    } catch (error) {
      // private browsing: the choice lasts until the page is closed
    }
    applyFonts();
  }

  function apply() {
    var inSlideshow = !!(document.body && document.body.classList.contains('rise-enabled'));
    document.documentElement.classList.toggle('nb-light', theme === 'light' && !inSlideshow);
    var items = document.querySelectorAll('#nb-theme-menu [data-nb-theme]');
    Array.prototype.forEach.call(items, function (item) {
      var label = item.getAttribute('data-nb-label');
      item.textContent = (item.getAttribute('data-nb-theme') === theme ? '\u2713 ' : '\u00a0\u00a0\u00a0') + label;
    });
  }

  function choose(id) {
    theme = id === 'light' ? 'light' : 'dark';
    try {
      window.localStorage.setItem(KEY, theme);
    } catch (error) {
      // private browsing: the choice lasts until the page is closed
    }
    apply();
  }

  function menuItems() {
    return THEMES.map(function (entry) {
      return '<li><a href="#" data-nb-theme="' + entry.id + '" data-nb-label="' + entry.label + '"></a></li>';
    }).join('');
  }

  function fontMenuItems() {
    function group(kind) {
      return '<li class="dropdown-header" data-nb-size-label="' + kind + '"></li>' +
        '<li><a href="#" data-nb-size="' + kind + ':1">Larger</a></li>' +
        '<li><a href="#" data-nb-size="' + kind + ':-1">Smaller</a></li>' +
        '<li><a href="#" data-nb-size="' + kind + ':0">Default (' + DEFAULT_SIZE + ' px)</a></li>';
    }
    return group('code') + '<li class="divider"></li>' + group('text');
  }

  function addFontMenu(bar) {
    if (!bar || document.getElementById('nb-font-menu')) {
      return;
    }
    var holder = document.createElement('li');
    holder.id = 'nb-font-menu';
    holder.className = 'dropdown';
    holder.innerHTML = '<a href="#" class="dropdown-toggle" data-toggle="dropdown">Font</a>' +
      '<ul class="dropdown-menu">' + fontMenuItems() + '</ul>';
    bar.appendChild(holder);
    holder.addEventListener('click', function (event) {
      var target = event.target.closest ? event.target.closest('[data-nb-size]') : null;
      if (target) {
        event.preventDefault();
        event.stopPropagation(); // the menu stays open, to click several times
        var parts = target.getAttribute('data-nb-size').split(':');
        changeSize(parts[0], parseInt(parts[1], 10));
      }
    });
    applyFonts();
  }

  function addMenu() {
    if (document.getElementById('nb-theme-menu')) {
      return;
    }
    var bar = document.querySelector('#menus ul.nav.navbar-nav');
    var holder = document.createElement(bar ? 'li' : 'span');
    holder.id = 'nb-theme-menu';
    holder.className = 'dropdown';
    if (bar) {
      holder.innerHTML = '<a href="#" class="dropdown-toggle" data-toggle="dropdown">Theme</a>' +
        '<ul class="dropdown-menu">' + menuItems() + '</ul>';
      bar.appendChild(holder);
      addFontMenu(bar);
    } else {
      var anchor = document.getElementById('shutdown_widget') || document.getElementById('login_widget');
      if (!anchor) {
        return;
      }
      holder.innerHTML = '<button class="btn btn-sm navbar-btn dropdown-toggle" data-toggle="dropdown">Theme ' +
        '<span class="caret"></span></button><ul class="dropdown-menu dropdown-menu-right">' + menuItems() + '</ul>';
      anchor.parentNode.insertBefore(holder, anchor);
    }
    holder.addEventListener('click', function (event) {
      var target = event.target.closest ? event.target.closest('[data-nb-theme]') : null;
      if (target) {
        event.preventDefault();
        choose(target.getAttribute('data-nb-theme'));
      }
    });
    apply();
  }

  apply();
  applyFonts();
  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', addMenu);
  } else {
    addMenu();
  }
  // the class of <body> changes when a slideshow starts or ends
  function watchBody() {
    if (document.body && window.MutationObserver) {
      new MutationObserver(apply).observe(document.body, { attributes: true, attributeFilter: ['class'] });
    }
  }
  if (document.body) {
    watchBody();
  } else {
    document.addEventListener('DOMContentLoaded', watchBody);
  }
  // another tab of the browser changed the theme
  window.addEventListener('storage', function (event) {
    if (event.key === KEY) {
      theme = readTheme();
      apply();
    }
  });
}());

require(['codemirror/lib/codemirror'], function (CodeMirror) {
  'use strict';

  var CONTROL = makeSet('break continue do elif else fi for if in od quit QUIT repeat return then until while');
  var STORAGE = makeSet('atomic end function local rec readonly readwrite');
  var WORD_OPERATORS = makeSet('and mod not or');
  var CONSTANTS = makeSet('true false fail');

  function makeSet(words) {
    var set = {};
    words.split(' ').forEach(function (word) {
      set[word] = true;
    });
    return set;
  }

  function stringBody(stream, state) {
    if (state.inString === 2) {
      while (!stream.eol()) {
        if (stream.match('"""')) {
          state.inString = 0;
          return 'gap-string';
        }
        stream.next();
      }
      return 'gap-string';
    }
    while (!stream.eol()) {
      var ch = stream.next();
      if (ch === '\\') {
        stream.next();
      } else if (ch === '"') {
        state.inString = 0;
        return 'gap-string';
      }
    }
    return 'gap-string';
  }

  CodeMirror.defineMode('gap', function () {
    return {
      startState: function () {
        return { inString: 0, depth: 0 };
      },
      copyState: function (state) {
        return { inString: state.inString, depth: state.depth };
      },
      lineComment: '#',
      token: function (stream, state) {
        if (state.inString) {
          return stringBody(stream, state);
        }
        if (stream.eatSpace()) {
          return null;
        }
        if (stream.peek() === '#') {
          stream.skipToEnd();
          return 'gap-comment';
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
            var quoted = stream.next();
            if (quoted === '\\') {
              stream.next();
            } else if (quoted === "'") {
              break;
            }
          }
          return 'gap-string';
        }
        if (stream.match(/^\d+(\.\d+)?([eE][+-]?\d+)?/)) {
          return 'gap-number';
        }
        if (stream.match(/^!?\.(?=[A-Za-z_])/)) {
          stream.match(/^[A-Za-z_][A-Za-z0-9_@]*/);
          return 'gap-variable';
        }
        if (stream.match(/^[A-Za-z_][A-Za-z0-9_@]*/)) {
          var word = stream.current();
          if (CONTROL[word] === true) {
            return 'gap-control';
          }
          if (STORAGE[word] === true) {
            return 'gap-storage';
          }
          if (WORD_OPERATORS[word] === true) {
            return null;
          }
          if (CONSTANTS[word] === true) {
            return 'gap-constant';
          }
          if (stream.match(/^\s*:=\s*function\b/, false) || stream.match(/^\s*\(/, false)) {
            return 'gap-call';
          }
          return 'gap-variable';
        }
        if (stream.match(/^(:=|->|<>|<=|>=|\.\.|=|<|>|\+|-|\*|\/|\^|~|\\)/)) {
          return null;
        }
        if (stream.match(/^[([{]/)) {
          return 'gap-bracket' + (state.depth++ % 3);
        }
        if (stream.match(/^[)\]}]/)) {
          state.depth = Math.max(0, state.depth - 1);
          return 'gap-bracket' + (state.depth % 3);
        }
        stream.next();
        return null;
      }
    };
  });
  CodeMirror.defineMIME('text/x-gap', 'gap');
  // exposed for the tests (jupyter-extras/gap-highlight-src/test/classic.test.mjs)
  CodeMirror.gapFindUnclosed = function (text) {
    return findUnclosed(text);
  };

  // ---- openers that are never closed ----------------------------------------------------

  var OPENING_WORDS = { function: 'end', if: 'fi', do: 'od', repeat: 'until' };
  var CLOSING_WORDS = { end: true, fi: true, od: true, until: true };
  var OPENING_BRACKETS = { '(': ')', '[': ']', '{': '}' };
  var CLOSING_BRACKETS = { ')': true, ']': true, '}': true };

  // The ranges {from, to} (offsets in text) of the openers that are never closed and of the
  // closers that close nothing.
  function findUnclosed(text) {
    var errors = [];
    var stack = [];
    var n = text.length;
    var i = 0;

    function close(closer, from, to) {
      var k = stack.length - 1;
      while (k >= 0 && stack[k].closer !== closer) {
        k--;
      }
      if (k < 0) {
        errors.push({ from: from, to: to });
        return;
      }
      for (var j = stack.length - 1; j > k; j--) {
        errors.push({ from: stack[j].from, to: stack[j].to });
      }
      stack.length = k;
    }

    while (i < n) {
      var c = text.charAt(i);
      if (c === '#') {
        while (i < n && text.charAt(i) !== '\n') {
          i++;
        }
      } else if (text.substr(i, 3) === '"""') {
        var end = text.indexOf('"""', i + 3);
        i = end < 0 ? n : end + 3;
      } else if (c === '"') {
        i++;
        while (i < n && text.charAt(i) !== '"' && text.charAt(i) !== '\n') {
          i += text.charAt(i) === '\\' ? 2 : 1;
        }
        i++;
      } else if (c === "'") {
        i += text.charAt(i + 1) === '\\' ? 3 : 2;
        if (text.charAt(i) === "'") {
          i++;
        }
      } else if (c === '\\') {
        i += 2;
      } else if (c >= '0' && c <= '9') {
        var number = /^\d+(\.\d+)?([eE][+-]?\d+)?/.exec(text.slice(i));
        i += number ? number[0].length : 1;
      } else if (/[A-Za-z_]/.test(c)) {
        var word = /^[A-Za-z_][A-Za-z0-9_@]*/.exec(text.slice(i))[0];
        var to = i + word.length;
        var isComponent = text.charAt(i - 1) === '.' && text.charAt(i - 2) !== '.';
        if (!isComponent) {
          if (CLOSING_WORDS[word] === true) {
            close(word, i, to);
          } else if (OPENING_WORDS.hasOwnProperty(word)) {
            stack.push({ from: i, to: to, closer: OPENING_WORDS[word] });
          }
        }
        i = to;
      } else if (OPENING_BRACKETS.hasOwnProperty(c)) {
        stack.push({ from: i, to: i + 1, closer: OPENING_BRACKETS[c] });
        i++;
      } else if (CLOSING_BRACKETS[c] === true) {
        close(c, i, i + 1);
        i++;
      } else {
        i++;
      }
    }
    stack.forEach(function (opener) {
      errors.push({ from: opener.from, to: opener.to });
    });
    return errors;
  }

  function isGap(cm) {
    var mode = cm.getMode();
    return !!mode && mode.name === 'gap';
  }

  function paint(cm) {
    var marks = cm.__gapMarks || [];
    marks.forEach(function (mark) {
      mark.clear();
    });
    marks = [];
    if (isGap(cm)) {
      findUnclosed(cm.getValue()).forEach(function (range) {
        marks.push(cm.markText(cm.posFromIndex(range.from), cm.posFromIndex(range.to), {
          className: 'gap-unclosed'
        }));
      });
    }
    cm.__gapMarks = marks;
  }

  function schedule(cm) {
    clearTimeout(cm.__gapTimer);
    cm.__gapTimer = setTimeout(function () {
      cm.operation(function () {
        paint(cm);
      });
    }, 120);
  }

  // The editors of the cells. Those that exist already are found through the notebook; those
  // that are created later (and the editors of other pages) through the init hook.
  function attach(cm) {
    if (cm.__gapHooked) {
      return;
    }
    cm.__gapHooked = true;
    cm.on('change', schedule);
    cm.on('optionChange', function (instance, option) {
      if (option === 'mode') {
        schedule(instance);
      }
    });
    schedule(cm);
  }
  CodeMirror.defineInitHook(attach);

  require(['base/js/namespace', 'base/js/events'], function (Jupyter, events) {
    function attachAll() {
      if (!Jupyter.notebook || !Jupyter.notebook.get_cells) {
        return;
      }
      Jupyter.notebook.get_cells().forEach(function (cell) {
        if (cell.code_mirror) {
          attach(cell.code_mirror);
        }
      });
    }
    attachAll();
    ['notebook_loaded.Notebook', 'kernel_ready.Kernel', 'create.Cell', 'select.Cell'].forEach(function (name) {
      events.on(name, attachAll);
    });
  });
});
