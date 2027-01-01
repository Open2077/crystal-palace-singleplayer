"""The self-test (SelfTest.reds) itself, run outside the game: does it get through all its steps, by hand and as the test kit's run (by itself:
every place looked at both ways, the rides seen through all three windows, the game asked to quit at the end, and only then)?"""
from paths import script
import sys, math
from redsrun import Reds, Any, Names
D = script('')
LOG = []; DID = []; NOW = [0.0]
def do(w): DID.append((round(NOW[0], 2), w))
class V_:
    def __init__(s): s.x, s.y, s.z, s.yaw = -3576.0, 383.0, 32.0, 90.0
    def GetWorldPosition(s): return E.env['Vector4'](s.x, s.y, s.z, 1.0)
    def GetWorldYaw(s): return float(s.yaw)
class Tele:
    def Teleport(s, p, at, e): p.x, p.y, p.z, p.yaw = at.X, at.Y, at.Z, e.Yaw; do('teleport %.1f' % e.Yaw)
class Handler:
    def ExitGame(s): do('EXIT')
class Ink:
    def GetLayers(s): return []
    def SetClipboardText(s, t): do('clipboard')
class GI:
    def GetTeleportationFacility(s, g): return Tele()
    def GetSystemRequestsHandler(s): return Handler()
    def GetInkSystem(s): return Ink()
    def GetCameraSystem(s, g): return Any('cam')
    def GetTimeSystem(s, g): return Any('time')
class Busy_:
    """a journey: busy for so long after it was asked for"""
    def __init__(s): s.until = -1.0
    def go(s, d): s.until = NOW[0] + d
    def Busy(s): return NOW[0] < s.until
class Travel_(Busy_):
    def Floor(s, at): return True
    def NextView(s): do('view')
class Sit_:
    sat = False
    def Down(s, at, yaw, x): s.sat = True; do('sit')
    def Up(s): s.sat = False; do('up')
    def Abort(s, w): s.sat = False
    def Seated(s): return s.sat
    def Busy(s): return s.sat
class Part:
    def __init__(s, n): s.__dict__['n'] = n
    def __getattr__(s, k):
        if k.startswith('__'): raise AttributeError(k)
        def f(*a): do('%s.%s' % (s.n, k)); return False if k in ('Resting', 'Near') else 'x'
        return f
class Walk_:
    def Start(s, i): return E.env['Vector4'](-14997.5, 10430.0, 14918.0, 180.0)
    def Riding(s): return True
    def Ride(s): return 'fine'
class Sys_:
    def __init__(s): s.pl, s.tr, s.ncart, s.sit, s.couch = V_(), Travel_(), Busy_(), Sit_(), None
    def Player(s): return s.pl
    def Game(s): return None
    def Wake(s): pass
    def Travel(s): return s.tr
    def Up(s, rocket, c): do('UP %s' % rocket); s.tr.go(83.0 if rocket else 6.0); s.pl.x, s.pl.y, s.pl.z = -14997.5, 10484.0, 15416.05
    def Down(s, rocket): do('DOWN %s' % rocket); s.tr.go(71.0 if rocket else 6.0); s.pl.x, s.pl.y, s.pl.z = -3576.0, 383.0, 32.0
    def Ride(s, i): g = E.env['CPAreas'].Guide(i); do('TO ' + g.name); s.tr.go(5.0); s.pl.x, s.pl.y, s.pl.z, s.pl.yaw = g.x, g.y, g.z, g.yaw
    def Train(s, a, b): do('NCART'); s.ncart.go(40.0); s.pl.x, s.pl.y, s.pl.z = -14731.143, 10171.487, 15042.1
    def Moving(s): return s.tr.Busy() or s.ncart.Busy()
    def Sit(s): return s.sit
    def Walkways(s): return Walk_()
    def CouchesData(s): return CPS.one('CPCouches')
    def Money(s): return 1000
    def Area(s): return 0
    def Screen(s): return Part('screen')
    def LogText(s): return ''
    def __getattr__(s, k):
        if k.startswith('__'): raise AttributeError(k)
        return lambda *a: Part(k)
class CPS:
    have = {}
    @staticmethod
    def one(n):
        if n not in CPS.have: E.count[0] = 0; CPS.have[n] = E.env[n](); CPS.have[n].Fill()
        return CPS.have[n]
    @staticmethod
    def Get(): return CPS
    Plan = staticmethod(lambda: CPS.one('CPPlan')); SpotsData = staticmethod(lambda: CPS.one('CPSpots'))
E = Reds([D + n + '.reds' for n in ('Geo', 'Data', 'Spots', 'Couches', 'SelfTest')], extra=dict(CPSystem=CPS, CPLog=lambda a, b: LOG.append((round(NOW[0], 1), '%s: %s' % (a, b))), CPF=lambda v, d=0: str(v), CPV=lambda v: str(v),
    Deg2Rad=math.radians, Rad2Deg=math.degrees, AbsF=abs, GameInstance=GI(), CPVersion=lambda: 'x', CPInstall=Any('install'), EInputKey=Names('EInputKey'), StatusEffectSystem=Any('ses'), GameTime=Any('gt'), Transform=lambda: Any('t')))
bad = 0
def ok(name, c, d=None):
    global bad
    bad += not c; print('  %s  %s%s' % ('PASS' if c else 'FAIL', name, '' if c or d is None else '  -- %s' % (d,)))
def run(auto):
    LOG.clear(); DID.clear(); NOW[0] = 0.0; S = Sys_(); T = E.env['CPSelfTest'](); T.sys = S
    (T.BeginAuto if auto else T.Begin)(0.0)
    while NOW[0] < 1500 and T.Running(): NOW[0] += 0.25; E.count[0] = 0; T.Tick(NOW[0])
    return NOW[0], [w for _, w in DID], [l for _, l in LOG]
for auto in (False, True):
    t, did, log = run(auto); who = 'the kit\'s run' if auto else 'by hand'
    ok('%s: through all its steps in %.0f minutes, the last line says so' % (who, t / 60), t < 1500 and any('SELF-TEST done' in l for l in log), (t, log[-3:]))
    stops = [w[3:] for w in did if w.startswith('TO ')]
    ok('%s: %d places: %s' % (who, len(stops), ', '.join(stops)), len(stops) == (15 if auto else 7) and len(set(stops)) == len(stops))
    ok('%s: down and up in the rocket, a walkway, the cinema, a bench, NCART' % who, did.count('DOWN True') == 1 and did.count('UP True') == 1 and 'NCART' in did and did.count('sit') == 2 and any('on the walkway: carried' in l for l in log), did)
    i, j = did.index('DOWN True'), did.index('UP True')
    ok('%s: the rides\' views: %d and %d changes' % (who, did[i:j].count('view'), did[j:].count('view')), (did[i:j].count('view'), did[j:].count('view')) == ((2, 2) if auto else (0, 0)))
    ok('%s: %s' % (who, 'the game is asked to quit, last of all' if auto else 'the game goes on'), (did[-1] == 'EXIT' and did.count('EXIT') == 1) if auto else 'EXIT' not in did, did[-3:])
    if auto:
        turned = [n for n, w in enumerate(did) if w.startswith('teleport')][:15]; ok('the kit\'s run: each place looked at the other way round too', len(turned) == 15, len(turned))
s = open(D + 'Config.reds', encoding='utf-8').read()
ok('a release never starts it by itself', 'func AutoTest() -> Bool = false' in s and 'if CPConfig.AutoTest() && !this.m_autoTested' in open(D + 'System.reds', encoding='utf-8').read())
print('SELF-TEST CHECK:', 'ALL PASS' if not bad else '%d FAILED' % bad); sys.exit(1 if bad else 0)
