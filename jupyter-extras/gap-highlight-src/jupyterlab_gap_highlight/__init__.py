"""GAP syntax highlighting for JupyterLab 4 (prebuilt extension, no Node.js needed)."""

__version__ = "0.2.0"


def _jupyter_labextension_paths():
    return [{"src": "labextension", "dest": "jupyterlab-gap-highlight"}]
