"""Seats.reds: the Holo Opera House's seats, as the multiplayer station has them (its shared/opera.lua): every run of seats an arc -- its
centre, the seats' front edges' radius, the first seat's angle and the step, how many, the floor, what they face -- and the boxes'."""
from paths import palace, script
from lupa import lua54
R = palace('resources', 'crystal_palace', 'shared') + '/'
L = lua54.LuaRuntime(unpack_returned_tuples=True)
L.execute("CrystalPalace={}")
for f in ('station', 'opera'): L.execute(open(R + f + '.lua', encoding='utf-8').read())
G = L.eval('CrystalPalace'); O = G.layout.opera
PAN = 0.25                                  # server/opera.lua: the posture's anchor is so far behind the seat's front edge
def fl(v, n=3): s = ('%.*f' % (n, v)).rstrip('0').rstrip('.'); return '0.0' if s in ('-0', '0') else (s if '.' in s else s + '.0')
runs = list(O.runs.values()); boxes = list(O.boxes.values())
W = ['''// Crystal Palace -- the Holo Opera House's seats: %d in %d arcs and %d in the boxes, the multiplayer station's. Written by tools/seats.py.
module CrystalPalace

public struct CPArc {
  public let x: Float;          // the arc's centre, the radius of the seats' front edges, the first seat's angle, the step to the next
  public let y: Float;
  public let r: Float;
  public let from: Float;
  public let step: Float;
  public let n: Int32;
  public let z: Float;
  public let tier: Bool;        // a tier's seats are turned a little to the stage; the stalls' face their centre
}

/// a seat found: the floor under its pan, and which way it faces
public struct CPSeat {
  public let ok: Bool;
  public let at: Vector4;
  public let yaw: Float;
  public let far: Float;
}

public class CPSeats extends IScriptable {
  public let arcs: array<CPArc>;
  public let boxes: array<Vector4>;     // the front edge's middle; w: which way it faces

  private final func R(x: Float, y: Float, r: Float, from: Float, step: Float, n: Int32, z: Float, tier: Bool) {
    let a: CPArc;
    a.x = x - 15000.0;
    a.y = y + 10500.0;
    a.r = r;
    a.from = from;
    a.step = step;
    a.n = n;
    a.z = z + 15000.0;
    a.tier = tier;
    ArrayPush(this.arcs, a);
  }

  private final func B(x: Float, y: Float, z: Float, yaw: Float) {
    ArrayPush(this.boxes, CPGeo.V(x - 15000.0, y + 10500.0, z + 15000.0, yaw));
  }

  private final static func Heading(dx: Float, dy: Float) -> Float {
    return Rad2Deg(AtanF(-dx, dy));
  }

  /// a seat from its front edge: the floor under its pan, a quarter of a metre behind it
  private final static func Of(x: Float, y: Float, z: Float, yaw: Float, far: Float) -> CPSeat {
    let s: CPSeat;
    let a = Deg2Rad(yaw);
    s.ok = true;
    s.yaw = CPGeo.Wrap(yaw);
    s.at = CPGeo.V(x + SinF(a) * %s, y - CosF(a) * %s, z, 1.0);
    s.far = far;
    return s;
  }

  /// the seat of an arc: which way it faces
  private final static func Turned(a: CPArc, x: Float, y: Float) -> Float {
    if !a.tier { return CPSeats.Heading(a.x - x, a.y - y); }
    let radial = CPSeats.Heading(%s - x, %s - y);
    let d = CPGeo.Wrap(CPSeats.Heading(%s - x, %s - y) - radial) * %s;
    return radial + ClampF(d, -%s, %s);
  }

  /// the nearest seat within reach
  public final func Nearest(at: Vector4, reach: Float) -> CPSeat {
    let best: CPSeat;
    best.far = reach;
    let i = 0;
    while i < ArraySize(this.arcs) {
      let a = this.arcs[i];
      if AbsF(at.Z - a.z) < 1.4 {
        let dx = at.X - a.x;
        let dy = at.Y - a.y;
        if AbsF(SqrtF(dx * dx + dy * dy) - a.r) < reach + 0.4 {
          // the seat whose angle is the nearest to yours
          let k = RoundF(CPGeo.Wrap(Rad2Deg(AtanF(dy, dx)) - a.from) / a.step);
          k = Clamp(k, 0, a.n - 1);
          let g = Deg2Rad(a.from + a.step * Cast<Float>(k));
          let x = a.x + a.r * CosF(g);
          let y = a.y + a.r * SinF(g);
          let d = CPGeo.Dist2D(x, y, at.X, at.Y);
          if d < best.far { best = CPSeats.Of(x, y, a.z, CPSeats.Turned(a, x, y), d); }
        }
      }
      i += 1;
    }
    i = 0;
    while i < ArraySize(this.boxes) {
      let b = this.boxes[i];
      if AbsF(at.Z - b.Z) < 1.4 {
        let d = CPGeo.Dist2D(b.X, b.Y, at.X, at.Y);
        if d < best.far { best = CPSeats.Of(b.X, b.Y, b.Z, b.W, d); }
      }
      i += 1;
    }
    return best;
  }
''' % (sum(r.n for r in runs), len(runs), len(boxes), fl(PAN), fl(PAN), fl(O.o.x), fl(O.o.y), fl(O.holo.x), fl(O.holo.y), fl(O.turnPart or 0.75), fl(O.maxTurn or 28), fl(O.maxTurn or 28))]
N = 90
for i in range(0, len(runs), N):
    W.append('  private final func Fill%d() {' % (i // N))
    for r in runs[i:i + N]:
        c = list(r.c.values())
        W.append('    this.R(%s, %s, %s, %s, %s, %d, %s, %s);' % (fl(c[0] + 15000), fl(c[1] - 10500), fl(r.r), fl(r.a0, 4), fl(r.da, 5), r.n, fl(r.z - 15000), 'false' if r.f == 'c' else 'true'))
    W.append('  }\n')
W.append('  public final func Fill() {')
for i in range(0, len(runs), N): W.append('    this.Fill%d();' % (i // N))
for b in boxes: W.append('    this.B(%s, %s, %s, %s);' % (fl(b.x + 15000), fl(b.y - 10500), fl(b.z - 15000), fl(b.heading)))
W.append('  }\n}')
open(script('Seats.reds'), 'w').write('\n'.join(W) + '\n')
print('OPERA', sum(r.n for r in runs), 'seats in', len(runs), 'arcs,', len(boxes), 'in the boxes')
