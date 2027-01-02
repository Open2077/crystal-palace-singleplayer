"""Writes Rims.reds: what lies before each seat of the casino's tables to play with -- the plates on the rim, the seven chips on the felt -- the
eye that sees all of it, and the slot machines' reels: the multiplayer palace's own places (crystal_palace_games/shared/rails.lua)."""
from paths import palace, script
from lupa import LuaRuntime
G = palace('resources', 'crystal_palace_games', 'shared') + '/'
L = LuaRuntime(unpack_returned_tuples=True)
for n in ('tables.lua', 'rails.lua'): L.execute(open(G + n, encoding='utf-8').read())
R = L.globals().CasinoRails
V = lambda t: [t[i] for i in range(1, len(t) + 1)]
def f(v):
    s = ('%.4f' % v).rstrip('0'); s = s + '0' if s.endswith('.') else s
    return '0.0' if s == '-0.0' else s
KIND = ['bj_a', 'bj_b', 'roulette', 'baccarat', 'craps', 'poker', 'pool', 'slots']
o = ["// Crystal Palace -- what lies before each seat of the casino's tables to play with (each table's own frame, metres and degrees): the",
     "// multiplayer palace's own places. Written by tools/rims.py from its crystal_palace_games/shared/rails.lua; change it there.", "module CrystalPalace", "",
     "public class CPRims extends IScriptable {",
     "  /// of a kind of table (Felts.reds; 7 a slot machine): how many plates, how many chips; then for each seat the plates' x y z yaw pitch,",
     "  /// the chips' x y z (1 to 5,000), the eye's x y z, and what it looks at", "  public final static func Of(kind: Int32) -> array<Float> {", "    switch kind {"]
o += ["      case %d: return CPRims.K%d();" % (k, k) for k in range(len(KIND))] + ["    }", "    return CPRims.K0();", "  }", ""]
for k, n in enumerate(KIND):
    seats = V(R.kinds[n]); np, nc = len(seats[0].plates), len(seats[0].chips); rows = []
    for s in seats:
        assert len(s.plates) == np and len(s.chips) == nc
        for p in V(s.plates): p = V(p); rows += p + [0.0] * (5 - len(p))
        for p in V(s.chips): rows += V(p)
        rows += V(s.eye) + V(s.look)
    v = [f(x) for x in [np, nc] + rows]
    o += ["  // %s: %d seats" % (n, len(seats)), "  private final static func K%d() -> array<Float> = [" % k, '    ' + ',\n    '.join(', '.join(v[i:i + 14]) for i in range(0, len(v), 14)) + ']', ""]
fov = R.fov; o += ["  /// the eye's angle (the picture's height)", "  public final static func Fov(kind: Int32) -> Float {"]
o += ["    if kind == %d { return %s; }" % (k, f(fov[n])) for k, n in enumerate(KIND) if fov[n]] + ["    return %s;" % f(fov.default), "  }", ""]
r = R.reels; x3, x5 = V(r.x[3]), V(r.x[5])
o += ["  /// the slot machines: the drums' axis y z, a symbol's piece of a drum in degrees, the glass over the strip for the numbers: its front y, z, height;",
      "  /// the eye for what pays: y z, what it looks at y z, its angle; then the reels' middles of a three-reel machine (0.0 twice) and of a five-reel one",
      "  public final static func Drums() -> array<Float> = [%s]" % ', '.join(f(v) for v in V(r.axis) + [r.step, r.front] + V(r.strip) + [r.pays.eye[2], r.pays.eye[3], r.pays.look[2], r.pays.look[3], r.pays.fov] + x3 + [0.0, 0.0] + x5), "}"]
open(script('Rims.reds'), 'w').write('\n'.join(o) + '\n')
print('rims written:', ', '.join('%s %d' % (n, len(V(R.kinds[n]))) for n in KIND))
