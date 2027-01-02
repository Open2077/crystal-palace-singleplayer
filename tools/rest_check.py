"""Brendan, the cameras, the clothes, the boards, the moss: their scripts run outside the game against stand-ins; nothing may break off,
nothing may be left behind, V always comes free again."""
from paths import palace, script
import sys, random, math
from redsrun import Reds, Any
D = script('')
F = [D + n + '.reds' for n in ('Geo', 'Lines', 'Brendan', 'ExtrasData', 'Extras', 'BoardData', 'Boards', 'MossData', 'Moss', 'Rails', 'Traffic', 'Train')]
LOG = []
class Ent:
    def __init__(s, i, spec): s.i, s.spec, s.c = i, spec, []
    def GetEntityID(s): return s.i
    def IsAttached(s): return True
    def AddComponent(s, c): s.c.append(c)
    def FindComponentByName(s, n): return next((c for c in s.c if getattr(c, 'name', None) == n), None)
class Comp:
    def __init__(s, *a): s.at = None; s.on = False; (setattr(s, 'name', a[1]) if len(a) > 1 else None)
    def SetLocalPosition(s, p): s.at = p
    def SetLocalOrientation(s, q): s.q = q
    def SetFOV(s, f): assert 20 < f < 120
    def Activate(s, *a): s.on = True
    def Deactivate(s, *a): s.on = False
class SES:
    def __init__(s): s.e, s.n = {}, 0
    def SpawnEntity(s, spec):
        s.n += 1; e = Ent(s.n, spec); s.e[s.n] = e
        for t, f in HOOK.items():
            if t in spec.tags: f(e)
        return s.n
    def GetEntity(s, i): return s.e.get(i)
    def GetTags(s, i): return s.e[i].spec.tags
    def DespawnEntity(s, i): assert i in s.e, 'despawned twice'; del s.e[i]
    def DespawnTagged(s, t):
        for k in [k for k, v in s.e.items() if t in v.spec.tags]: del s.e[k]
ses = SES(); HOOK = {}
class Bank:
    m = 5000
    def GiveItem(s, *a): pass
class UI:
    depth = 0
    def PushGameContext(s, c): UI.depth += 1; assert UI.depth == 1
    def PopGameContext(s, c, *a): UI.depth -= 1; assert UI.depth == 0
class Tele:
    def Teleport(s, p, at, e): p.at = at
class Set_:
    def __init__(s, i): s.setID = i
class Ward:
    def GetClothingSets(s): return [Set_(0), Set_(3), None, Set_(5)]
    def GetActiveClothingSetIndex(s): return 3
class GI:
    def GetStaticEntitySystem(s): return ses
    def GetTransactionSystem(s, g): return Bank()
    def GetUISystem(s, g): return UI()
    def GetTeleportationFacility(s, g): return Tele()
    def GetWardrobeSystem(s, g): return Ward()
    def __getattr__(s, k): return Any('GI.' + k)
class P:
    at = None
    def GetWorldPosition(s): return s.at
    def GetWorldYaw(s): return 12.0
    def GetPocketRadio(s): return None
class Scr:
    seen = []
    def Talk(s, place, line, words, drinks, at, field, typing, foot): assert len(words) == 4 and -1 <= at < 4 and line; s.seen.append((line, field, typing))
    def Menu(s, t, sub, lines, rights, at, keys): assert 0 <= at < len(lines) <= 10 and len(rights) <= len(lines), (lines, at); s.seen.append(lines)
    def Side(s, *a): s.seen.append(a)
    def __getattr__(s, k): return lambda *a: None
class Sys_:
    now = 50.0; rooted = False
    def __init__(s): s.scr, s.pl = Scr(), P()
    def Screen(s): return s.scr
    def Player(s): return s.pl
    def Now(s): return s.now
    def Money(s): return Bank.m
    def Pay(s, e): assert e <= Bank.m; Bank.m -= e
    def Root(s, on): s.rooted = on
    def Game(s): return None
    def Wake(s): pass
    def Area(s): return 0
    def Traffic(s): return s.tr
    def RailsData(s): return s.rails
    def Cameras(s): return s.cam
    def Hold(s, on): s.held = on
    def Travel(s): return Flo()
    def Hop(s, to): s.at = to
    hid = False
    def Unseen(s, on): assert on != s.hid, 'out of the picture twice'; s.hid = on
    def RidingOn(s): return -1
class CPS:
    @staticmethod
    def Get(): return S
class Spec: pass
class Req: pass
def mk(n): return Spec() if n == 'StaticEntitySpec' else (Comp() if n in ('CameraComponent', 'gameLightComponent') else Req())
class Stage:
    @staticmethod
    def Host(): return 'host'
    @staticmethod
    def NewMesh(n, name, path, app): assert path.endswith('.mesh'); return Comp(n, name)
class Rec:
    def GetItemRecord(s, i): return Any('r') if '03' not in i else None
class CSet:
    def IsEmpty(s, x): return x.setID == 5
class WS:
    def WardrobeClothingSetIndexToNumber(s, i): return i
class Flo:
    def Floor(s, at): return True
class Mx:
    def GetTranslation(s, m): return m
class Halts:
    def __getattr__(s, k): return [type('H', (), dict(name='stop %d' % i, line='L'))() for i in range(30)]
class Spots:
    def Get(s): return Halts()
S = Sys_()
R = Reds(F, dict(new_=mk, dflt=lambda n: 0 if n in ('EntityID', 'gameWardrobeClothingSetIndex') else Any(n), GameInstance=GI(), CPLog=lambda a, b: LOG.append((a, b)), CPV=lambda v: 'at', CPF=lambda x, n=0: '%.*f' % (n, x), CPStage=Stage, CPSystem=CPS, CPConfig=type('C', (), dict(Trains=staticmethod(lambda: True), Music=staticmethod(lambda: True)))(),
     GameObject=Any(), CreateCRUID=lambda x: x, CPVoice=Any(), CPAreas=type('A', (), dict(Name=staticmethod(lambda i: 'Sky Port and Sky Deck')))(), TweakDBInterface=Rec(), TDBID=Any(), GetLocalizedItemNameByCName=lambda x: 'a coat', EquipmentSystem=Any(), ItemID=Any(), ItemActionsHelper=Any(), ClothingSet=CSet(), WorldTransform=Any(), Matrix=Mx(), ELightType=Any(), ELightUnit=Any(), WardrobeSystem=WS(), UIGameContext=Any(), CPSpots=Spots(),
     StrLen=len, StrLeft=lambda s, n: s[:n], StrLower=lambda s: s.lower(), StrContains=lambda a, b: b in a, StrReplaceAll=lambda a, b, c: a.replace(b, c), EnumInt=lambda k: dict(IK_Space=32, IK_Enter=13, IK_Backspace=8, IK_SingleQuote=222).get(k.split('.')[-1], ord(k[-1]) if len(k.split('_')[-1]) == 1 else 0), CeilF=lambda x: math.ceil(x), CPGood=type('G', (), dict(price=0, id='', count=1, label='', here=False)), IsNameValid=lambda n: bool(n) and n != 'None'), limit=10 ** 8)
E = R.env; K = lambda n: 'IK.IK_' + n; V = E['Vector4']
random.seed(3)
# ---- Brendan
B = E['CPBrendan'](); B.sys = S; topics = {}
def typed(t):
    B.Key(K('T'), False); assert B.m_typing and UI.depth == 1
    for c in t.upper(): B.Key(K('Space') if c == ' ' else K('SingleQuote') if c == "'" else K(c), False)
    B.Key(K('Backspace'), False); B.Key(K(t[-1].upper()), False)
    n = len(LOG); B.Key(K('Enter'), False); assert UI.depth == 0; return [x[1] for x in LOG[n:] if 'heard' in x[1]][0]
for r in range(60):
    B.Show(); assert S.rooted
    for i in range(12):
        if not B.m_open: break
        B.Key(K(random.choice('1234DAFC')), False); S.now += 0.25; B.Tick(S.now)
    B.Close(); assert not S.rooted and UI.depth == 0
want = {'tell me a joke': 'joke', 'how are you': 'howareyou', 'who are you': 'whoareyou', "what's up": None, 'i love you': 'love', 'where is the casino': 'palace', 'a drink please': 'drinkMenu', 'zxqj': 'unknown', 'goodbye': 'farewell'}
for t, w in want.items():
    B.Show(); h = typed(t); assert w is None or h.endswith(': ' + w), (t, h); B.Close(); assert not S.rooted
print('Brendan: 60 talks, %d typed sentences understood as they should be' % len(want))
# ---- the cameras
C = E['CPCameras'](); C.sys = S; S.cam = C; HOOK['CrystalPalace.Eye'] = C.OnEye
w = E['CPExtras'].Wall(0); S.pl.at = w; assert C.Offer(w) == 1 and C.Offer(E['CPExtras'].Booth()) == 2
C.Show(); seen = set()
def ticks(n):
    for i in range(n): S.now += 0.25; C.Tick(S.now)
for i in range(24):
    ticks(12); assert C.m_phase == 3 and C.m_eye is not None and C.m_eye.on; seen.add(C.m_at); assert sum('CrystalPalace.Eye' in e.spec.tags for e in ses.e.values()) == 1
    C.Key(K(random.choice(['D', 'D', 'D', 'A'])))
ticks(12); C.Key(K('C')); ticks(14); assert C.m_phase == 0 and not S.rooted and S.pl.at is not None and abs(S.pl.at.X - w.X) < 0.01 and not ses.e, (C.m_phase, len(ses.e))
C.Show(); ticks(5); C.Stop(); assert not S.rooted and not ses.e and abs(S.pl.at.X - w.X) < 0.01
print('cameras: %d of %d looked through; V back at the screens, nothing left' % (len(seen), len(C.Data().lenses)))
# ---- the clothes
W = E['CPClothes'](); W.sys = S; n = 0
for i, c in enumerate(C.Data().closets):
    assert C.Offer(c.at) == 10 + i, (i, C.Offer(c.at)); C.Words(10 + i); Bank.m = 5000
    for r in range(3):
        W.Show(c); assert S.rooted
        for k in range(14):
            if not W.m_open: break
            W.Key(K(random.choice('SWFFC'))); n += 1
        W.Close(); assert not S.rooted
print('clothes: %d places, %d keys' % (len(C.Data().closets), n))
# ---- the boards, all the stops, for a while; the moss
S.rails = E['CPRails'](); S.rails.Fill(); S.tr = E['CPTraffic'](); S.tr.sys = S; S.tr.Ready(); S.tr.m_on = True
Q = E['CPBoards'](); Q.sys = S; HOOK['CrystalPalace.Board'] = Q.OnBoard; Q.Ready(); PL = E['CPBoardPlaces']; worst = 0; n = 0; shown = set()
for st in random.sample(range(len(S.rails.stations)), 9):
    q = S.rails.stations[st]; at = V(q.ox, q.oy, q.z + 1.0, 1.0)
    for f in range(900):
        S.now += 1 / 15; S.tr.m_clock += 1 / 15
        if f % 4 == 0: Q.Tick(at, S.now)
        Q.Step(1 / 15)
        if f > 60 and f % 4 == 3:
            for b in Q.m_live:
                for w_ in b.windows:
                    if w_.roll >= 1.0:
                        per, pitch = (2, PL.StatePitch()) if w_.state else (5, PL.DigitPitch()); s = w_.a if w_.shows // per == 0 else w_.b; o = w_.b if w_.shows // per == 0 else w_.a
                        z0 = PL.StateZ() if w_.state else PL.DigitZ(); worst = max(worst, abs(s.at.Z - z0 - (w_.shows % per) * pitch)); assert abs(o.at.Y - 0.0075) < 1e-6, 'the other strip is not put away'; n += 1
                    shown.add((w_.state, w_.shows))
    assert Q.m_live, 'no board at stop %d' % st
Q.Clear(); assert not ses.e and worst < 1e-6
print('boards: %d windows looked at, every strip in its place; states seen %s' % (n, sorted(x[1] for x in shown if x[0])))
M = E['CPMoss'](); M.sys = S; HOOK['CrystalPalace.Moss'] = M.OnBed; at = V(-15000.0, 10480.0, 15416.0, 1.0)
for k in range(20): S.now += 0.25; M.Tick(at, S.now)
print('moss: %d beds, %d pieces;' % (len(ses.e), sum(len(e.c) for e in ses.e.values())), LOG[-1][1]); assert len(ses.e) == 14 and sum(len(e.c) for e in ses.e.values()) == 237
M.Tick(V(-15000.0, 10480.0, 15040.0, 1.0), S.now); assert not ses.e
# ---- a ride on NCART between any two stops of a line: the way's stops, a walk through the car
T_ = E['CPTrain'](); T_.sys = S; HOOK['CrystalPalace.Car0'] = lambda e: T_.OnCar(e, 0); HOOK['CrystalPalace.Car1'] = lambda e: T_.OnCar(e, 1); Ent.SetWorldTransform = lambda s, t: None
Comp.GetLocalToWorld = lambda s: s.at
from lupa import lua54
import os
PAL = palace('resources', 'crystal_palace', 'shared', 'ncart.lua')
if os.path.exists(PAL):
    t = open(PAL, encoding='utf-8').read(); a = t.index('NC.WALK = '); b = t.index('--- r42: the riders seen in the car'); L = lua54.LuaRuntime(unpack_returned_tuples=True); L.execute('NC = {}\n' + t[a:b])
    for i in range(20000):
        x, y = random.uniform(-3, 3), random.uniform(-10, 9); p = E['CPTrain'].Within(x, y); q = L.globals().NC.walkClamp(x, y); assert abs((p.X - x) ** 2 + (p.Y - y) ** 2 - (q[0] - x) ** 2 - (q[1] - y) ** 2) < 1e-9, (x, y, p.X, p.Y, q)
rides = 0; far = 0.0; most = 0; hop = away = 0.0; hops = 0
for r in range(40):
    f = random.randrange(len(S.rails.stations)); to = random.choice([i for i, q in enumerate(S.rails.stations) if q.line == S.rails.stations[f].line and i != f]); S.scr.route = []
    S.scr.Route = lambda names, part: S.scr.route.append((len(names), part))
    assert T_.Begin(f, to); n = len(T_.m_stops); most = max(most, n); assert T_.m_stops[0] == f and T_.m_stops[-1] == to and list(T_.m_marks) == sorted(T_.m_marks) and 2 <= n <= 9, (list(T_.m_stops), list(T_.m_marks))
    for k in range(200000):
        was, riding = S.pl.at, T_.Riding(); S.now += 1 / 30; T_.Step(1 / 30)
        if not T_.Busy(): break
        if riding and T_.Riding():
            assert S.hid, 'V stands on the platform the train goes by'
            # V's own body goes along beside the cars, in short steps: a long one and the game stops the ride with its loading screen
            b = S.pl.at; c = S.rails.At(T_.m_line, T_.Along(T_.m_t)); d = math.dist((b.X, b.Y, b.Z), (was.X, was.Y, was.Z)); hop, hops = max(hop, d), hops + (d > 0.5); away = max(away, math.dist((b.X, b.Y, b.Z), (c.X, c.Y, c.Z)))
        if T_.Riding() and k % 20 == 0:
            T_.Hand(K(random.choice('WASDG')), random.random() < 0.7); T_.Look(random.uniform(-200, 200), random.uniform(-30, 30))
            if T_.m_stand: far = max(far, abs(T_.m_walkY + 2.86)); assert abs(T_.m_walkX) <= 1.7001 and -8.52 < T_.m_walkY < 7.42
    assert not T_.Busy() and not S.hid and S.at == to and not any('CrystalPalace.Car0' in e.spec.tags for e in ses.e.values()); rides += 1
    ps = [p for _, p in S.scr.route]; assert ps[0] < 0.05 and ps[-1] > 0.99 and all(b >= a - 1e-6 for a, b in zip(ps, ps[1:])), (ps[0], ps[-1])
print('NCART: %d rides, at most %d stops on the way, %.1f m walked from the seat; the body went along in %d steps of at most %.1f m, never more than %.1f m from the cars' % (rides, most, far, hops, hop, away)); assert hop < 28 and away < 45 and hops > 40 * 5
print('REST OK')
