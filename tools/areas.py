"""The palace's areas (the servers' own sectors) and the guide's places, for the mod: Data.reds."""
from paths import palace, script
import json, math, re, sys
from lupa import lua54
L = lua54.LuaRuntime(unpack_returned_tuples=True)
L.execute("CrystalPalace={}"); L.execute(open(palace('resources', 'crystal_palace', 'shared', 'station.lua'), encoding='utf-8').read())
CP = L.eval('CrystalPalace'); LAY = CP.layout
S = [LAY.sectors[i] for i in range(1, len(LAY.sectors) + 1)]
PARTS = [("^T2", "HEAD ADMIN DOME"), ("^SH[BC]?$", "SKY PORT"), ("^T3[BC]?$", "SKY PORT"), ("^T1$", "SKY PORT"), ("^STU$", "SKY PORT"), (r"^SR\d", "STAFF RESIDENCES"), ("^S[LPR]$", "STAFF RESIDENCES"),
         ("^C0$", "GRAND LIFT"), ("^C6$", "NORTH LIFT"), ("^WL$", "WEST LIFT"), ("^C[17]$", "CASINO RING"), ("^C[28]$", "RESORT RING"), ("^C[39EW]$", "CINEMA LEVEL"), ("^CD$", "CINEMA LEVEL"), ("^W1$", "CINEMA LEVEL"),
         ("^P[LP]$", "PENTHOUSES"), (r"^PH\d", "PENTHOUSES"), ("^C4$", "GALLERIA LEVEL"), ("^W2C?$", "GALLERIA LEVEL"), ("^V[PHS]$", "GALLERIA LEVEL"), ("^C5$", "SKY GARDEN LEVEL"), ("^W3$", "SKY GARDEN LEVEL"),
         ("^H[EW]$", "GRAND HOTEL / RESORT RING"), ("^U6$", "GRAND HOTEL / RESORT RING"), ("^O[BH]$", "HOLO OPERA HOUSE"), ("^MB$", "MEDBAY"), ("^RC$", "PALACE CORE"), ("^CQ$", "PALACE CORE"), ("^CN$", "CASINO RING"),
         ("^NC", "NCART"), ("^MT$", "MAINTENANCE"), ("^L", "CASINO RING"), ("^U", "RESORT RING")]
def part(i):
    for p, w in PARTS:
        if re.match(p, i): return w
    return "THE CRYSTAL PALACE"
def f(v): return ('%.3f' % v).rstrip('0').rstrip('.') if '.' in ('%.3f' % v) else '%.3f' % v
def fl(v):
    s = f(v); return s if '.' in s else s + '.0'
out = []
W = out.append
W('// Crystal Palace -- its places: the 183 areas whose names come up as you walk in, and the stops of the guide.')
W('// Written by tools/areas.py from the station\'s own plan; change it there.')
W('module CrystalPalace')
W('')
W('public struct CPArea {\n  public let name: String;\n  public let part: String;\n  public let kind: Int32;      // 0 a box, 1 a turned box, 2 a cylinder, 3 a stretch of a ring\n  public let a: Float;\n  public let b: Float;\n  public let c: Float;\n  public let d: Float;\n  public let e: Float;\n  public let z0: Float;\n  public let z1: Float;\n}')
W('')
W('public struct CPStop {\n  public let name: String;\n  public let part: String;\n  public let x: Float;\n  public let y: Float;\n  public let z: Float;\n  public let yaw: Float;\n}')
W('')
rows = []
for s in S:
    n = re.sub(r' \(\d+\)$', '', s.name); n = re.sub(r' \(dock (\d)\)$', r', dock \1', n).replace(' (VIP)', '').replace('"', "'")
    n = re.sub(r'^NCART (.*) entrance$', r'\1, NCART', n)
    n = re.sub(r'^NCART (.*) station$', r'\1, NCART station', n)
    if s.kind == 'box': q = (0, s.x0, s.x1, s.y0, s.y1, 0.0)
    elif s.kind == 'obox': q = (1, s.x, s.y, s.yaw, s.hx, s.hy)
    elif s.kind == 'cyl': q = (2, s.x, s.y, s.r, 0.0, 0.0)
    else: q = (3, s.a0, s.a1, s.r0, s.r1, 0.0)
    rows.append((n, part(s.id), q, s.z0, s.z1, s.id))
W('/// the plan, read once as the game starts')
W('public class CPPlan extends IScriptable {\n  public let areas: array<CPArea>;\n  public let stops: array<CPStop>;\n')
W('  private final func A(name: String, part: String, kind: Int32, a: Float, b: Float, c: Float, d: Float, e: Float, z0: Float, z1: Float) {\n    let q: CPArea;\n    q.name = name;\n    q.part = part;\n    q.kind = kind;\n    q.a = a;\n    q.b = b;\n    q.c = c;\n    q.d = d;\n    q.e = e;\n    q.z0 = z0;\n    q.z1 = z1;\n    ArrayPush(this.areas, q);\n  }\n')
W('  private final func S(name: String, part: String, x: Float, y: Float, z: Float, yaw: Float) {\n    let q: CPStop;\n    q.name = name;\n    q.part = part;\n    q.x = x;\n    q.y = y;\n    q.z = z;\n    q.yaw = yaw;\n    ArrayPush(this.stops, q);\n  }\n')
# the guide: a door that leads into the place, its inner side; or the plan's own point
D = json.load(open(palace('world', 'crystal_palace.layout.json')))['r17']['doors']
def at(x, y, z):
    r = CP.sectorAt(L.table(x=x, y=y, z=z)); s = r[0] if isinstance(r, tuple) else r
    return s.id if s is not None else None
P = LAY.points
def pt(k, dz=0.0): p = P[k]; return (p.x, p.y, p.z + dz, p.heading)
stops = [("Sky Port", "SKY PORT / DOCK 1", pt('skyport')), ("Arrivals hall", "CASINO RING", pt('oldArrival'))]
want = [("Galleria Casino", "GALLERIA LEVEL", 'casino'), ("Grand Hotel lobby", "GRAND HOTEL / RESORT RING", 'hotelLobby'), ("Food Hall", "CASINO RING", 'foodHall'), ("Arms Market", "CASINO RING", 'armsMarket'),
        ("Snow Realm", "CASINO RING", 'snowRealm'), ("Cloud Nine", "CASINO RING", 'cloudNine'), ("Holo Opera House", "UNDER THE CINEMA LEVEL", 'opera'), ("Staff Residences", "SKY PORT", 'staffResidences'),
        ("Head Admin Dome", "THE TOP", 'domeEntry'), ("Server Room", "THE TOP", 'serverRoom')]
for n, p, k in want: stops.append((n, p, pt(k)))
def bydoor(sid, avoid=()):
    best = None
    for d in D:
        x, y, z = d.get('cx', d['x']), d.get('cy', d['y']) + 15500.0 if d['y'] < 0 else d.get('cy', d['y']), d['z'] + (11000.0 if d['z'] < 9000 else 0.0)
        for sg in (1, -1):
            a = math.radians(d['yaw']); nx, ny = -math.sin(a) * sg, math.cos(a) * sg
            px, py = x + nx * 2.2, y + ny * 2.2
            if at(px, py, z + 1.0) == sid:
                other = at(x - nx * 2.2, y - ny * 2.2, z + 1.0)
                if other == sid or other in avoid: continue
                w = d['w']
                if best is None or w > best[0]: best = (w, px, py, z + 0.08, (math.degrees(math.atan2(-nx, ny))), d['id'], other)
    return best
for sid, n, p in (("L2", "West casino", "CASINO RING"), ("L3", "East casino", "CASINO RING"), ("L4", "Nightclub", "CASINO RING"), ("L5", "Sky Lounge", "CASINO RING"), ("L6", "Terrarium", "CASINO RING"), ("L7", "North Hall", "CASINO RING"),
                  ("U1", "Resort lobby", "RESORT RING"), ("U2", "Pool deck and Sky Bar", "RESORT RING"), ("U3", "Spa", "RESORT RING"), ("U4", "Hotel suites", "RESORT RING"), ("W1", "Palace Cinema", "CINEMA LEVEL"), ("W3", "Sky Garden", "SKY GARDEN LEVEL"),
                  ("W2", "Galleria", "GALLERIA LEVEL"), ("PL", "Penthouse lobby", "PENTHOUSES"), ("MB", "Medbay", "PALACE CORE"), ("VP", "Platinum Room", "GALLERIA CASINO"), ("PH05", "Penthouse 5 (Midnight Violet)", "PENTHOUSES"), ("PH02", "Penthouse 2 (Konpeki White)", "PENTHOUSES"),
                  ("SR1", "Staff Residence 1 (Gold Empire)", "STAFF RESIDENCES"), ("NCS1", "NCART Casino East", "NCART")):
    b = bydoor(sid)
    if b: stops.append((n, p, (b[1], b[2], b[3], b[4]))); print(sid, n, 'by door', b[5], 'from', b[6], [round(v, 2) for v in b[1:5]])
    else: print('--', sid, n, 'no door')
for s in stops: print(s[0], [round(v, 2) for v in s[2]], '->', at(s[2][0], s[2][1], s[2][2] + 1.0))
CH = 40
for i in range(0, len(rows), CH):
    W('  private final func Areas%d() {' % (i // CH))
    for n, p, q, z0, z1, sid in rows[i:i + CH]:
        n = {'Ring L (unbuilt stretch)': 'Casino ring', 'Ring U (unbuilt stretch)': 'Resort ring'}.get(n, n)
        W('    this.A("%s", "%s", %d, %s, %s, %s, %s, %s, %s, %s);' % (n, p, q[0], *(fl(v) for v in q[1:]), fl(z0), fl(z1)))
    W('  }\n')
W('  public final func Fill() {\n    ArrayClear(this.areas);\n    ArrayClear(this.stops);')
for i in range(0, len(rows), CH): W('    this.Areas%d();' % (i // CH))
for n, p, (x, y, z, h) in stops: W('    this.S("%s", "%s", %s, %s, %s, %s);' % (n, p, fl(x), fl(y), fl(z), fl(((h + 180) % 360) - 180)))
W('  }\n')
W('  public final static func Get() -> ref<CPPlan> {\n    return CPSystem.Get().Plan();\n  }\n}\n')
W('''public abstract class CPAreas {
  public final static func Seen() -> array<Float> {
    let out: array<Float>;
    ArrayResize(out, ArraySize(CPPlan.Get().areas));
    return out;
  }

  public final static func Name(i: Int32) -> String = CPPlan.Get().areas[i].name
  public final static func Part(i: Int32) -> String = CPPlan.Get().areas[i].part
  public final static func Guide(i: Int32) -> CPStop = CPPlan.Get().stops[i]
  public final static func GuideCount() -> Int32 = ArraySize(CPPlan.Get().stops)

  /// the area at a place (the first that matches), or -1
  public final static func At(p: Vector4) -> Int32 {
    let plan = CPPlan.Get();
    let dx = p.X + 15000.0;
    let dy = p.Y - 10500.0;
    let r = SqrtF(dx * dx + dy * dy);
    let th = CPGeo.Atan2(dy, dx);
    let i = 0;
    let n = ArraySize(plan.areas);
    while i < n {
      let q = plan.areas[i];
      if p.Z >= q.z0 && p.Z <= q.z1 {
        if CPAreas.Inside(q, p.X, p.Y, r, th) {
          return i;
        }
      }
      i += 1;
    }
    return -1;
  }

  private final static func Inside(q: CPArea, x: Float, y: Float, r: Float, angle: Float) -> Bool {
    if q.kind == 0 {
      return x >= q.a && x <= q.b && y >= q.c && y <= q.d;
    }
    if q.kind == 1 {
      let c = CosF(CPGeo.Rad(q.c));
      let s = SinF(CPGeo.Rad(q.c));
      let dx = x - q.a;
      let dy = y - q.b;
      return AbsF(dx * c + dy * s) <= q.d && AbsF(-dx * s + dy * c) <= q.e;
    }
    if q.kind == 2 {
      return (x - q.a) * (x - q.a) + (y - q.b) * (y - q.b) <= q.c * q.c;
    }
    if r < q.c || r > q.d {
      return false;
    }
    let th = angle;
    if th < q.a { th += 360.0; }
    return th >= q.a && th <= q.b;
  }
}
''')
open(script('Data.reds'), 'w').write('\n'.join(out))
print(len(rows), 'areas', len(stops), 'stops')
