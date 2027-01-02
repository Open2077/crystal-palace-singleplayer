"""The mod's screen, drawn at several resolutions and in both units a window may have; every word on the screen, none over another."""
import sys
import screen_preview as S
OUT = sys.argv[1] if len(sys.argv) > 1 else ''
ok = n = 0
DESK = (['Economy', 'Business', 'First Class', 'Straight there, without the flight (test build)', 'Run the self-test, hands off (test build)', "Copy the mod's log to the clipboard", 'Close'], ['250 E$', '750 E$', '2000 E$', '', '', '', ''])
MAP = (['Penthouse 5 (Midnight Violet)', 'Pool deck and Sky Bar', 'Staff Residence 1 (Gold Empire)', 'Holo Opera House', 'Grand Hotel lobby', 'Galleria Casino', 'Sky Garden', 'More places ...', 'Back to Night City', 'Close'],
       ['PENTHOUSES', 'RESORT RING', 'STAFF RESIDENCES', 'UNDER THE CINEMA LEVEL', 'RESORT RING / GRAND HOTEL', 'GALLERIA LEVEL', 'SKY GARDEN LEVEL', '3 of 5', '', ''])
KEYS = 'UP / DOWN or W / S   choose          F or ENTER   take          C or BACKSPACE   close'
import json, os, re, subprocess, tempfile
def tables():
    """what stood in the picture while games_check.py played every table: from the file check_all.py had it write, or from a short run now"""
    f = os.environ.get('CP_SCENES', '')
    if not os.path.isfile(f):
        f = os.path.join(tempfile.mkdtemp(), 'scenes.jsonl')
        for m in ('jack', 'wheel', 'punto', 'dice', 'holdem', 'pool', 'slots'): subprocess.run([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'games_check.py'), m], env=dict(os.environ, CP_SCENES=f), check=True, capture_output=True)
    out = {}
    for l in open(f):
        for k, v in json.loads(l).items(): out.setdefault(k, []).extend(v)
    return out
TABLES = tables()
def hand(s, t):
    """a moment at a table: a place on the stage is a place of the world whose picture is there"""
    s.Lines(bool(t and t['low'])); s.Say(t['said'] if t else '', t['how'] if t else 0); s.Help(t['help'] if t else ''); s.WordsBegin()
    for text, style, size, x, y, first in (t['words'] if t else ()):
        v = S.Vec(); v.X = ((x * s.m_scale + (s.m_wide - 3840.0 * s.m_scale) * 0.5) / s.m_wide - 0.5) * 2.0; v.Y = (0.5 - (y * s.m_scale + (s.m_high - 2160.0 * s.m_scale) * 0.5) / s.m_high) * 2.0; s.Word(v, text, style, size, first)
    s.WordsEnd(); s.Pointer(bool(t and t['ptr']), *(t['ptr'] if t and t['ptr'] else (0.0, 0.0)))
LONG = max(re.findall(r'"((?:[^"\\]|\\.)*)"', open(S.D + 'Lines.reds', encoding='utf-8').read()), key=len)           # the longest thing Brendan says
def scenes(s):
    s.Prompt('F', 'Orbital Air  -  flights to the Crystal Palace'); s.FitPrompt(); s.Area('NCX Spaceport', 'ORBITAL AIR TRANSFER', 0); s.Step(0.6)
    yield 'prompt'
    for what, name, part, level, t in (('area', 'Grand Hotel lobby', 'GRAND HOTEL / RESORT RING', 5, 1.6), ('glide', 'Monitoring office', 'HEAD ADMIN DOME', 9, 0.75), ('long', 'Penthouse 15 (Midnight Violet)', 'PENTHOUSES', 2, 2.0)):
        s.PromptOff(); s.Area(name, part, level); s.Step(t); yield what
    s.PromptOff(); s.m_areaLeft = 0.0; s.m_area.SetOpacity(0.0)
    s.Menu('ORBITAL AIR', 'Priority boarding, a seat near the door.    You have 1254300 E$.', *DESK, 1, KEYS); yield 'desk'
    s.Menu('THE CRYSTAL PALACE', 'You are at: Grand Hotel east wing', *MAP, 2, KEYS); yield 'map'
    s.MenuOff()
    # the tables as they were played by games_check.py: the numbers at the chips, the dealer's words, the help, the pointer
    for kind, got in sorted(TABLES.items()):
        for n, t in enumerate(got if s.m_tables else got[:1]):
            hand(s, t); s.Step(0.6); s.m_plates = t['plates']; yield 'table_%s_%d' % (kind, n)
    s.m_plates = []
    hand(s, None); s.Step(0.6)
    s.Side('C07   LIVE', 'Galleria, the casino entrance seen from the second floor walkway', [], [], [], -1, 'A / D  the camera before, the next      C  back to the office'); yield 'camera'
    s.MenuOff()
    for drinks, words in ((False, ['Tell me a joke', 'A drink, please', "Let's chat", 'Bye']), (True, ['Nicola', 'Spunky Monkey', 'Chromanticore', 'Broseph Ale'])):
        s.Talk('Refreshment unit  -  Sky Port and Sky Deck', LONG, words, drinks, 1, 'where is the casino and how do i get to the rocket again my friend 1234_' if drinks else 'T    Say something to Brendan ...', drinks,
               '1 - 4,  or A / D and F   choose      T   type to him      C   leave'); s.Face(False, True); yield 'brendan%d' % drinks
    s.TalkOff(); s.Menu('MAISON ORBITALE', 'Not enough eddies.   You have 1254300 E$. What you buy is worn at once.', ['Triple-layered synthweave formal jacket with lining'] * 8 + ['Your own outfits ...', 'Close'], ['2400 E$'] * 8 + ['', ''], 3, KEYS); yield 'clothes'
    s.MenuOff(); s.Flight(True)
    s.FlightWords('7', 'NIGHT CITY IN SIGHT', 'Falling tail first to NCX Spaceport, the engines still off', 'T-7', '12843 m   4310 km/h', 'V  VIEW     MOUSE  LOOK ROUND     F  SKIP THE FLIGHT'); yield 'flight'
    s.FlightWords('', 'NEXT STOP: Grand Hotel lobby', 'NCART  /  Penthouse Line', '1:07', '112 km/h', 'W A S D  WALK     MOUSE  LOOK ROUND     G  SIT DOWN     F  SKIP THE RIDE')
    s.Route(['Staff Residences', 'Penthouses North', 'Grand Hotel lobby', 'Resort & Spa', 'Pool deck and Sky Bar'], 0.56); yield 'ncart'; s.RouteOff()
    s.Flight(False); s.Note('ORBITAL AIR  -  flights to the Crystal Palace. Book at the desk in NCX Spaceport (see your map).', 9.0); yield 'note'
for pixels in ((1920, 1080), (2560, 1440), (3840, 2160), (3440, 1440), (1920, 1200), (1366, 768), (5120, 1440)):
    for units in ('pixels', 'grid'):
        k = min(pixels[0] / 3840, pixels[1] / 2160)
        u = tuple(float(v) for v in pixels) if units == 'pixels' else (pixels[0] / k, pixels[1] / k)
        s, win, one = S.world(u, pixels); assert s.Ready(); s.Fit(); s.Fit(); s.m_plates = []
        s.m_tables = units == 'pixels' and pixels in ((1920, 1080), (1920, 1200), (3440, 1440))          # (every moment of the tables there, one of each elsewhere)
        for name in scenes(s):
            f = '%s/%s_%dx%d_%s.jpg' % (OUT, name, *pixels, units) if OUT and units == 'pixels' and pixels in ((1920, 1080), (3440, 1440)) else ''
            b = S.picture(s, win, one, pixels, f); n += 1; good = S.look(b, pixels, '%s %dx%d %s' % (name, *pixels, units))
            # no words over the plates one presses (their corners on the stage)
            for e in s.m_plates:
                x, y = [v * s.m_scale + (s.m_wide - 3840.0 * s.m_scale) * 0.5 for v in e[0::2]], [v * s.m_scale + (s.m_high - 2160.0 * s.m_scale) * 0.5 for v in e[1::2]]
                x, y = [v * pixels[0] / s.m_wide for v in x], [v * pixels[1] / s.m_high for v in y]
                for w in b:
                    if w[1] == 'text' and w[6].strip() and max(0, min(max(x), w[2] + w[4]) - max(min(x), w[2])) * max(0, min(max(y), w[3] + w[5] * 0.84) - max(min(y), w[3] + w[5] * 0.16)) > 0.12 * (max(x) - min(x)) * (max(y) - min(y)):
                        print('   %s %dx%d %s OVER A PLATE "%s"' % (name, *pixels, units, w[6][:60])); good = False
            ok += good
            # the veils cover everything
        s.Veil(0, 1.0, 0.0); b = S.picture(s, win, one, pixels, ''); v = [x for x in b if x[0].endswith('/black')][0]
        n += 1; ok += v[2] <= 0 and v[3] <= 0 and v[2] + v[4] >= pixels[0] and v[3] + v[5] >= pixels[1]
# every name of the palace, letter by letter: whole, in the middle, on its level
import re
from paths import script
s, win, one = S.world((3840.0, 2160.0), (3840, 2160)); assert s.Ready()
names = re.findall(r'this\.A\("([^"]+)", "([^"]+)", \d+, .*?([-\d.]+), ([-\d.]+)\);', open(script('Data.reds'), encoding='utf-8').read())
for name, part, z0, z1 in names:
    lv = s.Level(part, float(z0) + 1.0); s.Area(name, part, lv); ls = s.m_areaLetters; n += 1; good = 1 <= lv <= 9
    for a, b in ((0, 34), (34, 80)):
        on = [l for l in ls[a:b] if l.vis]; x = [l.m[0] for l in on]; text = ''.join(l.text for l in on)
        good = good and on and min(x) > 60 and max(x) < 2540 and abs((min(x) + max(x)) / 2 - 1300) < 40 and '(' not in text and len(on) < (b - a)
        want = {0: re.sub(r' \(.*\)$|, dock \d$|, NCART( station)?$', '', name), 34: None}[a]
        if want: good = good and text == want.upper().replace(' ', '')
    if not good: print('   the name of', name, part, lv)
    ok += bool(good)
print(len(names), 'names of places looked at')
print('SCREEN %s: %d of %d pictures right' % ('OK' if ok == n else 'WRONG', ok, n)); sys.exit(ok != n)
