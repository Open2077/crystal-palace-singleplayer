"""The self-test (SelfTest.reds) itself, run outside the game: does it get through all its steps, by hand and as the test kit's run (by itself:
every place looked at both ways, the rides seen through all three windows, the game asked to quit at the end, and only then)?"""
from paths import script, PALACE
import os, sys, math
from redsrun import Reds, Any, Names
if os.path.isdir(PALACE):                            # the multiplayer station's own check of the walking map: the map itself is asked here, too
    sys.path[:0] = [os.path.join(PALACE, 'tests')]
    import walkmap_test
    MAP = walkmap_test.Map(os.path.join(PALACE, 'world', 'walkmap', 'tiles.npz')); PIECE = MAP.pieces()[0]
else:
    class MAP: under = staticmethod(lambda P: [0 if P[0][2] > 14000 else -1])
    PIECE = [0]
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
class Way_:
    def __init__(s, *p): s.path = list(p)
    def CalculateLength(s): return sum(math.dist((a.X, a.Y, a.Z), (b.X, b.Y, b.Z)) for a, b in zip(s.path, s.path[1:]))
class Nav_:
    """the game's people's way: here straight, when both ends are on one piece of the map"""
    def on(s, p): return int(MAP.under([(p.X, p.Y, p.Z)])[0])
    def IsNavmeshStreamedInLocation(s, at, near): return s.on(at) >= 0
    def CalculatePathOnlyHumanNavmesh(s, a, b, size, near): i, j = s.on(a), s.on(b); return Way_(a, b) if i >= 0 and j >= 0 and PIECE[i] == PIECE[j] else Way_()
class Walker_:
    """somebody who was asked for: there after two seconds, walks at 1.35 m a second where they are sent"""
    def __init__(s, at): s.at, s.born, s.to, s.since = at, NOW[0], None, 0
    def GetWorldPosition(s):
        if s.to is None: return s.at
        d = math.dist((s.at.X, s.at.Y), (s.to.X, s.to.Y)); k = min(1.0, (NOW[0] - s.since) * 1.35 / d); return E.env['Vector4'](s.at.X + (s.to.X - s.at.X) * k, s.at.Y + (s.to.Y - s.at.Y) * k, s.at.Z, 1.0)
class People_:
    one = None
    def CreateEntity(s, e): People_.one = Walker_(e.position); do('somebody comes'); return 7
    def GetEntity(s, i): w = People_.one; return w if w and NOW[0] - w.born > 2 else None
    def DeleteEntity(s, i): People_.one = None; do('somebody goes')
class AI_:
    def SendCommand(s, npc, c): npc.to, npc.since = c.movementTarget.where, NOW[0]; do('somebody walks')
class Spec_:
    where = None
    def SetWorldPosition(s, spec, w): spec.where = w.at
class World_:
    at = None
    def SetVector4(s, w, v): w.at = v
class GI:
    def GetNavigationSystem(s, g): return Nav_()
    def GetDynamicEntitySystem(s): return People_()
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
class Vanta_:
    """a security console: it is offered before it, its desktop stands for as long as nobody closes it"""
    def __init__(s): s.on = False
    def Offer(s, at): d = CPV_.Desks(); return 4 if math.hypot(at.X - d[12], at.Y - d[13]) < 1.1 and abs(at.Z - d[14]) < 0.1 else 0
    def Show(s, i): assert i == 3; s.on = True; do('console')
    def Launch(s, i): assert s.on; do('program %d' % i)
    def Close(s): s.on = False; do('console left')
    def Tell(s): return 'the desktop stands' if s.on else 'NO DESKTOP'
class Studio_:
    """the Sky Studio: its control post takes it down and up again with who stands in it"""
    def __init__(s): s.low, s.until = False, -1.0
    def Offer(s, at): return 2 if math.hypot(at.X + 14998.95, at.Y - 10520.35) < 1.6 and abs(at.X + 15001.0) < 5.95 and abs(at.Y - 10519.4) < 3.75 and abs(at.Z - (15412.1 if s.low else 15416.06)) < 0.1 and NOW[0] > s.until else 0
    def Use(s, w): v = S_[0].pl; assert w == 2 and s.Offer(v.GetWorldPosition()) == 2, 'the studio is not there'; s.low = not s.low; s.until = NOW[0] + 9.5; v.z += -3.964 if s.low else 3.964; do('the studio %s' % ('down' if s.low else 'up'))
    def Riding(s): return NOW[0] < s.until
class Felt_:
    """the tables where they stand (Felts.reds)"""
    def Tables(s): return CPS.one('CPFelts')
    def BySeat(s, i): t = s.Tables().tables[i]; do('table %d' % t.kind); return E.env['Vector4'](t.x, t.y, t.z, 30.0)
    def NextView(s): do('the other side')
class Table_:
    """a table, the pool table: sat at by who is near one (games_check.py selftest plays the real ones)"""
    def __init__(s, n, lo, hi): s.n, s.lo, s.hi, s.on = n, lo, hi, False
    def Show(s, *a):
        if a and a[0] in (19, 20, 21, 22) and not isinstance(a[0], bool): s.n, s.lo, s.hi = (('blackjack', 0, 1), ('roulette', 2, 2), ('baccarat', 3, 3), ('craps', 4, 4))[a[0] - 19]
        v = S_[0].pl; s.on = any(s.lo <= t.kind <= s.hi and abs(t.z - v.z) < 2 and math.hypot(t.x - v.x, t.y - v.y) < 3.4 for t in CPS.one('CPFelts').tables); do('%s %s' % (s.n, 'sat down' if s.on else 'NO TABLE'))
    def Open(s): return s.on
    def Close(s): s.on = False; do(s.n + ' got up')
class Machine_:
    """a slot machine: V's stool has to be one of the palace's, V beside it"""
    on = False
    def Show(s, look, stool, yaw): v = S_[0].pl; assert 0 <= look < 4 and math.dist((v.x, v.y, v.z), (stool.X, stool.Y, stool.Z)) < 0.2 and [p for p in CPS.one('CPSpots').places if p.kind == 11 and abs(p.x - stool.X) + abs(p.y - stool.Y) < 0.01]; s.on = True; do('slots sat down')
    def Close(s): assert s.on; s.on = False; do('slots got up')
class Palm_:
    def TryBoxes(s): do('a box'); return 'Red (0)'
    def Tell(s): return 'all in the picture'
    def TryBox(s, b): do('box %d' % b); return True
    def TryPlate(s, a): do('plate %d' % a); return a != 6
    def TryStroke(s): do('stroke'); return True
class Eyes_:
    def Look(s, name, at, to, fov): do('look'); assert 100 < math.dist((at.X, at.Y), (to.X, to.Y)) < 200 and at.Z > 60
    def LookDone(s): do('look done')
S_ = [None]
class CPV_: Desks = staticmethod(lambda: [0.0] * 12 + [-15013.594, 10503.642, 15451.002, 255.0])
class Mount_: MountFoot = staticmethod(lambda: E.env['Vector4'](-3831.6, 381.2, 40.99, 1.0))
class Sys_:
    def __init__(s): s.pl, s.tr, s.ncart, s.sit, s.couch, s.van = V_(), Travel_(), Busy_(), Sit_(), None, Vanta_(); s.felt, s.tabs, s.pools, s.palm, s.eyes = Felt_(), Table_('blackjack', 0, 1), Table_('pool', 6, 6), Palm_(), Eyes_(); s.poker, s.slot = Table_('hold\'em', 5, 5), Machine_(); S_[0] = s
    def Vanta(s): return s.van
    def Studio(s): s.__dict__.setdefault('studio', Studio_()); return s.studio
    def Felt(s): return s.felt
    def Tables(s): return s.tabs
    def Pool(s): return s.pools
    def Holdem(s): return s.poker
    def Slots(s): return s.slot
    def Aboard(s): return s.pl.z > 13800
    def Palm(s): return s.palm
    def Cameras(s): return s.eyes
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
    Game = staticmethod(lambda: None)
    Plan = staticmethod(lambda: CPS.one('CPPlan')); SpotsData = staticmethod(lambda: CPS.one('CPSpots'))
class Config_: short = False; ShortTest = staticmethod(lambda: Config_.short)
class Travel__: Cabin = staticmethod(lambda: E.env['Vector4'](-14995.2, 10439.7, 15416.0, 1.0))
E = Reds([D + n + '.reds' for n in ('Geo', 'Data', 'Spots', 'Couches', 'Ways', 'Felts', 'SelfTest')], extra=dict(CPSystem=CPS, CPShip=Mount_, WorldPosition=World_(), AIPositionSpec=Spec_(), AIComponent=AI_(), NavGenAgentSize=Names('size'), moveMovementType=Names('gait'), CPVanta=CPV_, CPLog=lambda a, b: LOG.append((round(NOW[0], 1), '%s: %s' % (a, b))), CPF=lambda v, d=0: str(v), CPV=lambda v: str(v),
    Deg2Rad=math.radians, Rad2Deg=math.degrees, AbsF=abs, GameInstance=GI(), CPVersion=lambda: 'x', CPInstall=Any('install'), CPConfig=Config_, CPTravel=Travel__, EInputKey=Names('EInputKey'), StatusEffectSystem=Any('ses'), GameTime=Any('gt'), Transform=lambda: Any('t')))
bad = 0
def ok(name, c, d=None):
    global bad
    bad += not c; print('  %s  %s%s' % ('PASS' if c else 'FAIL', name, '' if c or d is None else '  -- %s' % (d,)))
def run(auto, short=False, at=None):
    Config_.short = short; LOG.clear(); DID.clear(); NOW[0] = 0.0; S = Sys_()
    if at: S.pl.x, S.pl.y, S.pl.z = at
    T = E.env['CPSelfTest'](); T.sys = S
    (T.BeginAuto if auto else T.Begin)(0.0)
    while NOW[0] < 1500 and T.Running(): NOW[0] += 0.25; E.count[0] = 0; T.Tick(NOW[0])
    return NOW[0], [w for _, w in DID], [l for _, l in LOG]
def tables(who, did, log):
    hand = [w for w in did if w.split(' ')[0] in ('slots', 'table', 'blackjack', 'roulette', 'baccarat', 'craps', "hold'em", 'pool', 'box', 'a', 'plate', 'stroke', 'the') and 'studio' not in w]; jack = ['blackjack sat down', 'box 0', 'box 0', 'plate 7'] + ['the other side'] * 4 + ['plate 6', 'plate 2', 'blackjack got up']
    rest = [x for n, k in (('roulette', 2), ('baccarat', 3), ('craps', 4)) for x in ('table %d' % k, n + ' sat down', 'a box', 'plate 7', n + ' got up')] + ['table 5', "hold'em sat down", 'plate 2', "hold'em got up"] + ['table 6', 'pool sat down', 'stroke', 'pool got up']
    ok('%s: a slot machine, a hand of blackjack from every side, roulette, baccarat, craps, hold\'em, a break at pool: each at one that is there' % who, hand in [['slots sat down', 'plate 4', 'the other side', 'slots got up', 'table %d' % k] + jack + rest for k in (0, 1)], hand)
# the short way round, from a save that was made aboard (as the owner's was)
def studio(who, did, log): ok('%s: the Sky Studio down and up with V in it' % who, [w for w in did if 'studio' in w] == ['the studio down', 'the studio up'] and sum('the ride over' in l for l in log) == 2 and any('is offered' in l for l in log) and not any('NOT OFFERED' in l for l in log), [l for l in log if 'Studio' in l])
t, did, log = run(True, True, (-15004.0, 10632.0, 14946.5)); tables('the short run', did, log); studio('the short run', did, log)
ok('the short run: %.1f minutes: the Sky Port first though the save was made aboard, a console, NCART, down and up in the rocket, the game quits' % (t / 60), t < 620 and [w for w in did if w.startswith('teleport')][0] == 'teleport 0.0' and not [w for w in did if w.startswith('TO ') or w.startswith('UP False')] and did.count('DOWN True') == did.count('UP True') == did.count('NCART') == did.count('console left') == 1
   and did[-1] == 'EXIT' and any('SELF-TEST done' in l for l in log) and 'sit' not in did, (t, did[:6], did[-4:]))
for auto in (False, True):
    t, did, log = run(auto); who = 'the kit\'s run' if auto else 'by hand'
    ok('%s: through all its steps in %.0f minutes, the last line says so' % (who, t / 60), t < 1500 and any('SELF-TEST done' in l for l in log), (t, log[-3:]))
    stops = [w[3:] for w in did if w.startswith('TO ')]
    ok('%s: %d places: %s' % (who, len(stops), ', '.join(stops)), len(stops) == (15 if auto else 7) and len(set(stops)) == len(stops))
    ok('%s: down and up in the rocket, a walkway, the cinema, a bench, NCART' % who, did.count('DOWN True') == 1 and did.count('UP True') == 1 and 'NCART' in did and did.count('sit') == 2 and any('on the walkway: carried' in l for l in log), did)
    ok('%s: a security console, its ten programs, left again' % who, did.count('console') == 1 and [w for w in did if w.startswith('program')] == ['program %d' % i for i in range(10)] and did.count('console left') == 1 and any('it is offered' in l for l in log) and sum('the desktop stands' in l for l in log) == 11, [l for l in log if 'console' in l])
    walk = [l for l in log if 'somebody' in l or 'the walking map:' in l]; here = [l for l in log if 'walking map yes' in l or 'walking map NO' in l]
    ok('%s: somebody comes, walks twelve metres by the real walking map, goes: %s' % (who, walk[-1][6:] if walk else None), [w for w in did if w.startswith('somebody')] == ['somebody comes', 'somebody walks', 'somebody goes'] and len(walk) == 3
       and 'here; ahead 1' in walk[0] and 14.9 < float(walk[0].split('ahead ')[1].split()[0]) < 15.1 and not walk[0].endswith(' 0.0 m') and 'the walking map works' in walk[2], walk)
    ok('%s: the map is under every place aboard it looks at (%d), and not in the city' % (who, sum('yes' in l for l in here)), sum('walking map NO' in l for l in here) == 1 and 'NCX Spaceport' in [l for l in here if 'map NO' in l][0], [l[:60] for l in here if 'map NO' in l])
    tables(who, did, log); studio(who, did, log)
    i, j = did.index('DOWN True'), did.index('UP True')
    ok('%s: between the rides a look at the ship on its mount' % who, [w for w in did[i:j] if w.startswith('look')] == ['look', 'look done'], did[i:j])
    ok('%s: the rides\' views: %d and %d changes' % (who, did[i:j].count('view'), did[j:].count('view')), (did[i:j].count('view'), did[j:].count('view')) == ((2, 2) if auto else (0, 0)))
    ok('%s: %s' % (who, 'the game is asked to quit, last of all' if auto else 'the game goes on'), (did[-1] == 'EXIT' and did.count('EXIT') == 1) if auto else 'EXIT' not in did, did[-3:])
    if auto:
        turned = [n for n, w in enumerate(did) if w.startswith('teleport')][:15]; ok('the kit\'s run: each place looked at the other way round too', len(turned) == 15, len(turned))
s = open(D + 'Config.reds', encoding='utf-8').read()
ok('a release never starts it by itself', 'func AutoTest() -> Bool = false' in s and 'func ShortTest() -> Bool = false' in s and 'if CPConfig.AutoTest() && !this.m_autoTested' in open(D + 'System.reds', encoding='utf-8').read())
print('SELF-TEST CHECK:', 'ALL PASS' if not bad else '%d FAILED' % bad); sys.exit(1 if bad else 0)
