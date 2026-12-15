import { JupyterFrontEnd, JupyterFrontEndPlugin } from '@jupyterlab/application';
import { IEditorLanguageRegistry } from '@jupyterlab/codemirror';
import {
  HighlightStyle,
  LanguageSupport,
  StreamLanguage,
  syntaxHighlighting
} from '@codemirror/language';
import { Decoration, DecorationSet, EditorView } from '@codemirror/view';
import { StateField } from '@codemirror/state';
import { gapParser, gapTags } from './gap';
import { findUnclosed } from './unclosed';
import { DARK_VARIABLES } from './darkVariables';
import badges from './badges';

// The colours are those of the default themes of Visual Studio Code (Dark+ and Light+). They
// are CSS variables, so that they follow the theme of JupyterLab (light or dark).
//
// The slideshow page of RISE (/rise/...) is a separate application that always loads the light
// theme of JupyterLab; when a dark reveal.js theme is chosen, it is made dark here.
const RISE_DARK_THEMES = ['night', 'black', 'blood', 'moon', 'league'];
const DARK_BODIES = [
  "body[data-jp-theme-light='false']",
  ...RISE_DARK_THEMES.map(name => `body.rise-enabled.theme-${name}`)
];
const dark = (selector = ''): string =>
  DARK_BODIES.map(body => `${body} ${selector}`.trim()).join(',\n');

const COLOURS = `
/* Larger text on the slides of RISE (the page is projected). */
body.rise-enabled {
  --jp-code-font-size: 20px;
  --jp-content-font-size1: 26px;
}
body.rise-enabled .jp-RenderedText pre,
body.rise-enabled .jp-OutputArea-output pre {
  font-size: var(--jp-code-font-size);
}
.gap-unclosed, .gap-unclosed * { color: var(--gap-error) !important; }
body, body[data-jp-theme-light='true'] {
  --gap-control: #af00db; --gap-storage: #0000ff; --gap-constant: #0000ff;
  --gap-call: #795e26; --gap-variable: #001080; --gap-string: #a31515;
  --gap-comment: #008000; --gap-number: #098658;
  --gap-b0: #0431fa; --gap-b1: #319331; --gap-b2: #7b3814;
  --gap-error: #e51400;
}
${dark()} {
  --gap-control: #c586c0; --gap-storage: #569cd6; --gap-constant: #569cd6;
  --gap-call: #dcdcaa; --gap-variable: #9cdcfe; --gap-string: #ce9178;
  --gap-comment: #6a9955; --gap-number: #b5cea8;
  --gap-b0: #ffd700; --gap-b1: #da70d6; --gap-b2: #179fff;
  --gap-error: #f44747;
  /* A calmer editor, as in VS Code: a darker box, a faint border and no glow around it. */
  --jp-cell-editor-background: #181818;
  --jp-cell-editor-border-color: #2b2b2b;
  --jp-cell-editor-box-shadow: none;
  --jp-cell-editor-active-border-color: #2b2b2b;
  --jp-cell-editor-active-background: #181818;
}
${dark('.jp-CodeCell .cm-editor')},
${dark('.jp-CodeCell .jp-InputArea-editor')} {
  box-shadow: none !important;
  outline: none !important;
}
${dark('.jp-CodeCell .cm-content')} {
  color: #d4d4d4;
}
${dark('.jp-CodeCell .cm-cursor')} {
  border-left-color: #d4d4d4;
}
${RISE_DARK_THEMES.map(name => `body.rise-enabled.theme-${name}`).join(',\n')} {
${DARK_VARIABLES}
  --jp-layout-color0: #111111;
  --jp-cell-editor-background: #181818;
  --jp-cell-editor-active-background: #181818;
}`;

// A bracket or a block that is opened and not (yet) closed is painted red.
const unclosedMark = Decoration.mark({ class: 'gap-unclosed' });
function markUnclosed(text: string): DecorationSet {
  return Decoration.set(
    findUnclosed(text).map(range => unclosedMark.range(range.from, range.to)),
    true
  );
}
const unclosedField = StateField.define<DecorationSet>({
  create: state => markUnclosed(state.doc.toString()),
  update: (marks, transaction) =>
    transaction.docChanged ? markUnclosed(transaction.newDoc.toString()) : marks,
  provide: field => EditorView.decorations.from(field)
});

const gapHighlight = HighlightStyle.define([
  { tag: gapTags.control, color: 'var(--gap-control)' },
  { tag: gapTags.storage, color: 'var(--gap-storage)' },
  { tag: gapTags.constant, color: 'var(--gap-constant)' },
  { tag: gapTags.call, color: 'var(--gap-call)' },
  { tag: gapTags.variable, color: 'var(--gap-variable)' },
  { tag: gapTags.string, color: 'var(--gap-string)' },
  { tag: gapTags.comment, color: 'var(--gap-comment)' },
  { tag: gapTags.number, color: 'var(--gap-number)' },
  { tag: gapTags.bracket[0], color: 'var(--gap-b0)' },
  { tag: gapTags.bracket[1], color: 'var(--gap-b1)' },
  { tag: gapTags.bracket[2], color: 'var(--gap-b2)' }
]);

/**
 * Registers the language "gap" (MIME type text/x-gap, extensions .g, .gap, .gi) in the
 * CodeMirror 6 language registry of JupyterLab. The GAP kernel announces this language
 * in the notebook metadata, so the cells of a GAP notebook are highlighted automatically.
 */
const plugin: JupyterFrontEndPlugin<void> = {
  id: 'jupyterlab-gap-highlight:plugin',
  description: 'Syntax highlighting for GAP.',
  autoStart: true,
  requires: [IEditorLanguageRegistry],
  activate: (app: JupyterFrontEnd, languages: IEditorLanguageRegistry): void => {
    const style = document.createElement('style');
    style.textContent = COLOURS;
    document.head.appendChild(style);
    languages.addLanguage({
      name: 'gap',
      displayName: 'GAP',
      alias: ['GAP', 'GAP 4', 'gap4'],
      mime: ['text/x-gap', 'application/x-gap'],
      extensions: ['g', 'gap', 'gi', 'gd'],
      support: new LanguageSupport(StreamLanguage.define(gapParser), [
        syntaxHighlighting(gapHighlight),
        unclosedField
      ])
    });
  }
};

export default [plugin, badges];
