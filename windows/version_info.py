# SPDX-License-Identifier: GPL-3.0-or-later
"""What Windows shows about oncord's programs: Properties > Details, Task Manager. The .spec files beside it
use it. The hooks have theirs from windows/version.rc, the setup from installer.nsi, the file around the installer's
window from installer-app.nsi.
"""

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PROGRAMS = {
    "oncord.exe": "Opens Discord with oncord",
    "oncord-proxy.exe": "oncord's local proxy for Discord",
    "oncord-installer.exe": "oncord installer",
}


def numbers(version):
    """Windows wants four: 0.2.9 and 0.2.9-beta.1 are both 0.2.9.0."""
    found = [int(n) for n in re.match(r"\d+(?:\.\d+)*", version)[0].split(".")]
    return tuple((found + [0] * 4)[:4])


def text(program, version):
    """A PyInstaller version file."""
    strings = {
        "CompanyName": "orqz",
        "FileDescription": PROGRAMS[program],
        "FileVersion": version,
        "LegalCopyright": "GNU GPL, version 3 or later",
        "OriginalFilename": program,
        "ProductName": "oncord",
        "ProductVersion": version,
        "Comments": "https://github.com/orqz/oncord",
    }
    table = ", ".join(f"StringStruct({key!r}, {value!r})" for key, value in strings.items())
    return (
        f"VSVersionInfo(ffi=FixedFileInfo(filevers={numbers(version)}, prodvers={numbers(version)}, mask=0x3F, "
        "flags=0, OS=0x40004, fileType=1, subtype=0, date=(0, 0)), kids=["
        f"StringFileInfo([StringTable('040904B0', [{table}])]), "
        "VarFileInfo([VarStruct('Translation', [1033, 1200])])])\n"
    )


def write(program, path):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    version = (ROOT / "VERSION").read_text(encoding="utf-8").strip()
    path.write_text(text(program, version), encoding="utf-8")
    return str(path)
