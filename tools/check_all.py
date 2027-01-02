"""The checks that need no game. The data: every place aboard, every number whole. And, with the station's own project beside this
repository, the mod's code against the multiplayer version's: the rocket's way, NCART's timetable, the slot machines, the tables."""
import os, re, subprocess, sys, tempfile
from paths import HERE, PALACE, SCRIPTS
bad = 0


def run(name, *args):
    global bad
    p = subprocess.run([sys.executable, os.path.join(HERE, name)] + list(args), capture_output=True, text=True)
    out = (p.stdout + p.stderr).strip().splitlines()
    if args and p.returncode == 0: out = out[:-1]
    print(('PASS  ' if p.returncode == 0 else 'FAIL  ') + ' '.join((name,) + args) + ': ' + (out[-1] if out else ''), flush=True)
    bad += p.returncode != 0


def data():
    global bad
    for f, rx in (('Crowd.reds', r'this\.P\((-?\d+), (-?\d+), (-?[\d.]+), (-?[\d.]+), (-?[\d.]+), (-?[\d.]+)\);'), ('Spots.reds', r'this\.P\((-?\d+), ()(-?[\d.]+), (-?[\d.]+), (-?[\d.]+), (-?[\d.]+), -?\d+\);')):
        t = open(os.path.join(SCRIPTS, f), encoding='utf-8').read()
        rows = re.findall(rx, t); want = t.count('    this.P(')
        off = [r for r in rows if not (float(r[2]) ** 2 + float(r[3]) ** 2 < 640 ** 2 and -120 < float(r[4]) < 460)]
        ok = len(rows) == want and not off
        print(('PASS  ' if ok else 'FAIL  ') + '%s: %d places, all aboard' % (f, len(rows)) + ('' if ok else ' -- %d lines, %s' % (want, off[:3])))
        bad += not ok


def branches():
    """a branch over more than 32 KB of code cannot be compiled, and redscript 1.0.0-preview.22 says nothing and writes half of the mod: long
    tables of numbers belong into functions without a branch (a number in a table takes some 45 bytes)"""
    global bad
    worst = (0, '')
    for f in sorted(os.listdir(SCRIPTS)):
        t = open(os.path.join(SCRIPTS, f), encoding='utf-8').read()
        for m in re.finditer(r'\n  (?:[a-z]+ )*func (\w+)\([^\n]*\{\n(.*?)\n  \}', t, re.S):
            if re.search(r'^\s*(if|while|for|switch) ', m[2], re.M):
                n = len(re.findall(r'(?<=[\[ ])-?\d[\d.]*(?=[,\]])', m[2]))
                worst = max(worst, (n, f + ' ' + m[1]))
    ok = worst[0] < 300
    print(('PASS  ' if ok else 'FAIL  ') + 'no branch over a long table: at most %d numbers (%s)' % worst)
    bad += not ok


data()
branches()
for check in ('flight_check.py', 'ship_check.py', 'traffic_check.py', 'machines_check.py', 'rules_check.py', 'games_check.py score', 'games_check.py twin', 'vanta_check.py'):
    if os.path.isdir(PALACE):
        run(*check.split())
    else:
        print('SKIP  ' + check + ': ' + PALACE + ' is not there')
# the scripts themselves, run outside the game (a few minutes); what stands in the picture at the tables goes to screen_check.py
os.environ['CP_SCENES'] = os.path.join(tempfile.mkdtemp(), 'scenes.jsonl')
for game in ('jack', 'wheel', 'punto', 'dice', 'holdem', 'pool', 'slots', 'screens', 'selftest'): run('games_check.py', game)
run('rest_check.py')
run('walkways_check.py')
run('selftest_check.py')
fonts = os.environ.get('RAJDHANI', os.path.join(HERE, 'fonts'))
if os.path.isfile(os.path.join(fonts, 'r500.ttf')):
    run('screen_check.py')
else:
    print('SKIP  screen_check.py: it needs the typeface Rajdhani as r500.ttf, r600.ttf and r700.ttf in ' + fonts + ' (or where RAJDHANI says)')
print('%d failed' % bad)
sys.exit(bad > 0)
