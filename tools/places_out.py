"""Spots.reds: the places with something to do, and NCART's stops (places.py took them), and the slot machines' reels."""
from paths import palace, script, work
import pickle, re, sys
out, st, gates = pickle.load(open(work('places.pkl'), 'rb'))
def fl(v, k=2): s = ('%.*f' % (k, v)).rstrip('0').rstrip('.'); return '0.0' if s in ('-0', '0') else (s if '.' in s else s + '.0')
W = ['''// Crystal Palace -- the places with something to do: %d of them (bars, food stalls, gun stalls, beds, slot machines, saunas, treatment
// beds, NCART's platforms, tables, benches), taken by tools/places.py from the station's own project files. Written by the tool; change it there.
module CrystalPalace

public struct CPPlace {
  public let kind: Int32;       // Places.reds: 2 bar, 3 ramen, 4 steakhouse, 5 cafe, 6 sushi, 7 tacos, 8 noodles, 9 guns, 10 bed, 11 slots, ...
  public let x: Float;
  public let y: Float;
  public let z: Float;
  public let reach: Float;
  public let which: Int32;
}

public struct CPHalt {
  public let name: String;
  public let line: String;
  public let x: Float;
  public let y: Float;
  public let z: Float;
  public let yaw: Float;
}

public class CPSpots extends IScriptable {
  public let places: array<CPPlace>;
  public let halts: array<CPHalt>;
  public let gates: array<Vector4>;    // the arrival checkpoints' gates: x, y, z and which way they are walked through

  public final static func Get() -> ref<CPSpots> {
    return CPSystem.Get().SpotsData();
  }

  private final func P(kind: Int32, x: Float, y: Float, z: Float, reach: Float, which: Int32) {
    let s: CPPlace;
    s.kind = kind;
    s.x = x - 15000.0;
    s.y = y + 10500.0;
    s.z = z + 15000.0;
    s.reach = reach;
    s.which = which;
    ArrayPush(this.places, s);
  }

  private final func H(name: String, line: String, x: Float, y: Float, z: Float, yaw: Float) {
    let s: CPHalt;
    s.name = name;
    s.line = line;
    s.x = x;
    s.y = y;
    s.z = z;
    s.yaw = yaw;
    ArrayPush(this.halts, s);
  }
''' % len(out)]
N = 100
for i in range(0, len(out), N):
    W.append('  private final func Fill%d() {' % (i // N))
    for k, x, y, z, r, w in out[i:i + N]: d = 3 if k == 11 else 2; W.append('    this.P(%d, %s, %s, %s, %s, %d);' % (k, fl(x + 15000, d), fl(y - 10500, d), fl(z - 15000, d), fl(r), w))      # (a machine's reels stand where it stands: to the millimetre)
    W.append('  }\n')
LINE = dict(PL='Palace Line', RL='Ring Line', RS='Resort Line', PH='Penthouse Line')
W.append('  public final func Fill() {\n    ArrayClear(this.places);\n    ArrayClear(this.halts);\n    ArrayClear(this.gates);')
for i in range(0, len(out), N): W.append('    this.Fill%d();' % (i // N))
for k, line, name, x, y, z, h, sec in st: W.append('    this.H("%s", "%s", %s, %s, %s, %s);' % (name, LINE[line], fl(x), fl(y), fl(z), fl(h)))
for x, y, z, yaw in gates: W.append('    ArrayPush(this.gates, CPGeo.V(%s, %s, %s, %s));' % (fl(x), fl(y), fl(z), fl(yaw)))
W.append('  }\n}')
open(script('Spots.reds'), 'w').write('\n'.join(W) + '\n')
print(len(out), len(st))
# ---- the slot machines' reels (NEON SEVENS of the palace's games: three strips) and what they give back
def strip(counts, order):
    total = sum(counts.get(s, 0) for s in order); cur = {s: 0 for s in order}; o = []
    for _ in range(total):
        pick = best = None
        for s in order:
            n = counts.get(s, 0)
            if n > 0:
                cur[s] += n
                if best is None or cur[s] > best: pick, best = s, cur[s]
        cur[pick] -= total; o.append(pick)
    return o
SY = ['XX', 'CH', 'BR', 'B2', 'B3', 'S7', 'WD']
C = [dict(WD=1, S7=2, B3=3, B2=4, BR=6, CH=6, XX=5), dict(WD=1, S7=2, B3=3, B2=4, BR=6, CH=6, XX=5), dict(WD=1, S7=2, B3=3, B2=4, BR=6, CH=5, XX=6)]
S = [strip(c, ['WD', 'S7', 'B3', 'B2', 'BR', 'CH', 'XX']) for c in C]
PAY3 = dict(WD=250, S7=100, B3=50, B2=25, BR=12, CH=12)
LINES = [(1, 1, 1), (0, 0, 0), (2, 2, 2), (0, 1, 2), (2, 1, 0)]
def line(a, b, c):
    best = 0
    for s, p in PAY3.items():
        if all(x == s or x == 'WD' for x in (a, b, c)) and p > best: best = p
    if best == 0 and a in ('CH', 'WD') and b in ('CH', 'WD') and (a == 'CH' or b == 'CH'): best = 2
    return best
tot = hits = 0
n = len(S[0]) * len(S[1]) * len(S[2])
for i in range(len(S[0])):
    for j in range(len(S[1])):
        for k in range(len(S[2])):
            w = sum(line(S[0][(i + l[0]) % len(S[0])], S[1][(j + l[1]) % len(S[1])], S[2][(k + l[2]) % len(S[2])]) for l in LINES)
            tot += w; hits += w > 0
print('reels', [len(s) for s in S], 'gives back %.4f of the stake, a win every %.1f spins' % (tot / n / 5, n / hits))
print([''.join(str(SY.index(x)) for x in s) for s in S])
