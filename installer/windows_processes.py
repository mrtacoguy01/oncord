# SPDX-License-Identifier: GPL-3.0-or-later
"""Windows: which programs run, and closing them, asked of Windows itself. Other users' programs are left alone."""

import os

WM_CLOSE, GW_OWNER = 0x10, 4
QUERY, TERMINATE = 0x1000, 0x0001  # PROCESS_QUERY_LIMITED_INFORMATION, PROCESS_TERMINATE


def _kernel32():
    import ctypes
    from ctypes import wintypes

    k = ctypes.WinDLL("kernel32")
    k.CreateToolhelp32Snapshot.restype = k.OpenProcess.restype = wintypes.HANDLE
    k.CreateToolhelp32Snapshot.argtypes = [wintypes.DWORD, wintypes.DWORD]
    k.Process32FirstW.argtypes = k.Process32NextW.argtypes = [wintypes.HANDLE, ctypes.c_void_p]
    k.OpenProcess.argtypes = [wintypes.DWORD, wintypes.BOOL, wintypes.DWORD]
    k.QueryFullProcessImageNameW.argtypes = [
        wintypes.HANDLE,
        wintypes.DWORD,
        wintypes.LPWSTR,
        ctypes.POINTER(wintypes.DWORD),
    ]
    k.TerminateProcess.argtypes = [wintypes.HANDLE, wintypes.UINT]
    k.CloseHandle.argtypes = [wintypes.HANDLE]
    return k


def _programs():
    """[(process ID, name)]"""
    import ctypes
    from ctypes import wintypes

    class Entry(ctypes.Structure):  # PROCESSENTRY32W
        _fields_ = [
            ("size", wintypes.DWORD),
            ("usage", wintypes.DWORD),
            ("pid", wintypes.DWORD),
            ("heap", ctypes.c_size_t),
            ("module", wintypes.DWORD),
            ("threads", wintypes.DWORD),
            ("parent", wintypes.DWORD),
            ("priority", wintypes.LONG),
            ("flags", wintypes.DWORD),
            ("name", wintypes.WCHAR * 260),
        ]

    k, found = _kernel32(), []
    snapshot = k.CreateToolhelp32Snapshot(2, 0)  # TH32CS_SNAPPROCESS
    if snapshot in (None, ctypes.c_void_p(-1).value):
        return found
    try:
        entry = Entry(size=ctypes.sizeof(Entry))
        more = k.Process32FirstW(snapshot, ctypes.byref(entry))
        while more:
            found.append((entry.pid, entry.name))
            more = k.Process32NextW(snapshot, ctypes.byref(entry))
    finally:
        k.CloseHandle(snapshot)
    return found


def _path(pid):
    """Of its file, "" if Windows doesn't say."""
    import ctypes
    from ctypes import wintypes

    k = _kernel32()
    process = k.OpenProcess(QUERY, False, pid)
    if not process:
        return ""
    try:
        path, size = ctypes.create_unicode_buffer(32768), wintypes.DWORD(32768)
        return path.value if k.QueryFullProcessImageNameW(process, 0, path, ctypes.byref(size)) else ""
    finally:
        k.CloseHandle(process)


def in_folder(folder):
    """The process IDs of the programs whose file is in it."""
    start = os.path.join(folder, "").lower()
    return [pid for pid, _name in _programs() if _path(pid).lower().startswith(start)]


def called(name):
    return [pid for pid, its_name in _programs() if its_name.lower() == name.lower()]


def ask_to_close(pid):
    """As the X of its windows does. It can say no."""
    import ctypes
    from ctypes import wintypes

    u = ctypes.WinDLL("user32")
    each = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    u.EnumWindows.argtypes = [each, wintypes.LPARAM]
    u.GetWindowThreadProcessId.argtypes = [wintypes.HWND, ctypes.POINTER(wintypes.DWORD)]
    u.GetWindow.restype = wintypes.HWND
    u.GetWindow.argtypes = [wintypes.HWND, wintypes.UINT]
    u.PostMessageW.argtypes = [wintypes.HWND, wintypes.UINT, wintypes.WPARAM, wintypes.LPARAM]

    @each
    def look(window, _):
        its = wintypes.DWORD()
        u.GetWindowThreadProcessId(window, ctypes.byref(its))
        if its.value == pid and not u.GetWindow(window, GW_OWNER):
            u.PostMessageW(window, WM_CLOSE, 0, 0)
        return True

    u.EnumWindows(look, 0)


def end(pid):
    k = _kernel32()
    process = k.OpenProcess(TERMINATE, False, pid)
    if not process:
        return False
    try:
        return bool(k.TerminateProcess(process, 1))
    finally:
        k.CloseHandle(process)
