"""What the security consoles' desktop (VANTA//OS, Vanta.reds) takes from the multiplayer palace's own (resources/open77_vantaos/web): its pictures
-- the monitor with its three wallpapers, the programs' signs, the cameras, the station's drawing -- photographed in a browser and packed as the
game's interface wants them, textures (BC7) and their atlases; and its words: the shards, the news, the shares.
Everything else on the desktop (the windows and what is in them) Vanta.reds draws itself.

  python3 tools/vanta_ui.py [--wolvenkit "<how WolvenKit's console program is started>"] [--png <folder: the pictures as they are, for the checks>]

writes VantaData.reds and, with WolvenKit, mod/archive/pc/mod/crystal_palace_ui.archive. Needs Playwright with Chromium."""
import argparse, base64, io, json, os, shutil, subprocess, sys, tempfile
import numpy as np
from PIL import Image
from paths import HERE, palace
WEB = palace('resources', 'open77_vantaos', 'web') + '/'
MOD = os.path.join(HERE, '..', 'mod', 'archive', 'pc', 'mod')
NAME = 'crystal_palace_ui'
PX = 1.44                                                          # a page of 1778 x 1000 is photographed 2560 x 1440 points big
SIGNS = 'palace files notes calc term mon web splice set view power leave folder folderLocked file shard image lock home back fwd up reload net vol logo'.split()
BRIDGE = """window.Open77=(()=>{const h={};window.__fire=(n,p)=>(h[n]||[]).forEach(f=>f(p));return {on(n,f){(h[n]=h[n]||[]).push(f);return ()=>{}},emit(){},ready(){}}})();"""
DOC = {"sys": {"power": True, "bootAt": 0, "vault": False, "log": True, "clock": 1}, "wm": {"z": 0, "focus": "", "wins": {}}, "app": {}, "hack": {"st": "idle", "id": 0}}
CALM = """*,*::before,*::after{animation:none!important;transition:none!important} #cursor,#toast,#menu,#banner,#boot,#dock,#bar,#clockw,#statusw{display:none!important}"""


# ---------------------------------------------------------------- textures: BC7, the better of its modes 6 (a pair of colours with alpha a block, sixteen steps
# between them) and 5 (a pair of colours, and the alpha by itself, four steps each: signs of two colours on nothing)
W4 = np.array([0, 4, 9, 13, 17, 21, 26, 30, 34, 38, 43, 47, 51, 55, 60, 64]); W2 = np.array([0, 21, 43, 64])


def bleed(img):
    """what cannot be seen takes the colour of what stands beside it: the edges of a sign then keep theirs"""
    a = img.copy(); known = a[:, :, 3] > 0; s = slice
    for _ in range(12):
        for to, of in ((s(1, None), s(None, -1)), (s(None, -1), s(1, None))):
            for p, q in (((to, s(None)), (of, s(None))), ((s(None), to), (s(None), of))):
                new = known[q] & ~known[p]; a[p][new, :3] = a[q][new, :3]; known[p] |= new
    return a


def bc7(img):
    """RGBA, sides divisible by four -> the blocks"""
    h, w = img.shape[:2]; out = []
    B = img.reshape(h // 4, 4, w // 4, 4, 4).transpose(0, 2, 1, 3, 4).reshape(-1, 16, 4).astype(np.float32)
    for at in range(0, len(B), 65536):
        (b6, e6), (b5, e5) = _blocks(B[at:at + 65536]), _split(B[at:at + 65536]); out.append(np.where((e5 < e6)[:, None], b5, b6))
    return np.concatenate(out).tobytes()


def _ends(b):
    """the two ends of the line through a block's points that is nearest to them"""
    m = b.mean(1, keepdims=True); c = b - m; cov = np.einsum('nij,nik->njk', c, c); v = np.ones((len(b), b.shape[2]), np.float32)
    for _ in range(8): v = np.einsum('njk,nk->nj', cov, v); v /= np.maximum(np.linalg.norm(v, axis=1, keepdims=True), 1e-6)
    t = np.einsum('nij,nj->ni', c, v); return np.clip(m[:, 0] + v * t.min(1, keepdims=True), 0, 255), np.clip(m[:, 0] + v * t.max(1, keepdims=True), 0, 255)


def _better(b, i, e0, e1, W):
    """the ends that suit these steps best (least squares)"""
    u = W[i] / 64.0; aa = ((1 - u) ** 2).sum(1); bb = (u ** 2).sum(1); ab = ((1 - u) * u).sum(1); det = aa * bb - ab * ab; ok = det > 1e-3
    r0 = ((1 - u)[:, :, None] * b).sum(1); r1 = (u[:, :, None] * b).sum(1); det = np.where(ok, det, 1.0)[:, None]
    return np.where(ok[:, None], np.clip((bb[:, None] * r0 - ab[:, None] * r1) / det, 0, 255), e0), np.where(ok[:, None], np.clip((aa[:, None] * r1 - ab[:, None] * r0) / det, 0, 255), e1)


def _write(n, fields):
    """(values, bits) one after the other, 128 in all"""
    lo = np.zeros(n, np.uint64); hi = np.zeros(n, np.uint64); at = 0
    for x, bits in fields:
        x = np.broadcast_to(np.asarray(x), (n,)).astype(np.uint64)
        if at < 64:
            lo |= x << np.uint64(at)
            if at + bits > 64: hi |= x >> np.uint64(64 - at)
        else: hi |= x << np.uint64(at - 64)
        at += bits
    assert at == 128, at
    return np.stack([lo, hi], 1).astype('<u8')


def _split(b):
    """mode 5"""
    n = len(b); wide = lambda q: (q << 1) | (q >> 6)

    def four(x, e0, e1, bits):
        """x (n, 16, channels): the quantised ends, the steps, the error"""
        best = None
        for turn in range(3):
            q0, q1 = (np.clip(np.rint(e * ((1 << bits) - 1) / 255), 0, (1 << bits) - 1).astype(np.int64) for e in (e0, e1)); a, z = (wide(q0), wide(q1)) if bits == 7 else (q0, q1)
            pal = ((64 - W2)[None, :, None] * a[:, None, :] + W2[None, :, None] * z[:, None, :] + 32) >> 6; d = ((x[:, :, None, :] - pal[:, None, :, :]) ** 2).sum(3); i = d.argmin(2); err = np.take_along_axis(d, i[:, :, None], 2)[:, :, 0].sum(1)
            if best is None: best = [q0, q1, i, err]
            else:
                k = err < best[3]
                for p, v in zip(best, (q0, q1, i, err)): p[k] = v[k]
            e0, e1 = _better(x, i, e0, e1, W2)
        q0, q1, i, err = best; s = i[:, 0] >= 2; q0[s], q1[s] = q1[s].copy(), q0[s].copy(); i[s] = 3 - i[s]; return q0, q1, i, err
    c0, c1, ci, ce = four(b[:, :, :3], *_ends(b[:, :, :3]), 7); al = b[:, :, 3:]; a0, a1, ai, ae = four(al, al.min(1), al.max(1), 8)
    f = [(32, 6), (0, 2)] + [(x[:, k], 7) for k in range(3) for x in (c0, c1)] + [(a0[:, 0], 8), (a1[:, 0], 8)] + [(ci[:, k], 2 if k else 1) for k in range(16)] + [(ai[:, k], 2 if k else 1) for k in range(16)]
    return _write(n, f), ce + ae


def _quantise(e):
    """ends (n, 4) as seven bits a channel and one for all: the better of the two"""
    best = None
    for p in (0, 1):
        q = np.clip(np.rint((e - p) / 2), 0, 127); err = ((q * 2 + p - e) ** 2).sum(1)
        if best is None: best = [q, np.zeros(len(e)), err]
        else:
            m = err < best[2]; best[0][m] = q[m]; best[1][m] = p; best[2][m] = err[m]
    return best[0].astype(np.int64), best[1].astype(np.int64)


def _steps(b, q0, p0, q1, p1):
    a, z = (q0 * 2 + p0[:, None]), (q1 * 2 + p1[:, None]); pal = ((64 - W4)[None, :, None] * a[:, None, :] + W4[None, :, None] * z[:, None, :] + 32) >> 6
    d = ((b[:, :, None, :] - pal[:, None, :, :]) ** 2).sum(3); i = d.argmin(2)
    return i, np.take_along_axis(d, i[:, :, None], 2)[:, :, 0].sum(1)


def _blocks(b):
    """mode 6"""
    n = len(b); e0, e1 = _ends(b); best = None
    for turn in range(3):
        q0, p0 = _quantise(e0); q1, p1 = _quantise(e1); i, err = _steps(b, q0, p0, q1, p1)
        if best is None: best = [q0, p0, q1, p1, i, err]
        else:
            k = err < best[5]
            for a, x in zip(best, (q0, p0, q1, p1, i, err)): a[k] = x[k]
        e0, e1 = _better(b, i, e0, e1, W4)
    q0, p0, q1, p1, i, err = best; s = i[:, 0] >= 8                    # (the first step is written with three bits)
    q0[s], q1[s] = q1[s].copy(), q0[s].copy(); p0[s], p1[s] = p1[s].copy(), p0[s].copy(); i[s] = 15 - i[s]
    return _write(n, [(64, 7)] + [(x[:, k], 7) for k in range(4) for x in (q0, q1)] + [(p0, 1), (p1, 1)] + [(i[:, k], 4 if k else 3) for k in range(16)]), err


# ---------------------------------------------------------------- the game's files
def cname(s): return {"$type": "CName", "$storage": "string", "$value": s}
def path(s): return {"$type": "ResourcePath", "$storage": "string", "$value": s} if s else {"$type": "ResourcePath", "$storage": "uint64", "$value": "0"}
def file(root, size=0): return {"Header": {"WolvenKitVersion": "9.1.0", "WKitJsonVersion": "0.0.9", "GameVersion": 2310, "DataType": "CR2W"}, "Data": {"Version": 195, "BuildVersion": size, "RootChunk": root, "EmbeddedFiles": []}}


def xbm(img):
    # (the game's textures lie with their last row first: seen in its own picture of these sheets, which stood on their heads, 2 January 2027)
    h, w = img.shape[:2]; b = bc7(bleed(img)[::-1]); n = len(b); assert n == w * h
    zero, one = ({"$type": "Vector3", "X": v, "Y": v, "Z": v} for v in (0, 1))
    return file({"$type": "CBitmapTexture", "cookingPlatform": "PLATFORM_PC", "depth": 1, "height": h, "histBiasAddCoef": zero, "histBiasMulCoef": one, "renderResourceBlob": None, "width": w,
        "renderTextureResource": {"$type": "rendRenderTextureResource", "renderResourceBlobPC": {"HandleId": "0", "Data": {"$type": "rendRenderTextureBlobPC", "header": {
            "$type": "rendRenderTextureBlobHeader", "flags": 1, "histogramData": [], "version": 2, "mipMapInfo": [{"$type": "rendRenderTextureBlobMipMapInfo", "layout": {
                "$type": "rendRenderTextureBlobMemoryLayout", "rowPitch": w * 4, "slicePitch": n}, "placement": {"$type": "rendRenderTextureBlobPlacement", "offset": 0, "size": n}}],
            "sizeInfo": {"$type": "rendRenderTextureBlobSizeInfo", "depth": 1, "height": h, "width": w},
            "textureInfo": {"$type": "rendRenderTextureBlobTextureInfo", "dataAlignment": 8, "mipCount": 1, "sliceCount": 1, "sliceSize": n, "textureDataSize": n, "type": "TEXTYPE_2D"}},
            "textureData": {"BufferId": "0", "Flags": 131072, "Bytes": base64.b64encode(b).decode()}}}},
        "setup": {"$type": "STextureGroupSetup", "allowTextureDowngrade": 0, "alphaToCoverageThreshold": 0, "compression": "TCM_QualityColor", "group": "TEXG_Generic_UI", "hasMipchain": 0, "isGamma": 1,
                  "isStreamable": 0, "platformMipBiasConsole": 0, "platformMipBiasPC": 0, "rawFormat": "TRF_TrueColor"}}, n)


def through(a, dark=None):
    """what one sees through: the page mixes colours, the game mixes light (Vanta.reds: Through). The pictures' own see-through pixels, for the game"""
    x = a[:, :, 3] / 255.0; dark = a[:, :, :3].max(2) < 51 if dark is None else np.full(x.shape, dark)
    o = a.copy(); o[:, :, 3] = np.round(255 * np.where(dark, 1 - (1 - x) ** 2.2, x ** 2.05)).astype(np.uint8); return o


def atlas(texture, w, h, parts):
    """parts: name -> x, y, width, height in the texture"""
    soft = lambda p: {"DepotPath": path(p), "Flags": "Soft"}
    rect = lambda t, v: {"$type": t, **dict(zip(("Left", "Top", "Right", "Bottom") if t == "RectF" else ("left", "top", "right", "bottom"), v))}
    ps = [{"$type": "inkTextureAtlasMapper", "clippingRectInPixels": rect("Rect", (0, 0, 0, 0)), "clippingRectInUVCoords": rect("RectF", ((x + .5) / w, (y + .5) / h, (x + pw - .5) / w, (y + ph - .5) / h)), "partName": cname(k)}
          for k, (x, y, pw, ph) in parts.items()]
    slot = lambda p, q: {"$type": "inkTextureSlot", "parts": q, "slices": [], "texture": soft(p)}
    return file({"$type": "inkTextureAtlas", "activeTexture": "StaticTexture", "cookingPlatform": "PLATFORM_PC", "dynamicTexture": soft(''), "dynamicTextureSlot": {"$type": "inkDynamicTextureSlot", "parts": [], "texture": soft('')},
                 "isSingleTextureMode": 1, "parts": [], "slices": [], "slots": {"Elements": [slot(texture, ps), slot(texture, ps), slot('', [])]}, "texture": soft(''), "textureResolution": "UltraHD_3840_2160"})


# ---------------------------------------------------------------- the page's pictures
def photographs():
    """name -> (RGBA picture, x, y, width, height on the page)"""
    from playwright.sync_api import sync_playwright
    out = {}
    take = lambda page, **k: np.asarray(Image.open(io.BytesIO(page.screenshot(**k))).convert('RGBA'))
    with sync_playwright() as pw:
        b = pw.chromium.launch(); c = b.new_context(viewport={'width': 1778, 'height': 1000}, device_scale_factor=PX); errors = []
        for wall in ('circuit', 'grid', 'skyline'):
            p = c.new_page(); p.add_init_script(BRIDGE); p.on('pageerror', lambda e: errors.append(str(e))); p.goto('file://' + WEB + 'full.html'); p.wait_for_timeout(300)
            p.evaluate("()=>{__fire('os:hello',{me:1,name:'V'});__fire('os:ctl',{op:1,name:'V',reqs:[],idleMs:15000,now:0})}")
            p.evaluate("(d)=>__fire('os:snap',{d:JSON.stringify({rev:0,now:100000,unix:1767300000,doc:d})})", dict(DOC, app={'set': {'wall': wall}})); p.wait_for_timeout(700); p.add_style_tag(content=CALM)
            p.evaluate("()=>{document.querySelector('#leave kbd').textContent='C';document.body.classList.add('in')}"); p.wait_for_timeout(300)
            r = p.evaluate("()=>{const r=document.querySelector('#screen').getBoundingClientRect();return [r.x,r.y,r.width,r.height]}"); k = r[2] / 1600; im = take(p)
            if wall == 'circuit': out['room'] = (im[:1440, :2560], -r[0] / k, -r[1] / k, 2560 / PX / k, 1440 / PX / k)          # the monitor, and the desk's dark room round it
            else:
                x0, y0 = round(r[0] * PX), round(r[1] * PX); w, h = round(r[2] * PX) // 4 * 4, round(r[3] * PX) // 4 * 4; out['wall_' + wall] = (im[y0:y0 + h, x0:x0 + w], 0, 0, 1600, 900)
            p.close()
        # the station's drawing, and each level of it lit, on nothing
        src = open(WEB + 'palace.js', encoding='utf-8').read(); levels = src[src.index('const LEVELS = ['):src.index('const ICONS')]; drawing = src[src.index('  function drawing('):src.index('  let feed')]
        q = c.new_page(); q.set_content("<style>body{margin:0;background:transparent}</style><div id=d style='padding:12px;width:372px;height:540px'></div>"); q.add_script_tag(content=levels + "\n" + drawing + "\nwindow.__draw=(on)=>drawing(372,540,on,null);")
        shot = lambda: take(q, omit_background=True, clip={'x': 0, 'y': 0, 'width': 396, 'height': 564}); q.evaluate("()=>{document.querySelector('#d').innerHTML=__draw(-1)}")
        out['station'] = (shot(), -12, -12, 396, 564)
        for i in range(9):
            q.evaluate("""(i)=>{const d=document.querySelector('#d');d.innerHTML=__draw(i);const s=d.querySelector('svg');const g=s.querySelector('g[data-level="'+i+'"]');
                [...s.children].forEach(e=>{if(e!==g&&!(e.tagName==='path'&&e.getAttribute('stroke')==='#34f1ff')) e.remove()})}""", i)
            a = shot(); m = a[:, :, 3] > 2; ys, xs = np.where(m); l, t, R, B = xs.min() // 4 * 4, ys.min() // 4 * 4, xs.max() + 4, ys.max() + 4; R += -(R - l) % 4; B += -(B - t) % 4
            out['ring%d' % i] = (a[t:B, l:R], -12 + l / PX, -12 + t / PX, (R - l) / PX, (B - t) / PX)
        # the signs, small and big (what has no colour of its own is white: it is tinted on the screen), and the pointer
        c2 = b.new_context(viewport={'width': 400, 'height': 400}, device_scale_factor=2); icons = c2.new_page(); icons.goto('file://' + WEB + 'full.html'); icons.wait_for_timeout(300); z = c2.new_page(); known = icons.evaluate("()=>window.VantaIcons")
        for name in SIGNS:
            for size, kind in ((20, 's_'), (48, 'b_')) + (((150, 'h_'),) if name == 'logo' else ()):
                z.set_content("<style>body{margin:0;background:transparent;color:#fff}svg{width:%dpx;height:%dpx;display:block}</style>%s" % (size, size, known[name]))
                out[kind + name] = (take(z, omit_background=True, clip={'x': 0, 'y': 0, 'width': size, 'height': size}), 0, 0, size, size)
        z.set_content("<style>body{margin:0;background:transparent}svg{width:32px;height:32px;position:absolute;left:0;top:0}</style>" + known['cursor'])
        out['cursor'] = (take(z, omit_background=True, clip={'x': 0, 'y': 0, 'width': 32, 'height': 32}), 0, 0, 26, 26)
        # the light round a window, white: its corners and a piece of each side
        z.set_content("<style>body{margin:0;background:transparent}#w{position:absolute;left:40px;top:40px;width:200px;height:200px;background:#000;box-shadow:0 0 22px rgba(255,255,255,.55)}</style><div id=w></div>"); a = take(z, omit_background=True)
        for name, x, y, w, h in (('g_tl', 16, 16, 24, 24), ('g_tr', 240, 16, 24, 24), ('g_bl', 16, 240, 24, 24), ('g_br', 240, 240, 24, 24), ('g_t', 136, 16, 8, 24), ('g_b', 136, 240, 8, 24), ('g_l', 16, 136, 24, 8), ('g_r', 240, 136, 24, 8)):
            out[name] = (a[y * 2:(y + h) * 2, x * 2:(x + w) * 2].copy(), 0, 0, w, h); out['d' + name[1:]] = out[name]         # (g_: light, d_: shade)
        words = icons.evaluate("""()=>{const C=window.VantaCore;const dec=(t)=>t;return {fs:Object.entries(C.FS),hash:['KSHI','MLTC','NOVA','ORBT','RAMN','SYNT','TRCK','VLTA','ZERO'].map(s=>40+C.hash(s)%400)}}"""); b.close()
    assert not errors, errors
    return out, words


def shelf(pics, width):
    """pictures side by side on shelves, two points apart -> the sheet, name -> x, y, w, h"""
    at, x, y, high = {}, 0, 0, 0
    for k, a in sorted(pics.items(), key=lambda q: (-q[1].shape[0], q[0])):
        h, w = a.shape[:2]
        if x + w > width: x, y, high = 0, y + high, 0
        at[k] = (x, y, w, h); x += w + (-w % 4) + 4; high = max(high, h + (-h % 4) + 4)
    H = y + high; H += -H % 4; sheet = np.zeros((H, width, 4), np.uint8)
    for k, (x, y, w, h) in at.items(): f = np.pad(pics[k], ((0, 2), (0, 2), (0, 0)), 'edge')[:H - y, :width - x]; sheet[y:y + f.shape[0], x:x + f.shape[1]] = f
    return sheet, at


def write_data(pics, words):
    """VantaData.reds: where the station's drawings lie; the cameras' names as the palace's program writes them; the shards, the news, the shares;
    how wide the letters are; the guests on each level, place by place, counted with the mod's own code"""
    import re
    from redsrun import Reds
    from paths import script
    q = lambda t: '"' + t.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n') + '"'
    f = lambda v: ('%.3f' % v).rstrip('0') + ('0' if ('%.3f' % v).rstrip('0').endswith('.') else '')
    src = open(WEB + 'palace.js', encoding='utf-8').read(); cams = re.findall(r'\["(CAM\d\d)", "([^"]+)", "([^"]+)"\]', src); levels = re.findall(r'\["([^"]+)", 0\.\d+, 0\.\d+, /', src); assert len(cams) == 19 and len(levels) == 9
    sites = open(WEB + 'sites.js', encoding='utf-8').read(); news = re.findall(r'\["([A-Z]+)", "((?:[^"\\]|\\.)*)", "((?:[^"\\]|\\.)*)"\]', sites); stocks = re.findall(r'\["([A-Z]{4})", "([^"]+)"\]', sites); assert len(news) == 16 and len(stocks) == 9, (len(news), len(stocks))
    E = Reds([script(n + '.reds') for n in ('Geo', 'Data', 'Crowd', 'Screen')], dict(GameInstance=None, CPLog=lambda a, b: None), limit=10 ** 9).env
    plan, crowd = E['CPPlan'](), E['CPCrowd'](); plan.Fill(); crowd.Fill(); E['CPSystem'] = type('Sys', (), {'Get': staticmethod(lambda: type('S', (), {'Plan': lambda s: plan, 'CrowdData': lambda s: crowd})())}); assert len(crowd.spots) > 500
    LEVEL = {'HEAD ADMIN DOME': 0, 'SKY PORT': 1, 'SKY GARDEN LEVEL': 2, 'RESORT RING': 3, 'GRAND HOTEL / RESORT RING': 3, 'GALLERIA LEVEL': 4, 'CASINO RING': 5, 'MEDBAY': 5, 'PALACE CORE': 5, 'CINEMA LEVEL': 6, 'HOLO OPERA HOUSE': 6, 'PENTHOUSES': 7,
             'MAINTENANCE': 8, 'STAFF RESIDENCES': 8}; BY = {1: 8, 2: 7, 3: 5, 4: 4, 5: 3, 6: 2, 7: 8, 8: 1, 9: 0}; count = {}
    of = lambda a, z: LEVEL.get(a.part, BY.get(E['CPScreen'].Level(a.part, z), 8))
    for g in crowd.spots:
        at = E['CPGeo'].V(g.x, g.y, g.z, 1.0); i = E['CPAreas'].At(at)
        if i >= 0: k = (of(plan.areas[i], g.z), re.sub(r' \(.*\)$|, NCART$| NCART$', '', plan.areas[i].name)); count[k] = count.get(k, 0) + 1
    for a in plan.areas: k = (of(a, a.z0 + 1.0), re.sub(r' \(.*\)$|, NCART$| NCART$', '', a.name)); count.setdefault(k, 0)
    # (a console for one person says some things otherwise)
    OWN = {'/home/op/readme.txt': 'VANTA//OS 4.2 -- security console, Crystal Palace\n\nThis console belongs to the palace\'s security.\nOne operator at a time. Right now that is you.\n\nTry: Terminal -> \'help\', Glint -> vanta://news, SPLICE -> NEW RUN.',
           '/sys/version': 'VANTA//OS 4.2 (Crystal Palace security build)'}
    fs = [(k, v.get('dir'), OWN.get(k, v.get('text', '')).replace('console: shared mode, operator lock armed', 'console: operator lock armed').replace('\nhttps://example.com', '')) for k, v in words['fs']]; assert set(OWN) <= {k for k, _, _ in fs}
    o = ['// Crystal Palace -- what stands on the security consoles: the station\'s drawing, the cameras, the shards, the news, the shares, who is on which level.',
         '// Written by tools/vanta_ui.py from the multiplayer palace\'s own desktop (open77_vantaos/web) and the mod\'s own crowd; change it there.', 'module CrystalPalace', '', 'public abstract class CPVantaData {',
         '  /// the level lit in the station\'s drawing: x, y, width, height from the drawing\'s corner', '  public final static func Ring(level: Int32) -> array<Float> {', '    let all: array<Float> = [', '      ' + ',\n      '.join(', '.join(f(x) for x in pics['ring%d' % i][1:]) for i in range(9)) + '];',
         '    return [all[level * 4], all[level * 4 + 1], all[level * 4 + 2], all[level * 4 + 3]];', '  }', '']
    from PIL import ImageFont
    face = ImageFont.truetype(os.path.join(os.environ.get('RAJDHANI', os.path.join(HERE, 'fonts')), 'r500.ttf'), 1000)
    o += ['  /// how wide the letters of the interface\'s typeface are (Rajdhani Medium, of its size), from the blank on', '  public final static func Letters() -> String = ' + q(''.join(map(chr, range(32, 127)))),
          '  public final static func Wide() -> array<Float> = [' + ', '.join(f(face.getlength(chr(n)) / 1000) for n in range(32, 127)) + ']', '',
          '  /// the shards: what is in a folder, a name each (a folder\'s begins with /); nothing: there is no such folder', '  public final static func Dir(path: String) -> array<String> {', '    let none: array<String>;', '    switch path {']
    o += ['      case %s: return [%s];' % (q(k), ', '.join(q(('/' if any(x == (k if k != '/' else '') + '/' + n and y is not None for x, y, _ in fs) else '') + n) for n in d)) for k, d, _ in fs if d is not None]
    o += ['    }', '    return none;', '  }', '', '  /// a file, line by line; nothing: there is none', '  public final static func File(path: String) -> array<String> {', '    let none: array<String>;', '    switch path {']
    o += ['      case %s: return [%s];' % (q(k), ', '.join(q(l) for l in t.split('\n'))) for k, d, t in fs if d is None]
    un = lambda t: t.replace("\\'", "'").replace('\\"', '"')
    o += ['    }', '    return none;', '  }', '', '  /// the city\'s news: where, what, more of it', '  public final static func News() -> array<String> = [', '    ' + ',\n    '.join('%s, %s, %s' % tuple(q(un(x)) for x in n) for n in news) + ']', '',
          '  /// the shares: the sign, the company; what one is about', '  public final static func Shares() -> array<String> = [%s]' % ', '.join('%s, %s' % (q(a), q(n)) for a, n in stocks), '  public final static func Worth() -> array<Float> = [%s]' % ', '.join('%d.0' % v for v in words['hash']), '',
          '  /// the cameras: the name, the level', '  public final static func Cams() -> array<String> = [']
    o += ['    ' + ',\n    '.join('%s, %s' % (q(a), q(b)) for _, a, b in cams) + ']', '', '  /// the levels from the top', '  public final static func Levels() -> array<String> = [%s]' % ', '.join(q(x) for x in levels), '',
          '  /// what is on a level, the most visited first: the name, how many guests and staff', '  public final static func Places(level: Int32) -> array<String> {', '    switch level {']
    total = [0] * 9
    for i in range(9):
        here = sorted(((n, -c, a) for (l, a), c in count.items() if l == i for n in [0]), key=lambda t: (t[1], t[2])); total[i] = -sum(t[1] for t in here)
        o.append('      case %d: return [%s];' % (i, ', '.join('%s, "%d"' % (q(a), -c) for _, c, a in here[:14])))
    o += ['    }', '    return ["", ""];', '  }', '', '  /// guests and staff on each level', '  public final static func Guests() -> array<Int32> = [%s]' % ', '.join(map(str, total)), '}', '']
    open(script('VantaData.reds'), 'w', encoding='utf-8').write('\n'.join(o)); print('VantaData.reds: %d people on nine levels %s' % (sum(total), total))


def main():
    A = argparse.ArgumentParser(); A.add_argument('--wolvenkit'); A.add_argument('--png'); A = A.parse_args()
    pics, words = photographs(); own = lambda a: np.asarray(Image.fromarray(a).resize((272, 152), Image.LANCZOS)); room = pics['room']; k = room[0].shape[1] / room[3]; x, y = round(-room[1] * k), round(-room[2] * k)
    # (the three wallpapers small, for the program that changes them)
    for i, a in enumerate((room[0][y:y + round(900 * k), x:x + round(1600 * k)], pics['wall_grid'][0], pics['wall_skyline'][0])): pics['t_%d' % i] = (own(a), 0, 0, 136, 76)
    cams = {'cam%02d' % i: np.asarray(Image.open(WEB + 'palace/cam%02d.jpg' % i).convert('RGBA')) for i in range(1, 20)}; own = lambda *w: {k: v[0] for k, v in pics.items() if k.startswith(w)}
    sheets = {'vanta_room': shelf(own('room'), 2560), 'vanta_walls': shelf(own('wall_'), 2304), 'vanta': shelf({k: v[0] for k, v in pics.items() if not k.startswith(('room', 'wall_'))}, 1536), 'vanta_cams': shelf(cams, 3220)}
    write_data(pics, words); n = sum(len(v[1]) for v in sheets.values())
    for s in ('vanta',):
        sheet, at = sheets[s]; old = sheet.copy()
        for k, (x, y, w, h) in at.items(): sheet[y:y + h + 2, x:x + w + 2] = through(old[y:y + h + 2, x:x + w + 2], True if k.startswith('d_') else False if k.startswith('g_') else None)
    if A.png:
        os.makedirs(A.png, exist_ok=True); json.dump({s: {k: [int(v) for v in r] for k, r in at.items()} for s, (_, at) in sheets.items()}, open(os.path.join(A.png, 'parts.json'), 'w'))
        for s, (sheet, at) in sheets.items(): Image.fromarray(sheet).save(os.path.join(A.png, s + '.png'))
    print('%d pictures; sheets %s' % (n, ', '.join('%s %d x %d' % (s, v[0].shape[1], v[0].shape[0]) for s, v in sheets.items())))
    if not A.wolvenkit: return
    W = A.wolvenkit.split(); tmp = tempfile.mkdtemp(); base = os.path.join(tmp, NAME); d = os.path.join(base, 'crystal_palace', 'ui'); os.makedirs(d)
    for s, (sheet, at) in sheets.items():
        h, w = sheet.shape[:2]; assert w % 4 == 0 and h % 4 == 0, (w, h)
        for ext, body in (('xbm', xbm(sheet)), ('inkatlas', atlas('crystal_palace\\ui\\%s.xbm' % s, w, h, at))):
            j = os.path.join(d, '%s.%s.json' % (s, ext)); json.dump(body, open(j, 'w')); r = subprocess.run(W + ['convert', 'deserialize', j, '-v', 'Minimal'], capture_output=True, text=True)
            assert os.path.exists(j[:-5]), (r.stdout + r.stderr)[-800:]; os.remove(j)
    r = subprocess.run(W + ['pack', base, '-o', tmp, '-v', 'Minimal'], capture_output=True, text=True); f = os.path.join(tmp, NAME + '.archive'); assert os.path.exists(f), (r.stdout + r.stderr)[-800:]
    os.makedirs(MOD, exist_ok=True); shutil.copyfile(f, os.path.join(MOD, NAME + '.archive')); print('%s.archive: %d bytes' % (NAME, os.path.getsize(f)))


if __name__ == '__main__': main()
