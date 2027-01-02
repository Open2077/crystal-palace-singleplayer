"""The security consoles' desktop (Vanta.reds, VantaParts.reds, Splice.reds), run outside the game.
SPLICE and the calculator beside the multiplayer palace's own rules (the same square from the same seed, the same answer to every pick and key);
then V sits down at every console and works the desktop as one does it, with the pointer and the keys: every program, every button, windows moved,
grown and closed, the terminal, the browser, the vault broken open; at every step no word may lie over another or outside its window.

  python3 tools/vanta_check.py [folder for pictures [the sheets' folder: vanta_ui.py --png]]"""
import json, math, os, random, re, shutil, subprocess, sys
from lupa import lua54
import screen_preview as S
from paths import palace, script
from redsrun import Reds
OUT, SHEETS = (sys.argv + ['', ''])[1:3]; S.GAMMA, S.LIGHT = 1.0, True; WEB = palace('resources', 'open77_vantaos', 'web')


# ---------------------------------------------------------------- SPLICE
def splice():
    L = lua54.LuaRuntime(unpack_returned_tuples=True); [L.execute(open(palace('resources', 'open77_vantaos', *f), encoding='utf-8').read()) for f in (('server', 'splice.lua'), ('shared', 'config.lua'))]
    V, C = L.eval('VantaSplice'), L.eval('VantaConfig'); Y = [V.SYMBOLS[i] for i in range(1, 7)]; IDS = [C.payloads[i].id for i in range(1, 5)]
    E = Reds([script('Splice.reds')], dict(), limit=10 ** 9).env; rnd = random.Random(3); picks = runs = 0; ends = {}
    for t in range(4000):
        seed, level = rnd.randrange(1, 2147483646), rnd.randint(1, 3); h = V.generate(seed, level, C.payloads, C.splice); s = E['CPSplice'](); assert s.Start(seed, level) == (h is not None)
        assert s.n == h.n and s.cap == h.cap and [Y[g] for g in s.grid] == [h.grid[i] for i in range(1, h.n * h.n + 1)], seed
        assert [(IDS[p.kind], [Y[q] for q in p.seq]) for p in s.pays] == [(p.id, [q for q in p.seq.values()]) for p in h.pay.values()], seed
        assert abs(s.limit - h.limit / 1000) < 1e-9; now = 5.0; best = list(V.solve(h)[1].values()) if t % 3 == 0 else []
        for k in range(60):
            cell = best[k] if k < len(best) else rnd.choice([rnd.randrange(h.n * h.n), h.line * h.n + rnd.randrange(h.n) if h.mode == 'row' else rnd.randrange(h.n) * h.n + h.line]); now += rnd.choice([0.1, 0.5, 3.0]) if not best else 0.1
            assert bool(V.tick(h, int(now * 1000))) == s.Tick(now)
            r = V.pick(h, cell, int(now * 1000)); r = r[0] if isinstance(r, tuple) else r; assert bool(r) == s.Pick(cell, now), (seed, cell); picks += bool(r)
            assert (('ready', 'run', 'won', 'partial', 'lost').index(h.st) + 1, h.why) == (s.st, s.why) and [('open', 'done', 'fail').index(p.st) for p in h.pay.values()] == [p.st for p in s.pays]
            assert s.st > 2 or (h.mode == 'row', h.line) == (s.row, s.line)
            if s.st > 2: break
            b = V.bufferOf(h); assert all(len(list(p.seq.values())) - V.needed(b, p.seq) == s.Begun(q) for p, q in zip(h.pay.values(), s.pays) if p.st == 'open')
        runs += 1; ends[h.st + ' ' + h.why] = ends.get(h.st + ' ' + h.why, 0) + 1; assert not best or h.st == 'won', (h.st, h.why)
    print('SPLICE as the multiplayer palace plays it: %d runs, %d picks; %s' % (runs, picks, ends))


# ---------------------------------------------------------------- the calculator, the addresses, the paths: beside the page's own (web/core.js), if there is a node to run it
def rules():
    import redsrun
    was, redsrun.F32 = getattr(redsrun, 'F32', False), False
    E = Reds([script('VantaData.reds'), script('VantaParts.reds')], dict(StrFindFirst=lambda a, b: a.find(b), StrBeginsWith=lambda a, b: a.startswith(b), StrLower=lambda a: a.lower(), StrReplaceAll=lambda a, b, c: a.replace(b, c), StringToInt=lambda a, d=0: int(a or 0)), limit=10 ** 9).env; redsrun.F32 = was
    node = shutil.which('node'); K = {10: 'C', 11: 'CE', 12: '%', 13: '+', 14: '-', 15: '*', 16: '/', 17: 'neg', 18: '.', 19: '=', 20: 'back'}; rnd = random.Random(8)
    if not node: print('   (no node here: the calculator is not held beside the page\'s own)'); return
    sums = [[rnd.choice([rnd.randrange(10)] * 3 + [rnd.randint(10, 20)] * 2 + [13, 14, 15, 16, 18, 19]) for _ in range(rnd.randint(1, 40))] for _ in range(6000)]
    urls = ['', '  ', 'vanta://news', 'VANTA://Market', 'vanta:///home', 'example.com', 'http://a.b/c', 'https://x.y', 'noodle', 'two words', 'a.b.c/d e', 'a.b/c', '.com', 'x.', 'x..y', 'hello-there.net', 'splice'] + [''.join(rnd.choice('ab./ -1') for _ in range(rnd.randint(1, 9))) for _ in range(3000)]
    walks = [(rnd.choice(['/', '/home/op', '/sys', '/vault']), ''.join(rnd.choice(['..', '.', '/', 'a', 'jobs', '//', 'op']) for _ in range(rnd.randint(1, 6)))) for _ in range(3000)]
    js = """const C=require(process.argv[1]);const q=JSON.parse(require('fs').readFileSync(0,'utf8'));const K=(k)=>k<10?String(k):q.keys[k];
      const sums=q.sums.map(s=>{let st={};const out=[];for(const k of s){st=C.calc(st,K(k));out.push([st.d||'0',st.a||'',['','+','-','*','/'].indexOf(st.o||'')])}return out});
      console.log(JSON.stringify({sums,urls:q.urls.map(C.normUrl),walks:q.walks.map(w=>C.normPath(w[0],w[1]))}))"""
    r = json.loads(subprocess.run([node, '-e', js, os.path.join(WEB, 'core.js')], input=json.dumps(dict(keys=K, sums=sums, urls=urls, walks=walks)), capture_output=True, text=True, check=True).stdout); n = off = 0; C = E['CPCalc']
    for s, want in zip(sums, r['sums']):
        c = C(); c.Clear()
        for k, (d, a, o) in zip(s, want):
            c.Press(k); n += 1
            if (c.d, c.a, c.o) != (d, a, o):
                # (the twelfth figure may fall the other way where a number lies just between two)
                near = lambda p, q: p == q or ('ERR' not in (p, q) and p and q and abs(float(p) - float(q)) <= 2e-11 * max(abs(float(p)), abs(float(q)))); assert near(c.d, d) and near(c.a, a) and c.o == o, (s, k, (c.d, c.a, c.o), (d, a, o)); off += 1; break
    assert off < 12, off; print('the calculator as the multiplayer desktop\'s: %d keys, %d sums (%d end in another last figure)' % (n, len(sums), off))
    G = E['CPGlint']; from urllib.parse import unquote
    for u, w in zip(urls, r['urls']): assert G.Address(u) == unquote(w), (u, G.Address(u), w)
    return list(zip(walks, r['walks']))


# ---------------------------------------------------------------- V at a console
S.W.SetRotation = lambda s, a: setattr(s, 'rot', a)
class Any:
    def __getattr__(s, k): return lambda *a: None
class Spec: pass
class Item(Any):
    def __init__(s, n, spec): s.n, s.at = n, spec.position
    def AddComponent(s, c): pass
    def IsAttached(s): return True
    def GetEntityID(s): return s.n
    def GetWorldPosition(s): return s.at
class SES:
    """the view's empty thing: it is there after a few frames"""
    def __init__(s): s.e, s.n, s.late = {}, 0, []
    def SpawnEntity(s, spec): s.n += 1; s.e[s.n] = Item(s.n, spec); s.late.append(s.e[s.n]); return s.n
    def GetEntity(s, i): return s.e.get(i)
    def DespawnEntity(s, i): s.e.pop(i, None)
    def DespawnTagged(s, t): s.e.clear()
    def GetTags(s, i): return []
class Ui:
    deep = 0
    def PushGameContext(s, c): Ui.deep += 1; assert Ui.deep == 1, 'the keys are taken twice'
    def PopGameContext(s, c): Ui.deep -= 1; assert Ui.deep == 0
class Bank:
    got = 0
    def GiveItem(s, p, m, e): assert isinstance(e, int) and e > 0; Bank.got += e
K = lambda n: 'IK_' + n
KEYS = {**{chr(c): (chr(c).upper(), False) for c in range(97, 123)}, **{chr(c): (chr(c), True) for c in range(65, 91)}, **{str(i): (str(i), False) for i in range(10)}, ' ': ('Space', False), '.': ('Period', False), '/': ('Slash', False), '-': ('Minus', False), ':': ('Semicolon', True),
        '?': ('Slash', True), '=': ('Equals', False), "'": ('SingleQuote', False), '(': ('9', True), ')': ('0', True), ',': ('Comma', False), '!': ('1', True), '_': ('Minus', True)}
CODE = {**{c: ord(c) for c in 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'}, **{'NumPad%d' % i: 96 + i for i in range(10)}}


class Enums:
    def __getattr__(s, n): return n
def enum(k): n = k[3:] if k.startswith('IK_') else k; return CODE.get(n, 1000 + sum(map(ord, n)))


class Sitting:
    def __init__(s, units, pixels):
        s.pixels, s.ses, s.log, s.now, s.city, s.rooted, s.sounds, s.fight = pixels, SES(), [], 100.0, 79200, False, 0, False; me = s
        class GI:
            GetInkSystem = GetSettingsSystem = GetCameraSystem = None
            GetStaticEntitySystem = staticmethod(lambda: me.ses); GetUISystem = staticmethod(lambda g: Ui()); GetTransactionSystem = staticmethod(lambda g: Bank())
            def __getattr__(q, k): return lambda *a: Any()
        class Player:
            IsInCombat = lambda q: me.fight; GetWorldPosition = lambda q: me.at
        class Cams:
            n = None
            def Watch(q, n): q.n = n
            def At(q): return q.n
        class Sys:
            Screen = lambda q: me.scr; Felt = lambda q: me.felt; Palm = lambda q: me.palm; Vanta = lambda q: me.v; Cameras = lambda q: me.cams; Player = lambda q: me.player; Game = lambda q: None; Now = lambda q: me.now; CityTime = lambda q: int(me.city); Wake = lambda q: None; Unseen = lambda q, on: None; Money = lambda q: 1000
            def Root(q, on): me.rooted = on
        names = dict(new_=lambda n: Spec() if n == 'StaticEntitySpec' else Any(), CPLog=lambda a, b: me.log.append((a, b)), CPV=lambda v: 'at', CPF=lambda x, n=1: '%.*f' % (n, x), CPStage=type('St', (), {'Host': staticmethod(lambda: 'host')}), MarketSystem=Any(), GameObject=type('G', (), {'PlaySoundEvent': staticmethod(lambda p, e: setattr(me, 'sounds', me.sounds + 1))}),
                     CreateCRUID=lambda x: x, UIGameContext=Enums(), EInputKey=Enums(), EnumInt=enum, StringToName=lambda x: x, RandRange=lambda a, b: me.rnd.randrange(a, b), StrReplaceAll=lambda a, b, c: a.replace(b, c), StrLower=lambda a: a.lower(), StringToInt=lambda a, d=0: int(a or 0), StringToFloat=lambda a, d=0.0: float(a or 0), FloatToStringPrec=lambda v, n: '%.*f' % (n, v),
                     ArrayContains=lambda a, x: any(q is x or (not hasattr(q, '__dict__') and q == x) for q in a), CPSystem=type('CS', (), {}), CPRims=Any(), WorldTransform=Any(),
                     Matrix=type('M', (), dict(GetTranslation=staticmethod(lambda m: me.felt.m_eye.m_at))))       # (the camera stands where it should: games_check.py sees to that)
        s.rnd = random.Random(5); env, s.win, s.k = S.world(units, pixels, ('Felts', 'Eye', 'Felt', 'Models', 'Palm', 'Splice', 'VantaData', 'VantaParts', 'Vanta'), names)
        gi = env['GameInstance']; env['GameInstance'] = type('GI2', (), {'__getattr__': lambda q, k: getattr(gi, k) if k in ('GetInkSystem', 'GetSettingsSystem', 'GetCameraSystem') else getattr(GI(), k)})()
        s.env, s.sys = env, Sys(); s.at = env['CPGeo'].V(0.0, 0.0, 0.0, 1.0); s.player, s.cams = Player(), Cams(); s.scr = env['CPScreen'](); assert s.scr.Ready(); s.scr.Fit(); s.scr.Fit()
        s.felt = env['CPFelt'](); s.felt.sys = s.sys; s.felt.Init(s.sys); s.palm = env['CPPalm'](); s.palm.sys = s.sys; s.v = env['CPVanta'](); s.v.sys = s.sys; s.n = s.bad = s.shown = 0
    def frames(s, sec):
        for _ in range(max(1, round(sec * 30))):
            s.now += 1 / 30; s.city += 8 / 30
            while s.ses.late: s.felt.OnFelt(s.ses.late.pop(0))
            s.felt.Tick(s.at, s.now); s.felt.Step(1 / 30); s.palm.Step(1 / 30); s.v.Step(1 / 30)
    # the pointer, in the page's units
    def to(s, x, y):
        X, Y = 218.13 + 2.1266 * x, 84.23 + 2.1266 * y; p = s.palm
        for _ in range(600):
            dx, dy = X - p.m_x, p.m_y - Y
            if abs(dx) < 0.8 and abs(dy) < 0.8 or not p.On(): return
            pace = 1.5 + min(1.1, 0.018 * (abs(dx) + abs(dy)) / 2.6); p.Move(dx / pace, dy / pace)
        raise AssertionError('the pointer does not come to %r' % ((x, y),))
    def key(s, k, shift=False):
        if s.v.Typing() and s.v.Type(K(k), shift): return
        s.palm.Key(K(k)); s.palm.Let(K(k))
    def click(s, x, y): s.to(x, y); s.key('LeftMouse'); s.frames(0.05)
    def write(s, text):
        for c in text: k, sh = KEYS[c]; assert s.v.Typing(), text; s.key(k, sh)
        s.frames(0.05)
    def frame(s, w): return (72.0, 0.0, 1528.0, 856.0) if w.max_ else (w.x, w.y, w.w, w.h)
    def hit(s, w, id):
        """a button of a window, where it is seen (the topmost thing with this meaning)"""
        h = [q for q in w.hots if q.id == id]; assert h, (w.id, id, sorted({q.id for q in w.hots})); q = h[0]; f = s.frame(w); s.click(f[0] + q.x + q.w / 2, f[1] + q.y + q.h / 2)
    def dock(s, id): h = [q for q in s.v.m_hots if q.id == id + 1][0]; s.click(h.x + h.w / 2, h.y + h.h / 2)
    def app(s, id): return s.v.Win(id)
    def look(s, name, draw=False):
        """everything in its place: no words over words of the same window, none outside it, none outside the picture"""
        s.n += 1; v = s.v; ok = True; boxes = []; W, H = s.pixels; im = S.Image.new('RGBA', (1, 1)); S.draw(im, s.win, (0.0, 0.0, *s.win.size), (s.k, 0.0, 0.0), 1.0, boxes)
        t = [b for b in boxes if b[1] == 'text' and b[6].strip()]; sc = s.scr.m_scale * s.k; ox, oy = (s.scr.m_wide - 3840 * s.scr.m_scale) / 2 * s.k, (s.scr.m_high - 2160 * s.scr.m_scale) / 2 * s.k
        page = lambda x, y: (ox + (218.13 + 2.1266 * x) * sc, oy + (84.23 + 2.1266 * y) * sc); groups = {}; seen = [w for w in v.m_d.wins if not w.min_]; i = -1; last = None
        if v.m_phase == 2:
            for b in boxes:
                if b[0].endswith('/window/box') and b[4] > 0 and (last is None or last != 'w'): i += 1
                last = 'w' if '/window/' in b[0] else None
        for b in t:
            part = b[0].split('/page/')[1].split('/')[0] if '/page/' in b[0] else ''; groups.setdefault(part, []).append(b)
            if b[2] < -1 or b[3] < -1 or b[2] + b[4] > W + 1 or b[3] + b[5] > H + 1: print('   %s: OFF THE PICTURE "%s"' % (name, b[6][:50])); ok = False
        # the windows one by one
        for w in seen:
            own = []; im2 = S.Image.new('RGBA', (1, 1)); S.draw(im2, w.panel, (0.0, 0.0, 3403.0, 1914.0), (sc, ox + 218.13 * sc, oy + 84.23 * sc), 1.0, own)          # (its panel's margin counts from the sheet's corner)
            f = s.frame(w); a, z = (ox + (218.13 + f[0] * 2.1266) * sc + 218.13 * sc - 218.13 * sc, 0), None
            tt = [b for b in own if b[1] == 'text' and b[6].strip()]; x0, y0 = own[0][2], own[0][3]
            bx = [b for b in own if b[1] == 'rect']; big = max(bx, key=lambda b: b[4] * b[5]); x0, y0, x1, y1 = big[2], big[3], big[2] + big[4], big[3] + big[5]
            for b in tt:
                if b[2] < x0 - 1 or b[2] + b[4] > x1 + 2 or b[3] + 0.16 * b[5] < y0 - 1 or b[3] + 0.84 * b[5] > y1 + 1: print('   %s: OUTSIDE ITS WINDOW (%s) "%s" by %s' % (name, v.Title(w.id), b[6][:60], [round(q) for q in (x0 - b[2], b[2] + b[4] - x1, y0 - b[3], b[3] + b[5] - y1)])); ok = False
            for i, a in enumerate(tt):
                for b in tt[i + 1:]:
                    wx = min(a[2] + a[4], b[2] + b[4]) - max(a[2], b[2]); wy = min(a[3] + 0.84 * a[5], b[3] + 0.84 * b[5]) - max(a[3] + 0.16 * a[5], b[3] + 0.16 * b[5])
                    if wx > 2 and wy > 0.18 * min(a[5], b[5]) and not (w.id == 7 and v.m_d.run and v.m_d.run.st > 2): print('   %s: OVER EACH OTHER (%s) "%s" and "%s"' % (name, v.Title(w.id), a[6][:50], b[6][:50])); ok = False
            assert f[0] >= 71.9 and f[1] >= -0.1 and f[0] + f[2] <= 1600.1 and f[1] + f[3] <= 856.1, (name, w.id, f)
            for q in w.hots: assert q.x > -1 and q.y > -1 and q.x + q.w < f[2] + 1 and q.y + q.h < f[3] + 1, (name, w.id, q.id, (q.x, q.y, q.w, q.h), f)
        for g, tt in groups.items():
            if g in ('windows',): continue
            for i, a in enumerate(tt):
                for b in tt[i + 1:]:
                    if min(a[2] + a[4], b[2] + b[4]) - max(a[2], b[2]) > 2 and min(a[3] + 0.84 * a[5], b[3] + 0.84 * b[5]) - max(a[3] + 0.16 * a[5], b[3] + 0.16 * b[5]) > 0.18 * min(a[5], b[5]): print('   %s: OVER EACH OTHER (%s) "%s" and "%s"' % (name, g, a[6][:50], b[6][:50])); ok = False
        s.bad += not ok
        if draw and OUT: S.picture(s.scr, s.win, s.k, s.pixels, '%s/vanta_%s_%dx%d.jpg' % (OUT, name, *s.pixels), bg=(20, 24, 30)); s.shown += 1
        return ok


def sheets():
    """the desktop's own pictures, cut out of their sheets"""
    if not SHEETS: return
    parts = json.load(open(os.path.join(SHEETS, 'parts.json')))
    for sheet, at in parts.items():
        im = S.Image.open(os.path.join(SHEETS, sheet + '.png')).convert('RGBA')
        for k, (x, y, w, h) in at.items(): S.PICTURES['crystal_palace\\ui\\%s.inkatlas' % sheet, k] = im.crop((x, y, x + w, y + h))
        S.PICTURES['crystal_palace\\\\ui\\\\%s.inkatlas' % sheet, ''] = im


def sit(s, desk):
    """V walks up to a console and presses F"""
    d = s.env['CPVanta'].Desks(); x, y, z, yaw = d[desk * 4:desk * 4 + 4]; a = math.radians(yaw); reach = 0
    for far in (0.4, 0.75, 1.1, 1.5):
        s.at = s.env['CPGeo'].V(x - math.sin(a) * far, y + math.cos(a) * far, z, 1.0); reach += s.v.Offer(s.at) == desk + 1
    assert reach == 4, (desk, reach); s.at = s.env['CPGeo'].V(x + math.sin(a) * 1.3, y - math.cos(a) * 1.3, z, 1.0); assert s.v.Offer(s.at) == 0                 # (not from behind)
    s.at = s.env['CPGeo'].V(x - math.sin(a) * 1.0, y + math.cos(a) * 1.0, z, 1.0); s.v.Show(s.v.Offer(s.at) - 1); assert s.v.Open() and s.rooted; t = s.now
    while s.v.m_phase == 1: s.frames(1 / 30); assert s.now - t < 5
    return s.now - t


def work(units, pixels, draw):
    s = Sitting(units, pixels); v = s.v; d5 = []
    for desk in range(5):
        took = sit(s, desk); assert took < 2.2, took; d = v.m_d; d5.append(d)
        # it starts: its lines, its name, then the desktop
        s.frames(1.0); s.look('boot1', draw and desk == 0); s.frames(2.6); s.look('boot2', draw and desk == 0)
        if desk: s.click(800, 400)
        s.frames(2.4); assert v.m_bootAt == 0 and d.power and not v.m_cover.kids; s.look('desktop', draw and desk == 0)
        if desk not in (0, 3): v.Close(); assert not v.Open() and not s.rooted; continue
        if desk == 3: break
    # PALACE: every camera, by its picture and by the wheel; the real camera and back; every level; the scans
    s.dock(0); w = s.app(0); assert w and v.Top() is w
    for i in range(19): s.hit(w, 20 + i); assert d.cam == i; s.look('cam%02d' % (i + 1), draw and i in (0, 14))
    for _ in range(3): s.key('MouseWheelDown')
    assert d.cam == 2; s.key('MouseWheelUp'); assert d.cam == 1; s.hit(w, 40); assert not v.Open() and s.cams.n == 1 and not s.rooted; s.cams.n = 7; v.Again(); assert v.Open()
    while v.m_phase == 1: s.frames(1 / 30)
    assert d.cam == 7 and v.m_bootAt == 0; w = s.app(0); s.hit(w, 11)
    for i in range(9): s.hit(w, 50 + i); assert d.level == i; s.look('level%d' % i, draw and i in (3, 8))
    s.hit(w, 12); s.look('scans0'); [v.Scanned(g) for g in range(15)]; s.hit(w, 12); s.look('scans', draw); assert len(v.m_scans) == 24
    # it moves, it grows, it fills the desktop, it goes down to the bar and comes back
    s.to(w.x + 300, w.y + 15); s.palm.Key(K('LeftMouse')); s.to(1500, 700); s.to(400, 60); s.palm.Let(K('LeftMouse')); s.frames(0.1); assert abs(w.x - 100) < 2 and abs(w.y - 45) < 2, (w.x, w.y)
    for a, b in ((w.w - 3, w.h - 3),): s.to(w.x + a, w.y + b); s.palm.Key(K('LeftMouse')); s.to(w.x + 700, w.y + 400); s.frames(0.1); assert (round(w.w), round(w.h)) == (820, 558), (w.w, w.h); s.look('small', draw); s.to(1590, 850); s.palm.Let(K('LeftMouse')); s.look('grown')
    for t in (10, 11, 12): s.hit(w, t); s.look('grown%d' % t)
    s.hit(w, 2); assert w.max_
    for t in (12, 11, 10): s.hit(w, t); s.look('max%d' % t, draw and t == 11)
    s.hit(w, 2); s.hit(w, 1); assert w.min_ and v.Top() is None; s.look('minimised'); h = [q for q in v.m_hots if q.id == 30][0]; s.click(h.x + 20, h.y + 10); assert not w.min_; s.hit(w, 3); assert not d.wins
    # SHARDS and the viewer: all of it, and the vault shut
    s.dock(1); w = s.app(1)
    for i in range(7):
        s.hit(w, 20 + i); assert d.path == v.Places(i); s.look('files%d' % i, draw and i in (0, 6)); has = s.env['CPVantaData'].Dir(d.path)
        for k, name in enumerate(has):
            if i == 6: assert not any(q.id >= 40 for q in w.hots); continue
            if name.startswith('/'): s.hit(w, 40 + k); s.hit(w, 40 + k); assert d.path == v.Places(i) + name; s.hit(w, 10); assert d.path == v.Places(i); continue
            s.hit(w, 40 + k); assert d.sel.endswith('/' + name) and not s.app(9); s.hit(w, 40 + k); x = s.app(9); assert x and v.Top() is x and d.file == d.sel; s.look('view_' + name, draw and name in ('readme.txt', 'kabuki_map.shard')); s.hit(x, 3)
    s.hit(w, 20); [s.hit(w, 10) for _ in range(4)]; assert d.path == '/'; s.look('root'); s.hit(w, 3)
    # NOTES: what one writes, more than fits
    s.dock(2); w = s.app(2); assert v.Typing(); s.look('notes0'); s.write("meet Brendan at nine, bring the key (and chips)."); s.key('Enter'); assert d.notes.endswith('chips).\n'); s.write('C is a letter here: V does not stand up.'); assert v.Open(); s.look('notes1', draw)
    for _ in range(14): s.write('a longer line that has to be broken into two of them '); s.key('Enter')
    s.look('notes2'); [s.key('Backspace') for _ in range(5)]; n = len(d.notes); s.key('Escape'); assert not v.Typing() and len(d.notes) == n; s.click(w.x + 200, w.y + 200); assert v.Typing(); s.hit(w, 3); assert not v.Typing() and d.notes
    # CALC: a sum with the pointer, one with the keys
    s.dock(3); w = s.app(3); [s.hit(w, 10 + k) for k in (1, 2, 18, 5, 15, 8, 19)]; assert d.calc.d == '100', d.calc.d; s.look('calc', draw); [s.key(k) for k in ('7', 'NumPlus', '8', 'Enter')]; assert d.calc.d == '15'; [s.hit(w, 10 + k) for k in (16, 0, 19)]; assert d.calc.d == 'ERR'; s.hit(w, 20); [s.hit(w, 10 + k) for k in (9,) * 12 + (15,)]; s.look('calc2'); s.hit(w, 2); s.look('calc3', draw); s.hit(w, 3)
    # TERMINAL: every command
    s.dock(4); w = s.app(4); assert v.Typing()
    for c, want in (('help', 'help ls cd'), ('ls', 'readme.txt  jobs/  shards/  photos/  todo.txt'), ('cd jobs', None), ('pwd', '/home/op/jobs'), ('cat job_042.txt', 'STATUS: open'), ('cat nothing', 'no such file'), ('cd ../nowhere', 'no such directory'), ('cd', None), ('pwd', '/home/op'), ('ls /vault', 'access denied'),
                    ('cat /vault/ledger.dat', 'access denied'), ('cd /vault', 'access denied'), ('whoami', 'v'), ('date', 'DAY 1 - 2077'), ('echo Hello there', 'Hello there'), ('ping vanta://news', '0% loss'), ('neofetch', 'Clock: x1'), ('dance', 'command not found (try help)'), ('ls /', 'home/  net/  sys/  vault/'), ('open nothing', 'unknown app')):
        s.write(c); s.key('Enter'); assert want is None or want in d.lines[-1], (c, d.lines[-3:]); s.look('term_' + c.split()[0])
    s.look('term', draw); s.key('Up'); assert d.input == 'open nothing'; s.key('Up'); assert d.input == 'ls /'; s.key('Down'); s.key('Down'); assert d.input == ''; s.write('clear'); s.key('Enter'); assert not d.lines; s.write('open calc'); s.key('Enter'); assert v.Top().id == 3 and not v.Typing(); s.hit(s.app(3), 3)
    s.click(w.x + 200, w.y + 200); s.write('splice'); s.key('Enter'); assert v.Top().id == 7; s.hit(s.app(7), 3); s.hit(s.app(4), 3)
    # SYSMON
    s.dock(5); w = s.app(5); s.frames(1.5); s.look('mon', draw); assert len(w.texts) == 3 + 7
    for i in range(8):
        s.hit(w, 10 + i); s.frames(0.4); s.look('mon%d' % i)
    assert len(w.texts) == 3; s.hit(w, 2); s.look('mon_max', draw); s.hit(w, 3)
    # GLINT: all pages, all their links, tabs, back and on, an address, a search, the outside
    s.dock(6); w = s.app(6); assert v.Url() == 'vanta://home'; s.look('web_home', draw); seen = {'vanta://home'}; todo = ['vanta://home']; links = 0
    while todo:
        u = todo.pop(0); v.Visit(u); s.frames(0.1); down = 0
        while True:
            s.look('web_%s_%d' % (re.sub(r'\W+', '_', u), down), draw and down == 0 and 'vanta' in u)
            for l in list(w.links): links += 1; (l in seen) or (seen.add(l), todo.append(l))
            if not w.key: break
            s.to(w.x + 300, w.y + 300); s.key('MouseWheelDown'); down += 1; assert down < 40
        if down: s.key('MouseWheelUp'); assert v.Tab().skip == down - 1
    assert len(seen) >= 8 and links >= 14, (seen, links); s.hit(w, 14); assert v.Typing(); s.look('web_types'); s.write('vanta://news'); s.look('web_typed', draw); s.key('Enter'); assert not v.Typing() and v.Url() == 'vanta://news'
    s.hit(w, 14); s.write('example.com'); s.key('Enter'); assert v.Url() == 'https://example.com'; s.look('web_outside', draw); s.hit(w, 100); assert v.Url() == 'vanta://home'; s.hit(w, 10); s.hit(w, 10); assert v.Url() == 'vanta://news'; s.hit(w, 11); assert v.Url() == 'https://example.com'; s.hit(w, 13); s.hit(w, 12)
    s.hit(w, 14); s.write('karaoke rain'); s.key('Escape'); assert v.Url() == 'vanta://home' and not v.Typing(); s.hit(w, 14); s.write('karaoke'); s.key('Enter'); assert v.Url() == 'vanta://search?q=karaoke'; s.look('web_search', draw)
    for _ in range(4): s.hit(w, 17)
    assert len(d.tabs) == 5 and not any(q.id == 17 for q in w.hots); s.look('web_tabs', draw); s.hit(w, 20); assert 'karaoke' in v.Url(); s.hit(w, 30); assert len(d.tabs) == 4 and v.Url() == 'vanta://home'; [s.hit(w, 30) for _ in range(4)]; assert not d.tabs and v.Url() == ''; s.look('web_none'); s.hit(w, 13); assert v.Url() == 'vanta://home'; s.hit(w, 2); s.look('web_max', draw); s.hit(w, 3)
    # DISPLAY: every wallpaper, every accent, over two windows
    s.dock(3); s.dock(8); w = s.app(8)
    for i in (1, 2, 0): s.hit(w, 10 + i); assert d.wall == i; s.look('wall%d' % i, draw)
    for i in (1, 2, 3, 0): s.hit(w, 20 + i); assert d.accent == i; s.look('accent%d' % i, draw)
    s.hit(w, 3); s.hit(s.app(3), 3)
    # the start menu: every item, away with a click beside it
    for i in range(9):
        s.click(60, 878); assert v.m_menu; s.look('menu', draw and i == 0); h = [q for q in v.m_menuHots if q.id == i + 1][0]; s.click(h.x + 90, h.y + 19); assert not v.m_menu and v.Top().id == i, i
    s.look('all_open', draw); s.click(60, 878); s.click(1000, 500); assert not v.m_menu
    for _ in range(9): x = v.Top(); s.hit(x, 3)
    assert not d.wins
    # SPLICE: until every payload has been uploaded, on every depth; given up; out of time; the cache empty the second time
    s.dock(7); w = s.app(7); s.look('splice_idle', draw); got = set(); runs = 0; paid = Bank.got; L = []
    for depth in (1, 2, 3, 3, 2, 1, 3, 3, 3):
        s.hit(w, 10 + depth); s.hit(w, 14); r = d.run; assert r.st == 1 and r.level == depth; s.look('splice_new%d' % depth, draw and runs < 3); best = solve(r); runs += 1
        for k, c in enumerate(best):
            s.hit(w, 200 + c); assert r.picks[k] == c; s.look('splice_run', False)
            if r.st > 2: break
        assert r.st == 3; got |= {p.kind for p in r.pays}; s.look('splice_won%d' % depth, draw and runs < 2)
    assert got == {0, 1, 2, 3} and d.vault and d.ghost and d.fast and Bank.got > paid; first = Bank.got
    s.city += 90000
    while True:
        s.hit(w, 14); r = d.run
        for c in solve(r): s.hit(w, 200 + c)
        if any(p.kind == 1 for p in r.pays): break
    assert Bank.got > first; s.look('toast', draw); s.hit(w, 14); s.hit(w, 200 + next(i for i in range(d.run.n) if True)); s.look('splice_go', draw); s.hit(w, 15); assert d.run.st in (4, 5) and d.run.why == 'aborted'; s.hit(w, 14); s.hit(w, 200); s.frames(80); assert d.run.st > 2 and d.run.why == 'timeout', (d.run.st, d.run.why); s.look('splice_time', draw)
    s.hit(w, 2); s.look('splice_max', draw); s.hit(w, 14); s.look('splice_max2'); s.hit(w, 3)
    # the vault is open now, the console says so, the monitor shows the fast clock
    s.dock(1); w = s.app(1); s.hit(w, 26); assert d.path == '/vault'; s.look('vault', draw); s.hit(w, 40); s.hit(w, 40); assert s.app(9) and d.file == '/vault/ledger.dat'; s.look('ledger', draw); s.hit(s.app(9), 3); s.hit(s.app(1), 3); s.dock(5); s.frames(0.5); s.look('mon_fast'); s.hit(s.app(5), 3)
    # by chance: nothing may break whatever is clicked and typed
    for t in range(1400):
        a = s.rnd.random()
        if not v.Open(): s.fight = False; sit(s, 3); s.click(800, 300); s.frames(0.4)
        if a < 0.55: s.click(s.rnd.uniform(-20, 1620), s.rnd.uniform(-10, 940) if a < 0.1 else s.rnd.uniform(0, 895))
        elif a < 0.65: s.to(s.rnd.uniform(80, 1500), s.rnd.uniform(0, 800)); s.palm.Key(K('LeftMouse')); s.to(s.rnd.uniform(0, 1600), s.rnd.uniform(0, 900)); s.palm.Let(K('LeftMouse'))
        elif a < 0.9: s.key(s.rnd.choice(['MouseWheelUp', 'MouseWheelDown', 'Enter', 'A', 'D', '1', '7', 'Period', 'Backspace', 'Slash', 'Up', 'Down', 'F', 'Space', 'RightMouse']))
        else:
            x = v.Top() if v.m_phase == 2 else None
            if x and x.hots: s.hit(x, s.rnd.choice([q.id for q in x.hots]))
        if v.m_phase == 2 and t % 9 == 0: s.look('chance%d' % t)
        if s.cams.n is not None and not v.Open() and v.m_back: v.Again(); [s.frames(0.1) for _ in range(30)]
    # shut down, started again, left
    if not v.Open(): sit(s, 3)
    s.frames(7); d = v.m_d
    if not d.power: s.click(800, 300); s.frames(7)
    h = [q for q in v.m_hots if q.id == 20][0]; s.click(h.x + 20, h.y + 20); assert not d.power; s.look('standby', draw); s.key('F'); s.frames(7); assert d.power and v.m_bootAt == 0; s.click(1530, 930); assert not v.Open() and not s.rooted and Ui.deep == 0 and not s.scr.m_page.kids
    # not in a fight
    s.fight = True; v.Show(1); assert not v.Open()
    bad = [l for l in s.log if 'no screen' in l[1]]; assert not bad; print('the desktop at %d x %d: %d moments looked at, %d wrong, %d pictures; %d runs of SPLICE, %d eurodollars' % (*pixels, s.n, s.bad, s.shown, runs, Bank.got)); return s


def solve(r):
    """a way that uploads everything (what CPSplice.Start promises there is)"""
    n = r.n; want = [list(p.seq) for p in r.pays]
    def done(buf): return all(any(buf[i:i + len(q)] == q for i in range(len(buf) - len(q) + 1)) for q in want)
    def go(way, row, line):
        buf = [r.grid[c] for c in way]
        if done(buf): return way
        if len(way) >= r.cap: return None
        for i in range(n):
            c = line * n + i if row else i * n + line
            if c not in way:
                x = go(way + [c], not row, c % n if row else c // n)
                if x: return x
        return None
    w = go([], True, 0); assert w; return w


if __name__ == '__main__':
    splice(); walks = rules(); sheets(); bad = 0
    for n, (pixels, units) in enumerate((((1920, 1080), 'pixels'), ((3440, 1440), 'grid'), ((1920, 1200), 'pixels'))):
        k = min(pixels[0] / 3840, pixels[1] / 2160); u = tuple(float(x) for x in pixels) if units == 'pixels' else (pixels[0] / k, pixels[1] / k); s = work(u, pixels, n == 0); bad += s.bad
        if n == 0 and walks:
            for (a, b), w in walks: assert s.env['CPVanta'].Walk(a, b) == w, (a, b, s.env['CPVanta'].Walk(a, b), w)
            print('the paths as the multiplayer desktop\'s: %d' % len(walks))
    print('VANTA OK' if not bad else '%d WRONG' % bad); sys.exit(bad > 0)
