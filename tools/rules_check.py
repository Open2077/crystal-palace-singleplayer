"""The mod's table rules (Rules.reds) against the multiplayer palace's (crystal_palace_games/shared/rules.lua)."""
from paths import palace, script
import random
from lupa import lua54
from reds2py import load
D = script('')
P = palace('resources', 'crystal_palace_games', 'shared') + '/'
import os, tempfile
part = os.path.join(tempfile.mkdtemp(), 'R.reds')                     # (whole numbers all of it: Python's // is the game's /)
import re
open(part, 'w').write(re.sub(r'//[^\n]*', '', open(D + 'Rules.reds').read()).replace(' / ', ' // '))
import reds2py
reds2py_convert = reds2py.convert
reds2py.convert = lambda t: reds2py_convert(t.replace(' // ', ' @@ ')).replace('@@', '//')
E = load(part); E['ArraySize'] = len; E['ArrayPush'] = lambda a, x: a.append(x)
import builtins
R = E['CPRules']; L = lua54.LuaRuntime(unpack_returned_tuples=True); L.execute(open(P + 'rules.lua', encoding='utf-8').read()); Q = L.eval('CasinoRules')
random.seed(9); RK = 'A23456789TJQK'; SU = 'SHDC'; n = 0
def lua(c): return RK[c % 13] + SU[c // 13]
def T(xs): return L.table_from(xs)
for t in range(20000):
    h = [random.randrange(52) for _ in range(random.randint(2, 7))]
    a, soft = Q.bjTotal(T([lua(c) for c in h])); b = R.Total(h); assert (a, soft) == (b % 100, b >= 100), h
    h3 = h[:3]; assert Q.bacTotal(T([lua(c) for c in h3])) == R.Points(h3), h3; n += 2
for b in range(8):
    for p in range(-1, 10): assert bool(Q.bacBankerDraws(b, None if p < 0 else p)) == R.BankDraws(b, p), (b, p); n += 1
names = ['red', 'black', 'odd', 'even', 'low', 'high', 'dozen1', 'dozen2', 'dozen3', 'column1', 'column2', 'column3']
keys = [str(k) for k in Q.ROU_SPOTS.keys()]
def spot(i):
    if names[i] in keys: return Q.ROU_SPOTS[names[i]]
    alt = [k for k in keys if k.endswith(names[i][-1]) and (k.startswith('d') if i < 9 else k.startswith('c'))]
    return Q.ROU_SPOTS[alt[0]]
for i in range(12):
    for x in range(37): assert (spot(i).pays if spot(i).wins(x) else 0) == R.Wheel(i, x), (names[i], x); n += 1
for t in range(40000):
    point = random.choice([0, 0, 4, 5, 6, 8, 9, 10]); bets = [random.choice([0, 0, 10, 25, 60, 100]) for _ in range(16)]
    if point == 0: bets[2] = 0
    d1, d2 = random.randint(1, 6), random.randint(1, 6)
    b = L.table_from({'pass': bets[0], 'dontpass': bets[1], 'odds': bets[2], 'field': bets[3], 'any7': bets[4], 'anycraps': bets[5],
                      'place': L.table_from({k: v for k, v in zip((4, 5, 6, 8, 9, 10), bets[6:12]) if v}), 'hard': L.table_from({k: v for k, v in zip((4, 6, 8, 10), bets[12:16]) if v})})
    ret, lost, keep, ev, np = Q.crapsSettle(b, point or None, d1, d2)
    m = R.Craps(list(bets), point, d1, d2)
    k = [keep['pass'], keep.dontpass, keep.odds, 0, 0, 0] + [keep.place[x] or 0 for x in (4, 5, 6, 8, 9, 10)] + [keep.hard[x] or 0 for x in (4, 6, 8, 10)]
    assert (ret, k, np or 0) == (m[16], m[:16], m[17]), (bets, point, d1, d2, (ret, k, np), m); n += 1
print('RULES OK: %d comparisons, all the same as the palace\'s' % n)
