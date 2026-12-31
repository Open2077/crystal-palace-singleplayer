"""The mod's screen, drawn at several resolutions and in both units a window may have; every word on the screen, none over another."""
import sys
import screen_preview as S
OUT = sys.argv[1] if len(sys.argv) > 1 else ''
ok = n = 0
DESK = (['Economy', 'Business', 'First Class', 'Straight there, without the flight (test build)', 'Run the self-test, hands off (test build)', "Copy the mod's log to the clipboard", 'Close'], ['250 E$', '750 E$', '2000 E$', '', '', '', ''])
MAP = (['Penthouse 5 (Midnight Violet)', 'Pool deck and Sky Bar', 'Staff Residence 1 (Gold Empire)', 'Holo Opera House', 'Grand Hotel lobby', 'Galleria Casino', 'Sky Garden', 'More places ...', 'Back to Night City', 'Close'],
       ['PENTHOUSES', 'RESORT RING', 'STAFF RESIDENCES', 'UNDER THE CINEMA LEVEL', 'RESORT RING / GRAND HOTEL', 'GALLERIA LEVEL', 'SKY GARDEN LEVEL', '3 of 5', '', ''])
KEYS = 'UP / DOWN or W / S   choose          F or ENTER   take          C or BACKSPACE   close'
import re
LONG = max(re.findall(r'"((?:[^"\\]|\\.)*)"', open(S.D + 'Lines.reds', encoding='utf-8').read()), key=len)           # the longest thing Brendan says
def scenes(s):
    s.Prompt('F', 'Orbital Air  -  flights to the Crystal Palace'); s.FitPrompt(); s.Area('NCX Spaceport', 'ORBITAL AIR TRANSFER'); s.Step(0.6)
    yield 'prompt'
    s.PromptOff(); s.m_areaLeft = 0.0; s.m_area.SetOpacity(0.0)
    s.Menu('ORBITAL AIR', 'Priority boarding, a seat near the door.    You have 1254300 E$.', *DESK, 1, KEYS); yield 'desk'
    s.Menu('THE CRYSTAL PALACE', 'You are at: Grand Hotel east wing', *MAP, 2, KEYS); yield 'map'
    s.Table('BLACKJACK', 'Six decks, the dealer stands on soft 17, blackjack pays 3 to 2.  Your stake 250 E$ (F more, C less).', ['Dealer:  K  ?', 'You:  9  7   (16)', 'Second hand:  10  6   (16)', 'Insurance 125 E$'], ['Hit', 'Stand', 'Double', 'Split', 'Surrender', 'Leave the table'], ['', '', '250 E$', '250 E$', '', ''], 1, KEYS); yield 'table'
    s.MenuOff(); s.Slots(True, 'CRYSTAL FORTUNE', 1, 5)
    for r in range(5):
        for k, w in enumerate(('DIAMOND', 'CRYSTAL', 'QUEEN')): s.Reel(r, k, w, 0, 2)
    s.SlotWords('Three CROWN on line 4: 450 E$', 'Stake 100 E$ on 10 lines     You have 1254300 E$     8 free spins left', 'F or SPACE   spin          UP / DOWN   stake          C or BACKSPACE   stand up'); yield 'slots5'
    s.Slots(True, 'NIGHT CITY JACKPOT', 3, 3)
    for r in range(3):
        for k, w in enumerate(('7', '3 BAR', 'CHERRY')): s.Reel(r, k, w, 0, 2)
    yield 'slots3'
    s.Slots(False, '', 0, 0)
    s.Side('BLACKJACK', 'The dealer plays. A long word that goes over two lines of the plate, as the longest of them do here.', ['Dealer:   K spades,  5 hearts,  6 clubs   =  21', 'Hand 1 (now):   9 clubs,  7 hearts   =  16      250 E$', 'Hand 2:   10 clubs,  6 hearts   =  16      250 E$'],
           ['Hit', 'Stand', 'Double down: one card more', 'Split'], ['', '', '+ 250 E$', '+ 250 E$'], 2, 'You have 1254300 E$.\nW / S  choose     A / D  the stake     F  do it     V  view     C  leave'); yield 'jack'
    s.Side('CRAPS', 'Odds go behind a pass bet once there is a point.', [], ["Any seven,  4 to 1, one roll", 'Your next chip', 'On the table', 'You have', 'The point'], ['1000 E$', '<  1000 E$  >', '12500 E$', '1254300 E$', '10'], 0,
           'W A S D  the box     F  bet     Q / E  chip     X  take back     SPACE  roll     V  view     C  leave'); yield 'craps'
    s.Side("HOLD'EM   100 / 200", 'Colonel Brandt wins 24600 E$ with four of a kind.', ['>  You:   12000 E$   raises to 1400', 'Colonel Brandt:   118000 E$   calls 1400', 'Mrs. Okafor:   9400 E$   big blind', 'Marisol:   14800 E$   folds', 'Teo:   8800 E$   all in', 'Pot 24600 E$      10 spades,  10 hearts   =  a full house'],
           ['Call', 'Raise to', 'Fold'], ['12000 E$', '<  24000 E$, half the pot  >', ''], 1, 'W / S  choose     A / D  how much     F  do it     V  view     C  leave (your stack goes with you)'); yield 'holdem'
    s.Side('POOL  (8-BALL)', "Foul: the 12 was met first. Ball in hand: place the cue ball.", [], ['You:   stripes', 'The house:   solids', 'Games', 'Power', 'Spin'], ['7 left', 'the 8', '2 - 1', '100 %   8.6 m/s', 'follow 100 %'], -1,
           'MOUSE  aim    W / S  power    Z / X  spin    F or CLICK  shoot    V  view    C  leave'); yield 'pool'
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
        s, win, one = S.world(u, pixels); assert s.Ready(); s.Fit(); s.Fit()
        for name in scenes(s):
            f = '%s/%s_%dx%d_%s.jpg' % (OUT, name, *pixels, units) if OUT and units == 'pixels' and pixels in ((1920, 1080), (3440, 1440)) else ''
            b = S.picture(s, win, one, pixels, f); n += 1; ok += S.look(b, pixels, '%s %dx%d %s' % (name, *pixels, units))
            # the veils cover everything
        s.Veil(0, 1.0, 0.0); b = S.picture(s, win, one, pixels, ''); v = [x for x in b if x[0].endswith('/black')][0]
        n += 1; ok += v[2] <= 0 and v[3] <= 0 and v[2] + v[4] >= pixels[0] and v[3] + v[5] >= pixels[1]
print('SCREEN %s: %d of %d pictures right' % ('OK' if ok == n else 'WRONG', ok, n)); sys.exit(ok != n)
