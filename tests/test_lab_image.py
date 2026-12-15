"""Tests of the files that put the Jupyter look and the slide tools into the Docker image."""

import json
import re
import tarfile
import unittest
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOCKER = ROOT / "scripts" / "docker"
WHEEL = DOCKER / "jupyterlab_gap_highlight-0.2.0-py3-none-any.whl"
ASSETS = DOCKER / "slides-assets.tar.gz"
OVERRIDES = DOCKER / "jupyterlab-overrides.json"
CLASSIC_CSS = DOCKER / "notebook-custom.css"
CLASSIC_JS = DOCKER / "notebook-custom.js"
CLASSIC_RISE = DOCKER / "notebook-rise.json"
PREFIX = "html:not(.nb-light)"


def names_in_lock(path):
    names = set()
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.strip() and not line.startswith("#"):
            names.add(line.split("==")[0].strip().lower().replace("_", "-"))
    return names


class LabImageFilesTest(unittest.TestCase):
    def test_the_wheel_carries_the_prebuilt_extension(self):
        with zipfile.ZipFile(WHEEL) as wheel:
            names = wheel.namelist()
        prefix = "jupyterlab_gap_highlight-0.2.0.data/data/share/jupyter/labextensions/"
        for needed in ("jupyterlab-gap-highlight/package.json",
                       "jupyterlab-gap-highlight/install.json"):
            self.assertIn(prefix + needed, names)
        self.assertTrue(any(n.startswith(prefix + "jupyterlab-gap-highlight/static/remoteEntry")
                            for n in names))

    def test_the_slide_assets_work_offline(self):
        with tarfile.open(ASSETS) as archive:
            names = set(archive.getnames())
        for needed in ("reveal.js/dist/reveal.js", "reveal.js/dist/theme/night.css",
                       "mathjax/MathJax.js", "vendor/require.js", "vendor/jquery.min.js"):
            self.assertIn(needed, names)
        with tarfile.open(ASSETS) as archive:
            night = archive.extractfile("reveal.js/dist/theme/night.css").read().decode()
        self.assertNotIn("fonts.googleapis.com", night)

    def test_the_defaults_are_a_dark_theme_a_dark_slideshow_and_slide_shortcuts(self):
        settings = json.loads(OVERRIDES.read_text(encoding="utf-8"))
        self.assertEqual(settings["@jupyterlab/apputils-extension:themes"]["theme"],
                         "JupyterLab Dark")
        rise = settings["jupyterlab-rise:plugin"]
        self.assertEqual((rise["theme"], rise["slideNumber"]), ("night", "h.v"))
        shortcuts = settings["@jupyterlab/shortcuts-extension:shortcuts"]["shortcuts"]
        types = {item["args"]["type"] for item in shortcuts}
        self.assertEqual(types, {"skip", "notes", "-"})
        keys = [item["keys"][0] for item in shortcuts]
        self.assertEqual(len(keys), len(set(keys)))

    def test_the_classic_notebook_is_dark_and_knows_gap(self):
        css = CLASSIC_CSS.read_text(encoding="utf-8")
        js = CLASSIC_JS.read_text(encoding="utf-8")
        self.assertIn("--nb-bg:", css)
        self.assertIn(".CodeMirror span.cm-keyword", css)
        self.assertIn("gap-unclosed", css)
        self.assertIn("defineMode('gap'", js)
        self.assertIn("defineMIME('text/x-gap', 'gap')", js)
        self.assertIn("gap-unclosed", js)
        # every token class of the mode has a colour in the style sheet
        for style in set(re.findall(r"'(gap-[a-z]+)'", js)):
            if style == "gap-bracket":
                wanted = ["cm-gap-bracket%d" % n for n in range(3)]
            elif style == "gap-unclosed":
                continue
            else:
                wanted = ["cm-" + style]
            for name in wanted:
                self.assertIn("span." + name, css)
        rise = json.loads(CLASSIC_RISE.read_text(encoding="utf-8"))
        self.assertEqual((rise["theme"], rise["slideNumber"]), ("night", "h.v"))

    def test_the_dark_theme_of_the_classic_notebook_can_be_switched_off(self):
        # Every rule of the dark part starts with html:not(.nb-light); the menu Theme of
        # custom.js puts the class nb-light on <html>. A rule without the prefix would also
        # colour the white theme.
        css = re.sub(r"/\*.*?\*/", "", CLASSIC_CSS.read_text(encoding="utf-8"), flags=re.S)
        start = css.index(PREFIX + " { background-color")
        unprefixed = []
        for match in re.finditer(r"([^{}]+)\{[^{}]*\}", css[start:]):
            for selector in match.group(1).split(","):
                if selector.strip() and not selector.strip().startswith(PREFIX):
                    unprefixed.append(selector.strip())
        self.assertEqual(unprefixed, [])
        # the part before it applies to both themes: only GAP colours and the unclosed openers
        both = css[:start]
        for match in re.finditer(r"([^{}]+)\{", both):
            for selector in match.group(1).split(","):
                selector = selector.strip()
                self.assertTrue(selector == ":root" or "gap" in selector, selector)
        js = CLASSIC_JS.read_text(encoding="utf-8")
        for needle in ("nb-light", "diagonal.notebook.theme", "nb-theme-menu", "rise-enabled"):
            self.assertIn(needle, js)

    def test_the_header_of_the_classic_notebook_gets_no_border(self):
        # The page sizes #site from the height of #header without its border: a border of one
        # pixel makes the page taller than the window, and a second scroll bar covers the real one.
        css = re.sub(r"/\*.*?\*/", "", CLASSIC_CSS.read_text(encoding="utf-8"), flags=re.S)
        for match in re.finditer(r"([^{}]+)\{([^{}]*)\}", css):
            selectors, body = match.group(1), match.group(2)
            if re.search(r"#header\b(?!-)", selectors) and "header-bar" not in selectors:
                self.assertNotRegex(body, r"\bborder(-top|-bottom)?\s*:", selectors)
                self.assertNotRegex(body, r"\b(margin|padding)-(top|bottom)\s*:", selectors)

    def test_the_classic_notebook_can_change_the_size_of_the_fonts(self):
        js = CLASSIC_JS.read_text(encoding="utf-8")
        for needle in ("nb-font-menu", "diagonal.notebook.codeSize", "diagonal.notebook.textSize",
                       "body:not(.rise-enabled)", "nb-font-sizes"):
            self.assertIn(needle, js)

    def test_the_stock_black_text_of_the_classic_notebook_is_overridden(self):
        # the stock style sheet draws markdown tables, the pager and a few lists in black
        css = CLASSIC_CSS.read_text(encoding="utf-8")
        for needle in (".rendered_html table", "div#pager", "a.list-group-item"):
            self.assertIn(PREFIX + " " + needle, css)

    def test_the_dockerfile_uses_every_file_of_the_layer(self):
        dockerfile = (ROOT / "Dockerfile").read_text(encoding="utf-8")
        for name in (WHEEL.name, OVERRIDES.name, ASSETS.name, CLASSIC_CSS.name, CLASSIC_JS.name,
                     CLASSIC_RISE.name):
            self.assertIn("scripts/docker/" + name, dockerfile)
            self.assertTrue((DOCKER / name).is_file())
        self.assertIn("jupyter labextension list", dockerfile)
        # the files of the classic Notebook go where it looks for custom.css and custom.js
        self.assertIn("nbclassic", dockerfile)
        self.assertIn("custom.css", dockerfile)
        self.assertIn("nbconfig/rise.json", dockerfile)

    def test_the_wheel_is_not_in_the_pinned_requirements(self):
        # requirements.txt and requirements.lock hold pinned PyPI releases only.
        text = (DOCKER / "requirements.txt").read_text(encoding="utf-8")
        self.assertNotIn(".whl", text)
        self.assertIn("jupyterlab-rise", names_in_lock(DOCKER / "requirements.txt"))
        self.assertIn("jupyterlab_rise==", text)

    def test_rise_and_its_dependency_are_pinned_in_the_lock(self):
        lock = names_in_lock(DOCKER / "requirements.lock")
        self.assertLessEqual({"jupyterlab-rise", "jupyterlab-mathjax3"}, lock)

    def test_the_slide_targets_are_documented_phony_targets(self):
        makefile = (ROOT / "Makefile").read_text(encoding="utf-8")
        for target in ("slides", "slides-init"):
            self.assertRegex(makefile, r"(?m)^\.PHONY:.*\b" + target + r"\b")
            self.assertRegex(makefile, r"(?m)^" + target + r":.*## ")
        self.assertIn("scripts/nbslides.py", makefile)

    def test_generated_slides_are_not_committed(self):
        lines = (ROOT / ".gitignore").read_text(encoding="utf-8").splitlines()
        self.assertIn("/slides/", lines)
        self.assertTrue(re.search(r"^/tex/$", "\n".join(lines), re.M))


if __name__ == "__main__":
    unittest.main()
