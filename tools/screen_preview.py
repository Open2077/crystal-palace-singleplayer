"""Runs the mod's Screen.reds with stand-ins for the game's widgets and draws what comes out: pictures of the menu, the prompt, the
flight's words, a table's numbers and the pointer -- for a window of any size, in pixels or in the 4K grid."""
from paths import script
import math, os, re, sys
from PIL import Image, ImageDraw, ImageFont
from redsrun import Reds
# the interface's typeface is Rajdhani (SIL Open Font License): r500.ttf, r600.ttf and r700.ttf in this folder
FONTS = os.environ.get('RAJDHANI', os.path.join(os.path.dirname(os.path.abspath(__file__)), 'fonts'))
D = script('')
FONT = {'Medium': 500, 'Semi-Bold': 600, 'Bold': 700}
_f = {}
def font(style, size):
    k = (style, size)
    if k not in _f: _f[k] = ImageFont.truetype(os.path.join(FONTS, 'r%d.ttf' % FONT[style]), max(1, round(size)))
    return _f[k]


# ---------------------------------------------------------------- the game's side
class V2:
    def __init__(s, x=0.0, y=0.0): s.X, s.Y = x, y
class Vec: X = Y = Z = 0.0; W = 1.0
class HDR:
    def __init__(s): s.Red = s.Green = s.Blue = s.Alpha = 0.0
class W:
    kind = 'canvas'; rot = 0.0; pivot = (0.5, 0.5)
    def __init__(s):
        s.kids, s.parent, s.name, s.size, s.anchor, s.ap, s.m, s.op, s.vis, s.tint, s.scale = [], None, '', (0.0, 0.0), 'TopLeft', (0.0, 0.0), (0.0,) * 4, 1.0, True, None, (1.0, 1.0)
        s.text, s.fs, s.style, s.upper, s.wrap = '', 20, 'Medium', False, 0; s.atlas = s.part = ''
    def SetName(s, n): s.name = n
    def SetAtlasResource(s, a): s.atlas = a
    def SetTexturePart(s, n): s.part = n
    def RemoveAllChildren(s): s.kids = []
    def GetOpacity(s): return s.op
    def IsVisible(s): return s.vis
    def GetName(s): return s.name
    def Reparent(s, p): s.parent = p; p.kids.append(s)
    def GetParentWidget(s): return s.parent
    def SetSize(s, w, h): s.size = (w, h)
    def SetAnchor(s, a): s.anchor = a
    def SetAnchorPoint(s, x, y): s.ap = (x, y)
    def SetMargin(s, *m): s.m = m
    def SetOpacity(s, o): s.op = o
    def SetVisible(s, v): s.vis = v
    def SetTintColor(s, c): s.tint = c
    def SetScale(s, v): s.scale = (v.X, v.Y)
    def SetRotation(s, a): s.rot = a
    def SetRenderTransformPivot(s, x, y): s.pivot = (x, y)
    def __getattr__(s, n):
        if n.startswith('Set'): return lambda *a: None
        raise AttributeError(n)
    def SetText(s, t): s.text = t
    def GetText(s): return s.text
    def SetFontSize(s, n): s.fs = n
    def SetFontStyle(s, n): s.style = n
    def SetLetterCase(s, c): s.upper = c == 'UpperCase'
    def SetWrapping(s, on, w, _): s.wrap = w if on else 0
    def GetDesiredWidth(s): return font(s.style, s.fs).getlength(s.shown())
    def shown(s): return s.text.upper() if s.upper else s.text
class R(W): kind = 'rect'
class T(W): kind = 'text'
class Im(W): kind = 'image'
class Names:
    def __getattr__(s, n): return n
A = dict(TopLeft=(0, 0), TopCenter=(.5, 0), TopRight=(1, 0), CenterLeft=(0, .5), Centered=(.5, .5), CenterRight=(1, .5), BottomLeft=(0, 1), BottomCenter=(.5, 1), BottomRight=(1, 1))


def place(w, P):
    """where a widget lies in its parent's box P (x, y, w, h), as the interface does it"""
    ww, wh = w.size
    if w.kind == 'text':
        lines = wrap(w); ww = max([font(w.style, w.fs).getlength(l) for l in lines] or [0]); wh = w.fs * 1.28 * len(lines)
    if w.anchor == 'Fill': return P
    ax, ay = A[w.anchor]; l, t, r, b = w.m
    x = P[0] + ax * P[2] + (l - r) - w.ap[0] * ww; y = P[1] + ay * P[3] + (t - b) - w.ap[1] * wh
    return (x, y, ww, wh)


def wrap(w):
    t = w.shown()
    if '\n' in t: return [l for q in t.split('\n') for l in wrap(type('Q', (), dict(shown=lambda s, q=q: q, wrap=w.wrap, style=w.style, fs=w.fs))())]
    if not w.wrap: return [t]
    out, cur = [], ''
    for x in t.split(' '):
        n = (cur + ' ' + x).strip() if cur else x
        if font(w.style, w.fs).getlength(n) > w.wrap and cur: out.append(cur); cur = x
        else: cur = n
    return out + [cur]


GAMMA = 1.6               # (the interface glows a little: how the menus' colours look on the screen; vanta_check.py holds its pictures against a web page and sets 1)
PICTURES = {}            # (atlas, part) -> the picture itself, for the mod's own atlases (vanta_check.py fills it)
LIGHT = False            # True: what one sees through is mixed as the game mixes it -- light, not colours (vanta_check.py)
def over(im, lay, at):
    if not LIGHT: im.alpha_composite(lay, at); return
    import numpy as np
    global _to, _back
    if '_to' not in globals():
        v = np.arange(256) / 255.0; _to = np.where(v <= .04045, v / 12.92, ((v + .055) / 1.055) ** 2.4).astype(np.float32)
        l = np.arange(65536) / 65535.0; _back = np.round(255 * np.where(l <= .0031308, l * 12.92, 1.055 * l ** (1 / 2.4) - .055)).astype(np.uint8)
    box = (*at, at[0] + lay.size[0], at[1] + lay.size[1]); a = np.asarray(lay); u = np.asarray(im.crop(box)); k = (a[:, :, 3:4] / 255.0).astype(np.float32)
    o = _back[np.round(65535 * (_to[a[:, :, :3]] * k + _to[u[:, :, :3]] * (1 - k))).astype(np.int64)]; im.paste(Image.fromarray(np.dstack([o, np.full(o.shape[:2], 255, np.uint8)])), at)


def draw(im, w, P, k, op, boxes, path=''):
    """k: what one unit is on the picture"""
    if not w.vis or w.op * op <= 0.003: return
    x, y, ww, wh = place(w, P); o = w.op * op; name = path + '/' + w.name
    px = lambda v: v * k[0]
    if w.kind != 'canvas':
        c = tuple(min(255, round(255 * min(1.0, v) ** (1 / GAMMA))) for v in ((w.tint.Red, w.tint.Green, w.tint.Blue) if w.tint else (1, 1, 1)))
        X, Y = k[1] + px(x), k[2] + px(y); turn = math.radians(w.rot) if w.kind == 'rect' else 0.0
        wide, high = px(ww) * (w.scale[0] if w.kind == 'rect' else 1.0), px(wh); more = math.hypot(wide, high) if turn else 3 + (0.06 * wide if w.kind == 'text' else 0)
        # (only the piece of the picture it lies on)
        x0, y0, x1, y1 = max(0, math.floor(X - more)), max(0, math.floor(Y - more)), min(im.size[0], math.ceil(X + wide + more)), min(im.size[1], math.ceil(Y + high + more))
        if x1 > x0 and y1 > y0:
            lay = Image.new('RGBA', (x1 - x0, y1 - y0), (0, 0, 0, 0)); d = ImageDraw.Draw(lay); u0, v0 = X - x0, Y - y0
            if w.kind == 'rect' and turn:
                cx, cy, hx, hy = u0 + px(ww) / 2, v0 + high / 2, px(ww) / 2, high / 2
                d.polygon([(cx + u * hx * math.cos(turn) - v * hy * math.sin(turn), cy + u * hx * math.sin(turn) + v * hy * math.cos(turn)) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))], fill=c + (round(255 * o),))
            elif w.kind == 'rect': d.rectangle([u0, v0, u0 + wide, v0 + high], fill=c + (round(255 * o),))
            elif w.kind == 'image' and (w.atlas, w.part) in PICTURES:
                q = PICTURES[w.atlas, w.part].resize((max(1, round(wide)), max(1, round(high))), Image.LANCZOS)
                if c != (255, 255, 255): q = Image.merge('RGBA', [b.point(lambda v, f=f: round(v * f / 255)) for b, f in zip(q.split(), c + (255,))])
                if o < 1: q.putalpha(q.getchannel('A').point(lambda v: round(v * o)))
                lay.paste(q, (round(u0), round(v0)))
            elif w.kind == 'image':          # the game's soft patch of shadow, near enough
                q = Image.radial_gradient('L').resize((max(1, round(wide)), max(1, round(high)))).point(lambda v: round(max(0, 255 - v * 1.35) * o)); lay.paste(Image.new('RGBA', q.size, c + (255,)), (round(u0), round(v0)), q)
            else:
                for i, l in enumerate(wrap(w)): d.text((u0, v0 + px(i * w.fs * 1.28 + w.fs * 0.10)), l, font=font(w.style, px(w.fs)), fill=c + (round(255 * o),))
            over(im, lay, (x0, y0))
        dark = w.kind == 'text' and w.tint and max(w.tint.Red, w.tint.Green, w.tint.Blue) < 0.01            # (the shadow under a word)
        if not (w.kind == 'text' and not w.text): boxes.append((name, 'shadow' if dark else w.kind, X, Y, px(ww), px(wh), w.text))
    k2 = (k[0] * w.scale[0], k[1] + px(x) + px(ww) * (1.0 - w.scale[0]) * w.pivot[0], k[2] + px(y))
    for c in w.kids: draw(im, c, (0.0, 0.0, ww, wh), k2, o, boxes, name)


def world(units, pixels, files=(), names=None):
    """a window of `units` on a screen of `pixels`; files, names: more of the mod's scripts to run with the screen, and the stand-ins they need"""
    win = W(); win.name = 'window'; win.size = units; k = pixels[0] / units[0]
    def glob(w):
        chain = [];
        while w is not win: chain.append(w); w = w.parent
        x = y = 0.0; sc = 1.0; box = (0.0, 0.0, *units)
        for c in reversed(chain):
            q = place(c, box); x += q[0] * sc; y += q[1] * sc; sc *= c.scale[0]; box = (0.0, 0.0, q[2], q[3])
        return V2(x * k, y * k)
    class Layer:
        def GetVirtualWindow(s): return win
    class Ink:
        def GetLayer(s, n): return Layer()
    class Res:
        def GetValue(s): return '%dx%d' % pixels
    class Set_:
        def GetVar(s, a, b): return Res()
    class Cam:
        def ProjectPoint(s, p): return P4(p)
        def GetActiveCameraWorldTransform(s, t): return False
    class P4:
        def __init__(s, p): s.X, s.Y, s.Z, s.W = p.X, p.Y, 0.5, 1.0
    class GI:
        GetInkSystem = staticmethod(lambda: Ink()); GetSettingsSystem = staticmethod(lambda g: Set_()); GetCameraSystem = staticmethod(lambda g: Cam())
    class WU: LocalToGlobal = staticmethod(glob)
    mine = {'inkCanvas': W, 'inkRectangle': R, 'inkText': T, 'inkImage': Im}; names = dict(names or {}); more = names.pop('new_', None)
    have = dict(new_=lambda n: mine[n]() if n in mine else more(n), StrFindFirst=lambda a, b: a.find(b), StrEndsWith=lambda a, b: a.endswith(b), StrBeginsWith=lambda a, b: a.startswith(b), StrLeft=lambda a, n: a[:max(0, n)], StrRight=lambda a, n: a[len(a) - max(0, n):] if n > 0 else '',
                inkEAnchor=Names(), textLetterCase=Names(), textWrappingPolicy=Names(), GameInstance=GI, WidgetUtils=WU, GetGameInstance=lambda: None, StrSplit=lambda s, c, empty=False: [q for q in s.split(c) if q or empty], StrLen=len, CPLog=lambda a, b: None, CPF=lambda *a: '')
    env = Reds([D + 'Geo.reds', D + 'Screen.reds'] + [D + f + '.reds' for f in files], dict(have, **names), limit=10 ** 9).env
    if files: return env, win, k
    return env['CPScreen'](), win, k


def picture(s, win, k, pixels, out, bg=(58, 66, 78)):
    im = Image.new('RGBA', pixels, bg + (255,)); boxes = []
    d = ImageDraw.Draw(im); d.line([pixels[0] / 2, 0, pixels[0] / 2, pixels[1]], fill=(80, 90, 104, 255)); d.line([0, pixels[1] / 2, pixels[0], pixels[1] / 2], fill=(80, 90, 104, 255))
    draw(im, win, (0.0, 0.0, *win.size), (k, 0.0, 0.0), 1.0, boxes)
    if out: im.convert('RGB').save(out, quality=88)
    return boxes


def look(boxes, pixels, what):
    """nothing off the screen, no words over other words"""
    bad = []
    t = [b for b in boxes if b[1] == 'text' and b[6].strip()]
    for b in t:
        if b[2] < -1 or b[3] < -1 or b[2] + b[4] > pixels[0] + 1 or b[3] + b[5] > pixels[1] + 1: bad.append('OFF THE SCREEN %s "%s" at %d %d, %d x %d' % (b[0], b[6][:40], *b[2:6]))
    for i, a in enumerate(t):
        for b in t[i + 1:]:
            ox = min(a[2] + a[4], b[2] + b[4]) - max(a[2], b[2]); oy = min(a[3] + a[5], b[3] + b[5]) - max(a[3], b[3])
            if ox > 2 and oy > 0.25 * min(a[5], b[5]): bad.append('OVER EACH OTHER "%s" and "%s"' % (a[6][:40], b[6][:40]))
    for b in bad[:8]: print('  ', what, b)
    return not bad
