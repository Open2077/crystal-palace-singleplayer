"""Where things are: this repository's mod, and the station's own project (github.com/Open2077/crystal-palace, checked out beside this one or
where CRYSTAL_PALACE says): its world files, its data in Lua. Only the tools that write the mod's data need it."""
import os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SCRIPTS = os.path.join(ROOT, 'mod', 'r6', 'scripts', 'CrystalPalace')
ARCHIVES = os.path.join(ROOT, 'mod', 'archive', 'pc', 'mod')
WORK = os.path.join(ROOT, 'work')                       # what the tools hand to each other (not in the repository)
PALACE = os.environ.get('CRYSTAL_PALACE') or os.path.join(os.path.dirname(ROOT), 'crystal-palace')
os.makedirs(WORK, exist_ok=True)


def palace(*parts):
    p = os.path.join(PALACE, *parts)
    if not os.path.exists(p):
        raise SystemExit(f"{p} is not there: the multiplayer station's project is needed for this (github.com/Open2077/crystal-palace): set CRYSTAL_PALACE to it")
    return p


def script(name):
    return os.path.join(SCRIPTS, name)


def work(name):
    return os.path.join(WORK, name)
