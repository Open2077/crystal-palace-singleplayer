"""The palace's clothing stores and wardrobes, its security cameras, the DJ booth (ExtrasData.reds), from the multiplayer palace's own
layout."""
from paths import palace, script
import os
from lupa import LuaRuntime
R = palace() + '/resources/crystal_palace/shared/station.lua'
OUT = script('')
L = LuaRuntime(unpack_returned_tuples=True); L.execute("CrystalPalace={}"); L.execute(open(R, encoding='utf-8').read()); Y = L.globals().CrystalPalace.layout
def f(v):
    s = ('%.3f' % v).rstrip('0'); s = s + '0' if s.endswith('.') else s
    return '0.0' if s == '-0.0' else s
C = list(Y.cctv.cameras.values()); W = list(Y.clothing.spots.values()); K = {'store': 0, 'changing': 1, 'staff': 2, 'home': 3}; S = [s for s in Y.cctv.screens.values() if s.wall == 'dome']; M = [s for s in Y.cctv.screens.values() if s.wall != 'dome']
o = ["// Crystal Palace -- the palace's security cameras, its clothing stores and wardrobes, its DJ booth: where each is. Written by", "// tools/extras.py from the multiplayer palace's own layout; change it there.", "module CrystalPalace", "",
     "public struct CPLens {", "  public let id: String;", "  public let name: String;", "  public let at: Vector4;", "  public let yaw: Float;", "  public let pitch: Float;", "  public let fov: Float;", "  public let stand: Vector4;     // where V's body waits meanwhile, out of the picture", "  public let facing: Float;", "}", "",
     "public struct CPCloset {", "  public let kind: Int32;        // 0 a store, 1 a changing room, 2 the staff's lockers, 3 a penthouse's wardrobe", "  public let name: String;", "  public let at: Vector4;", "}", "",
     "public class CPExtras extends IScriptable {", "  public let lenses: array<CPLens>;", "  public let closets: array<CPCloset>;", "",
     "  private final func C(id: String, name: String, x: Float, y: Float, z: Float, yaw: Float, pitch: Float, fov: Float, bx: Float, by: Float, bz: Float, facing: Float) {", "    let c: CPLens;", "    c.id = id;", "    c.name = name;", "    c.at = CPGeo.V(x, y, z, 1.0);", "    c.yaw = yaw;", "    c.pitch = pitch;", "    c.fov = fov;", "    c.stand = CPGeo.V(bx, by, bz, 1.0);", "    c.facing = facing;", "    ArrayPush(this.lenses, c);", "  }", "",
     "  private final func W(kind: Int32, name: String, x: Float, y: Float, z: Float) {", "    let c: CPCloset;", "    c.kind = kind;", "    c.name = name;", "    c.at = CPGeo.V(x, y, z, 1.0);", "    ArrayPush(this.closets, c);", "  }", "", "  public final func Fill() {"]
o += ['    this.C("%s", "%s", %s, %s, %s, %s, %s, %s, %s, %s, %s, %s);' % ((c.id, c.name) + tuple(f(v) for v in (c.x, c.y, c.z, c.yaw, c.pitch, c.fov, c.body.x, c.body.y, c.body.z, c.body.heading))) for c in C]
o += ['    this.W(%d, "%s", %s, %s, %s);' % (K[w.kind], w.label, f(w.x), f(w.y), f(w.z)) for w in W]
mid = lambda q, d: (sum(s.x + s.nx * d for s in q) / len(q), sum(s.y + s.ny * d for s in q) / len(q))
a = mid(S, 2.2); b = mid(M, 1.6); D = Y.djBooth.dj
o += ["  }", "", "  /// before the monitoring office's wall of screens, before the maintenance security office's screen", "  public final static func Wall(i: Int32) -> Vector4 = i == 0 ? CPGeo.V(%s, %s, 15452.0, 1.0) : CPGeo.V(%s, %s, 14908.0, 1.0)" % (f(a[0]), f(a[1]), f(b[0]), f(b[1])),
      "  /// behind the Sky Port's DJ booth", "  public final static func Booth() -> Vector4 = CPGeo.V(%s, %s, %s, 1.0)" % (f(D.x), f(D.y), f(D.z)), "}", ""]
open(OUT + '/ExtrasData.reds', 'w').write('\n'.join(o)); print(len(C), 'cameras,', len(W), 'places for clothes; before the wall', a, b)
