import { JupyterFrontEnd, JupyterFrontEndPlugin } from '@jupyterlab/application';
import { INotebookTracker, NotebookPanel } from '@jupyterlab/notebook';
import { slideLabels } from './slides';

// A small badge in the corner of every cell shows what the cell is in a presentation:
// "2.1" (the slide, as RISE and reveal.js number it), fragment, skip or notes. The badge is
// only an attribute of the cell; the colours and the text are drawn by the CSS below.
const BADGES = `
.jp-Notebook .jp-Cell[data-slide-kind] { position: relative; --slide-badge-bg: #0e639c; }
.jp-Notebook .jp-Cell[data-slide-kind='subslide'] { --slide-badge-bg: #00897b; }
.jp-Notebook .jp-Cell[data-slide-kind='fragment'] { --slide-badge-bg: #b26a00; }
.jp-Notebook .jp-Cell[data-slide-kind='skip'] { --slide-badge-bg: #6b6b6b; opacity: 0.55; }
.jp-Notebook .jp-Cell[data-slide-kind='notes'] { --slide-badge-bg: #7b4fa1; }
.jp-Notebook .jp-Cell[data-slide-label]:not([data-slide-label=""])::after {
  content: attr(data-slide-label);
  position: absolute; right: 8px; top: 0; z-index: 6; pointer-events: none;
  font: 600 11px/1 var(--jp-code-font-family, monospace);
  padding: 3px 7px; border-radius: 0 0 6px 6px; color: #fff;
  background: var(--slide-badge-bg);
}
.jp-Notebook .jp-Cell[data-slide-kind='slide'] { box-shadow: inset 3px 0 0 var(--slide-badge-bg); }
.jp-Notebook .jp-Cell[data-slide-kind='subslide'] { box-shadow: inset 3px 0 0 var(--slide-badge-bg); }
`;

function refresh(panel: NotebookPanel): void {
  const notebook = panel.content;
  if (!notebook.model || notebook.isDisposed) {
    return;
  }
  const cells = notebook.widgets;
  const types = cells.map(cell => {
    const slideshow = cell.model.getMetadata('slideshow') as
      | { slide_type?: string }
      | undefined;
    return slideshow ? slideshow.slide_type : undefined;
  });
  const labels = slideLabels(types);
  cells.forEach((cell, index) => {
    cell.node.dataset.slideKind = labels[index].kind;
    cell.node.dataset.slideLabel = labels[index].text;
  });
}

const plugin: JupyterFrontEndPlugin<void> = {
  id: 'jupyterlab-gap-highlight:slide-badges',
  description: 'Shows the slide number and type of every cell of a notebook.',
  autoStart: true,
  optional: [INotebookTracker],
  activate: (app: JupyterFrontEnd, tracker: INotebookTracker | null): void => {
    if (tracker === null || window.location.pathname.includes('/rise/')) {
      return; // the slideshow page itself needs no badges
    }
    const style = document.createElement('style');
    style.textContent = BADGES;
    document.head.appendChild(style);
    const watch = (panel: NotebookPanel): void => {
      let scheduled = false;
      const later = (): void => {
        if (!scheduled) {
          scheduled = true;
          window.requestAnimationFrame(() => {
            scheduled = false;
            refresh(panel);
          });
        }
      };
      void panel.context.ready.then(() => {
        later();
        panel.model?.contentChanged.connect(later);
        panel.content.modelContentChanged.connect(later);
        panel.content.model?.cells.changed.connect(later);
        panel.content.renderingLayoutChanged.connect(later);
      });
    };
    tracker.forEach(watch);
    tracker.widgetAdded.connect((_, panel) => watch(panel));
  }
};

export default plugin;
