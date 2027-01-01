"""Where the palace's guests and staff are: People spots for the mod (Crowd.reds), taken from the station's own project files.
Seats: the seat models with their fronts; bars, desks and stalls: behind their counters; floors: standing room tested against the
station's collision boxes."""
from paths import palace, work
import json, math, re, pickle, random, collections, sys
import numpy as np
W = palace('world') + '/'
random.seed(77)
geo = json.load(open(palace('generator', 'seat_geometry.json')))['seats']
# where a sitter's pose is anchored on each seat: on the floor at the seat's front edge (the palace's data/r44_seats.json: measured over the
# 20,795 seats the game's own people sit on). At the models' middles, as before, they sat inside the sofas' backs
ON = json.load(open(palace('generator', 'data', 'r44_seats.json')))
LAY = json.load(open(W + 'crystal_palace.layout.json'))
BELTS = [(*(a + b for a, b in zip(w['a'], LAY['shift'])), w['d'][0], w['d'][1], w['length']) for w in LAY['r44']['walkways']['list']]
geo['base\\environment\\decoration\\furniture\\shops\\cinema\\cinema_seat.mesh'] = {'front': [0.0, 1.0]}
def qrot(q, v):
    x, y, z, w = q; vx, vy, vz = v
    tx, ty, tz = 2 * (y * vz - z * vy), 2 * (z * vx - x * vz), 2 * (x * vy - y * vx)
    return (vx + w * tx + (y * tz - z * ty), vy + w * ty + (z * tx - x * tz), vz + w * tz + (x * ty - y * tx))
def yaw_of(fx, fy): return math.degrees(math.atan2(-fx, fy))
objs, col = [], []
for f in ('crystal_palace', 'crystal_palace_casino', 'crystal_palace_skyport', 'crystal_palace_theater', 'crystal_palace_ncart', 'crystal_palace_xmas'):
    d = json.load(open(W + f + '.ncwe', encoding='utf-8-sig'))['Changes']
    for o in d['Added'].values():
        t = o['Transform']; p, r, s = t['Position'], t['Rotation'], t['Scale']
        objs.append((o['Name'], (o.get('Mesh') or {}).get('Path') or '', (p['X'], p['Y'], p['Z']), (r['X'], r['Y'], r['Z'], r['W']), (s['X'], s['Y'], s['Z'])))
    for c in d['Collisions'].values():
        t = c['Transform']; p, r, s = t['Position'], t['Rotation'], t['Scale']
        for sh in c['Shapes']:
            if sh['Kind'] != 0: continue
            sp, sr, sz = sh['Position'], sh['Rotation'], sh['Size']
            q = (r['X'], r['Y'], r['Z'], r['W'])
            o = qrot(q, (sp['X'] * s['X'], sp['Y'] * s['Y'], sp['Z'] * s['Z']))
            col.append((p['X'] + o[0], p['Y'] + o[1], p['Z'] + o[2], *q, sz['X'] * s['X'], sz['Y'] * s['Y'], sz['Z'] * s['Z']))
C = np.array(col); print(len(objs), 'objects', len(C), 'collision boxes')
# the boxes' axes
qx, qy, qz, qw = C[:, 3], C[:, 4], C[:, 5], C[:, 6]
AX = np.stack([1 - 2 * (qy * qy + qz * qz), 2 * (qx * qy + qz * qw), 2 * (qx * qz - qy * qw)], 1)
AY = np.stack([2 * (qx * qy - qz * qw), 1 - 2 * (qx * qx + qz * qz), 2 * (qy * qz + qx * qw)], 1)
AZ = np.stack([2 * (qx * qz + qy * qw), 2 * (qy * qz - qx * qw), 1 - 2 * (qx * qx + qy * qy)], 1)
H = C[:, 7:10]; RAD = np.linalg.norm(H, axis=1)
def hit(p, pad=0.0):
    d = np.array(p) - C[:, :3]
    near = np.abs(d).max(1) < RAD + 1.0
    d, a, b, c, h = d[near], AX[near], AY[near], AZ[near], H[near]
    return bool(np.any((np.abs((d * a).sum(1)) < h[:, 0] + pad) & (np.abs((d * b).sum(1)) < h[:, 1] + pad) & (np.abs((d * c).sum(1)) < h[:, 2] + (0 if pad else 0))))
def room(x, y, z, rad=0.28):
    """a body can stand here: a floor within 0.25 m under the feet, nothing in the body's way, not on a moving walkway or before its ends"""
    for bx, by, bz, dx, dy, long in BELTS:
        if abs(z - bz) < 3.0 and abs((x - bx) * dy - (y - by) * dx) < 1.9 and -2.5 < (x - bx) * dx + (y - by) * dy < long + 2.5: return False
    if not any(hit((x, y, z - dz)) for dz in (0.04, 0.12, 0.22)): return False
    for h in (0.35, 0.9, 1.5):
        if hit((x, y, z + h), rad): return False
    return True
KINDS = ['BARSTOOL', 'STOOL', 'CHAIR', 'SOFA', 'BENCH', 'STAND', 'BARTENDER', 'GUARD', 'DANCE', 'DESK', 'TABLET', 'TRAY', 'EAT', 'SHOW']
K = {k: i for i, k in enumerate(KINDS)}
CAST = ['GUEST', 'BAR', 'GUARD', 'CLUB', 'STAFF', 'WAITRESS', 'DANCER', 'MEDIC', 'ENGINEER', 'VENDOR']
A = {k: i for i, k in enumerate(CAST)}
spots = []
def add(kind, cast, x, y, z, yaw, why): spots.append((K[kind], A[cast], x, y, z, ((yaw + 180) % 360) - 180, why))
# ---- seats
RULES = [(r'^galleria casino slots stool', .07, 'STOOL', 'GUEST'), (r'^galleria casino table (chair|stool)', .11, 'CHAIR', 'GUEST'), (r'^cinema seat', .07, 'SOFA', 'GUEST'),
         (r'(casino (island|glass) bar|champagne bar|sportsbook|cloud nine bar|opera foyer bar|sky bar|pool bar|snow realm bar) (stool|chair)', .30, 'BARSTOOL', 'GUEST'), (r'refreshment bar stool', .22, 'BARSTOOL', 'GUEST'),
         (r'^(ramen|steakhouse|cafe|food hall) stool', .42, 'EAT', 'GUEST'), (r'lounge chair|cloud nine chair', .35, 'CHAIR', 'GUEST'),
         (r'^(?!PH|SR|room|suite|office|break).*sofa', .33, 'SOFA', 'GUEST'), (r'^lounger|spa lounger|snow realm lounger', .0, 'SOFA', 'GUEST'),
         (r'(promenade bench|Corpo Plaza bench|casino bench|sky deck bench)', .30, 'BENCH', 'GUEST'), (r'^ncart .*bench', .17, 'BENCH', 'GUEST'),
         (r'(security chair|monitoring|staff reception chair|visitor chair)', .8, 'DESK', 'STAFF'), (r'(hotel reception chair|lobby reception chair|checkpoint desk chair)', 1.0, 'DESK', 'STAFF'), (r'^meeting chair', .5, 'CHAIR', 'STAFF')]
stools, counters = [], []
for n, path, p, q, s in objs:
    if path in geo:
        fr = geo[path]['front']; w = qrot(q, (fr[0], fr[1], 0.0)); yaw = yaw_of(w[0], w[1])
        if re.search(r'stool|bar chair', n): stools.append((p, yaw, n))
        for pat, share, kind, cast in RULES:
            if re.search(pat, n):
                if random.random() < share:
                    kk = 'CHAIR' if (kind == 'BARSTOOL' and 'chair' in n) or (kind == 'CHAIR' and 'stool' in n and False) else kind
                    if 'table stool' in n: kk = 'STOOL'
                    o = ON.get(path.split('\\')[-1])
                    if o is None: raise SystemExit('no front edge known for %s (%s)' % (path, n))
                    at_ = list(o['at']); random.shuffle(at_)
                    # a sofa or a bench with room for more often has two people on it
                    for a_ in at_[:2 if len(at_) > 1 and random.random() < .35 else 1]:
                        v = qrot(q, (a_[0] * s[0], a_[1] * s[1], 0.0))
                        add(kk, 'CLUB' if 'cloud nine' in n else cast, p[0] + v[0], p[1] + v[1], p[2], yaw, n)
                break
    if re.search(r'(bar counter|ramen counter|steakhouse counter|cafe counter|cashier counter|cash cage counter|concierge desk|host desk|gun stall \d+ counter|range counter|^reception desk|resort desk|lobby reception desk|hotel reception desk)', n):
        counters.append((n, p, q))
seat_xy = np.array([s[0] for s in stools])
# ---- behind the counters: groups of them, the side without stools, a place every 5 m or so
left = list(range(len(counters))); groups = []
while left:
    g = [left.pop(0)]; k = 0
    while k < len(g):
        a = counters[g[k]]
        for j in left[:]:
            b = counters[j]
            if math.dist(a[1], b[1]) < 3.2 and re.sub(r'\d+', '', a[0]) == re.sub(r'\d+', '', b[0]): g.append(j); left.remove(j)
        k += 1
    groups.append(g)
nb = 0
for g in groups:
    cand = []
    cx = sum(counters[i][1][0] for i in g) / len(g); cy = sum(counters[i][1][1] for i in g) / len(g)
    for i in g:
        n, p, q = counters[i]
        for ang in range(0, 360, 90):
            v = qrot(q, (math.cos(math.radians(ang)), math.sin(math.radians(ang)), 0.0))
            for along in (-1.0, 0.0, 1.0):
                u = qrot(q, (-math.sin(math.radians(ang)), math.cos(math.radians(ang)), 0.0))
                for off in (0.85, 1.0, 1.15):
                    x, y = p[0] + v[0] * off + u[0] * along, p[1] + v[1] * off + u[1] * along
                    near = seat_xy[(np.abs(seat_xy[:, 2] - p[2]) < 1.0)]
                    ds = min((math.hypot(x - a[0], y - a[1]) for a in near), default=9.0)
                    if ds < 1.15 or not room(x, y, p[2] + 0.02): continue
                    # it looks at the counter; best where the most stools are across from it
                    cand.append((min(ds, 3.0) - 0.15 * math.hypot(x - cx, y - cy) * 0.1, x, y, p[2], yaw_of(-v[0], -v[1]), n))
    cand.sort(key=lambda c: -c[0]); took = []
    want = max(1, min(3, len(g) // 5 + 1))
    for c in cand:
        if len(took) >= want: break
        if all(math.hypot(c[1] - t[1], c[2] - t[2]) > 3.2 for t in took): took.append(c)
    for c in took:
        n = c[5]; bar = bool(re.search('bar|ramen|steak|cafe', n)); shop = bool(re.search('gun|range', n))
        add('BARTENDER' if bar else 'TABLET', 'BAR' if bar else ('VENDOR' if shop else 'STAFF'), c[1], c[2], c[3], c[4], 'behind ' + n); nb += 1
print(len(groups), 'counters', nb, 'people behind them')
# ---- standing with a drink behind the bars' stools, in twos
byg = collections.defaultdict(list)
for p, yaw, n in stools:
    if re.search(r'island bar|glass bar|champagne|sky bar|pool bar|refreshment|cloud nine bar|foyer bar|snow realm bar', n): byg[(n, round(p[0] / 9), round(p[1] / 9), round(p[2]))].append((p, yaw))
ns = 0
for key, ss in byg.items():
    p, yaw = random.choice(ss); a = math.radians(yaw); fx, fy = -math.sin(a), math.cos(a)
    for back in (2.0, 2.4, 2.8):
        x, y = p[0] - fx * back, p[1] - fy * back
        x2, y2 = x - fy * 1.0, y + fx * 1.0
        if room(x, y, p[2] + .02, .35) and room(x2, y2, p[2] + .02, .35):
            face = yaw_of(x2 - x, y2 - y)
            add('STAND', 'GUEST', x, y, p[2], face + random.uniform(-12, 12), 'by ' + key[0]); add('STAND', 'GUEST', x2, y2, p[2], face + 180 + random.uniform(-12, 12), 'by ' + key[0]); ns += 2
            if random.random() < .35 and room(x - fx * 1.6, y - fy * 1.6, p[2] + .02, .35): add('TRAY', 'WAITRESS', x - fx * 1.6, y - fy * 1.6, p[2], yaw, 'waitress by ' + key[0])
            break
# ---- the clubs' floors: before the stages, facing them; the dancers on them
def sector_floor(cx, cy, z, towards, n, r0, r1, spread, kind, cast, why):
    k = 0; tries = 0
    while k < n and tries < 400:
        tries += 1
        r = random.uniform(r0, r1); a = math.radians(towards + random.uniform(-spread, spread))
        x, y = cx + r * math.cos(a), cy + r * math.sin(a)
        if room(x, y, z + .02, .32) and all(math.hypot(x - s[2], y - s[3]) > 1.0 or abs(s[4] - z) > 2 for s in spots):
            add(kind, cast, x, y, z, yaw_of(cx - x, cy - y) + random.uniform(-25, 25), why); k += 1
    print(why, k, 'of', n)
from lupa import lua54
L = lua54.LuaRuntime(unpack_returned_tuples=True)
L.execute("CrystalPalace={}"); L.execute(open(palace('resources', 'crystal_palace', 'shared', 'station.lua'), encoding='utf-8').read())
CP = L.eval('CrystalPalace')
def at(x, y, z):
    r = CP.sectorAt(L.table(x=x, y=y, z=z)); s = r[0] if isinstance(r, tuple) else r
    return s.id if s is not None else None
for nm, pat in (('nightclub', r'^stage floor'), ('cloud nine', r'^cloud nine stage floor')):
    st = [o for o in objs if re.search(pat, o[0])]
    print(nm, len(st), [tuple(round(v, 1) for v in o[2]) for o in st[:4]])
# the nightclub's stage: its floor's middle; the room lies towards the ring's middle line
sf = [o[2] for o in objs if re.search(r'^stage floor', o[0])]
if sf:
    sx, sy = sum(p[0] for p in sf) / len(sf), sum(p[1] for p in sf) / len(sf); z = 15042.02
    best = max(range(0, 360, 10), key=lambda a: sum(room(sx + r * math.cos(math.radians(a + d)), sy + r * math.sin(math.radians(a + d)), z) for r in (6, 8, 10, 12, 14) for d in (-20, 0, 20)))
    sector_floor(sx, sy, z, best, 26, 6.0, 15.0, 42, 'DANCE', 'CLUB', 'the nightclub floor')
# guards: at the VIP rooms' doors, the airlocks' gates, the lifts' decks
D = json.load(open(W + 'crystal_palace.layout.json'))['r17']['doors']; ng = 0
for d in D:
    dy = d['y'] + (15500.0 if d['y'] < 5000 else 0.0); dz = d['z'] + (11000.0 if d['z'] < 9000 else 0.0); x0, y0 = d.get('cx', d['x']), (d.get('cy', d['y']) + (15500.0 if d.get('cy', d['y']) < 5000 else 0.0))
    a = math.radians(d['yaw']); nx, ny = -math.sin(a), math.cos(a); tx, ty = math.cos(a), math.sin(a)
    s1, s2 = at(x0 + nx * 2, y0 + ny * 2, dz + 1), at(x0 - nx * 2, y0 - ny * 2, dz + 1)
    ids = {s1, s2}
    if ids & {'VP', 'VH', 'VS', 'CN', 'T2', 'LB', 'U6', 'W2C', 'OH', 'SL', 'MB'} and len(ids) > 1 and None not in ids and not any(str(i).startswith(('PH', 'SR', 'H')) for i in ids):
        inn = s1 in ('VP', 'VH', 'VS', 'CN', 'T2', 'LB', 'U6', 'W2C', 'OH', 'SL', 'MB'); sg = -1 if inn else 1
        for side in (1, -1):
            x, y = x0 + sg * nx * 1.0 + side * tx * (d['w'] / 2 + .75), y0 + sg * ny * 1.0 + side * ty * (d['w'] / 2 + .75)
            if room(x, y, dz + .02, .3): add('GUARD', 'GUARD', x, y, dz, yaw_of(sg * nx, sg * ny), 'guard at %s|%s' % (s1, s2)); ng += 1
print('guards', ng)
# people about the halls: looking out, talking in twos: standing room by the benches and lounges
halls = [o for o in objs if re.search(r'(promenade bench|Corpo Plaza bench|lounge sofa)$', o[0]) and not re.match(r'^(PH|SR|room|suite|office|break)', o[0])]
random.shuffle(halls); nh = 0
for n, path, p, q, s in halls:
    if nh > 150: break
    if path not in geo: continue
    fr = geo[path]['front']; w = qrot(q, (fr[0], fr[1], 0.0))
    for dist in (3.2, 3.8, 4.4):
        x, y = p[0] + w[0] * dist, p[1] + w[1] * dist; x2, y2 = x - w[1] * 1.05, y + w[0] * 1.05
        if room(x, y, p[2] + .02, .4) and room(x2, y2, p[2] + .02, .4) and all(math.hypot(x - t[2], y - t[3]) > 3 or abs(t[4] - p[2]) > 2 for t in spots):
            face = yaw_of(x2 - x, y2 - y)
            add('STAND', 'GUEST', x, y, p[2], face + random.uniform(-15, 15), 'talking near ' + n); add('STAND', 'GUEST', x2, y2, p[2], face + 180 + random.uniform(-15, 15), 'talking near ' + n); nh += 2
            break
print('talking', nh)
cnt = collections.Counter(KINDS[s[0]] for s in spots); print(len(spots), dict(cnt)); print(collections.Counter(at(s[2], s[3], s[4] + 1) for s in spots).most_common(60))
pickle.dump(spots, open(work('spots.pkl'), 'wb'))
