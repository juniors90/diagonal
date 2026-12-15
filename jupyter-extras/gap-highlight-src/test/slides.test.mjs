import test from 'node:test';
import assert from 'node:assert/strict';
import { slideLabels } from '../lib/slides.js';

const texts = types => slideLabels(types).map(label => label.text);

test('slides open columns and subslides open rows, as reveal.js numbers them', () => {
  assert.deepEqual(texts(['slide', '-', 'subslide', 'slide', 'subslide', 'subslide']),
    ['1.1', '', '1.2', '2.1', '2.2', '2.3']);
});

test('fragments, skipped cells and notes do not get a number', () => {
  assert.deepEqual(texts(['slide', 'fragment', 'skip', 'notes', 'slide']),
    ['1.1', 'fragment', 'skip', 'notes', '2.1']);
});

test('the first shown cell always opens the first slide', () => {
  assert.deepEqual(texts(['-', 'subslide', 'slide']), ['1.1', '1.2', '2.1']);
  assert.deepEqual(texts(['skip', 'fragment', 'slide']), ['skip', '1.1', '2.1']);
});

test('cells without a type, or with an unknown one, stay on the current slide', () => {
  assert.deepEqual(texts([undefined, null, 'weird', 'slide', undefined]),
    ['1.1', '', '', '2.1', '']);
  assert.equal(slideLabels(['subslide'])[0].kind, 'subslide');
});
