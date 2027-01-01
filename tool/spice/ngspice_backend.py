"""The same ngspice solver via its batch CLI or installed shared-library API.

The shared backend only changes the interface, not the analysis or deck.
Every invocation starts a separate process with isolated startup state.
"""
import ctypes as C
import ctypes.util
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile


def invoke(deck, timeout=100):
    deck = Path(deck).resolve()
    cli = shutil.which("ngspice")
    if cli:
        argv = [cli, "-b", str(deck)]
    elif ctypes.util.find_library("ngspice"):
        argv = [sys.executable, str(Path(__file__).resolve()), str(deck)]
    else:
        raise RuntimeError("Neither ngspice CLI nor native libngspice is installed.")
    with tempfile.TemporaryDirectory(prefix="physilab-spice-home-") as home:
        env = dict(os.environ, HOME=home)
        return subprocess.run(argv, cwd=home, env=env, capture_output=True, text=True, timeout=timeout)


def _shared(deck):
    library = ctypes.util.find_library("ngspice")
    if not library:
        raise RuntimeError("Native libngspice unavailable.")
    lib = C.CDLL(library)
    Msg = C.CFUNCTYPE(C.c_int, C.c_char_p, C.c_int, C.c_void_p)
    Exit = C.CFUNCTYPE(C.c_int, C.c_int, C.c_bool, C.c_bool, C.c_int, C.c_void_p)
    exits = []

    @Msg
    def log(s, _id, _user):
        text = s.decode("utf-8", "replace") if s else ""
        print(text, flush=True)
        return 0

    @Msg
    def status(_s, _id, _user):
        return 0

    @Exit
    def controlled(code, immediate, quit, _id, _user):
        exits.append((code, immediate, quit))
        return 0

    lib.ngSpice_Init.argtypes = [Msg, Msg, Exit, C.c_void_p, C.c_void_p, C.c_void_p, C.c_void_p]
    lib.ngSpice_Init.restype = C.c_int
    lib.ngSpice_Circ.argtypes = [C.POINTER(C.c_char_p)]
    lib.ngSpice_Circ.restype = C.c_int
    # An empty HOME and cwd isolate startup; avoid pre-init helpers which
    # crash in the installed 44.2 shared build.
    init = lib.ngSpice_Init(log, status, controlled, None, None, None, None)
    if init:
        return init
    cards = Path(deck).read_bytes().splitlines()
    arr = (C.c_char_p * (len(cards) + 1))(*cards, None)
    result = lib.ngSpice_Circ(arr)
    # 'quit' calls ControlledExit(0,...,true) and may return 1 from Circ.
    # Any abnormal exit is a failure even when ngSpice_Circ returns zero.
    if exits:
        return next((code or 1 for code, _, quit in exits if code or not quit), 0)
    return result


if __name__ == "__main__":
    sys.exit(_shared(sys.argv[1]))
