"""Unit tests of scripts/nbslides.py (no Jupyter needed)."""

import json
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))

import nbslides  # noqa: E402


def md(text, **meta):
    return {"cell_type": "markdown", "metadata": meta, "source": text.splitlines(True)}


def code(text, **meta):
    return {"cell_type": "code", "metadata": meta, "source": text.splitlines(True),
            "outputs": [], "execution_count": None}


def types_of(nb):
    return [cell["metadata"]["slideshow"]["slide_type"] for cell in nb["cells"]]


class SlideTypesTest(unittest.TestCase):
    def test_headings_open_slides_and_subslides(self):
        nb = {"cells": [md("# Title\ntext"), md("## One\ntext"), md("### Detail\ntext")]}
        self.assertEqual(types_of(nbslides.build_copy(nb, "pairs", set(), False)),
                         ["slide", "slide", "subslide"])

    def test_pairs_mode_joins_a_text_cell_with_the_code_after_it(self):
        nb = {"cells": [md("## One\nintro"), code("a := 1;"), code("b := 2;"),
                        md("more text"), code("c := 3;")]}
        self.assertEqual(types_of(nbslides.build_copy(nb, "pairs", set(), False)),
                         ["slide", "-", "subslide", "subslide", "-"])

    def test_cells_mode_gives_every_cell_its_own_subslide(self):
        nb = {"cells": [md("## One\nintro"), code("a := 1;"), md("text"), code("b := 2;")]}
        self.assertEqual(types_of(nbslides.build_copy(nb, "cells", set(), False)),
                         ["slide", "subslide", "subslide", "subslide"])

    def test_a_heading_only_cell_shares_its_slide_with_the_text_after_it(self):
        nb = {"cells": [md("## One"), md("the text"), code("a := 1;")]}
        self.assertEqual(types_of(nbslides.build_copy(nb, "pairs", set(), False)),
                         ["slide", "-", "-"])

    def test_the_first_visible_cell_always_opens_a_slide(self):
        nb = {"cells": [code("a := 1;"), code("b := 2;")]}
        self.assertEqual(types_of(nbslides.build_copy(nb, "pairs", set(), False)),
                         ["slide", "subslide"])

    def test_skipped_sections_include_their_subsections(self):
        nb = {"cells": [md("# Title"), md("## 1. Keep\ntext"), md("## 2. Hide\ntext"),
                        code("a := 1;"), md("### Inner\ntext"), md("## 3. Keep\ntext")]}
        self.assertEqual(types_of(nbslides.build_copy(nb, "pairs", {2}, False)),
                         ["slide", "slide", "skip", "skip", "skip", "slide"])

    def test_an_unknown_section_number_is_an_error(self):
        nb = {"cells": [md("## 1. Only\ntext")]}
        with self.assertRaises(SystemExit):
            nbslides.build_copy(nb, "pairs", {7}, False)

    def test_manual_slide_types_are_kept_unless_overwrite_is_given(self):
        nb = {"cells": [md("## One\ntext"), code("a := 1;", slideshow={"slide_type": "fragment"})]}
        self.assertEqual(types_of(nbslides.build_copy(nb, "pairs", set(), False)),
                         ["slide", "fragment"])
        self.assertEqual(types_of(nbslides.build_copy(nb, "pairs", set(), True)),
                         ["slide", "-"])


class RecolorTest(unittest.TestCase):
    def recolor(self, html):
        return nbslides.recolor_block(html)

    def test_keywords_are_split_into_control_and_declarations(self):
        html = '<span class="k">if</span> <span class="k">function</span>'
        self.assertEqual(self.recolor(html),
                         '<span class="gk">if</span> <span class="gst">function</span>')

    def test_names_are_calls_variables_or_numbers(self):
        html = ('<span class="nv">Print</span><span class="p">(</span><span class="nv">x</span>'
                '<span class="o">,</span> <span class="nv">3</span><span class="p">)</span>')
        out = self.recolor(html)
        self.assertIn('<span class="gf">Print</span>', out)
        self.assertIn('<span class="gv">x</span>', out)
        self.assertIn('<span class="gn">3</span>', out)

    def test_a_function_definition_is_coloured_as_a_call(self):
        html = ('<span class="nv">f</span> <span class="o">:=</span> '
                '<span class="k">function</span><span class="p">(</span>')
        self.assertIn('<span class="gf">f</span>', self.recolor(html))

    def test_brackets_follow_their_nesting_level(self):
        html = ('<span class="p">(</span><span class="p">[</span><span class="p">]</span>'
                '<span class="p">)</span>')
        self.assertEqual(self.recolor(html),
                         '<span class="gb0">(</span><span class="gb1">[</span>'
                         '<span class="gb1">]</span><span class="gb0">)</span>')

    def test_only_gap_blocks_are_changed_and_the_style_is_added(self):
        page = ('<head></head><div class="highlight hl-gap"><pre><span class="c1"># c</span></pre>'
                '</div><div class="highlight hl-python"><pre><span class="c1"># c</span></pre></div>')
        out = nbslides.recolor_gap(page, "dark")
        self.assertEqual(out.count('class="gc"'), 1)
        self.assertIn(".highlight .gk{color:#c586c0}", out)


class OutlineTest(unittest.TestCase):
    def build(self, cells, mode="pairs", skip=()):
        return nbslides.build_copy({"cells": cells}, mode, set(skip), False)

    def test_numbers_are_column_dot_row_as_reveal_shows_them(self):
        nb = self.build([md("# Title\ntext"), md("## One\ntext"), code("a := 1;"),
                         md("### Detail\ntext"), md("## Two\ntext")])
        self.assertEqual([row[0] for row in nbslides.outline(nb)],
                         ["1.1", "2.1", "2.2", "3.1"])

    def test_cells_that_share_a_slide_are_counted_as_extra_cells(self):
        nb = self.build([md("## One\ntext"), code("a := 1;"), code("b := 2;")])
        rows = nbslides.outline(nb)
        self.assertEqual([(r[0], r[1], r[4]) for r in rows], [("1.1", 1, 1), ("1.2", 3, 0)])

    def test_hidden_cells_do_not_get_a_number_and_are_reported(self):
        nb = self.build([md("## 1. One\ntext"), md("## 2. Two\ntext"), md("## 3. Three\ntext")],
                        skip=[2])
        self.assertEqual([row[0] for row in nbslides.outline(nb)], ["1.1", "2.1"])
        self.assertIn("1 cells are hidden", nbslides.format_outline(nb))

    def test_the_text_of_the_outline_shows_the_first_line_of_each_cell(self):
        nb = self.build([md("# Title\ntext"), code("\n\nPrint(1);")])
        text = nbslides.format_outline(nb)
        self.assertIn("# Title", text)
        self.assertIn("1.1", text)
        long_nb = self.build([md("# " + "x" * 200)])
        self.assertLessEqual(max(len(r[3]) for r in nbslides.outline(long_nb)),
                             nbslides.PREVIEW_WIDTH)

    def test_main_prints_and_writes_the_outline(self):
        nb = {"cells": [md("## One\ntext"), code("a := 1;")], "metadata": {}, "nbformat": 4,
              "nbformat_minor": 5}
        with tempfile.TemporaryDirectory() as tmp:
            source = Path(tmp) / "demo.ipynb"
            source.write_text(json.dumps(nb), encoding="utf-8")
            out = Path(tmp) / "out"
            self.assertEqual(nbslides.main([str(source), "-o", str(out)]), 0)
            self.assertIn("## One", (out / "demo_outline.txt").read_text(encoding="utf-8"))


class AssetsTest(unittest.TestCase):
    def make_assets(self, root):
        for name, relative in (("reveal.js", "dist/reveal.js"), ("mathjax", "MathJax.js"),
                               ("vendor", "require.js")):
            path = root / name / relative
            path.parent.mkdir(parents=True)
            path.write_text("//", encoding="utf-8")

    def test_the_offline_assets_are_copied_next_to_the_output(self):
        with tempfile.TemporaryDirectory() as tmp:
            assets = Path(tmp) / "assets"
            self.make_assets(assets)
            out = Path(tmp) / "slides"
            out.mkdir()
            old = nbslides.os.environ.get("DIAGONAL_SLIDES_ASSETS")
            nbslides.os.environ["DIAGONAL_SLIDES_ASSETS"] = str(assets)
            try:
                nbslides.ensure_assets(out)
            finally:
                if old is None:
                    del nbslides.os.environ["DIAGONAL_SLIDES_ASSETS"]
                else:
                    nbslides.os.environ["DIAGONAL_SLIDES_ASSETS"] = old
            self.assertTrue((out / "reveal.js" / "dist" / "reveal.js").is_file())
            self.assertTrue((out / "mathjax" / "MathJax.js").is_file())
            self.assertTrue((out / "vendor" / "require.js").is_file())

    def test_a_copy_that_is_already_there_is_not_replaced(self):
        with tempfile.TemporaryDirectory() as tmp:
            assets = Path(tmp) / "assets"
            self.make_assets(assets)
            out = Path(tmp) / "slides"
            (out / "reveal.js").mkdir(parents=True)
            (out / "reveal.js" / "mine.txt").write_text("mine", encoding="utf-8")
            old = nbslides.os.environ.get("DIAGONAL_SLIDES_ASSETS")
            nbslides.os.environ["DIAGONAL_SLIDES_ASSETS"] = str(assets)
            try:
                nbslides.ensure_assets(out)
            finally:
                if old is None:
                    del nbslides.os.environ["DIAGONAL_SLIDES_ASSETS"]
                else:
                    nbslides.os.environ["DIAGONAL_SLIDES_ASSETS"] = old
            self.assertTrue((out / "reveal.js" / "mine.txt").is_file())
            self.assertFalse((out / "reveal.js" / "dist").exists())


class InitTest(unittest.TestCase):
    def test_init_writes_the_slide_types_into_the_notebook_and_keeps_the_rest(self):
        nb = {"cells": [md("## One\ntext"), code("a := 1;")], "metadata": {"x": 1}, "nbformat": 4,
              "nbformat_minor": 5}
        nb["cells"][1]["outputs"] = [{"output_type": "stream", "name": "stdout", "text": ["1\n"]}]
        with tempfile.TemporaryDirectory() as tmp:
            source = Path(tmp) / "demo.ipynb"
            source.write_text(nbslides.dump_notebook(nb), encoding="utf-8")
            self.assertEqual(nbslides.main([str(source), "--init"]), 0)
            written = json.loads(source.read_text(encoding="utf-8"))
            self.assertEqual(types_of(written), ["slide", "-"])
            self.assertEqual(written["cells"][1]["outputs"], nb["cells"][1]["outputs"])
            self.assertEqual(written["metadata"], {"x": 1})
            self.assertFalse((Path(tmp) / "slides").exists())
            before = source.read_text(encoding="utf-8")
            self.assertEqual(nbslides.main([str(source), "--init"]), 0)
            self.assertEqual(source.read_text(encoding="utf-8"), before)

    def test_init_keeps_the_types_that_were_set_by_hand(self):
        hand = md("## One\ntext")
        hand["metadata"]["slideshow"] = {"slide_type": "skip"}
        nb = {"cells": [hand, md("## Two\ntext")], "metadata": {}, "nbformat": 4, "nbformat_minor": 5}
        with tempfile.TemporaryDirectory() as tmp:
            source = Path(tmp) / "demo.ipynb"
            source.write_text(nbslides.dump_notebook(nb), encoding="utf-8")
            self.assertEqual(nbslides.main([str(source), "--init"]), 0)
            written = json.loads(source.read_text(encoding="utf-8"))
            self.assertEqual(types_of(written)[0], "skip")


class MainTest(unittest.TestCase):
    def test_the_original_notebook_is_not_modified(self):
        nb = {"cells": [md("## One\ntext"), code("a := 1;")], "metadata": {}, "nbformat": 4,
              "nbformat_minor": 5}
        with tempfile.TemporaryDirectory() as tmp:
            source = Path(tmp) / "demo.ipynb"
            text = json.dumps(nb)
            source.write_text(text, encoding="utf-8")
            out = Path(tmp) / "out"
            self.assertEqual(nbslides.main([str(source), "-o", str(out)]), 0)
            self.assertEqual(source.read_text(encoding="utf-8"), text)
            written = json.loads((out / "demo_deck.ipynb").read_text(encoding="utf-8"))
            self.assertEqual(types_of(written), ["slide", "-"])

    def test_a_missing_notebook_is_reported(self):
        self.assertEqual(nbslides.main(["/nonexistent/nb.ipynb"]), 2)


if __name__ == "__main__":
    unittest.main()
