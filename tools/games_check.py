"""The table games, the pool tables and the slot machines of the mod played outside the game, as one plays them: with the mouse only. The
pointer is moved over the picture of the table, the plates on its rim and the boxes on its felt are clicked where they are seen.
Nothing may hang, no eddie may appear or vanish, nothing may lie off its table or stay behind. And the mod's tables are held against the
multiplayer palace's own code: what every point of a felt bets on, every view, the reels, the cards' worth."""
from paths import palace, script
import json, os, sys, random, math, time
import redsrun
from redsrun import Reds, Any, Struct
D = script('')
F = [D + n + '.reds' for n in ('Geo', 'Screen', 'Models', 'Felts', 'Eye', 'Felt', 'Rims', 'Rules', 'Palm', 'Tables', 'Pool', 'Holdem', 'Machines', 'Slots')]
LOG = []
class Item:
    def __init__(s, id_, spec): s.id, s.spec, s.at, s.rot, s.comp = id_, spec, None, None, False
    def IsAttached(s): return True
    def FindComponentByName(s, n): return True if s.comp else None
    cam = None
    def SetWorldTransform(s, t):
        a, b = s.rot, t.rot
        real = s.at is None or math.dist((s.at.X, s.at.Y, s.at.Z), (t.at.X, t.at.Y, t.at.Z)) > 1e-4 or abs(a.i - b.i) + abs(a.j - b.j) + abs(a.k - b.k) + abs(a.r - b.r) > 1e-6
        s.at, s.rot = t.at, t.rot
        if s.cam and real: s.cam.lost = False
    def GetWorldPosition(s): return s.at
    def GetEntityID(s): return s.id
    def AddComponent(s, c):
        s.comp = True
        if isinstance(c, Eye): s.cam, c.host = c, s
class Eye:
    """a camera as the game has them (its test run of 2 January 2027): it stands where the thing stands that it is a part of. Shifted or turned by itself, in a thing
    that is not moved afterwards, it is lost: it stands as far from the middle of the world as it was shifted. (Here it is lost from the first, and only a real move of
    its thing finds it: more than the game was seen to ask for)"""
    host, lost, at, rot, fov, open = None, True, None, None, 60.0, None
    def GetLocalToWorld(s):
        if not s.lost: return s.host.at
        return s.at if s.at is not None else V4(0.0, 0.0, 0.0, 1.0)
    def SetLocalPosition(s, p): s.at, s.lost = p, True
    def SetLocalOrientation(s, q): s.rot, s.lost = q, True
    def SetFOV(s, f): s.fov = f
    def Activate(s, sec, b): Eye.open = s
    def Deactivate(s, sec, b): Eye.open = None if Eye.open is s else Eye.open
def taken():
    """where the picture is taken from, the picture's right, up and forward; None: from V's own eyes"""
    c = Eye.open
    if c is None or c.host.id not in ses.e: return None
    P, q = ((0.0, 0.0, 0.0), c.rot) if c.lost else ((c.host.at.X, c.host.at.Y, c.host.at.Z), c.host.rot)
    if c.lost and c.at is not None: P = (c.at.X, c.at.Y, c.at.Z)
    i, j, k, r = (q.i, q.j, q.k, q.r) if q is not None else (0.0, 0.0, 0.0, 1.0)
    return P, (1 - 2 * (j * j + k * k), 2 * (i * j + r * k), 2 * (i * k - r * j)), (2 * (i * k + r * j), 2 * (j * k - r * i), 1 - 2 * (i * i + j * j)), (2 * (i * j - r * k), 1 - 2 * (i * i + k * k), 2 * (j * k + r * i)), c.fov
def truly(p):
    """where the game's picture shows a point of the world: -1 to 1 each way, and how far before the camera"""
    t = taken()
    if t is None: return 0.0, 0.0, -1.0
    P, r, u, f, fov = t; d = (p.X - P[0], p.Y - P[1], p.Z - P[2]); z = sum(a * b for a, b in zip(d, f)); k = math.tan(math.radians(fov) / 2) * max(z, 1e-9)
    return sum(a * b for a, b in zip(d, r)) / k / (WINDOW[0] / WINDOW[1]), sum(a * b for a, b in zip(d, u)) / k, z
def drum(x, y): return x * (1 + .00995 * y * y), y * (1 + .08397 * x * x + .01035 * x ** 4)           # how the game bends its interface: laid here, seen there (-1 to 1)
def laid(x, y):
    """where a thing must be laid on the interface to be seen at x, y"""
    a, b = x, y
    for _ in range(60): p = drum(a, b); a, b = a + x - p[0], b + y - p[1]
    return a, b
class Lens:
    def GetActiveCameraWorldTransform(s, t): c = taken(); t.position = V4(*c[0], 1.0) if c else S.pl.at; return True
    def ProjectPoint(s, p): x, y, z = truly(p); return V4(max(-1.0, min(1.0, x if z > 0 else 1.0)), max(-1.0, min(1.0, y if z > 0 else 1.0)), 0.5, z)     # (it stops at the picture's rim)
class SES:
    def __init__(s): s.e, s.n, s.most = {}, 0, 0
    def SpawnEntity(s, spec):
        s.n += 1; it = Item(s.n, spec); s.e[s.n] = it; it.at, it.rot = spec.position, spec.orientation; s.most = max(s.most, len(s.e))
        if 'CrystalPalace.Item' in spec.tags:
            E['CPFelt'].OnItem(it); assert it.comp
        else: s.late.append(it)
        return s.n
    late = []
    def come(s):
        """the game puts things together a little later"""
        for it in s.late: S.felt.OnFelt(it)
        s.late = []
    def GetEntity(s, i): return s.e.get(i)
    def GetTags(s, i): return s.e[i].spec.tags
    def DespawnEntity(s, i): assert i in s.e, 'despawned twice: %r' % (i,); del s.e[i]
    def DespawnTagged(s, t):
        for k in [k for k, v in s.e.items() if t in v.spec.tags]: del s.e[k]
ses = SES()
class Bank:
    m = 0
    def GiveItem(s, p, m, e): assert isinstance(e, int) and e > 0, e; Bank.m += e
class GI:
    def GetStaticEntitySystem(s): return ses
    def GetTransactionSystem(s, g): return Bank()
    def GetCameraSystem(s, g): return Lens()
    def __getattr__(s, k): return Any('GI.' + k)
class Spec: pass
class WT:
    def SetPosition(s, t, p): t.at = p
    def SetOrientation(s, t, q): t.rot = q
class Trans: at = rot = None
WIDE, HIGH = 3840.0, 2160.0                                                     # the stage; a window of another shape shows more: so wide and so high, in the stage's units
WINDOW = [WIDE, HIGH]
def inside(c, rim=0): mx, my = (WINDOW[0] - WIDE) / 2, (WINDOW[1] - HIGH) / 2; return rim - mx < c[0] < WIDE + mx - rim and rim - my < c[1] < HIGH + my - rim
class Screen:
    """the picture as the eye over the table sees it; the words that stand in it"""
    words, said, how, help, ptr, low = [], '', 0, '', None, False
    def real(s):
        """the mod's own screen for the sums: where a thing is seen, where it has to be laid"""
        c = s.__dict__.get('mod')
        if c is None: c = s.__dict__['mod'] = E['CPScreen'](); c.Through(S.felt)
        c.m_wide, c.m_high, c.m_scale = WINDOW[0], WINDOW[1], 1.0; return c
    def Seen(s, p): return s.real().Seen(p)
    def Picture(s, p): return s.real().Picture(p)
    def Pointed(s, x, y): return s.real().Pointed(x, y)
    def Margin(s): return s.real().Margin()
    def High(s): return s.real().High()
    def Aspect(s): return s.real().Aspect()
    def Pointer(s, on, x, y): s.ptr = (x, y) if on else None
    def WordsBegin(s): s.new = []
    def Lines(s, low): s.low = low
    def Word(s, at, text, style, size=0, first=False):
        assert isinstance(text, str) and text and isinstance(style, int) and isinstance(size, int), (text, style, size); p = s.Seen(at)
        if p.Z > 0 and inside((p.X, p.Y)): s.new.append((text, style, size, p.X, p.Y, bool(first)))
    def WordsEnd(s): s.words = s.new; assert len(s.words) <= 40, len(s.words)
    def Say(s, t, style): assert isinstance(t, str) and 'None' not in t, t; s.said, s.how = t, style; SAID.add(t.split('.')[0][:40])
    def Help(s, t): s.help = t
    def Note(s, t, n): NOTES.append(t)
    def __getattr__(s, k): raise AttributeError('the screen has no ' + k)
SAID, NOTES = set(), []
class Player:
    at = None
    def GetWorldPosition(s): return s.at
class Sys:
    now = 100.0; rooted = False; hid = False; pot = 0
    def __init__(s): s.scr, s.pl = Screen(), Player()
    def Screen(s): return s.scr
    def Player(s): return s.pl
    def Now(s): return s.now
    def Money(s): return Bank.m
    def Pay(s, e): assert isinstance(e, int) and 0 <= e <= Bank.m, 'paid %r of %r' % (e, Bank.m); Bank.m -= e
    def Root(s, on): s.rooted = on
    def Game(s): return None
    def Wake(s): pass
    def Felt(s): return s.felt
    def Palm(s): return s.palm
    def Jackpot(s): return 25000 + s.pot
    def FeedJackpot(s, e): s.pot += e // 50
    def TakeJackpot(s): p = s.Jackpot(); s.pot = 0; return p
    def Unseen(s, on): assert on != s.hid; s.hid = on
class Where: position = None
def dflt(n): return Trans() if n == 'WorldTransform' else (Where() if n == 'Transform' else (0 if n == 'EntityID' else Any(n)))
class CPStageX:
    @staticmethod
    def Host(): return 'host'
    @staticmethod
    def NewMesh(*a): return Any('mesh')
def mk(n): return Spec() if n == 'StaticEntitySpec' else Eye()
R = Reds(F, dict(new_=mk, dflt=dflt, GameInstance=GI(), GetGameInstance=lambda: None, CPLog=lambda a, b: LOG.append((a, b)), CPV=lambda v: 'at', CPF=lambda x, n=1: '%.*f' % (n, x), CPStage=CPStageX, WorldTransform=WT(), MarketSystem=Any('m'), GameObject=Any('g'), CreateCRUID=lambda x: x, Matrix=type('M', (), dict(GetTranslation=staticmethod(lambda m: m)))))
E = R.env; S = Sys(); S.felt = E['CPFelt'](); S.felt.sys = S; S.felt.Init(S); S.palm = E['CPPalm'](); S.palm.sys = S
V4 = E['Vector4']; W_ = E['CPModels']
K = lambda n: 'IK.IK_' + n
def frames(sec, *games):
    for k in range(max(1, int(sec * 30))):
        S.now += 1 / 30; R.count[0] = 0
        for g in games:
            if hasattr(g, 'Step'): g.Step(1 / 30)
        ses.come(); S.felt.Step(1 / 30); S.palm.Step(1 / 30)
        if k % 8 == 0:
            for g in games:
                if hasattr(g, 'Tick'): g.Tick(S.now)
            S.felt.Tick(S.pl.at, S.now)
            if 'CP_SCENES' in os.environ: scene()
# what stood in the picture at some moments of the play, for screen_check.py to draw with the mod's own screen (CP_SCENES: the file they go to)
SCENES, _seen, _pick = {}, {}, random.Random(11)
def scene(name=None):
    p = S.palm
    if not p.On() or S.felt.m_swing < 1 or not (S.scr.words or S.scr.said): return
    k = (name or ('blackjack', 'blackjack', 'roulette', 'baccarat', 'craps', 'holdem', 'pool', 'slots')[S.felt.m_place.kind]); n = _seen[k] = _seen.get(k, 0) + 1; got = SCENES.setdefault(k, [])
    one = dict(words=[list(w) for w in S.scr.words], said=S.scr.said, how=S.scr.how, help=S.scr.help, ptr=S.scr.ptr, low=S.scr.low, window=list(WINDOW), plates=[list(q.edge[:8]) for q in p.m_plates if q.wants >= 0 and len(q.edge) >= 8])
    if len(got) < 14: got.append(one)
    elif _pick.random() < 14 / n: got[_pick.randrange(14)] = one
def things(): return [i for i in S.felt.m_items if i.key < 9000000] + S.felt.m_own
def sane():
    t = S.felt.m_place
    if not S.felt.Seated(): return
    for it in things():
        d = math.hypot(it.at.X - t.x, it.at.Y - t.y); z = it.at.Z - t.z; assert d < 3.2 and (-0.6 < z < 2.4 or -4.2 < z < -2.4), (it.key, it.model, d, z)
# ---------------------------------------------------------------- the mouse
def to(x, y):
    """the pointer goes to a point of the picture"""
    p = S.palm
    for _ in range(400):
        dx, dy = x - p.m_x, p.m_y - y
        if abs(dx) < 0.8 and abs(dy) < 0.8: return
        pace = 1.5 + min(1.1, 0.018 * (abs(dx) + abs(dy)) / 2.6); p.Move(dx / pace, dy / pace)
    raise AssertionError('the pointer does not come to %r' % ((x, y),))
def at(x, y, z):
    """where the pointer has to be laid to be seen over that point of the table: by the game's own picture, not by what the mod thinks of it"""
    x, y, z = truly(E['CPFelt'].Out(S.felt.m_place, x, y, z)); o = V4(); o.Z = z
    if z > 0.01: a, b = laid(x, y); o.X, o.Y = WIDE / 2 + a * WINDOW[0] / 2, HIGH / 2 - b * WINDOW[1] / 2
    return o
def click(x, y, button='LeftMouse', *games):
    to(x, y); S.palm.Key(K(button)); S.palm.Let(K(button)); frames(0.04, *games)
def plates(): return {p.wants // 100: i for i, p in enumerate(S.palm.m_plates) if p.wants >= 0}
WORDS = ['hit', 'stand', 'double', 'split', 'insure', 'no', 'deal', 'again', 'clear', 'spin', 'undo', 'roll', 'fold', 'check', 'call', 'bet', 'raise', 'allin', 'topup', 'rerack', 'concede', 'leave', 'minus', 'plus', 'auto']
def home(*games):
    """back to one's own eyes, the view at rest"""
    n = 0
    while S.palm.On() and (S.felt.m_view or S.felt.m_shot or S.felt.m_swing < 1):
        if S.felt.m_view: S.palm.Key(K('V'))
        frames(0.25, *games); n += 1; assert n < 80, (S.felt.m_view, S.felt.m_shot, S.felt.m_swing)
def press(act, *games):
    """the plate that does this (0: LEAVE), clicked in its middle"""
    home(*games)
    if act not in plates(): return
    i = plates()[act]; p = S.palm.m_plates[i]; c = at(p.x, p.y, p.z); assert c.Z > 0 and inside((c.X, c.Y)), 'a plate out of the picture'
    n = S.palm.m_presses; click(c.X, c.Y, 'LeftMouse', *games); assert not S.palm.On() or S.palm.m_presses == n + 1, 'the click on %s was lost' % WORDS[p.wants % 100]
def box(G, b, button='LeftMouse'):
    home(G); p = G.BoxAt(b); c = at(p.X, p.Y, p.Z); click(c.X, c.Y, button, G)
def near(i, seat):
    t = S.felt.m_felts.tables[i]; q = E['CPFelts'].Seats(t.kind); S.pl.at = E['CPFelt'].Out(t, q[seat * 2], q[seat * 2 + 1], 0.0)
def sat(G):
    """just sat down: every plate's place and every chip in the picture, apart from each other, and the pointer finds them"""
    frames(2.8, G); home(G); assert S.felt.m_on and S.felt.m_looked and S.scr.help and S.scr.ptr, (S.felt.m_on, S.scr.help, LOG[-4:])
    c = taken(); m = E['CPFelt'].Out(S.felt.m_place, 0.0, 0.0, 1.0); assert c and math.dist(c[0], (m.X, m.Y, m.Z)) < 6.0, ('the picture is taken from somewhere else', c)
    P = S.palm
    for i, p in enumerate(P.m_plates):
        assert len(p.edge) == 8 and all(inside(p.edge[k * 2:k * 2 + 2], 20) for k in range(4)), ('plate', i, p.edge, WINDOW, P.m_kind, S.felt.m_seat, S.felt.m_eyeFov, S.felt.m_swing, S.felt.m_shot)
    for i, c in enumerate(P.m_chips):
        assert inside((c.sx, c.sy), 20) and c.sr > 12, ('chip', i, c.sx, c.sy, c.sr)
        q = at(c.x, c.y, c.z + 0.010); assert math.hypot(q.X - c.sx, q.Y - c.sy) < 2.5, ('chip', i, 'is seen elsewhere', q.X - c.sx, q.Y - c.sy)
        if c.many: to(q.X, q.Y); assert (P.m_on, P.m_which) == (2, i), ('chip', i, P.m_on, P.m_which)
    for i, p in enumerate(P.m_plates):
        q = at(p.x, p.y, p.z); e = [sum(p.edge[k::2]) / 4 for k in (0, 1)]; assert math.hypot(q.X - e[0], q.Y - e[1]) < 6.0, ('plate', i, 'is seen elsewhere', q.X - e[0], q.Y - e[1])
    if P.m_kind != 7:
        # the felt under the pointer is the felt: points of it found again to the millimetre
        m = E['CPFelt'].Middle(P.m_kind); z = m.Z + (0.0285 if P.m_kind == 6 else 0.0); far = 0
        for _ in range(12):
            x, y = m.X + random.uniform(-.6, .6), m.Y + random.uniform(-.3, .3); c = at(x, y, z)
            if c.Z > 0 and inside((c.X, c.Y)): P.m_x, P.m_y = c.X, c.Y; assert P.Meets(); far = max(far, math.hypot(P.m_fx - x, P.m_fy - y))
        assert far < (0.004 if redsrun.F32 else 0.0001), far          # (15 km from the world's middle the game's own numbers step by a millimetre)
def left(G):
    """stood up: nothing of it stays"""
    assert not S.felt.Seated() and not S.rooted and not S.hid and not S.palm.On() and S.scr.ptr is None and not S.scr.words; frames(1.5, G)
    assert not [v for v in ses.e.values() if 'CrystalPalace.Felt' in v.spec.tags], 'the view stays'
    assert not things(), things(); ids = {x.id for x in S.felt.m_items} | {x.old for x in S.felt.m_items if x.turned}
    assert ids == set(ses.e), 'things left behind: %d, known %d' % (len(ses.e), len(ids))
what = sys.argv[1] if len(sys.argv) > 1 else 'all'; random.seed(int(sys.argv[2]) if len(sys.argv) > 2 else 5)
tables = S.felt.m_felts.tables
def by(*kinds): return [i for i, t in enumerate(tables) if t.kind in kinds]
def play(game, kinds, sittings, rounds):
    G = E['CPTables'](); G.sys = S; seen = {}; n = k = 0
    for s in range(sittings):
        kind = kinds[s % len(kinds)]; i = random.choice(by(kind)); seats = len(E['CPFelts'].Seats(kind)) // 2; near(i, (s // len(kinds)) % seats); Bank.m = start = random.choice([60000, 60000, 2500])
        G.Show(game); assert S.felt.Seated() and S.felt.m_table == i, (i, S.felt.m_table); sat(G); idle = 0
        for t in range(rounds):
            if not G.m_open: break
            have = plates(); acts = [a for a in have if a]; sane(); before = (Bank.m, G.Lying() + G.m_bet); frames(random.choice((0.1, 0.3)), G)
            if G.m_due > 0 or G.m_lands > 0: frames(0.5, G); continue
            have = plates(); acts = [a for a in have if a]
            if acts and random.random() < 0.6: a = random.choice(acts); press(a, G); seen[a] = seen.get(a, 0) + 1
            elif G.Betting():
                if random.random() < 0.3: S.palm.Key(K(random.choice(['MouseWheelUp', 'MouseWheelDown', '1', '2', '3', '4', '5', '6', '7', 'V'])))
                if game == 20: q = E['CPFelts'].WheelSet(); x, y = random.uniform(-1.25, 0.1), random.uniform(-.3, .55); c = at(x, y, q[8]); before = G.Lying(); click(c.X, c.Y, 'LeftMouse', G) if 0 < c.X < WIDE and 0 < c.Y < HIGH else None; b = -1
                else:
                    b = random.choice([0, 0, 0, 1] + list(range(16))) if game == 22 else random.randrange({19: 1, 21: 5}[game]); home(G); p = G.BoxAt(b); c = at(p.X, p.Y, p.Z); to(c.X, c.Y); b2 = S.palm.m_box
                    assert b2 == b or game == 22 and (b == 2 and b2 in (0, -1) or b == 0 and b2 == 2), ('another box than the one pointed at', b, b2); b = b2
                    if b >= 0: lay, m = G.BoxLies(b), Bank.m; click(c.X, c.Y, 'LeftMouse', G); assert G.BoxLies(b) - lay == m - Bank.m, ('a chip lost', b, lay, G.BoxLies(b), m, Bank.m); k += G.BoxLies(b) > lay
                if random.random() < 0.15: box(G, b, 'RightMouse') if b >= 0 else S.palm.Key(K('RightMouse'))
            assert Bank.m >= 0; n += 1
        lying = G.Lying() + G.m_bet
        for _ in range(3):
            if G.m_open: frames(0.3, G); press(0, G)
        assert not G.m_open, 'LEAVE does not leave'; assert Bank.m == start - G.m_in + G.m_out, 'eddies: %d, %d in, %d out' % (Bank.m - start, G.m_in, G.m_out); left(G)
    print('%s: %d sittings, %d turns with the mouse, %d bets; plates pressed: %s' % (E['CPTables'].Name(game), sittings, n, k, ', '.join('%s %d' % ({1: 'hit', 2: 'stand', 3: 'double', 4: 'split', 5: 'insure', 6: 'no', 7: 'deal/spin/roll', 8: 'again', 9: 'clear', 10: 'undo', 11: 'double all'}[a], c) for a, c in sorted(seen.items()))))
    return seen
if what in ('all', 'jack'): got = play(19, (0, 1), 24, 60); assert all(got.get(a) for a in (1, 2, 3, 6, 7, 8, 9)), got
if what in ('all', 'wheel'): got = play(20, (2,), 12, 60); assert all(got.get(a) for a in (7, 8, 9, 10, 11)), got
if what in ('all', 'punto'): got = play(21, (3,), 12, 50); assert all(got.get(a) for a in (7, 8, 9)), got
if what in ('all', 'dice'): got = play(22, (4,), 12, 60); assert got.get(7), got
if what in ('all', 'score'):
    from lupa import lua54
    L = lua54.LuaRuntime(unpack_returned_tuples=True); L.execute(open(palace('resources', 'crystal_palace_games', 'shared', 'rules.lua'), encoding='utf-8').read()); Q = L.eval('CasinoRules')
    nm = lambda c: 'A23456789TJQK'[c % 13] + 'SHDC'[c // 13]; n = 0
    for t in range(12000):
        d = random.sample(range(52), 9); R.count[0] = 0
        if t % 3 == 0: d = [c % 26 for c in d]; d = list(dict.fromkeys(d)) + [c for c in range(26, 52)]; d = d[:9]
        a, b = d[:2] + d[4:9], d[2:4] + d[4:9]
        ra, rb = (Q.best(L.table_from([nm(c) for c in x])) for x in (a, b)); ra = ra[0] if isinstance(ra, tuple) else ra; rb = rb[0] if isinstance(rb, tuple) else rb
        x, y = E['CPHoldem'].Score(a), E['CPHoldem'].Score(b); z = Q.compare(ra, rb)
        assert (x > y) - (x < y) == (z > 0) - (z < 0), (a, b, x, y, z); n += 1
    print("hold'em: %d pairs of hands ranked as the palace's rules rank them" % n)
if what in ('all', 'holdem'):
    G = E['CPHoldem'](); G.sys = S; hands = 0; words = {}; did = {}
    for s in range(14):
        i = random.choice(by(5)); near(i, s % 7); Bank.m = 60000 if s % 3 else 25 * tables[i].most; start = Bank.m; G.Show(); assert G.m_open, (Bank.m, tables[i].most, NOTES[-1:]); sat(G); steps = 0
        while G.m_open and steps < 900 and G.m_hands < 14:
            steps += 1; frames(0.34, G); sane()
            if not G.m_open: break
            for x in G.m_seats: assert x.stack >= 0 and x.bet >= 0, (x.name, x.stack, x.bet)
            have = [a for a in plates() if a]
            if G.m_turn == 0 and G.m_phase == 1:
                before = sum(x.stack for x in G.m_seats) + G.Pot(); assert 1 in have and 2 in have and 4 in have, have
                if 3 in have and random.random() < 0.3:
                    low = G.m_raise
                    for _ in range(random.randint(1, 6)): S.palm.Key(K(random.choice(['MouseWheelUp', 'MouseWheelUp', 'MouseWheelDown'])))
                    assert low <= G.m_raise <= G.m_seats[0].bet + G.m_seats[0].stack
                a = random.choice([2, 2, 2, 2, 1, 3, 3, 4] if steps % 7 else [2, 3]); a = a if a in have else 2; press(a, G); did[a] = did.get(a, 0) + 1
                if G.m_open and G.m_phase == 1: assert sum(x.stack for x in G.m_seats) + G.Pot() == before, 'chips'
            elif 5 in have and random.random() < 0.5: m, k = Bank.m, G.m_seats[0].stack; press(5, G); assert Bank.m + G.m_seats[0].stack == m + k and Bank.m < m; did[5] = did.get(5, 0) + 1
            if G.m_phase == 2:
                assert sum(G.m_won) == G.Pot(), (G.m_won, G.Pot())
                w = G.m_word.split(' E$')[-1]; words[w] = words.get(w, 0) + 1
        hands += G.m_hands; own = G.m_seats[0].stack if G.m_open else 0
        for _ in range(3):
            if G.m_open: own = G.m_seats[0].stack; press(0, G)
        assert not G.m_open and Bank.m >= 0; left(G)
    print("hold'em: %d hands with the mouse (%s); %s" % (hands, ', '.join('%s %d' % ({1: 'fold', 2: 'check/call', 3: 'bet/raise', 4: 'all in', 5: 'top up'}[a], c) for a, c in sorted(did.items())), ', '.join(sorted(words)))); assert all(did.get(a) for a in (1, 2, 3, 4, 5)), did
if what in ('all', 'pool'):
    for f in (False, True):
        redsrun.F32 = f; G = E['CPPool'](); G.sys = S; worst = shots = secs = stp = 0; ends = {}; held = pulled = 0
        for s in range(4 if not f else 2):
            i = random.choice(by(6)); near(i, s % 2); G.Show(s % 2 == 0); assert G.m_open; sat(G); n = 0; last = None
            while n < (16 if not f else 8):
                R.count[0] = 0
                if G.m_phase == 0 and G.m_turn == 0:
                    home(G); q = E['CPFelts'].Billiard(); z = q[0] + q[1]; P = S.palm; w = []
                    if G.m_hand:
                        for _ in range(200):
                            x, y = random.uniform(-1.3, -0.72 if G.m_kitchen else 1.3), random.uniform(-.6, .6); c = at(x, y, z)
                            if not (0 < c.X < WIDE and 0 < c.Y < HIGH): continue
                            to(c.X, c.Y); b = G.m_balls[0]; assert math.hypot(b.x - x, b.y - y) < 0.004 or G.m_kitchen, 'the cue ball does not follow the hand'; frames(0.04, G)
                            if P.m_on == 3 and G.m_ok: break
                        click(c.X, c.Y, 'LeftMouse', G); assert not G.m_hand, 'the cue ball does not stay where it is put'; held += 1
                    b = G.m_balls[0]; on = [o for o in G.m_balls[1:] if o.on]; o = random.choice(on) if random.random() < 0.8 else None
                    for _ in range(60):
                        x, y = (o.x, o.y) if o else (random.uniform(-1.2, 1.2), random.uniform(-.55, .55)); c = at(x, y, z)
                        if 0 < c.X < WIDE and 0 < c.Y < HIGH:
                            to(c.X, c.Y)
                            if P.m_on == 3: break
                        o = None
                    if math.hypot(x - b.x, y - b.y) > 0.05: assert abs(math.remainder(G.m_angle - math.atan2(y - b.y, x - b.x), 2 * math.pi)) < 0.02, 'the cue does not point there'
                    for _ in range(random.randint(0, 3)): P.Key(K(random.choice(['MouseWheelUp', 'MouseWheelDown', 'A', 'D'])))
                    frames(0.1, G); L9 = [p for p in G.m_line if p.at.Z - S.felt.m_place.z > 0]; assert L9 and len(G.m_line) == 9, len(L9)
                    if random.random() < 0.7:
                        # the cue drawn back with the button held, and let go
                        P.Key(K('LeftMouse')); assert G.m_pull; c0 = at(P.m_fx, P.m_fy, z); a = G.m_angle; want = random.uniform(0.15, 1.0); c1 = at(P.m_fx - math.cos(a) * 0.45 * want, P.m_fy - math.sin(a) * 0.45 * want, z)
                        to(c1.X, c1.Y); frames(0.05, G); assert G.m_angle == a and (abs(G.m_power - want) < 0.05 or not (0 < c1.X < WIDE and 0 < c1.Y < HIGH)), (G.m_power, want); sh0 = G.m_shots; P.Let(K('LeftMouse')); pulled += 1
                        if G.m_shots == sh0: P.Key(K('Space'))
                    else: P.Key(K('Space'))
                    n += 1; assert G.m_phase == 1, G.m_phase
                sh = G.m_shot; frames(0.4, G); sane()
                if sh is not None and sh is not last and G.m_phase != 1:
                    last = sh; shots += 1; secs += sh.t; stp = max(stp, sh.steps); assert sh.t < 40.0, sh.t
                    on = [b for b in sh.balls if b.on]
                    for a in on:
                        assert abs(a.x) < 1.42 and abs(a.y) < 0.70, (a.n, a.x, a.y)
                        for b in on:
                            if a.n < b.n: worst = max(worst, 0.057 - math.hypot(a.x - b.x, a.y - b.y))
                if G.m_phase == 3: ends[G.m_word] = ends.get(G.m_word, 0) + 1; frames(5.5, G)
            frames(0.5, G); press(0, G); assert not G.m_open; left(G)
        print('pool%s: %d shots, %d with the cue drawn back by hand, %d times the cue ball put down; %.1f s each, at most %d steps; balls at rest overlap by at most %.5f m; %s' % (' (32-bit)' if f else '', shots, pulled, held, secs / max(1, shots), stp, worst, ends))
    redsrun.F32 = False
if what in ('all', 'slots'):
    for look in range(4):
        G = E['CPSlots'](); G.sys = S; Bank.m = start = 30000; x, y, yaw = -14892.892 + look, 10252.743, random.uniform(0, 360); S.pl.at = E['CPGeo'].V(x, y, 15116.0, 1.0); G.Show(look, S.pl.at, yaw); m = G.m_m
        t = S.felt.m_place; assert math.hypot(math.hypot(t.x - x, t.y - y) - 0.739, 0) < 1e-3; sat(G); assert G.Made() and len(S.felt.m_own) == len(G.m_pieces) + 1 + 5, (len(S.felt.m_own), len(G.m_pieces)); step = G.m_drums[2]
        def window():
            """what stands in the window, piece by piece: reel, row -> symbol"""
            out = {}
            for r in range(m.reels):
                for s in range(len(m.kinds)):
                    k = r * len(m.kinds) + s
                    for q in G.m_pieces[G.m_at[k]:G.m_at[k] + G.m_many[k]]:
                        if q.at.Z - t.z > 1: j = 1 - q.pitch / step; out.setdefault((r, round(j)), []).append((s, abs(j - round(j))))
            return out
        def stands():
            w = window(); v = G.View()
            for r in range(m.reels):
                for k in range(3): assert [q[0] for q in w[(r, k)]] == [v[r * 3 + k]] and w[(r, k)][0][1] < 1e-3, ('reel', r, k, w.get((r, k)), v[r * 3 + k])
        stands(); spins = wins = free = 0
        for n in range(60):
            a = random.choice([4, 4, 4, 4, 4, 1, 2, 3]) if not G.m_free else 4
            if G.m_auto: a = 3 if random.random() < 0.3 else 0
            m0 = Bank.m; sp = G.m_spins
            if a: press(a, G)
            if G.m_turning: assert Bank.m in (m0 - G.Stake(), m0), (m0 - Bank.m, G.Stake())
            for _ in range(200):
                frames(0.1, G); sane()
                if not G.m_turning: break
                for c, l in window().items(): assert len(l) == 1, ('two pieces in one place', c, l)
            assert not G.m_turning; stands(); spins += G.m_spins - sp; free += G.m_isFree; v = G.View(); won = m.Won(v)
            if won and G.m_spins > sp:
                wins += 1; frames(0.12, G)
                if G.m_lit and not G.m_turning: fr = sorted((round(1 - q.pitch / step), round(S.felt.m_own.index(q))) for q in G.m_frames if q.at.Z - t.z > 1); assert sorted(c % 3 for c in G.m_cells) == [q[0] for q in fr], (G.m_cells, fr)
            assert sorted(G.m_cells) == sorted(won) or G.m_turning or not G.m_cells, (G.m_cells, won)
            if G.m_free: frames(2.5, G)
        press(0, G); assert not G.m_open and Bank.m == start - G.m_paid + G.m_won, (Bank.m, start, G.m_paid, G.m_won); left(G)
        print('%s: %d spins (%d free), %d with something won; %d pieces on %d drums, each symbol where the reckoning has it; %d E$ in, %d out' % (m.name, G.m_spins, free, wins, len(G.m_pieces) or sum(G.m_many), m.reels, G.m_paid, G.m_won))
if what in ('all', 'screens'):
    # windows of every shape: each table shows what it shows on a 16:9 screen
    shapes = {'16:9': (3840, 2160), '16:10': (3840, 2400), '4:3': (3840, 2880), '5:4': (3840, 3072), '21:9': (5160, 2160), '32:9': (7680, 2160)}; n = 0
    for name, (w, h) in shapes.items():
        WINDOW[:] = [float(w), float(h)]
        for kind in range(8):
            seats = len(E['CPFelts'].Seats(kind)) // 2
            for seat in range(seats):
                Bank.m = 200000; G = E[('CPTables', 'CPTables', 'CPTables', 'CPTables', 'CPTables', 'CPHoldem', 'CPPool', 'CPSlots')[kind]](); G.sys = S
                if kind == 7: S.pl.at = E['CPGeo'].V(-14892.9, 10252.7, 15116.0, 1.0); G.Show(0, S.pl.at, 40.0)
                else: near(random.choice(by(kind)), seat); G.Show(*([(19, 19, 20, 21, 22)[kind]] if kind < 5 else [] if kind == 5 else [False]))
                sat(G); home(G); f = S.felt; look, fov = V4(), 0.0; r = f.Stand(0, None, 0.0); t = math.tan(math.radians(f.m_eyeFov) / 2)
                want = math.tan(math.radians(r[2]) / 2); assert abs(t - want * max(1.0, 16 / 9 * h / w)) < 2e-4, (name, kind, seat, t, want); n += 1
                for _ in range(3):
                    if G.m_open: press(0, G); frames(0.3, G)
                assert not G.m_open, (name, kind, seat, plates(), S.scr.said); left(G)
    WINDOW[:] = [WIDE, HIGH]
    print('%d sittings in front of windows of %s: every plate and chip in the picture and under the pointer' % (n, ', '.join(shapes)))
if what in ('all', 'twin'):
    # the multiplayer palace's own code beside the mod's: the same bets under the pointer, the same views
    from lupa import lua54
    L = lua54.LuaRuntime(unpack_returned_tuples=True); P_ = palace('resources', 'crystal_palace_games') + '/'
    L.execute("""CreateThread = function() end Wait = function() end TriggerServerEvent = function() end Open77 = { camera = {} } vector3 = nil
      CasinoClient = { log = function() end, logOnce = function() end, now = function() return 0 end, props = {},
        world = function(d, x, y, z) local a = math.rad(d.yaw) local c, s = math.cos(a), math.sin(a) return d.x + x * c - y * s, d.y + x * s + y * c, d.z + z end }""")
    for f in ('shared/config.lua', 'shared/rules.lua', 'shared/tables.lua', 'shared/rails.lua', 'shared/pool.lua', 'shared/slots_data.lua', 'shared/slots.lua', 'client/camera.lua', 'client/props.lua', 'client/felt.lua'):
        L.execute(open(P_ + f, encoding='utf-8').read())
    L.execute("CasinoClient.kind = CasinoClient.kind or function(d) return CasinoData.kinds[d.spots] end")
    D_ = L.eval('CasinoData'); CF = L.eval('CasinoClient.felt'); CAM = L.eval('CasinoClient.cam'); R_ = L.eval('CasinoRules'); PR = L.eval('CasinoClient.props')
    def code(k):
        """a bet of the palace's as the mod writes it"""
        if k is None: return -1
        out = ['red', 'black', 'odd', 'even', 'low', 'high', 'doz1', 'doz2', 'doz3', 'col1', 'col2', 'col3']
        if k in out: return out.index(k)
        if k in ('t012', 't023', 'f4'): return 3300 + ('t012', 't023', 'f4').index(k)
        if k.startswith('st'): return 3000 + int(k[2:])
        if k[0] == 's': a, b = k[1:].split('_'); return 1000 + 40 * int(a) + int(b)
        return {'n': 100, 'l': 3100, 'c': 3200}[k[0]] + int(k[1:])
    G = E['CPTables'](); G.sys = S; kr = D_.kinds.roulette; seen = {}
    near(by(2)[0], 0); S.felt.Sit(by(2)[0], S.pl.at); G.m_game = 20
    for _ in range(30000):
        R.count[0] = 0; x, y = random.uniform(-1.35, 0.40), random.uniform(-.40, .60); a = CF.rouKey(kr, x, y); a = a if a and R_.rouBet(a) else None; b = G.WheelBox(x, y); assert code(a) == b, (x, y, a, b); seen[b] = a
    for b, k in seen.items():
        if k is None: continue
        q = R_.rouBet(k); w = E['CPRules']; x, y = PR.rouSpot(kr, k); p = E['CPTables'].WheelAt(b); assert abs(p.X - x) + abs(p.Y - y) < 2e-4, (k, p.X, x, p.Y, y); assert w.WheelName(b) == '%s, %d to 1' % (q.label, q.pays), (w.WheelName(b), q.label, q.pays)
        for n in range(37): assert w.Wheel(b, n) == (q.pays if q.covers[n] else 0), (k, n)
    S.felt.Rise(); near(by(4)[0], 0); S.felt.Sit(by(4)[0], S.pl.at); G.m_game = 22; hit = set()
    names = ['pass', 'dontpass', 'odds', 'field', 'any7', 'anycraps', 'place4', 'place5', 'place6', 'place8', 'place9', 'place10', 'hard4', 'hard6', 'hard8', 'hard10']
    for _ in range(30000):
        R.count[0] = 0; G.m_point = random.choice((0, 6)); x, y = random.uniform(-.8, .8), random.uniform(-1.6, 1.6); a = CF.crapsKey(x, y, G.m_point or None); b = G.DiceBox(x, y); assert (names.index(a) if a else -1) == b, (x, y, a, b); hit.add(b)
    S.felt.Rise(); assert len(hit) == 17 and len([k for k in seen.values() if k]) > 130, (len(hit), len(seen))
    # the views: where each stands, what it looks at, its angle
    worst = n = 0; spots = ['bj_a', 'bj_b', 'roulette', 'baccarat', 'craps', 'poker', 'pool']; defs = [d for d in D_.tables.values()]
    f3 = lambda v: (v.x, v.y, v.z)
    for kind in range(8):
        for d in random.sample([d for d in defs if (d.spots == spots[kind] if kind < 7 else d.game == 'slots')], 2):
            for seat in range(1, len(list(d.seats.values())) + 1):
                s_ = d.seats[seat]; S.pl.at = E['CPGeo'].V(s_.x, s_.y, d.z, 1.0)
                if kind < 7: S.felt.Sit([i for i, t in enumerate(tables) if abs(t.x - d.x) + abs(t.y - d.y) < 0.01 and abs(t.z - d.z) < 1][0], S.pl.at); assert S.felt.m_seat == seat - 1
                else: S.felt.SitAt(S.pl.at, d.yaw)
                for v, mode in enumerate(['seat', 'table', 'dealer', 'wide'] + (['wheel'] if kind == 2 else []) + (['dice'] if kind == 4 else [])):
                    which = {'wheel': 4, 'dice': 5}.get(mode, v); pos, look, fov = CAM.shot(d, seat, mode); r = S.felt.Stand(which, None, 0.0); at_, lk, fv = r
                    e = max(math.dist(f3(pos), (at_.X, at_.Y, at_.Z)), math.dist(f3(look), (lk.X, lk.Y, lk.Z))); worst = max(worst, e if kind < 7 else 0); n += 1
                    assert e < (0.0035 if kind == 7 else 0.002) and abs(fv - fov) < 1e-6, (spots[kind] if kind < 7 else 'slots', seat, mode, e, fv, fov)
                S.felt.Rise()
    # the reels' pace and the pieces a window needs
    RL_ = L.execute(open(P_ + 'client/reels.lua', encoding='utf-8').read()); Z_ = L.eval('CasinoClient.reels')
    for k in range(200): assert abs(Z_.way(k / 199) - E['CPSlots'].Way(k / 199)) < 1e-9
    print('beside the multiplayer palace: 60000 points of roulette and craps bet on the same, %d bets lie, are called and pay the same, %d views stand within %.1f mm' % (len(seen) - 1, n, worst * 1000))
if what in ('all', 'selftest'):
    # what the self-test in the game does (SelfTest.reds, steps 44 to 52): the pointer put where the picture shows the box and the plates, nothing else
    over = n = strokes = other = 0
    for s in range(40):
        i = random.choice(by(0, 1)) if s < 33 else by(6)[s - 33]; t = tables[i]; p = S.felt.BySeat(i); a = math.radians(p.W); m = E['CPFelt'].Middle(t.kind); o = E['CPFelt'].Out(t, m.X, m.Y, 0.0); d = math.hypot(o.X - p.X, o.Y - p.Y)
        assert 0.9 < d < 3.3 and (-math.sin(a) * (o.X - p.X) + math.cos(a) * (o.Y - p.Y)) / d > 0.999, (t.kind, d, p.W)
        S.pl.at = V4(p.X, p.Y, p.Z, 1.0); Bank.m = 50000; LOG.clear(); G = E['CPTables' if s < 33 else 'CPPool'](); G.sys = S
        G.Show(19 if s < 33 else True); assert G.m_open, (s, t.kind); other += S.felt.m_table != i; frames(5, G); told = S.palm.Tell(); assert 'ONLY' not in told and 'DOES NOT' not in told and told.count('all') == 2, told
        if s < 33:
            assert S.palm.TryBox(0) and S.palm.TryBox(0) and G.m_bet > 0; frames(2.5, G); assert S.palm.TryPlate(7); frames(8, G)
            no = S.palm.TryPlate(6); st = S.palm.TryPlate(2); over += not (no or st); frames(9, G); n += 1
        else:
            assert S.palm.TryStroke(), 'no stroke'; frames(11, G); got = [b for a, b in LOG if a == 'pool']; assert any(b.startswith('shot 1 by V: met ') and 'met 0' not in b and 'met -1' not in b for b in got), got; strokes += 1
        G.Close(); left(G)
    print('the self-test\'s own hand: %d hands of blackjack (%d over at once), %d breaks at pool (%d at the table beside); %s' % (n, over, strokes, other, told))
if 'CP_SCENES' in os.environ:
    with open(os.environ['CP_SCENES'], 'a') as f: f.write(json.dumps(SCENES) + '\n')
print('GAMES OK')
