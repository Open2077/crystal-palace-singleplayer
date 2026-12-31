"""Sphagnum moss in the Sky Port: a bed along the foot of the windows in every bay between two columns that has the room (the docks,
the snack stand and the map stay clear). One table for both palaces: MossData.reds for the single player's, shared/moss.lua for the
multiplayer's. The moss, the ferns and the kerb are the game's own models."""
from paths import script, work
import json, math, os, random, sys
OUT = script('')
LUA = work('moss.lua')
BAYS = [(4.4, 19.7), (42.5, 55.7), (58.4, 73.7), (94.4, 109.7), (112.4, 127.7), (130.4, 145.6), (162.5, 181.7), (184.4, 199.7), (202.4, 217.7), (238.4, 253.7), (292.4, 307.7), (310.4, 325.7), (328.4, 343.7), (346.4, 361.7)]
CX, CY, Z = -15000.0, 10500.0, 15416.0
M = ['base\\environment\\vegetation\\furniture\\moss\\moss_bottom_plane.mesh', 'base\\environment\\vegetation\\furniture\\moss\\moss_pieces_a.mesh', 'base\\environment\\vegetation\\furniture\\moss\\moss_pieces_b.mesh',
     'base\\environment\\architecture\\common\\int\\int_mlt_jp_arasaka_a\\int_mlt_jp_arasaka_a_wall_a_l600.mesh', 'base\\environment\\vegetation\\jungle\\fern_grass\\fern_grass_a.mesh', 'base\\environment\\vegetation\\jungle\\fern_grass\\fern_grass_b.mesh']
BOX = [((-0.862, -0.010, -0.862), (0.862, 0.052, 0.862)), ((-0.665, 0.012, -0.745), (0.608, 0.151, 0.850)), ((-0.775, 0.0, -0.689), (0.590, 0.135, 0.558)), ((-6.001, 0, 0), (0, 0.202, 4.001)), ((-0.411, -0.188, 0), (0.262, 0.343, 0.245)), ((-0.286, -0.382, 0), (0.425, 0.391, 0.319))]
random.seed(77); items = []
def wrap(a): return (a + 180.0) % 360.0 - 180.0
def put(b, m, r, th, z, yaw, pitch, sx, sy, sz, along=0.0):
    t = math.radians(th); items.append((b, m, CX + r * math.cos(t) - along * math.sin(t), CY + r * math.sin(t) + along * math.cos(t), Z + z, wrap(yaw), pitch, sx, sy, sz))
for b, (a0, a1) in enumerate(BAYS):
    a0 += 0.35; a1 -= 0.35; arc = math.radians(a1 - a0) * 32.47; n = max(3, round(arc / 1.75)); d = (a1 - a0) / n; L = 2 * 32.47 * math.sin(math.radians(d / 2))
    for i in range(n): put(b, 0, 32.475, a0 + (i + 0.5) * d, 0.012 + 0.004 * (i % 2), a0 + (i + 0.5) * d + 90, 90, L * 1.03 / 1.724, 1.0, 0.505)      # the bed
    k = (n + 1) // 2; dk = (a1 - a0) / k; Lk = 2 * 32.06 * math.sin(math.radians(dk / 2))
    for i in range(k): put(b, 3, 32.075, a0 + (i + 0.5) * dk, 0.0, a0 + (i + 0.5) * dk + 90, 0, Lk * 1.002 / 6.001, 0.30, 0.15 / 4.001, Lk / 2)                       # its kerb
    c = max(5, round(arc / 1.25)); dc = (a1 - a0) / c                                                                                                              # the cushions
    for i in range(c):
        m = 1 + (i + b) % 2; th = a0 + (i + 0.5) * dc; turn = random.random() < 0.5; s = 0.505 if m == 1 else 0.640; mid = (0.052 if m == 1 else -0.066) * s
        high = random.uniform(1.7, 2.6); put(b, m, 32.475 + (mid if turn else -mid), th, 0.030, th + 90 + (180 if turn else 0), 90 if not turn else 90, random.uniform(0.86, 1.02), high, s)
    for i in range(2):                                                                                                                                             # a fern or two
        th = a0 + (0.22 + 0.55 * i + random.uniform(-0.06, 0.06)) * (a1 - a0); put(b, 4 + (i + b) % 2, 32.50, th, 0.09, random.uniform(-180, 180), 0, *([random.uniform(0.85, 1.05)] * 3))
# ---- nothing over the walkway, nothing in the wall
def world(it, v):
    b, m, x, y, z, yaw, pitch, sx, sy, sz = it; a, p = math.radians(yaw), math.radians(pitch); v = (v[0] * sx, v[1] * sy, v[2] * sz)
    w = (v[0], v[1] * math.cos(p) - v[2] * math.sin(p), v[1] * math.sin(p) + v[2] * math.cos(p)); return x + w[0] * math.cos(a) - w[1] * math.sin(a), y + w[0] * math.sin(a) + w[1] * math.cos(a), z + w[2]
lo, hi, top = 99, 0, 0
for it in items:
    mn, mx = BOX[it[1]]
    for i in range(5):
        for j in range(3):
            for k in range(5):
                q = world(it, tuple(mn[d] + (mx[d] - mn[d]) * (i / 4, j / 2, k / 4)[d] for d in range(3))); r = math.hypot(q[0] - CX, q[1] - CY); lo, hi, top = min(lo, r), max(hi, r), max(top, q[2] - Z)
                th = math.degrees(math.atan2(q[1] - CY, q[0] - CX)) % 360; a0, a1 = BAYS[it[0]]
                assert any(a0 - 0.6 < th + e < a1 + 0.6 for e in (0, 360)), (it, th)
print(len(items), 'pieces in', len(BAYS), 'beds; from %.2f to %.2f m off the axis, %.2f m high at most' % (lo, hi, top)); assert lo > 31.88 and hi < 33.10 and top < 0.50
f = lambda v, n=3: (lambda s: '0.0' if s == '-0.0' else s)((lambda s: s + '0' if s.endswith('.') else s)(('%.*f' % (n, v)).rstrip('0')))
if len(sys.argv) < 2 or 'reds' in sys.argv[1]:
    o = ["// Crystal Palace -- sphagnum moss in the Sky Port: a bed with its kerb along the foot of the windows in %d bays, %d pieces of the game's own" % (len(BAYS), len(items)), "// moss, ferns and wall. Written by tools/moss.py (the multiplayer palace has the same table); change it there.", "module CrystalPalace", "",
         "public struct CPMossPiece {", "  public let bed: Int32;", "  public let model: Int32;", "  public let x: Float;", "  public let y: Float;", "  public let z: Float;", "  public let yaw: Float;", "  public let flat: Bool;        // laid down on its back", "  public let sx: Float;", "  public let sy: Float;", "  public let sz: Float;", "}", "",
         "public class CPMossPieces extends IScriptable {", "  public let all: array<CPMossPiece>;", "", "  public final static func Beds() -> Int32 = %d" % len(BAYS), "", "  public final static func Model(i: Int32) -> ResRef {", "    switch i {"] + ['      case %d: return r"%s";' % (i, p.replace('\\', '\\\\')) for i, p in enumerate(M) if i] + ["    }", '    return r"%s";' % M[0].replace('\\', '\\\\'), "  }", "",
         "  private final func P(bed: Int32, model: Int32, x: Float, y: Float, z: Float, yaw: Float, flat: Bool, sx: Float, sy: Float, sz: Float) {", "    let p: CPMossPiece;", "    p.bed = bed;", "    p.model = model;", "    p.x = x - 15000.0;", "    p.y = y + 10500.0;", "    p.z = z + 15416.0;", "    p.yaw = yaw;", "    p.flat = flat;", "    p.sx = sx;", "    p.sy = sy;", "    p.sz = sz;", "    ArrayPush(this.all, p);", "  }", ""]
    ch = [items[i:i + 60] for i in range(0, len(items), 60)]
    for k, c in enumerate(ch): o += ["  private final func Fill%d() {" % k] + ["    this.P(%d, %d, %s, %s, %s, %s, %s, %s, %s, %s);" % (i[0], i[1], f(i[2] - CX), f(i[3] - CY), f(i[4] - Z), f(i[5], 2), 'true' if i[6] else 'false', f(i[7]), f(i[8]), f(i[9], 4)) for i in c] + ["  }", ""]
    o += ["  public final func Fill() {"] + ["    this.Fill%d();" % k for k in range(len(ch))] + ["  }", "}", ""]
    open(OUT + '/MossData.reds', 'w').write('\n'.join(o))
if len(sys.argv) < 2 or 'lua' in sys.argv[1]:
    o = ["-- Crystal Palace: sphagnum moss in the Sky Port (r43). A bed with its kerb along the foot of the windows in every bay between two", "-- columns that has the room; the docks, the snack stand and the map stay clear. Pieces of the game's own moss, ferns and wall:", "-- { bed, model, x, y, z, yaw, pitch, sx, sy, sz }. Generated by generator/build43_moss.py (the single-player palace has the same table).", "CrystalPalace = CrystalPalace or {}", "CrystalPalace.moss = {", "    beds = %d," % len(BAYS), "    models = {"] + ['        "%s",' % p.replace('\\', '\\\\') for p in M] + ["    },", "    pieces = {"]
    o += ["        { %d, %d, %.3f, %.3f, %.3f, %.2f, %d, %.3f, %.3f, %.4f }," % ((i[0] + 1, i[1] + 1) + tuple(i[2:])) for i in items] + ["    },", "}", ""]
    open(LUA, 'w').write('\n'.join(o))
json.dump(items, open(work('moss.json'), 'w'))
