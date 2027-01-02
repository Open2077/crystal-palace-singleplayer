"""The rocket, seen: the flight up and the flight down run outside the game from the booking to the last step, with the view beside the
ship, and V in the city beside the mount. The ship must be whole (hull, legs, lamps, engines), where the palace's multiplayer version has
it, burn and trail when that one does, never stand in a window, and never be there twice; nothing may be left behind."""
from paths import palace, script
import sys, math
from redsrun import Reds, Any
from lupa import lua54
L = lua54.LuaRuntime(unpack_returned_tuples=True)
W = palace('resources', 'crystal_palace', 'shared') + '/'
L.execute("CrystalPalace = {}")
L.execute(open(W + 'station.lua', encoding='utf-8').read()); L.execute(open(W + 'rocket.lua', encoding='utf-8').read())
RK = L.eval('CrystalPalace.rocket')
D = script('')
F = [D + n + '.reds' for n in ('Geo', 'Flight', 'Ship', 'Stage', 'Travel')]
LOG = []
class Comp:
    def __init__(s): s.at = None; s.on = True; s.q = None
    def SetLocalPosition(s, p): s.at = p
    def SetLocalOrientation(s, q): s.q = q
    def SetFOV(s, f): assert 20 < f < 120
    def Activate(s, *a): s.live = True
    def Deactivate(s, *a): s.live = False
    def Toggle(s, on): s.isEnabled = on
    def GetLocalToWorld(s): return s.at
class Mesh(Comp):
    class M:
        path = None
        def __mul__(s, p): n = Mesh.M(); n.path = p; return n
    def __init__(s): super().__init__(); s.mesh = Mesh.M()
class Ent:
    def __init__(s, i, spec): s.i, s.spec, s.c, s.at, s.q, s.moves = i, spec, [], spec.position, spec.orientation, 0
    def IsAttached(s): return S.now >= s.born + 0.3                     # (the game needs a moment for each)
    def AddComponent(s, c): s.c.append(c)
    def GetWorldPosition(s): return s.at
    def SetWorldTransform(s, t): assert s.IsAttached(); s.at, s.q = t.p, t.o; s.moves += 1
class SES:
    def __init__(s): s.e, s.n, s.made = {}, 0, 0
    def SpawnEntity(s, spec):
        s.n += 1; s.made += 1; e = Ent(s.n, spec); e.born = S.now; s.e[s.n] = e
        for t, f in HOOK.items():
            if t in spec.tags: f(e)
        return s.n
    def GetEntity(s, i): return s.e.get(i)
    def IsSpawning(s, i): return False
    def DespawnEntity(s, i): assert i in s.e, 'despawned twice'; del s.e[i]
    def DespawnTagged(s, t):
        for k in [k for k, v in s.e.items() if t in v.spec.tags]: del s.e[k]
    def tagged(s, t): return [v for v in s.e.values() if t in v.spec.tags]
ses = SES(); HOOK = {}
class WT:
    p = o = None
    def SetPosition(s, t, p): t.p = p
    def SetOrientation(s, t, o): t.o = o
class Entry:
    def __init__(s, i): s.i = i
    def GetId(s): return s.i
class Journal:
    active = ['q000_something', 'sq021_other']
    def GetQuests(s, c, out):
        assert c.stateFilter.active
        out[:] = [Entry(x) for x in Journal.active]
class Tele:
    def Teleport(s, p, at, e): S.pl.at = at
class GI:
    def GetStaticEntitySystem(s): return ses
    def GetJournalManager(s, g): return Journal()
    def GetTeleportationFacility(s, g): return Tele()
    def GetSpatialQueriesSystem(s, g): return Q()
    def __getattr__(s, k): return Any('GI.' + k)
class Q:
    def SyncRaycastByCollisionGroup(s, a, b, group, *r): return group == 'Static'
class P:
    at = None
    def GetWorldPosition(s): return s.at
class Scr:
    words = []
    def FlightWords(s, *a): s.words.append(a)
    def __getattr__(s, k): return lambda *a: None
class Sys_:
    now = 100.0; done = None
    def __init__(s): s.scr, s.pl = Scr(), P()
    def Screen(s): return s.scr
    def Player(s): return s.pl
    def Now(s): return s.now
    def Game(s): return None
    def Arrived(s, up): s.done = up
    def Travel(s): return s.tr
    def Mount(s): return s.mt
    def __getattr__(s, k): return lambda *a: None
S = Sys_()
class Spec: pass
class Ears:
    """what is asked of the game's sounds, and when in the flight"""
    did = []; own = True
    def PlaySoundEvent(s, p, e): Ears.did.append((T.Clock() if T.Busy() else None, str(e), 1))
    def StopSoundEvent(s, p, e): Ears.did.append((T.Clock() if T.Busy() else None, str(e), 0))
    def __getattr__(s, k): return lambda *a: None
def mk(n): return Spec() if n == 'StaticEntitySpec' else (Mesh() if n == 'MeshComponent' else (Comp() if n in ('CameraComponent', 'gameLightComponent') else Any(n)))
class Dflt:
    def __init__(s): pass
def dflt(n):
    if n == 'EntityID': return 0
    if n == 'WorldTransform': return WT()
    return Dflt()
R = Reds(F, dict(new_=mk, dflt=dflt, GameInstance=GI(), CPLog=lambda a, b: LOG.append((a, b)), CPV=lambda v: '%.1f %.1f %.1f' % (v.X, v.Y, v.Z), CPF=lambda x, n=0: '%.*f' % (n, x), WorldTransform=WT(),
                 CreateCRUID=lambda x: x, GameObject=Ears(), ELightType=Any(), ELightUnit=Any(), shadowsShadowCastingMode=Any(), Matrix=type('M', (), dict(GetTranslation=staticmethod(lambda m: m)))(),
                 CPVoice=type('V', (), dict(There=staticmethod(lambda: Ears.own), Play=staticmethod(lambda e: Ears().PlaySoundEvent(None, e)), Stop=staticmethod(lambda e: Ears().StopSoundEvent(None, e))))(), CPScreen=Any(), NameToString=str, StringToName=str,
                 StrBeginsWith=lambda a, b: a.startswith(b), StrFindFirst=lambda a, b: a.find(b), CeilF=math.ceil, FloorF=math.floor, CPSystem=Any()), limit=10 ** 9)
E = R.env
T = E['CPTravel'](); S.tr = T; T.Init(S); M = E['CPMount'](); S.mt = M; M.Init(S)
HOOK['CrystalPalace.Cabin'] = T.Stage().OnCabin; HOOK['CrystalPalace.Ship'] = T.Stage().OnShip; HOOK['CrystalPalace.MountShip'] = M.OnAssemble
V = lambda x, y, z: E['CPGeo'].V(float(x), float(y), float(z), 1.0)
one = lambda t: (ses.tagged(t) or [None])[0]
def part(tag, file): return next((e for e in ses.tagged(tag) if e.spec.templatePath.endswith(file + '.ent')), None)
def near(e): return e is not None and e.at.Z > -2000
def tick(n=1, at=None):
    for i in range(n): S.now += 0.25; M.Tick(at or S.pl.at, S.now)
# ---- V in Night City: the ship on its mount
S.pl.at = V(2000, 800, 20); tick(8); assert not ses.e, 'made from across the city'
S.pl.at = V(-3000, 700, 20); tick(30)
ship = one('CrystalPalace.MountShip'); assert ship and len(ses.tagged('CrystalPalace.MountParts')) == 2 and part('CrystalPalace.MountParts', 'orbital_air_lamps') and part('CrystalPalace.MountParts', 'orbital_air_idle')
hull = [c for c in ship.c if c.mesh.path]; legs = [c for c in hull if c.mesh.path.endswith('_legs.mesh')]
assert len(hull) == 10 and len(legs) == 1 and legs[0].isEnabled and all(c.isEnabled and c.autoHideDistance > 5000 for c in hull), [(c.mesh.path, c.isEnabled) for c in hull]
ls = RK.ship(RK.at('up', -12.0)); assert math.dist((ship.at.X, ship.at.Y, ship.at.Z), ls[:3]) < 0.02 and math.dist((ship.at.X, ship.at.Y, ship.at.Z), (-3831.6, 381.2, 40.99)) < 0.3, ship.at.__dict__
Journal.active = ['q306_devils_bargain']; tick(8); assert not ses.e, 'two ships on the mount in The Killing Moon'
Journal.active = []; tick(8); assert one('CrystalPalace.MountShip')
print('the mount: the ship stands there, whole, with its lamps and its vapour; it makes room for the quest')
# ---- the two flights
def fly(up, views, skip=None):
    """views: {from second: view}; the view is reached by the V key"""
    S.done = None; place = V(-14996.0, 10440.0, 15416.0) if up else V(-3567.1, 383.95, 32.12)
    S.pl.at = T.Hall() if up else T.Cabin()
    assert T.Begin(up, True, place, 0.0, 'there', 'deck'); d = 'up' if up else 'down'; worst = 0.0; seen = dict(fire=[], brake=[], trail=[], clouds=[], idle=[], flame=[], ship=0, frames=0); dt = 1 / 50.0; k = 0; was = None
    while T.Busy():
        S.now += dt; k += 1
        T.Step(dt)
        if k % 13 == 0: M.Tick(S.pl.at, S.now)
        assert k < 20000, 'the flight never ends'
        if T.Flying():
            t = T.Clock(); want = [v for a, v in sorted(views.items()) if t >= a][-1] if any(t >= a for a in views) else 0
            n = 0
            while T.m_view != want: T.NextView(); n += 1; assert n < 4
            sh = one('CrystalPalace.Ship'); cab = one('CrystalPalace.Cabin'); p = RK.at(d, t); g = lambda f: part('CrystalPalace.ShipParts', f)
            assert sh and cab and len([c for c in sh.c if isinstance(c, Mesh)]) == 10, 'no whole ship'
            assert not ses.tagged('CrystalPalace.MountShip'), 'two ships'
            live = T.m_viewWas
            if was == live:                                   # (a frame after the view changed)
                seen['frames'] += 1
                if live == 2:
                    lx = RK.ship(p); worst = max(worst, math.dist((sh.at.X, sh.at.Y, sh.at.Z), lx[:3])); seen['ship'] += 1
                    lq = RK.quat(*RK.axes(lx[3], lx[4], lx[5])); assert 1 - abs(sh.q.i * lq[0] + sh.q.j * lq[1] + sh.q.k * lq[2] + sh.q.r * lq[3]) < 1e-4
                    assert cab.at.Z < -2000, 'the bare cabin beside the ship'
                    assert near(g('orbital_air_lamps')), 'its lamps at %.1f' % t
                    for f, key in (('orbital_air_fire', 'fire'), ('orbital_air_brake', 'brake'), ('orbital_air_trail', 'trail'), ('orbital_air_idle', 'idle')):
                        if near(g(f)):
                            seen[key].append(t); assert math.dist((g(f).at.X, g(f).at.Y, g(f).at.Z), (sh.at.X, sh.at.Y, sh.at.Z)) < 0.01 or S.now - g(f).born < 0.4
                    # our own flames: only while the engines burn, along the ship, whole out of its bells as they burn full, never the game's in space (they hang straight down)
                    fl = g('orbital_air_flame'); assert near(fl) == (p.fire > 0.02) or abs(p.fire - 0.02) < 0.01, ('flames', t, p.fire); assert not (p.space and (near(g('orbital_air_fire')) or near(g('orbital_air_brake')))), t
                    if near(fl):
                        seen['flame'].append(t); z = lambda q: (2 * (q.i * q.k + q.r * q.j), 2 * (q.j * q.k - q.r * q.i), 1 - 2 * (q.i * q.i + q.j * q.j)); u = z(sh.q); off = [fl.at.X - sh.at.X, fl.at.Y - sh.at.Y, fl.at.Z - sh.at.Z]
                        assert math.dist(u, z(fl.q)) < 1e-5 and math.dist(off, [q * 66.0 * (1 - p.fire) for q in u]) < 0.02, (t, off, p.fire)
                    lg = [c for c in sh.c if isinstance(c, Mesh) and c.mesh.path.endswith('_legs.mesh')][0]; assert lg.isEnabled == (not p.space and p.place == 'city'), t
                else:
                    assert sh.at.Z < -2000 and not any(near(e) for e in ses.tagged('CrystalPalace.ShipParts')), 'the ship in a window at %.1f' % t
            if ses.tagged('CrystalPalace.Clouds'): seen['clouds'].append(t)
            was = live
    assert S.done == up and not T.ShipTaken()
    return worst, seen
w, s = fly(True, {-20: 2}); span = lambda a: (round(min(a), 1), round(max(a), 1)) if a else None
print('up, seen from outside: the ship at most %.3f m from where the multiplayer palace has it; engines %s, trail %s, vapour %s, clouds from %s' % (w, span(s['fire']), span(s['trail']), span(s['idle']), span(s['clouds'])))
assert w < 0.05 and s['ship'] > 3000
assert -3.5 < min(s['fire']) < 0.0 and max(s['trail']) < 36 and 1 < min(s['trail']) < 12 and max(s['idle']) < 0 and abs(min(s['clouds']) + 3) < 0.1 and not s['brake']
assert not ses.tagged('CrystalPalace.Ship') and not ses.tagged('CrystalPalace.ShipParts') and not ses.tagged('CrystalPalace.Cabin')
S.now += 60; M.Tick(S.pl.at, S.now); assert not ses.e, [e.spec.templatePath for e in ses.e.values()]
w, s = fly(False, {-20: 2}); print('down, seen from outside: %.3f m; the engines burn %s, the landing flames %s, clouds from %s' % (w, span(s['flame']), span(s['brake']), span(s['clouds'])))
assert w < 0.05 and s['brake'] and not s['trail'] and min(s['brake']) > 45 and not s['fire'] and s['clouds'] and min(s['clouds']) > 60
assert 27 < min(s['flame']) < 27.6 and not [t for t in s['flame'] if 39.1 < t < 50.9] and 69.9 < max(s['flame']) < 70.8, span(s['flame'])
tick(8); assert one('CrystalPalace.MountShip') and ses.tagged('CrystalPalace.Clouds'); S.now += 60; tick(8); assert not ses.tagged('CrystalPalace.Clouds'), 'clouds for ever'
w, s = fly(True, {-20: 0, 5: 1, 8: 2, 12: 0, 20: 2, 50: 0, 55: 2}); print('up with the view changed six times: %.3f m, %d frames beside the ship of %d' % (w, s['ship'], s['frames'])); assert w < 0.05
S.now += 60; M.Tick(S.pl.at, S.now); assert not ses.e
w, s = fly(False, {-20: 0}); assert not s['ship'] and not s['brake'] and s['clouds']; tick(8)
M.Clear(); assert not ses.e, 'left behind'
# ---- what one hears. The game's launch was measured: it roars for 18.5 s and is gone after 24; so while the engines burn one younger than that is always on, and none once they are out
ROAR, CABIN = 'q306_sc_11_rocket_launch', 'amb_q203_space_shuttle_cockpit'
def heard(up, own):
    Ears.did, Ears.own = [], own; fly(up, {-20: 0}); d = 'up' if up else 'down'; jump = 32.0 if up else 39.0; did = [(t if t is not None else 999.0, e, on) for t, e, on in Ears.did]; tick(8)
    def on(e, t, long=1e9):
        a = [x for x, n, k in did if n == e and k and x <= t and t - x < long]; return bool(a) and not [x for x, n, k in did if n == e and not k and max(a) <= x <= t]
    t = -11.0; quiet = []
    while t < (82.0 if up else 72.0):
        p = RK.at(d, t)
        if not own and p.fire > 0.6 and not on(ROAR, t, 18.5) and not on('q306_sc_11_rocket_startup', t, 6.5): quiet.append(round(t, 1))      # (they start with a sound of their own)
        if not own and (t > jump + 0.1 if up else jump + 0.1 < t < 50.0 or t > 70.8): assert not on(ROAR, t), ('the engines are heard, out as they are', t)
        if t < jump - 0.1 or t > jump + 2.2: assert on(CABIN, t), ('no sound of the cabin at', t)
        t += 0.1
    assert not quiet, ('the engines burn and nothing is heard', d, quiet[:5], quiet[-1]); left = [e for e in {n for _, n, k in did if k} if did[max(i for i, x in enumerate(did) if x[1] == e)][2] and e in (ROAR, CABIN, 'lcm_falling_wind_loop', 'mus_q203_in_the_shuttle', 'q306_sc_11_rocket_pad_idle')]; assert not left, left; return len(did)
# the same on a slow machine, by the clock on the wall: seven pictures a second, and every five seconds one that takes a second and a half. (For how long each
# recording is heard in full: the game's measured, the voice pack's by their length)
FULL = {ROAR: 18.0, 'q306_sc_11_rocket_startup': 6.5, 'cp_rocket_launch': 37.5, 'cp_rocket_burn': 14.8, 'cp_rocket_landing': 34.8}
def slow(up, own, dt, hitch):
    Ears.did, Ears.own = [], own; place = V(-14996.0, 10440.0, 15416.0) if up else V(-3567.1, 383.95, 32.12); S.pl.at = T.Hall() if up else T.Cabin(); assert T.Begin(up, True, place, 0.0, 'there', 'deck')
    d = 'up' if up else 'down'; k = n = 0; on = {}; t0 = S.now; least = 1e9
    while T.Busy():
        step = hitch if hitch and k % max(1, int(5 / dt)) == 0 else dt; S.now += step; k += 1; T.Step(step); assert k < 20000
        for _, e, go in Ears.did[n:]: on.pop(e, None); on.update({e: S.now} if go else {})
        n = len(Ears.did)
        if T.Flying():
            p = RK.at(d, T.Clock())
            if p.fire > 0.6: left = max([FULL[e] - (S.now - a) for e, a in on.items() if e in FULL] or [-1]); assert left > 0, ('the engines burn and nothing is heard', d, own, T.Clock(), on); least = min(least, left)
            if (T.Clock() > 32.2 if up else 39.2 < T.Clock() < 50.0 or T.Clock() > 70.9): assert ROAR not in on, ('the engines are heard, out as they are', d, T.Clock())
    tick(8); assert least < 1e9 and ROAR not in on, d; return least, S.now - t0
S.now += 60; M.Clear(); n = []
for own in (False, True):
    for dt, hitch in ((1 / 60, 0), (1 / 7, 0), (1 / 7, 1.5), (1 / 25, 1.5), (1 / 4, 2.0)):
        for up in (True, False): n.append(slow(up, own, dt, hitch)); S.now += 60; M.Clear()
print('heard on slow machines too: while the engines burn the recording of them has at least %.1f s to go (the flights took %.0f to %.0f s)' % (min(a for a, b in n), min(b for a, b in n), max(b for a, b in n)))
n = []
for own in (False, True):
    for up in (True, False): n.append(heard(up, own)); S.now += 60; M.Clear()
Ears.own = True
print('heard: while the engines burn there is always a roar that is not fading, the cabin sounds on before and after the jump, and nothing goes on afterwards (%s events)' % n)
# ---- broken off in the middle
S.pl.at = T.Hall(); T.Begin(True, True, V(-14996.0, 10440.0, 15416.0), 0.0, 'there', 'deck')
for i in range(900): S.now += 0.02; T.Step(0.02)
assert T.Flying(); T.Abort('a test'); M.Clear(); assert not ses.e and not T.Busy()
bad = [b for a, b in LOG if 'NOT' in b or 'MISSING' in b or 'refused' in b]; assert not bad, bad[:5]
print('THE ROCKET IS THERE: on its mount, beside the flights up and down, and nowhere twice')
