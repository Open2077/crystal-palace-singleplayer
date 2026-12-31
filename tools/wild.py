"""The Terrarium's animals and the Christmas train for the mod (Wild.reds): their ways from the palace's own layout, the iguanas' rounds as
its client draws them from their seeds."""
from paths import palace, script
import re
from lupa import lua54
R = palace('resources', 'crystal_palace') + '/'
L = lua54.LuaRuntime(unpack_returned_tuples=True)
L.execute("CrystalPalace={}"); L.execute(open(R + 'shared/station.lua', encoding='utf-8').read())
LL = L.eval('CrystalPalace').layout; W = LL.wildlife; X = LL.xmas
src = open(R + 'client/terrarium.lua', encoding='utf-8').read()
a = src.index('-- Angle of (dy, dx) in degrees'); b = src.index('if type(W) == "table" then')
fn = L.execute('local W, layout = ...\n' + src[a:b] + '\nreturn polyline, iguanaRound', W, LL)
polyline, iguanaRound = fn
def fl(v, n=3): s = ('%.*f' % (n, v)).rstrip('0').rstrip('.'); return '0.0' if s in ('-0', '0', '') else (s if '.' in s else s + '.0')
def arr(v, n=3): return '[' + ', '.join(fl(x, n) for x in v) + ']'
def ref(p): return 'r"%s"' % p.replace('\\', '\\\\')
ax, ay = LL.axis.x, LL.axis.y
def lift(x, y):                                          # how high the ground is there (the walk, the soil)
    r = ((x - ax) ** 2 + (y - ay) ** 2) ** .5; return W.walk.dz if W.walk.r0 <= r <= W.walk.r1 else W.soilDz
out = ['''// Crystal Palace -- the ways of the Terrarium's animals and of the train round the Christmas tree. Written by tools/wild.py from the
// palace's own layout.
module CrystalPalace

public class CPSnakeWay extends IScriptable {
  public let loop: array<Float>;       // x, y of each point of its round (from -15000, 10500)
  public let frames: array<ResRef>;    // the twelve frames of its slither
  public let speed: Float;             // metres a second, the seconds it lies still of every cycle, its length, its wave's
  public let rest: Float;
  public let cycle: Float;
  public let chord: Float;
  public let wave: Float;
  public let seed: Float;
}

public class CPIguanaWay extends IScriptable {
  public let mesh: ResRef;
  public let look: CName;
  public let moves: array<Float>;      // each: when it turns, darts, stands, from x y to x y, turned from, by, height over the floor
  public let period: Float;
  public let turned: Float;
}

public abstract class CPWild {
  public final static func Floor() -> Float = %s
  public final static func Middle() -> Vector4 = CPGeo.V(%s, %s, %s, 1.0)
''']
sn = list(W.snakes.values()); ig = list(W.iguanas.values())
allx = [v for s in sn for v in list(s.loop.values())[0::2]]; ally = [v for s in sn for v in list(s.loop.values())[1::2]]
out[0] = out[0] % (fl(W.floor), fl(sum(allx) / len(allx)), fl(sum(ally) / len(ally)), fl(W.floor))
def chooser(name, kind, n):
    """each way in a function of its own, without a branch in it: a branch over more than 32 KB of code cannot be compiled"""
    out.append('  public final static func %s(i: Int32) -> ref<%s> {\n    let w = new %s();\n    switch i {' % (name, kind, kind))
    for i in range(n): out.append('      case %d: CPWild.%s%d(w); break;' % (i, name, i))
    out.append('    }\n    return w;\n  }\n')
chooser('Snake', 'CPSnakeWay', len(sn))
for i, s in enumerate(sn):
    lp = list(s.loop.values()); fr = list(s.frames.values()); assert len(fr) == 12
    out.append('  private final static func Snake%d(w: ref<CPSnakeWay>) {\n    w.loop = %s;' % (i, arr([v + 15000 if k % 2 == 0 else v - 10500 for k, v in enumerate(lp)], 2)))
    out.append('    w.frames = [%s];' % ', '.join(ref(p) for p in fr))
    out.append('    w.speed = %s;\n    w.rest = %s;\n    w.cycle = %s;\n    w.chord = %s;\n    w.wave = %s;\n    w.seed = %s;\n  }\n' % tuple(fl(v) for v in (s.speed, s.rest, s.cycle, s.chord, s.lam, s.seed % 97)))
out.append('  public final static func Snakes() -> Int32 = %d\n  public final static func Iguanas() -> Int32 = %d\n' % (len(sn), len(ig)))
chooser('Iguana', 'CPIguanaWay', len(ig))
print({k: (ig[0][k] if lua54.lua_type(ig[0][k]) != 'table' else '{}') for k in ig[0].keys()}, {k: (sn[0][k] if lua54.lua_type(sn[0][k]) != 'table' else '{}') for k in sn[0].keys()}, dict(W.walk.items()), W.soilDz)
for i, g in enumerate(ig):
    mv, per = iguanaRound(g); m = []
    for q in mv.values(): m += [q.ts, q.t0, q.t1, q.x0 + 15000, q.y0 - 10500, q.x1 + 15000, q.y1 - 10500, q.yawFrom, q.turnBy, lift(q.x1, q.y1)]
    model = g.model or W.iguanaModel
    out.append('  private final static func Iguana%d(w: ref<CPIguanaWay>) {\n    w.mesh = %s;\n    w.look = n"%s";\n    w.moves = %s;\n    w.period = %s;\n    w.turned = %s;\n  }\n' % (i, ref(model), g.appearance or 'default', arr(m, 2), fl(per), fl(g.yawOffset or 0)))
    print('iguana', i, len(m) // 10, 'darts', per)
t = list(X.train.values()); st = list(X.strands.values())
out.append('  // the train round the tree\n  public final static func Tree() -> Vector4 = CPGeo.V(%s, %s, %s, 1.0)\n  public final static func Rail() -> Float = %s\n  public final static func Radius() -> Float = %s\n  public final static func Pace() -> Float = %s' % tuple(fl(v) for v in (X.x, X.y, X.floor, X.railTop, X.trackR, X.speed)))
out.append('  public final static func Cars() -> array<ResRef> {\n    return [%s];\n  }\n  public final static func Lengths() -> array<Float> = %s' % (', '.join(ref(c.model) for c in t), arr([c.length for c in t])))
out.append('  public final static func Strands() -> array<ResRef> {\n    return [%s];\n  }' % ', '.join(ref(c.model) for c in st))
spin = dict(red=9.0, green=-7.0, blue=6.0, gold=-11.0)
out.append('  public final static func Spins() -> array<Float> = %s' % arr([spin[c.color] for c in st]))
gl = list(X.glows.values())
out.append('  // the four glows in it: x, y, z and red, green, blue\n  public final static func Glows() -> array<Float> = %s\n}' % arr([v for g in gl for v in (g.x, g.y, g.z, g.rgb[1], g.rgb[2], g.rgb[3])]))
open(script('Wild.reds'), 'w').write('\n'.join(out) + '\n')
print('written')
