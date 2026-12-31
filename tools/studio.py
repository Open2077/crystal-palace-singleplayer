"""Writes the mod's StudioData.reds: the Sky Studio's parts in its own frame, from the multiplayer palace's shared/station.lua."""
from paths import palace, script
import math, os, sys
from lupa import LuaRuntime
SRC = palace() + '/resources/crystal_palace/shared/station.lua'
OUT = script('') + '/StudioData.reds'
L = LuaRuntime(unpack_returned_tuples=True); L.execute("CrystalPalace={}"); L.execute(open(SRC).read())
S = L.globals().CrystalPalace.layout.studio
X, Y, Z = S.x, S.y, S.floor
def loc(x, y):                       # its own frame: turned half round
    return -(x - X), -(y - Y)
def f(v):
    s = '%.4f' % v
    s = s.rstrip('0'); s = s + '0' if s.endswith('.') else s
    return '0.0' if s in ('-0.0',) else s
def arr(name, note, rows, per=12):
    v = [f(x) for r in rows for x in r]
    n = len(rows[0]); per = n * max(1, per // n)
    ls = [', '.join(v[i:i + per]) for i in range(0, len(v), per)]
    return '  /// %s\n  public final static func %s() -> array<Float> = [\n    %s]\n' % (note, name, ',\n    '.join(ls))
vals = lambda t: [t[i] for i in range(1, len(t) + 1)]
clouds = []
kinds = 'abcde'
for c in vals(S.clouds):
    lx, ly = loc(c.x, c.y); k = kinds.index(c.model.split('ballons_')[1][0])
    clouds.append((lx, ly, c.z - Z, (c.yaw - 180) % 360, c.scale, k))
panes = [(*loc(p.x, p.y), p.z - Z, p.sx, p.sy, p.sz, (p.yaw - 180) % 360) for p in vals(S.panes)]
def temp(l):
    if l.color: return (l.color[1], l.color[2], l.color[3])
    t = max(0, min(1, ((l.temp or 5500) - 3000) / 4000)); return (1.0, 0.80 + 0.17 * t, 0.62 + 0.36 * t)
lights = [(*loc(l.x, l.y), l.z - Z, l.intensity, l.radius, *temp(l)) for l in vals(S.lights)]
solids = [(b.x, b.y, b.z, b.sx, b.sy, b.sz, b.yaw) for b in vals(S.solids)]
chairs = [(c[1], c[2], c[3]) for c in vals(S.chairs)]
bars = [(x, m - 1) for x, m in zip(vals(S.bars.x), vals(S.bars.mesh))]
o = ["// Crystal Palace -- the Sky Studio's parts, each in the studio's own frame (its floor's middle, x along the DJ's counter, y towards the",
     "// door). Written by tools/studio.py from the multiplayer palace's own layout; change it there.", "module CrystalPalace", "", "public abstract class CPStudioData {",
     "  public final static func Place() -> Vector4 = CPGeo.V(%s, %s, %s, 1.0)" % (f(X), f(Y), f(Z)),
     "  public final static func Yaw() -> Float = %s" % f(S.yaw),
     "  public final static func Drop() -> Float = %s" % f(S.drop),
     "  public final static func Wide() -> Float = %s" % f(S.w), "  public final static func Deep() -> Float = %s" % f(S.d),
     "  /// the white pillar beside its door; the control post inside", 
     "  public final static func Pillar() -> Vector4 = CPGeo.V(%s, %s, %s, 1.0)" % (f(S.pillar.x), f(S.pillar.y), f(S.pillar.z)),
     "  public final static func Post() -> Vector4 = CPGeo.V(%s, %s, %s, 1.0)" % (f(S.button.x), f(S.button.y), f(S.button.z)),
     "  public final static func Out() -> Vector4 = CPGeo.V(%s, %s, %s, 1.0)" % (f(S.out.x), f(S.out.y), f(S.out.z)),
     "  /// the door's leaf: x, y, how far it slides, how near it opens; its glass: wide, thick, high, up",
     "  public final static func Leaf() -> array<Float> = [%s]" % ', '.join(f(v) for v in (S.leaf.x, S.leaf.y, S.leaf.slide, S.leaf.reach, S.leaf.glass.w, S.leaf.glass.t, S.leaf.glass.h, S.leaf.glass.z)),
     "  /// the visualizer: its line's y, its slot's height, a bar's length, how far it stands out at least and at most",
     "  public final static func Bar() -> array<Float> = [%s]" % ', '.join(f(v) for v in (S.bars.y, S.bars.z0, S.bars.len, S.bars.hmin, S.bars.hmax)), "",
     arr('Clouds', "Cloud Nine's clouds under its ceiling: x, y, z, turn, size, which of the five", clouds),
     arr('Panes', 'the glass: x, y, z, wide, thick, high, turn', panes, 7),
     arr('Lights', 'the lamps: x, y, z, how bright, how far, red, green, blue', lights, 8),
     arr('Solids', 'what is solid in it: x, y, z, wide, deep, high, turn', solids, 7),
     arr('Chairs', 'the club chairs: x, y, the way one looks from it', chairs),
     arr('Bars', "the visualizer's bars: x, which of the three colours", bars)]
o += ["  public final static func Cloud(i: Int32) -> ResRef {", "    switch i {"]
base = vals(S.clouds)[0].model.split('ballons_')[0].replace('\\', '\\\\')
for i, k in enumerate(kinds[:4]): o.append('      case %d: return r"%sballons_%s.mesh";' % (i, base, k))
o += ["    }", '    return r"%sballons_e.mesh";' % base, "  }", "", "  public final static func BarMesh(i: Int32) -> ResRef {"]
m = [v.replace('\\', '\\\\') for v in vals(S.bars.meshes)]
o += ['    if i == 0 { return r"%s"; }' % m[0], '    if i == 1 { return r"%s"; }' % m[1], '    return r"%s";' % m[2], "  }",
      '  public final static func Body() -> ResRef = r"%s"' % S.body.replace('\\', '\\\\'),
      '  public final static func Glass() -> ResRef = r"%s"' % S.glass.replace('\\', '\\\\'),
      '  public final static func Frame() -> ResRef = r"%s"' % S.leaf.frame.replace('\\', '\\\\'),
      '  public final static func Chair() -> ResRef = r"%s"' % S.chairMesh.replace('\\', '\\\\'), "}", ""]
open(OUT, 'w', encoding='utf-8').write('\n'.join(o))
print(len(clouds), 'clouds', len(panes), 'panes', len(lights), 'lamps', len(solids), 'solids', len(chairs), 'chairs', len(bars), 'bars')
