"""The palace's things to do (Spots.reds), taken from the station's own project files and the palace's data: bars and food stalls, gun
stalls, beds, slot machines, saunas, treatment beds, NCART's platforms, the rocket's dock."""
from paths import palace, work
import json, math, re, sys, collections
from lupa import lua54
P = palace() + '/'
W = P + 'world/'
L = lua54.LuaRuntime(unpack_returned_tuples=True)
L.execute("CrystalPalace={}"); L.execute(open(P + 'resources/crystal_palace/shared/station.lua', encoding='utf-8').read())
LL = L.eval('CrystalPalace').layout
objs = []
for f in ('crystal_palace', 'crystal_palace_casino', 'crystal_palace_skyport', 'crystal_palace_theater', 'crystal_palace_ncart', 'crystal_palace_xmas'):
    for o in json.load(open(W + f + '.ncwe', encoding='utf-8-sig'))['Changes']['Added'].values():
        t = o['Transform']; p, r = t['Position'], t['Rotation']
        objs.append((o['Name'], (p['X'], p['Y'], p['Z']), (r['X'], r['Y'], r['Z'], r['W'])))
KIND = dict(SEAT=23, STOOL=24, MAP=16, AIRLOCK=17, BRENDAN=18, BLACKJACK=19, ROULETTE=20, BACCARAT=21, CRAPS=22, DESK=1, BAR=2, RAMEN=3, STEAK=4, CAFE=5, SUSHI=6, TACOS=7, NOODLES=8, GUNS=9, BED=10, SLOT=11, SPA=12, MED=13, NCART=14, DOCK=15)
out = []                                     # kind, x, y, z, reach, which
def add(k, x, y, z, r, w=0): out.append((KIND[k], x, y, z, r, w))
def thin(rx, k, apart, reach, dz=0.0):
    """the pieces of a counter, one spot every so far"""
    took = []
    for n, p, q in objs:
        if re.search(rx, n) and all(math.dist(p, t) > apart for t in took): took.append(p)
    for p in took: add(k, p[0], p[1], p[2] + dz, reach)
    print(k, rx, len(took))
thin(r'(casino (island|glass) bar counter|champagne bar counter|sportsbook bar counter|cloud nine bar counter|opera foyer bar counter|pool bar counter|refreshment bar counter)$', 'BAR', 1.9, 2.3)
thin(r'^(sky bar|sky lounge bar|club bar|garden bar|snow realm bar)$', 'BAR', 1.9, 2.4)
for v in LL.food.venues.values(): add({'sushi': 'SUSHI', 'ramen': 'RAMEN', 'tacos': 'TACOS', 'steakhouse': 'STEAK', 'noodles': 'NOODLES', 'cafe': 'CAFE'}[v.id], v.x, v.y, v.z, 3.0)
thin(r'^gun stall \d+ counter$', 'GUNS', 1.5, 2.6)
thin(r'^range counter$', 'GUNS', 6.0, 2.4)
thin(r'^(room bed|suite bed|PH\d+ (master|bedroom) bed|SR\d+ (master|bedroom) bed|cabin bed)$', 'BED', 1.2, 2.2)
thin(r'^(sauna bench|spa lounger)$', 'SPA', 2.0, 1.9)
thin(r'^medbay (treatment|patient) bed$', 'MED', 1.0, 1.9)
src = open(P + 'resources/crystal_palace_games/shared/slots_data.lua').read()
ns = 0
for m in re.finditer(r'\{ "(S\d+)", ([-\d.]+), ([-\d.]+), ([-\d.]+), ([-\d.]+), ([-\d.]+), ([-\d.]+), ([-\d.]+), "(\w+)"', src):
    theme = {'neon': 0, 'crystal': 1, 'combat': 2, 'jackpot': 3}[m[9]]
    add('SLOT', float(m[6]), float(m[7]), float(m[4]), 0.95, theme + 4 * (round(float(m[5]) * 10) % 3600)); ns += 1          # (the stool; which game, and the way the machine faces)
print('SLOT', ns)
order = ['NC%d' % i for i in range(1, 25)]; st = []
for k in order:
    s = LL.ncart.stations[k]
    if s: st.append((k, s.line, s.name, s.arrive.x, s.arrive.y, s.arrive.z, s.arrive.heading, s.sector))
print('NCART', len(st), [(a[0], a[1], a[2]) for a in st])
for i, s in enumerate(st): add('NCART', s[3], s[4], s[5], 14.0, i)
add('DOCK', -14995.2, 10439.7, 15416.05, 2.4)
for b in LL.maps.boards.values(): add('MAP', b.x, b.y, b.z, 2.2)
print('MAP', len(list(LL.maps.boards.keys())))
for b in LL.brendans.values(): add('BRENDAN', b.x, b.y, b.z, 2.3)
gates = []
for i, d in LL.skyport.docks.items():
    door = [x for x in LL.doors.values() if x.id == d.gate][0]
    add('AIRLOCK', door.x, door.y, door.z, 4.0, i - 1)
    for g in d.gates.values(): gates.append((g.x, g.y, g.z, g.yaw))
print('checkpoints', len(gates))
L.execute(open(P + 'resources/crystal_palace_games/shared/tables.lua', encoding='utf-8').read())
nt = 0
for t in L.eval('CasinoData').tables.values():
    k = {'blackjack': 'BLACKJACK', 'roulette': 'ROULETTE', 'baccarat': 'BACCARAT', 'craps': 'CRAPS'}.get(t.game)
    if k: add(k, t.x, t.y, t.z, {'ROULETTE': 2.6, 'CRAPS': 3.0}.get(k, 2.4)); nt += 1
print('TABLES', nt)
# to sit on, as on the multiplayer station (its server/seats.lua): every bench two places, the Food Hall's stools, the studio's chairs,
# each at its seat's front edge; which: the way the sitter faces, in tenths of a degree. (The sofas and armchairs: couches.py)
STOOL_FRONT, ARMCHAIR_FRONT = 0.174, 0.317
nb = 0
for b in LL.benches.list.values():
    x, y, z, yaw = list(b.values())[:4]; a = math.radians(yaw); c, s_ = math.cos(a), math.sin(a); depth = LL.benches.depth
    for off in LL.benches.seats.values():
        add('SEAT', x + off * c - depth * s_, y + off * s_ + depth * c, z, 1.5, round(yaw * 10) % 3600); nb += 1
for st_ in LL.food.stools.values():
    x, y, z, yaw = list(st_.values())[:4]; a = math.radians(yaw); add('STOOL', x - math.sin(a) * STOOL_FRONT, y + math.cos(a) * STOOL_FRONT, z, 1.4, round(yaw * 10) % 3600); nb += 1
SU = LL.studio; a0 = math.radians(SU.yaw); c0, s0 = math.cos(a0), math.sin(a0)
for ch in SU.chairs.values():
    cx, cy, cy_ = list(ch.values())[:3]; hd = (SU.yaw + cy_) % 360.0; a = math.radians(hd)
    add('SEAT', SU.x + c0 * cx - s0 * cy - math.sin(a) * ARMCHAIR_FRONT, SU.y + s0 * cx + c0 * cy + math.cos(a) * ARMCHAIR_FRONT, SU.floor, 1.5, round(hd * 10) % 3600); nb += 1
print('SEATS', nb)
import pickle; pickle.dump((out, st, gates), open(work('places.pkl'), 'wb'))
print(collections.Counter(o[0] for o in out), len(out))
