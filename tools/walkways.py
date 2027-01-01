"""Belts.reds: the moving walkways, where the multiplayer palace has them (its shared/station.lua: a walkway's middle line, its two belts,
their speeds)."""
from paths import palace, script
import os
from lupa import LuaRuntime
SRC = palace() + '/resources/crystal_palace/shared/station.lua'
OUT = script('') + '/Belts.reds'
L = LuaRuntime(unpack_returned_tuples=True); L.execute("CrystalPalace={}"); L.execute(open(SRC, encoding='utf-8').read())
W = L.eval('CrystalPalace').layout.walkways
def fl(v, n=3): s = ('%.*f' % (n, v)).rstrip('0').rstrip('.'); return '0.0' if s in ('-0', '0') else (s if '.' in s else s + '.0')
ws = list(W.list.values())
o = ['''// Crystal Palace -- the moving walkways: %d of them, %d m of belt, where the multiplayer palace has them. Written by tools/walkways.py.
module CrystalPalace

/// a pair of belts: from (x, y) along (dx, dy); the one at the right hand runs that way, the other one back
public struct CPWalkway {
  public let id: String;
  public let to: String;
  public let back: String;
  public let x: Float;
  public let y: Float;
  public let z: Float;
  public let dx: Float;
  public let dy: Float;
  public let long: Float;
}

public abstract class CPBelts {
  /// the belts begin this far inside a walkway's ends; a belt's edges from the walkway's middle
  public final static func Comb() -> Float = %s
  public final static func Inner() -> Float = %s
  public final static func Outer() -> Float = %s
  /// metres a second: at the ends, on the way up, in between
  public final static func Slow() -> Float = %s
  public final static func Mid() -> Float = %s
  public final static func Fast() -> Float = %s

  private final static func One(id: String, to: String, back: String, x: Float, y: Float, z: Float, dx: Float, dy: Float, long: Float) -> CPWalkway {
    let w: CPWalkway;
    w.id = id;
    w.to = to;
    w.back = back;
    w.x = x;
    w.y = y;
    w.z = z;
    w.dx = dx;
    w.dy = dy;
    w.long = long;
    return w;
  }

  public final static func All() -> array<CPWalkway> {
    let a: array<CPWalkway>;''' % (len(ws), 2 * sum(w.length for w in ws), fl(W.comb), fl(W.inner), fl(W.outer), fl(W.slow), fl(W.mid), fl(W.fast))]
for w in ws: o.append('    ArrayPush(a, CPBelts.One("%s", "%s", "%s", %s, %s, %s, %s, %s, %s));' % (w.id, w.far, w.near, fl(w.x), fl(w.y), fl(w.z), fl(w.dx, 5), fl(w.dy, 5), fl(w.length)))
o.append('    return a;\n  }\n}')
open(OUT, 'w').write('\n'.join(o) + '\n'); print('WALKWAYS', len(ws), OUT)
