r"""Where the build finds things outside this repo.

Set them with environment variables, or put the same names in tools/paths_local.py (not tracked):

    WOW_DIR = r"C:\Games\WoW 3.3.5a"                    # the client, with its Data folder
    MPQCLI = r"C:\Tools\mpqcli.exe"                     # https://github.com/TheGrayDot/mpqcli
    AC_WORLD_SQL = r"C:\azerothcore\world"              # the world tables, one <table>.sql each (BUILDING.md)
    AC_MMAPS = r"C:\azerothcore\mmaps"                  # the server's navmesh
    AC_VMAPS = r"C:\azerothcore\vmaps"                  # its collision geometry (optional: shortcut routes)
    AC_MAPS = r"C:\azerothcore\maps"                    # its terrain heights (optional: shortcuts onto open ground)
"""
import os, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ADDON = os.path.join(ROOT, "InstanceGPS")

# Files extracted from the client land in the repo's tmp/ before they're moved into the caches:
# on the system temp drive the move would fail whenever the repo is on another drive.
tempfile.tempdir = os.path.join(ROOT, "tmp")
os.makedirs(tempfile.tempdir, exist_ok=True)

try:
    import paths_local as _local
except ImportError:
    _local = None


def _get(name):
    return os.environ.get(name) or getattr(_local, name, None)


WOW_DIR = _get("WOW_DIR")
MPQCLI = _get("MPQCLI")
AC_WORLD_SQL = _get("AC_WORLD_SQL")
AC_MMAPS = _get("AC_MMAPS")
AC_VMAPS = _get("AC_VMAPS")
AC_MAPS = _get("AC_MAPS")
WOW_DATA = os.path.join(WOW_DIR, "Data") if WOW_DIR else None


def need(*names):
    """Stop with a clear message if a setting the current step needs is missing."""
    missing = [n for n in names if not globals().get(n)]
    if missing:
        raise SystemExit("Set %s (environment variable or tools/paths_local.py; see tools/paths.py)."
                         % ", ".join(missing))
