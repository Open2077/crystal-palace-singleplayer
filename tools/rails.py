"""NCART's four loops for the mod (Rails.reds): the way its cars run (the palace's own smoothed way, a point every 4 m or so), the stops
along them. Checks the mod's way of putting a car on it against the palace's (shared/ncart.lua)."""
from paths import palace, script
import math, sys
from lupa import lua54
R = palace('resources', 'crystal_palace', 'shared') + '/'
L = lua54.LuaRuntime(unpack_returned_tuples=True)
L.execute("CrystalPalace = {}"); L.execute(open(R + 'station.lua', encoding='utf-8').read()); L.execute(open(R + 'ncart.lua', encoding='utf-8').read())
CP = L.eval('CrystalPalace'); NC = CP.ncart; LL = CP.layout
def fl(v, n=3): s = ('%.*f' % (n, v)).rstrip('0').rstrip('.'); return '0.0' if s in ('-0', '0', '') else (s if '.' in s else s + '.0')
order = ['PL', 'RL', 'RS', 'PH']; NAME = dict(PL='Palace Line', RL='Ring Line', RS='Resort Line', PH='Penthouse Line')
lines = []
for k in (1, 2):                                          # the platforms' tracks (A), then those across from them (B)
    for id in order:
        ln = NC.lines[id]; w = NC.trackOf(ln, k)[0].way; n = round(w.L / 4.0)
        lines.append((id, w.L, ln.z, [NC.wayAt(w, w.L * i / n)[:2] for i in range(n)]))
def P(k, u):
    _, Lk, _, pts = lines[k]; n = len(pts); f = (u % Lk) / Lk * n; i = int(math.floor(f)); t = f - i
    a, b, c, d = pts[(i - 1) % n], pts[i % n], pts[(i + 1) % n], pts[(i + 2) % n]
    return tuple(0.5 * ((2 * b[j]) + (-a[j] + c[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (-a[j] + 3 * b[j] - 3 * c[j] + d[j]) * t ** 3) for j in (0, 1))
worst = [0, 0]
for k, (id, Lk, z, pts) in enumerate(lines):
    s = 0.0
    while s < Lk:
        for u in (0, 1):
            m = s + (0.5 - u) * NC.pitch
            a, b = P(k, m - 6.5), P(k, m + 6.5); x, y = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2; h = math.atan2(b[1] - a[1], b[0] - a[0])
            px, py = x + math.cos(h) * NC.pivotOff, y + math.sin(h) * NC.pivotOff
            q = NC.unitAt(id, s, u, 1 + k // 4)
            worst[0] = max(worst[0], math.hypot(px - q[3], py - q[4])); worst[1] = max(worst[1], abs(((math.degrees(h) - 90 - q[5] + 180) % 360) - 180))
        s += 1.7
print('points', [len(l[3]) for l in lines], 'a car at most %.2f mm and %.4f degrees off the palace\'s' % (worst[0] * 1000, worst[1]), 'pitch %.3f pivot %.4f' % (NC.pitch, NC.pivotOff))
assert worst[0] < 0.004 and worst[1] < 0.02
W = ['''// Crystal Palace -- NCART's four loops: the way its cars run (a point every four metres), the stops along them, the halls over the
// platforms. Written by tools/rails.py from the palace's own data; change it there.
module CrystalPalace

public struct CPStation {
  public let line: Int32;
  public let s: Float;          // metres along the line's loop, and along the track across from the platform
  public let sB: Float;
  public let hallX: Float;      // the hall over the platform
  public let hallY: Float;
  public let hallZ: Float;
  public let hallYaw: Float;
  public let ox: Float;         // the platform's own frame: its middle on the track's edge, along it (u), away from the track (n)
  public let oy: Float;
  public let ux: Float;
  public let uy: Float;
  public let nx: Float;
  public let ny: Float;
  public let z: Float;          // the platform's floor
  public let mirror: Float;     // its doorways: 1 as they are on the Palace and Penthouse lines, -1 the other way round
}

public class CPRails extends IScriptable {
  public let x: array<Float>;
  public let y: array<Float>;
  public let first: array<Int32>;     // a line's first point, how many, how long it is, how high its cars run
  public let count: array<Int32>;
  public let length: array<Float>;
  public let height: array<Float>;
  public let stations: array<CPStation>;
  public let floors: array<Float>;    // places to stand near the cars (x y z); where each line's begin
  public let floorFirst: array<Int32>;

  public final static func Get() -> ref<CPRails> {
    return CPSystem.Get().RailsData();
  }

  private final func R(x: Float, y: Float) {
    ArrayPush(this.x, x - 15000.0);
    ArrayPush(this.y, y + 10500.0);
  }

  private final func S(line: Int32, s: Float, sB: Float, x: Float, y: Float, z: Float, yaw: Float, ox: Float, oy: Float, ux: Float, uy: Float, nx: Float, ny: Float, pz: Float, mirror: Float) {
    let q: CPStation;
    q.line = line;
    q.s = s;
    q.sB = sB;
    q.ox = ox;
    q.oy = oy;
    q.ux = ux;
    q.uy = uy;
    q.nx = nx;
    q.ny = ny;
    q.z = pz;
    q.mirror = mirror;
    q.hallX = x;
    q.hallY = y;
    q.hallZ = z;
    q.hallYaw = yaw;
    ArrayPush(this.stations, q);
  }

  private final func Line(points: Int32, length: Float, height: Float) {
    ArrayPush(this.first, ArraySize(this.x));
    ArrayPush(this.count, points);
    ArrayPush(this.length, length);
    ArrayPush(this.height, height);
  }

  /// the way at u metres round a line's loop
  public final func At(line: Int32, u: Float) -> Vector4 {
    let long = this.length[line];
    let n = this.count[line];
    let o = this.first[line];
    let v = u - long * Cast<Float>(FloorF(u / long));
    let f = v / long * Cast<Float>(n);
    let i = Min(FloorF(f), n - 1);
    let t = f - Cast<Float>(i);
    let a = o + (i + n - 1) % n;
    let b = o + i;
    let c = o + (i + 1) % n;
    let d = o + (i + 2) % n;
    return CPGeo.V(CPRails.Curve(this.x[a], this.x[b], this.x[c], this.x[d], t), CPRails.Curve(this.y[a], this.y[b], this.y[c], this.y[d], t), this.height[line], 1.0);
  }

  private final static func Curve(a: Float, b: Float, c: Float, d: Float, t: Float) -> Float {
    return 0.5 * (2.0 * b + (c - a) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t * t + (3.0 * b - a - 3.0 * c + d) * t * t * t);
  }
''']
k = 0
for LN, (id, Lk, z, pts) in enumerate(lines):
    for i in range(0, len(pts), 120):
        W.append('  private final func Fill%d() {' % k); k += 1
        if i == 0: W.append('    this.Line(%d, %s, %s);   // %s' % (len(pts), fl(Lk), fl(z), NAME[id] + (', across' if LN >= 4 else '')))
        for x, y in pts[i:i + 120]: W.append('    this.R(%s, %s);' % (fl(x + 15000), fl(y - 10500)))
        W.append('  }\n')
W.append('  public final func Fill() {\n    ArrayClear(this.x);\n    ArrayClear(this.y);\n    ArrayClear(this.first);\n    ArrayClear(this.count);\n    ArrayClear(this.length);\n    ArrayClear(this.height);\n    ArrayClear(this.stations);')
for i in range(k): W.append('    this.Fill%d();' % i)
for i in range(1, 25):
    s = LL.ncart.stations['NC%d' % i]; d = s.door
    f, ps = s.frame, s.psd; ds = [round(v, 3) for v in ps.doors.values()]
    m = 1.0 if ds == [-18.101, -11.681, 3.146, 9.566] else -1.0
    assert ds == ([-18.101, -11.681, 3.146, 9.566] if m > 0 else [-9.566, -3.146, 11.681, 18.101]) and (ps.t, ps.h, ps.w) == (2.95, 2.05, 2.6)
    W.append('    this.S(%d, %s);   // %s' % (order.index(s.line), ', '.join(fl(v) for v in (s.s, s.sB, d.x, d.y, d.z, d.heading, f.o[1], f.o[2], f.u[1], f.u[2], f.n[1], f.n[2], ps.z, m)), s.name))
W.append('    this.Floors();\n  }\n')
# ---------------------------------------------------------------- where V's body goes along (Train.reds): for every 25 m of a line a place to stand near its cars,
# from the station's walking map (palace/world/walkmap), and never more than 27 m from one to the next: in the game a step of 28 m goes by unseen, one of 75 m
# brings up its loading screen (2 January 2027)
import sys, numpy as np
sys.path[:0] = [palace('tests')]
import walkmap_test
M = walkmap_test.Map(palace('world', 'walkmap', 'tiles.npz')); P = np.asarray(M.pieces()[0]); many = np.bincount(P); T = M.p[many[P] >= 40]
# (points of the floors: every triangle's middle, and of the big ones more of them, a few metres apart)
C = [T.mean(1)]; big = np.linalg.norm(T - T.mean(1)[:, None], axis=2).max(1)
for a, b, c in ((.6, .2, .2), (.2, .6, .2), (.2, .2, .6)): C.append((T[big > 4] * np.array([a, b, c])[None, :, None]).sum(1))
for a, b, c in ((.8, .1, .1), (.1, .8, .1), (.1, .1, .8), (.45, .45, .1), (.45, .1, .45), (.1, .45, .45)): C.append((T[big > 9] * np.array([a, b, c])[None, :, None]).sum(1))
C = np.concatenate(C); far = step = 0.0
def along(at):
    """a place to stand by each of these places of the cars (a ring), near them, and above all never far from the one before"""
    near = []
    for q in at:
        d = np.linalg.norm(C - q, axis=1); k = np.argsort(d)[:4000]; k = k[d[k] < max(30.0, d[k[0]] + 6.0)]
        # of those that lie close together one is enough
        seen, keep = set(), []
        for x in k:
            c = tuple((C[x] // 3.0).astype(int))
            if c not in seen: seen.add(c); keep.append(x)
        near.append((C[keep], d[keep]))
    best = None
    for s0 in np.argsort(near[0][1])[:10]:
        cost = np.full(len(near[0][1]), 1e18); cost[s0] = near[0][1][s0]; back = []
        for i in list(range(1, len(at))) + [0]:
            hop = np.linalg.norm(near[i][0][:, None] - near[i - 1][0][None], axis=2); all_ = cost[None] + 60.0 * np.maximum(0.0, hop - 26.0) ** 2; b = all_.argmin(1); back.append(b); cost = all_[np.arange(len(b)), b] + near[i][1]
        if best is None or cost[s0] < best[0]:
            way = [s0]
            for b in reversed(back): way.append(int(b[way[-1]]))
            best = (cost[s0], way[::-1][:-1])
    return [near[i][0][k] for i, k in enumerate(best[1])], max(near[i][1][k] for i, k in enumerate(best[1]))
W.append('  /// a place to stand near the cars, every so many metres of a line: x y z\n  private final func F(x: Float, y: Float, z: Float) {\n    ArrayPush(this.floors, x - 15000.0);\n    ArrayPush(this.floors, y + 10500.0);\n    ArrayPush(this.floors, z + 15000.0);\n  }\n')
for LN, (id, Lk, z, pts) in enumerate(lines):
    n = round(Lk / 25); at = []
    for i in range(n): f = i / n * len(pts); a, b, t = pts[int(f) % len(pts)], pts[(int(f) + 1) % len(pts)], f % 1; at.append(np.array([a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, z]))
    Q, d = along(at); far = max(far, d)
    step = max(step, max(float(np.linalg.norm(Q[i] - Q[i - 1])) for i in range(n)))
    W.append('  private final func Floors%d() {   // %s%s' % (LN, NAME[id], ', across' if LN >= 4 else '')); W += ['    this.F(%s, %s, %s);' % (fl(x + 15000), fl(y - 10500), fl(h - 15000)) for x, y, h in Q]; W.append('  }\n')
W.append('  private final func Floors() {\n    ArrayClear(this.floors);\n    ArrayClear(this.floorFirst);'); W += ['    ArrayPush(this.floorFirst, ArraySize(this.floors) / 3);\n    this.Floors%d();' % i for i in range(len(lines))]
W.append('    ArrayPush(this.floorFirst, ArraySize(this.floors) / 3);\n  }\n')
W.append('''  /// the place to stand nearest to s metres along a line; its number, and where it is
  public final func FloorBy(line: Int32, s: Float) -> Int32 {
    let n = this.floorFirst[line + 1] - this.floorFirst[line];
    let u = s / this.length[line];
    return this.floorFirst[line] + RoundF((u - Cast<Float>(FloorF(u))) * Cast<Float>(n)) % n;
  }

  public final func FloorAt(i: Int32) -> Vector4 = CPGeo.V(this.floors[i * 3], this.floors[i * 3 + 1], this.floors[i * 3 + 2] + 0.08, 1.0)
}''')
print('the body goes along on floors at most %.1f m from the cars, at most %.1f m from one to the next' % (far, step))
open(script('Rails.reds'), 'w').write('\n'.join(W) + '\n')
print('longest way between two stops of a line, the shorter way round:', max(min(d, Lk - d) for id, Lk, z, p in lines[:4] for a in range(1, 25) for b in range(1, 25) if LL.ncart.stations['NC%d' % a].line == id == LL.ncart.stations['NC%d' % b].line for d in [(LL.ncart.stations['NC%d' % b].s - LL.ncart.stations['NC%d' % a].s) % Lk]))
