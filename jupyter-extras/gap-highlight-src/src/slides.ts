/**
 * The slide that every cell lands on, numbered as reveal.js shows it (``column.row``).
 *
 * A "slide" cell opens a new column, a "subslide" cell a new row in the same column; a
 * "fragment" or "-" cell (or a cell without a type) stays on the current slide; "skip" and
 * "notes" cells are not shown. The first cell that is shown always opens the first slide.
 * Pure function (no JupyterLab imports), so that it can be tested with Node.
 */
export interface ISlideLabel {
  /** The text of the badge: "2.1" for a slide or subslide, "fragment", "skip", "notes", "" */
  text: string;
  /** The slide type, normalised: slide, subslide, fragment, skip, notes or "-" */
  kind: string;
}

const KNOWN = ['slide', 'subslide', 'fragment', 'skip', 'notes'];

export function slideLabels(types: Array<string | undefined | null>): ISlideLabel[] {
  const result: ISlideLabel[] = [];
  let column = 0;
  let row = 0;
  for (const raw of types) {
    const kind = raw && KNOWN.includes(raw) ? raw : '-';
    if (kind === 'skip' || kind === 'notes') {
      result.push({ text: kind, kind });
    } else if (kind === 'slide' || (kind === 'subslide' && column === 0) || column === 0) {
      column += 1;
      row = 1;
      result.push({ text: `${column}.${row}`, kind: kind === 'subslide' ? 'subslide' : 'slide' });
    } else if (kind === 'subslide') {
      row += 1;
      result.push({ text: `${column}.${row}`, kind });
    } else {
      result.push({ text: kind === 'fragment' ? 'fragment' : '', kind });
    }
  }
  return result;
}
