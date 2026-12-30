# SPDX-License-Identifier: GPL-3.0-or-later
"""The installer's window (installer/oncord_installer.py) for PyInstaller, run by windows/build_installer.ps1: a plain
folder, dist\\oncord-installer, that installer-app.nsi puts into one file."""

import sys
from pathlib import Path

ROOT = Path(SPECPATH).parent
sys.path.insert(0, SPECPATH)
import version_info

app = Analysis(
    [str(ROOT / "installer" / "oncord_installer.py")],
    pathex=[str(ROOT / "core"), str(ROOT / "installer")],
    datas=[
        (str(ROOT / "build" / "licences"), "licences"),
        (str(ROOT / "assets" / "icon-256.png"), "assets"),
        (str(ROOT / "assets" / "logo.svg"), "assets"),
        (str(ROOT / "installer" / "ui.html"), "installer"),
        (str(ROOT / "VERSION"), "."),
    ],
    excludes=["setuptools", "_distutils_hack"],  # only for building packages
)


def needed(entry):
    """Not pywebview's part for Android."""
    return not entry[0].lower().endswith(".jar")


COLLECT(
    EXE(
        PYZ(app.pure),
        app.scripts,
        exclude_binaries=True,
        name="oncord-installer",
        console=False,
        upx=False,
        icon=str(ROOT / "windows" / "app.ico"),
        version=version_info.write("oncord-installer.exe", ROOT / "build" / "oncord-installer.version.txt"),
    ),
    [entry for entry in app.binaries if needed(entry)],
    [entry for entry in app.datas if needed(entry)],
    upx=False,
    name="oncord-installer",
)
