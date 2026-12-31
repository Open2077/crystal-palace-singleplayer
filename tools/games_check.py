"""The table games of the mod played outside the game: thousands of hands, spins, throws and shots with random keys. Nothing may hang, no
eddie may appear or vanish, nothing may lie off its table; hold'em's hands are held against the multiplayer palace's own rules."""
from paths import palace, script
import sys, random, math
import redsrun
from redsrun import Reds, Any, Struct
D = script('')
F = [D + n + '.reds' for n in ('Geo', 'Models', 'Felts', 'Felt', 'Rules', 'Tables', 'Pool', 'Holdem')]
LOG = []
class Item:
    def __init__(s, id_, spec): s.id, s.spec, s.at, s.comp = id_, spec, None, False
    def IsAttached(s): return True
    def FindComponentByName(s, n): return True if s.comp else None
    def SetWorldTransform(s, t): s.at = t.at
    def GetEntityID(s): return s.id
    def AddComponent(s, c): s.comp = True
class SES:
    def __init__(s): s.e, s.n = {}, 0
    def SpawnEntity(s, spec):
        s.n += 1; it = Item(s.n, spec); s.e[s.n] = it; it.at = spec.position
        if 'CrystalPalace.Item' in spec.tags:
            E['CPFelt'].OnItem(it); assert it.comp
        else: S.felt.OnFelt(it); it.comp = True
        return s.n
    def GetEntity(s, i): return s.e.get(i)
    def GetTags(s, i): return s.e[i].spec.tags
    def DespawnEntity(s, i): assert i in s.e, 'despawned twice: %r' % (i,); del s.e[i]
    def DespawnTagged(s, t):
        for k in [k for k, v in s.e.items() if t in v.spec.tags]: del s.e[k]
ses = SES()
class Bank:
    m = 0
    def GiveItem(s, p, m, e): Bank.m += e
class GI:
    def GetStaticEntitySystem(s): return ses
    def GetTransactionSystem(s, g): return Bank()
    def __getattr__(s, k): return Any('GI.' + k)
class Spec: pass
class WT:
    def SetPosition(s, t, p): t.at = p
    def SetOrientation(s, t, q): pass
class Trans: pass
class Screen:
    last = None
    def Side(s, title, word, infos, lines, rights, at, keys):
        assert len(infos) + len(lines) <= 14 and at < max(1, len(lines)), (infos, lines, at); s.last = (title, word, infos, lines, rights, at)
        assert all(isinstance(x, str) for x in infos + lines + rights)
    def Table(s, *a): raise AssertionError('the list came up instead of the table')
    def __getattr__(s, k): return lambda *a: None
class Player:
    at = None
    def GetWorldPosition(s): return s.at
class Sys:
    now = 100.0; rooted = False
    def __init__(s): s.scr, s.pl = Screen(), Player()
    def Screen(s): return s.scr
    def Player(s): return s.pl
    def Now(s): return s.now
    def Money(s): return Bank.m
    def Pay(s, e): assert 0 <= e <= Bank.m, 'paid %r of %r' % (e, Bank.m); Bank.m -= e
    def Root(s, on): s.rooted = on
    def Game(s): return None
    def Wake(s): pass
    def Felt(s): return s.felt
    def Unseen(s, on): assert on != getattr(s, "hid", False); s.hid = on
def new(n): return Spec() if n == 'StaticEntitySpec' else Any(n)
def dflt(n): return Trans() if n == 'WorldTransform' else (0 if n == 'EntityID' else Any(n))
class CPStageX:
    @staticmethod
    def Host(): return 'host'
    @staticmethod
    def NewMesh(*a): return Any('mesh')
class Eye:
    on = False
    def __getattr__(s, k): return lambda *a: None
def mk(n): return Spec() if n == 'StaticEntitySpec' else Eye()
R = Reds(F, dict(new_=mk, dflt=dflt, GameInstance=GI(), CPLog=lambda a, b: LOG.append((a, b)), CPV=lambda v: 'at', CPF=lambda x, n: '%.*f' % (n, x), CPStage=CPStageX, WorldTransform=WT(), MarketSystem=Any(), GameObject=Any(), CreateCRUID=lambda x: x))
E = R.env; S = Sys(); S.felt = E['CPFelt'](); S.felt.Init(S)
V4 = E['Vector4']
K = lambda n: 'IK.IK_' + n
def frames(sec, *games):
    n = int(sec * 30)
    for k in range(n):
        S.now += 1 / 30; R.count[0] = 0
        for g in games:
            if hasattr(g, 'Step'): g.Step(1 / 30)
        S.felt.Step(1 / 30)
        if k % 8 == 0:
            for g in games:
                if hasattr(g, 'Tick'): g.Tick(S.now)
            S.felt.Tick(S.pl.at, S.now)
def sane():
    t = S.felt.m_place
    if not S.felt.Seated(): return
    for it in S.felt.m_items:
        if it.key >= 9000000: continue
        d = math.hypot(it.at.X - t.x, it.at.Y - t.y); assert d < 3.2 and -0.6 < it.at.Z - t.z < 1.7, (it.key, it.model, d, it.at.Z - t.z)
def near(i, seat):
    t = S.felt.m_felts.tables[i]; q = E['CPFelts'].Seats(t.kind); S.pl.at = E['CPFelt'].Out(t, q[seat * 2], q[seat * 2 + 1], 0.0)
what = sys.argv[1] if len(sys.argv) > 1 else 'all'; random.seed(int(sys.argv[2]) if len(sys.argv) > 2 else 5)
tables = S.felt.m_felts.tables
def by(*kinds): return [i for i, t in enumerate(tables) if t.kind in kinds]
def play(game, kinds, sittings, turns, keys, wait):
    G = E['CPTables'](); G.sys = S; seen = {}
    for s in range(sittings):
        i = random.choice(by(*kinds)); n = len(E['CPFelts'].Seats(tables[i].kind)) // 2; near(i, random.randrange(n)); Bank.m = 60000; start = Bank.m
        G.Show(game); assert S.felt.Seated() and S.felt.m_table == i, (i, S.felt.m_table)
        frames(0.5, G)
        for t in range(turns):
            if not G.m_open: break
            G.Key(K(random.choice(keys))); frames(random.choice(wait), G); sane()
            assert Bank.m >= 0
            w = G.m_word.split('.')[0][:28]; seen[w] = seen.get(w, 0) + 1
        while G.m_open and G.m_due > 0: frames(0.3, G)
        lying = sum(G.m_bets); G.Close(); assert Bank.m == start - G.m_in + G.m_out, 'eddies: %d, %d in, %d out' % (Bank.m - start, G.m_in, G.m_out)
        assert not S.felt.Seated() and not S.rooted and not S.hid; frames(1.5, G)
        left = [v for v in ses.e.values() if 'CrystalPalace.Felt' in v.spec.tags]; assert not left, 'the view stays'
        mine = [x for x in S.felt.m_items if x.key < 9000000]; assert not mine, mine
    ids = {x.id for x in S.felt.m_items} | {x.old for x in S.felt.m_items if x.turned}
    assert ids == set(ses.e), 'things left behind: %d, known %d' % (len(ses.e), len(ids))
    print(E['CPTables'].Name(game), ': %d sittings, %d keys; %d different words said; nothing left behind' % (sittings, sittings * turns, len(seen)))
if what in ('all', 'jack'): play(19, (0, 1), 24, 40, ['F', 'F', 'F', 'S', 'W', 'A', 'D', 'V'], (0.3, 0.6, 1.2))
if what in ('all', 'wheel'): play(20, (2,), 10, 40, ['W', 'A', 'S', 'D', 'W', 'A', 'S', 'D', 'F', 'F', 'F', 'Q', 'E', 'Space', 'X', 'V'], (0.2, 0.5))
if what in ('all', 'punto'): play(21, (3,), 10, 50, ['W', 'A', 'S', 'D', 'F', 'F', 'Q', 'E', 'Space', 'V'], (0.3, 0.8))
if what in ('all', 'dice'): play(22, (4,), 10, 50, ['W', 'A', 'S', 'D', 'F', 'F', 'Q', 'E', 'Space', 'Space', 'V', 'X'], (0.3, 0.8))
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
    G = E['CPHoldem'](); G.sys = S; G.m_seats = []; hands = 0; words = {}; delta = 0
    for s in range(14):
        i = random.choice(by(5)); near(i, random.randrange(7)); Bank.m = 60000; G.Show(); assert G.m_open
        steps = 0
        while G.m_open and steps < 900 and G.m_hands < 14:
            steps += 1; frames(0.34, G); sane()
            if not G.m_open: break
            for x in G.m_seats: assert x.stack >= 0 and x.bet >= 0, (x.name, x.stack, x.bet)
            if G.m_turn == 0 and G.m_phase == 1:
                before = sum(x.stack for x in G.m_seats) + G.Pot()
                G.Key(K(random.choice(['F', 'F', 'F', 'S', 'D', 'A', 'W', 'V'])))
                if G.m_open and G.m_phase == 1: assert sum(x.stack for x in G.m_seats) + G.Pot() == before, 'chips'
            if G.m_phase == 2:
                assert sum(G.m_won) == G.Pot(), (G.m_won, G.Pot())
                w = G.m_word.split(' E$')[-1]; words[w] = words.get(w, 0) + 1
        hands += G.m_hands
        if G.m_open: G.Close()
        frames(1.5, G); assert not S.felt.Seated() and not S.rooted
    print("hold'em: %d hands; %s" % (hands, ', '.join(sorted(words))))
if what in ('all', 'pool'):
    import time
    for f in (False, True):
        redsrun.F32 = f; G = E['CPPool'](); G.sys = S; worst = 0; shots = 0; secs = 0; stp = 0; ends = {}; mostf = 0
        for s in range(6 if not f else 2):
            i = random.choice(by(6)); near(i, random.randrange(2)); G.Show(s % 2 == 0); assert G.m_open; n = 0; last = None
            while n < (40 if not f else 14):
                R.count[0] = 0
                if G.m_phase == 0:
                    if G.m_hand: G.Look(random.uniform(-300, 300), random.uniform(-300, 300))
                    for k in range(3): G.Key(K(random.choice(['W', 'S', 'Z', 'X', 'A', 'D'])))
                    if not G.m_hand and random.random() < 0.7: G.Look(random.uniform(-60, 60), 0.0)
                    G.Key(K('F')); n += 1
                sh = G.m_shot
                frames(0.4, G); sane()
                if sh is not None and sh is not last and G.m_phase != 1:
                    last = sh; shots += 1; secs += sh.t; stp = max(stp, sh.steps); assert sh.t < 40.0, sh.t
                    on = [b for b in sh.balls if b.on]
                    for a in on:
                        assert abs(a.x) < 1.42 and abs(a.y) < 0.70, (a.n, a.x, a.y)
                        for b in on:
                            if a.n < b.n: worst = max(worst, 0.057 - math.hypot(a.x - b.x, a.y - b.y))
                if G.m_phase == 3: ends[G.m_word] = ends.get(G.m_word, 0) + 1; frames(5.5, G)
            G.Close(); frames(1.5, G)
        print('pool%s: %d shots, %.1f s each, at most %d steps; balls at rest overlap by at most %.5f m; %s' % (' (32-bit)' if f else '', shots, secs / max(1, shots), stp, worst, ends))
    redsrun.F32 = False
print('GAMES OK')
