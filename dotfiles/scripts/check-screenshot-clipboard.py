#!/usr/bin/env python3
"""Live check: copy the supplied screenshot, replacing the current clipboard."""

import os
from pathlib import Path
import subprocess
import signal
import sys

path = Path(sys.argv[1]).resolve()
expected = path.read_bytes()
assert expected.startswith(b"\x89PNG\r\n\x1a\n"), "Expected a PNG screenshot"
helper = Path(__file__).resolve().parents[1] / "config/shojiwm/scripts/screenshot-copy"
reader = """
from PySide6.QtGui import QGuiApplication
import sys
app = QGuiApplication([])
sys.stdout.buffer.write(bytes(app.clipboard().mimeData().data('image/png')))
"""
# Replacing an existing X11 owner must work as well as the first copy.
for _ in range(2):
    launcher = subprocess.Popen(
        [sys.executable, str(helper), str(path)], start_new_session=True,
    )
    assert launcher.wait(timeout=15) == 0, "Screenshot copy failed"
    # The clipboard owners must survive cleanup of their launching process group.
    try:
        os.killpg(launcher.pid, signal.SIGTERM)
    except ProcessLookupError:
        pass
    wayland = subprocess.run(
        ["wl-paste", "--type", "image/png"], check=True,
        capture_output=True, timeout=5,
    ).stdout
    assert wayland == expected, "Wayland PNG differs from the screenshot"
    if os.environ.get("DISPLAY"):
        x11 = subprocess.run(
            [sys.executable, "-c", reader], check=True, capture_output=True,
            env={**os.environ, "QT_QPA_PLATFORM": "xcb"}, timeout=5,
        ).stdout
        assert x11 == expected, "X11 PNG differs from the screenshot"
print("Screenshot clipboard: PNG matches on both copies and available backends")
