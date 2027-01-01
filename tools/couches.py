"""Couches.reds: every sofa, armchair and cinema seat of the palace to sit on (the multiplayer palace's shared/station.lua: sofas), in
cells of 24 m, so that only those round V are looked at."""
from paths import palace, script
import os, math, collections
from lupa import LuaRuntime
SRC = palace() + '/resources/crystal_palace/shared/station.lua'
OUT = script('') + '/Couches.reds'
L = LuaRuntime(unpack_returned_tuples=True); L.execute("CrystalPalace={}"); L.execute(open(SRC, encoding='utf-8').read())
S = L.eval('CrystalPalace').layout.sofas
def fl(v, n=2): s = ('%.*f' % (n, v)).rstrip('0').rstrip('.'); return '0.0' if s in ('-0', '0') else (s if '.' in s else s + '.0')
kinds = list(S.kinds.values()); cells = collections.defaultdict(list); places = 0
for v in S.list.values():
    x, y, z, yaw, k = list(v.values()); cells[(round(z / 3), int(x // 24), int(y // 24))].append((x, y, z, yaw, k)); places += len(list(kinds[k - 1].at.values()))
n = sum(len(c) for c in cells.values()); big = max(len(c) for c in cells.values())
W = ['''// Crystal Palace -- every sofa, armchair and cinema seat of the palace: %d with %d places, in %d cells of 24 m (the fullest has %d).
// Written by tools/couches.py from the palace's own layout.
module CrystalPalace

public struct CPCouch {
  public let x: Float;
  public let y: Float;
  public let z: Float;
  public let yaw: Float;
  public let kind: Int32;
}

public class CPCouches extends IScriptable {
  public let all: array<CPCouch>;
  public let cells: array<Vector4>;        // x, y, z of each cell's middle; w: its first sofa's number

  private final func C(x: Float, y: Float, z: Float) {
    ArrayPush(this.cells, CPGeo.V(x - 15000.0, y + 10500.0, z + 15000.0, Cast<Float>(ArraySize(this.all))));
  }

  private final func S(x: Float, y: Float, z: Float, yaw: Float, kind: Int32) {
    let s: CPCouch;
    s.x = x - 15000.0;
    s.y = y + 10500.0;
    s.z = z + 15000.0;
    s.yaw = yaw;
    s.kind = kind;
    ArrayPush(this.all, s);
  }

  /// the places side by side on a sofa of this kind, at its seat's front edge: x along it, y ahead (an armchair faces its own x)
  public final static func Places(kind: Int32) -> array<Vector4> {
    switch kind {''' % (n, places, len(cells), big)]
for i, k in enumerate(kinds):
    W.append('      case %d: return [%s];      // %s' % (i + 1, ', '.join('CPGeo.V(%s, %s, %s, %s)' % (fl(a[1], 3), fl(a[2], 3), fl(k.face[1], 1), fl(k.face[2], 1)) for a in k.at.values()), k.name))
W.append('''    }
    return [CPGeo.V(0.0, 0.0, 0.0, 1.0)];
  }

  /// the nearest place within reach that nobody sits on
  public final func Nearest(at: Vector4, reach: Float, people: ref<CPPeople>) -> CPSeat {
    let best: CPSeat;
    best.far = reach;
    let n = ArraySize(this.cells);
    let c = 0;
    while c < n {
      let m = this.cells[c];
      if AbsF(at.X - m.X) < 15.0 && AbsF(at.Y - m.Y) < 15.0 && AbsF(at.Z - m.Z) < 4.0 {
        let i = Cast<Int32>(m.W);
        let end = c + 1 < n ? Cast<Int32>(this.cells[c + 1].W) : ArraySize(this.all);
        while i < end {
          let s = this.all[i];
          if AbsF(at.X - s.x) < 3.2 && AbsF(at.Y - s.y) < 3.2 && AbsF(at.Z - s.z) < 1.3 { best = this.On(s, at, people, best); }
          i += 1;
        }
      }
      c += 1;
    }
    return best;
  }

  /// the nearer of a seat found so far and this sofa's free places
  private final func On(s: CPCouch, at: Vector4, people: ref<CPPeople>, so: CPSeat) -> CPSeat {
    let best = so;
    let a = CPGeo.Rad(s.yaw);
    let c = CosF(a);
    let d = SinF(a);
    let places = CPCouches.Places(s.kind);
    let i = 0;
    while i < ArraySize(places) {
      let p = places[i];
      let x = s.x + p.X * c - p.Y * d;
      let y = s.y + p.X * d + p.Y * c;
      let far = CPGeo.Dist2D(x, y, at.X, at.Y);
      if far < best.far && !people.Near(CPGeo.V(x, y, s.z, 1.0), 0.45) {
        best.ok = true;
        best.at = CPGeo.V(x, y, s.z, 1.0);
        best.yaw = CPGeo.Wrap(s.yaw - 90.0 * p.Z);
        best.far = far;
      }
      i += 1;
    }
    return best;
  }
''')
keys = sorted(cells); N = 12; fills = []; line = 0; cur = []
def flush():
    global cur
    if cur: W.append('  private final func Fill%d() {\n%s\n  }\n' % (len(fills), '\n'.join(cur))); fills.append(1); cur = []
for k in keys:
    c = cells[k]; c.sort(); cur.append('    this.C(%s, %s, %s);' % (fl((k[1] + .5) * 24 + 15000), fl((k[2] + .5) * 24 - 10500), fl(sum(q[2] for q in c) / len(c) - 15000)))
    for x, y, z, yaw, kd in c: cur.append('    this.S(%s, %s, %s, %s, %d);' % (fl(x + 15000), fl(y - 10500), fl(z - 15000), fl(yaw, 1), kd))
    if len(cur) > 90: flush()
flush()
W.append('  public final func Fill() {\n    ArrayClear(this.all);\n    ArrayClear(this.cells);\n%s\n  }\n}' % '\n'.join('    this.Fill%d();' % i for i in range(len(fills))))
open(OUT, 'w').write('\n'.join(W) + '\n'); print('COUCHES', n, 'with', places, 'places in', len(cells), 'cells, the fullest', big)
