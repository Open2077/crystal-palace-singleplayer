"""The moving walkways (Walkways.reds) run outside the game: V's legs are a model of the game's (they pull a body to its own pace by so many
m/s a second). On every belt, both ways, standing and walking, at any frame rate V goes at the belt's speed; beside the belts nobody is moved;
a game that takes no push has V set along; a game that tells nothing of V's steps never holds V back. Then the sofas (Couches.reds)."""
from paths import script
import sys, math, random
from redsrun import Reds, Any, Names
D = script('')
LOG = []; EV = []
class Impulse: id = None; impulse = None
class Event_:
    def __init__(s, n, v, up=False): s.n, s.v, s.up = n, v, up
class LA:
    @staticmethod
    def GetName(a): return a.n
    @staticmethod
    def GetValue(a): return a.v
    @staticmethod
    def GetType(a): return 'gameinputActionType.BUTTON_RELEASED' if a.up else 'gameinputActionType.AXIS_CHANGE'
class BB:
    loco = 0; fall = 0
    def GetInt(s, k): return {'loco': s.loco, 'fall': s.fall}[k]
class Defs:
    class PlayerStateMachine: Locomotion = 'loco'; Fall = 'fall'
class V3:
    def __init__(s, env): s.env = env
class V_:
    def __init__(s): s.x = s.y = s.z = s.vx = s.vy = 0.0; s.fx, s.fy = 0.0, 1.0; s.dead = False; s.hist = []; s.bb = BB(); s.reg = []
    def GetWorldPosition(s): return E.env['Vector4'](s.x, s.y, s.z, 1.0)
    def GetWorldForward(s): return E.env['Vector4'](s.fx, s.fy, 0.0, 0.0)
    def GetWorldYaw(s): return math.degrees(math.atan2(-s.fx, s.fy))
    def GetVelocity(s): h = s.hist[-1] if s.hist else (s.vx, s.vy); return E.env['Vector4'](h[0], h[1], 0.0, 0.0)
    def IsDead(s): return s.dead
    def GetPlayerStateMachineBlackboard(s): return s.bb
    def RegisterInputListener(s, l, n): s.reg.append(n)
    def QueueEvent(s, e): EV.append((e.impulse.X, e.impulse.Y)); assert e.id == 'impulse' and e.impulse.Z == 0.0
class Tele:
    n = 0
    def Teleport(s, p, at, e): p.x, p.y, p.z = at.X, at.Y, at.Z; Tele.n += 1
class GI:
    def GetTeleportationFacility(s, g): return Tele()
class Sit_:
    busy = False
    def Busy(s): return s.busy
class Sys_:
    moving = False
    def __init__(s): s.pl, s.sit, s.woke = V_(), Sit_(), 0
    def Player(s): return s.pl
    def Game(s): return None
    def Moving(s): return s.moving
    def Sit(s): return s.sit
    def Wake(s): s.woke += 1
class VC:
    mounted = False
    @staticmethod
    def IsMountedToVehicle(g, v): return VC.mounted
E = Reds([D + n + '.reds' for n in ('Geo', 'Belts', 'Walkways')], extra=dict(CPLog=lambda a, b: LOG.append(a + ': ' + b), CPF=lambda v, d=0: '%.*f' % (d, v), CPV=lambda v: '%.1f %.1f %.1f' % (v.X, v.Y, v.Z),
    ListenerAction=LA, gameinputActionType=Names('gameinputActionType'), GetAllBlackboardDefs=lambda: Defs, GameInstance=GI(), VehicleComponent=VC, new_=lambda n: Impulse() if n == 'PSMImpulse' else Any(n)), limit=10 ** 12)
bad = 0
def ok(name, c, d=None):
    global bad
    bad += not c; print('  %s  %s%s' % ('PASS' if c else 'FAIL', name, '' if c or d is None else '  -- %s' % (d,)))
def fresh():
    global S, W, V
    S = Sys_(); V = S.pl; W = E.env['CPWalkways'](); W.Init(S); return W
def keys(ax, ay, how=0):
    W.OnAction(Event_('MoveX', float(ax)), None); W.OnAction(Event_('MoveY', float(ay)), None); V.bb.loco = {0: 0, 1: 2, 2: 1}[how]
def drive(secs, fps, ax=0, ay=0, how=0, pull=30.0, lag=1, deaf=False, stop=None, pace=(3.6, 6.4, 1.8)):
    dt = 1.0 / fps; out = []; tick = 0.0
    for i in range(int(secs * fps)):
        tick += dt
        if tick >= 0.25: tick = 0.0; W.Tick(V.GetWorldPosition())
        if W.Busy(): W.Step(E.env['f32'](dt))
        n = math.hypot(ax, ay); wx = wy = 0.0
        if n: wx, wy = ((V.fx * ay + V.fy * ax) / n * pace[how], (V.fy * ay - V.fx * ax) / n * pace[how])
        dx, dy = wx - V.vx, wy - V.vy; d = math.hypot(dx, dy); a = 20.0 if n and math.hypot(V.vx, V.vy) < pace[how] else pull
        if d > 1e-6: k = min(1.0, a * dt / d); V.vx += dx * k; V.vy += dy * k
        for p in EV:
            if not deaf: V.vx += p[0]; V.vy += p[1]
        EV.clear(); V.hist.insert(0, (V.vx, V.vy)); del V.hist[lag:]
        V.x += V.vx * dt; V.y += V.vy * dt; out.append((V.x, V.y, V.vx, V.vy))
        if stop and stop(): break
    return out
def put(w, side, s, out=0.82):
    a = s if side > 0 else w.long - s; V.x = w.x + w.dx * a + w.dy * out * side; V.y = w.y + w.dy * a - w.dx * out * side; V.z = w.z + .03; V.vx = V.vy = 0.0; V.hist = []; V.fx, V.fy = w.dx * side, w.dy * side; EV.clear()
al = lambda w, side: ((V.x - w.x) * w.dx + (V.y - w.y) * w.dy) if side > 0 else w.long - ((V.x - w.x) * w.dx + (V.y - w.y) * w.dy)
sp = lambda w, side, t: (t[2] * w.dx + t[3] * w.dy) * side
fresh(); ok('six of the game\'s own movement actions are listened to', sorted(V.reg) == ['Back', 'Forward', 'Left', 'MoveX', 'MoveY', 'Right'], V.reg)
keys(0, 0); ws = W.m_all; ok('%d walkways, %d m of belt' % (len(ws), 2 * sum(w.long for w in ws)), len(ws) == 10)
for w in ws:
    for side in (1, -1):
        put(w, side, 2.7); W.Tick(V.GetWorldPosition()); t = drive(200, 60, stop=lambda: al(w, side) > w.long - .5 or (al(w, side) > w.long - 2 and math.hypot(V.vx, V.vy) < .05))
        m = [sp(w, side, q) for q in t]; mid = m[len(m) // 3: len(m) // 2]; ok('%s %s: %.0f s, %.2f m/s in the middle, set down %.1f m before its end' % (w.id, 'out' if side > 0 else 'back', len(t) / 60, sum(mid) / len(mid), w.long - al(w, side)), all(abs(v - 5) < .15 for v in mid) and w.long - al(w, side) < 2.1, (min(mid), max(mid)))
w = ws[0]
for fps, lag, pull in ((30, 1, 30), (30, 2, 45), (60, 2, 60), (144, 2, 15), (20, 1, 30)):
    fresh(); keys(0, 0); put(w, 1, 2.7); W.Tick(V.GetWorldPosition()); t = drive(30, fps, lag=lag, pull=pull); m = [sp(w, 1, q) for q in t[int(18 * fps):]]; ok('%d frames a second, %d late, legs %d m/s2: %.2f..%.2f m/s' % (fps, lag, pull, min(m), max(m)), all(abs(v - 5) < .5 for v in m))
for nm, a, how, lo, hi in (('walking on', (0, 1), 0, 8.3, 8.9), ('running on', (0, 1), 1, 11.0, 11.8), ('walking back', (0, -1), 0, 1.1, 1.7), ('creeping on', (0, 1), 2, 6.5, 7.1), ('stepping aside', (1, 0), 0, 4.8, 5.2)):
    fresh(); keys(*a, how); put(w, 1, 60, .5 if a[0] else .82); W.Tick(V.GetWorldPosition()); t = drive(2.5 if not a[0] else .25, 60, *a, how); v = sp(w, 1, t[-1]); ok('%s: %.1f m/s along the belt' % (nm, v), lo < v < hi if not a[0] else v > 2.5, v)
fresh(); put(w, 1, 60); W.Tick(V.GetWorldPosition()); t = drive(8, 60, 0, 1); v = sp(w, 1, t[-1]); ok('a game that tells nothing of V\'s steps: walking on is not held back (%.1f m/s)' % v, v > 4.5, v)
fresh(); keys(0, 0); put(w, 1, 60); W.Tick(V.GetWorldPosition()); s0 = al(w, 1); drive(12, 60, deaf=True); ok('a game deaf to the pushes: V is set along (%.0f m in 12 s, %d placings)' % (al(w, 1) - s0, Tele.n), al(w, 1) - s0 > 35 and Tele.n > 300)
for nm, out, z in (('over the middle', 0.0, 0), ('on the floor beside it', 2.2, 0), ('3 m over it', .82, 3.0)):
    fresh(); keys(0, 0); put(w, 1, 60, out); V.z += z; W.Tick(V.GetWorldPosition()); s0 = al(w, 1); drive(3, 60); ok('%s: nobody is moved' % nm, abs(al(w, 1) - s0) < .01)
for nm, f in (('on a journey', lambda: setattr(S, 'moving', True)), ('seated', lambda: setattr(S.sit, 'busy', True)), ('in a car', lambda: setattr(VC, 'mounted', True))):
    fresh(); keys(0, 0); put(w, 1, 60); f(); W.Tick(V.GetWorldPosition()); s0 = al(w, 1); drive(2, 60); ok('%s: nobody is moved' % nm, abs(al(w, 1) - s0) < .01); VC.mounted = False
fresh(); V.x, V.y, V.z = -15000.0, 10700.0, 15300.0; W.Tick(V.GetWorldPosition()); ok('far from them: no frames asked for', not W.Busy() and S.woke == 0)
print('\n'.join(LOG[:6])); ok('rides are logged', any('C1 to CASINO RING' in l and 'm/s2' in l for l in LOG))
# ---- the sofas
C = Reds([D + n + '.reds' for n in ('Geo', 'Seats', 'Couches')], limit=10 ** 12); c = C.env['CPCouches'](); c.Fill(); random.seed(5)
class Nobody:
    at = None
    def Near(s, p, r): return s.at is not None and math.hypot(p.X - s.at[0], p.Y - s.at[1]) < r
N = Nobody(); miss = wrong = taken = 0; n = 0
ok('%d sofas in %d cells' % (len(c.all), len(c.cells)), len(c.all) > 2500)
for k in random.sample(range(len(c.all)), 220):
    s = c.all[k]; a = math.radians(s.yaw)
    for p in C.env['CPCouches'].Places(s.kind):
        n += 1; x = s.x + p.X * math.cos(a) - p.Y * math.sin(a); y = s.y + p.X * math.sin(a) + p.Y * math.cos(a); fx = p.Z * math.cos(a) - p.W * math.sin(a); fy = p.Z * math.sin(a) + p.W * math.cos(a)
        at = C.env['Vector4'](x + fx * .35, y + fy * .35, s.z + .02, 1.0); N.at = None; q = c.Nearest(at, 1.5, N)
        if not q.ok: miss += 1; continue
        d = math.hypot(q.at.X - x, q.at.Y - y); b = math.radians(q.yaw); wrong += d > .5 or (d < .02 and -math.sin(b) * fx + math.cos(b) * fy < .999)
        N.at = (q.at.X, q.at.Y); q2 = c.Nearest(at, 1.5, N); taken += q2.ok and math.hypot(q2.at.X - N.at[0], q2.at.Y - N.at[1]) < .45
ok('%d places tried from before them: found, at the seat\'s front edge, facing out of it; a taken one is not offered' % n, not miss and not wrong and not taken, (miss, wrong, taken))
q = c.Nearest(C.env['Vector4'](-15000.0, 10500.0, 15000.0, 1.0), 1.5, N); ok('none where there is none', not q.ok)
print('WALKWAYS AND SOFAS: %s' % ('ALL PASS' if not bad else '%d FAILED' % bad)); sys.exit(bad > 0)
