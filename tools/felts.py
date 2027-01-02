"""Writes Models.reds (the models the mod lays on tables, boards and floors) and Felts.reds (every game table: where it stands, and
where on its felt everything goes), from the multiplayer palace's crystal_palace_games/shared/tables.lua."""
from paths import palace, script, work
import os, sys, json
from lupa import LuaRuntime
from themes import LOOKS, reel_order
R = palace() + '/resources/'
OUT = script('')
L = LuaRuntime(unpack_returned_tuples=True); L.execute(open(R + 'crystal_palace_games/shared/tables.lua', encoding='utf-8').read())
L.execute(open(R + 'crystal_palace_games/shared/rails.lua', encoding='utf-8').read())
D = L.globals().CasinoData
L2 = LuaRuntime(unpack_returned_tuples=True); L2.execute("CrystalPalace={}"); L2.execute(open(R + 'crystal_palace/shared/station.lua', encoding='utf-8').read())
Y = L2.globals().CrystalPalace.layout
V = lambda t: [t[i] for i in range(1, len(t) + 1)]
def f(v):
    s = ('%.4f' % v).rstrip('0'); s = s + '0' if s.endswith('.') else s
    return '0.0' if s == '-0.0' else s
# ---- the models: 0-51 the cards (ace to king; spades, hearts, diamonds, clubs), 52 their back, 53-87 stacks of 1 to 5 chips of 1, 5, 25, 100, 500, 1000, 5000,
#      88-93 the dice, then the rest
names = [('card_%s%s' % (r, s)) for s in 'shdc' for r in 'a23456789tjqk'] + ['card_back'] + ['chip_%d_%d' % (v, k) for v in (1, 5, 25, 100, 500, 1000, 5000) for k in range(1, 6)] + ['die_%d' % k for k in range(1, 7)]
names += ['puck_on', 'puck_off', 'dealer_button', 'roulette_dolly', 'roulette_ball', 'wheel'] + ['pool_ball_%d' % k for k in range(16)] + ['pool_cue']
# what is pressed and held at a table (1.2.0): the plates in the order of CPPalm's words, the aim's pieces, the rings; then the slot machines' reels
PLATES = ['hit', 'stand', 'double', 'split', 'insure', 'no', 'deal', 'again', 'clear', 'spin', 'undo', 'roll', 'fold', 'check', 'call', 'bet', 'raise', 'allin', 'topup', 'rerack', 'concede', 'leave', 'minus', 'plus', 'auto']
names += ['plate_' + w for w in PLATES] + ['aim_80', 'aim_40', 'aim_20', 'aim_10', 'aim_05', 'aim_ring', 'hand_ring', 'reel_win']
names += ['reels_' + t for t in LOOKS] + ['reel_%s_%s' % (t, x.lower()) for t in LOOKS for x in reel_order(t)]
paths = [D.models[n] for n in names]
NC = Y.ncart; bd = NC.board if NC else None
extra = []
if bd is not None:
    for k in ('digits', 'states'):
        pass
idx = {n: i for i, n in enumerate(names)}
o = ["// Crystal Palace -- the models the mod lays on the casino's tables: cards, chips, dice, the wheel, the pool balls. Written by tools/felts.py", "// from the multiplayer palace's own list; change it there.", "module CrystalPalace", "", "public abstract class CPModels {"]
# (a branch must not get too long for the game's compiler: 40 models a function)
n = 40; parts = [paths[i:i + n] for i in range(0, len(paths), n)]
for k, p in enumerate(parts):
    o += ["  private final static func P%d(i: Int32) -> ResRef {" % k, "    switch i {"]
    o += ['      case %d: return r"%s";' % (k * n + j, x.replace('\\', '\\\\')) for j, x in enumerate(p)]
    o += ["    }", '    return r"%s";' % p[0].replace('\\', '\\\\'), "  }", ""]
o += ["  public final static func Path(i: Int32) -> ResRef {"] + ["    if i < %d { return CPModels.P%d(i); }" % ((k + 1) * n, k) for k in range(len(parts) - 1)] + ["    return CPModels.P%d(i);" % (len(parts) - 1), "  }", "",
      "  public final static func Back() -> Int32 = %d" % idx['card_back'], "  public final static func Die(n: Int32) -> Int32 = %d + n" % (idx['die_1'] - 1), "  public final static func PuckOn() -> Int32 = %d" % idx['puck_on'],
      "  public final static func PuckOff() -> Int32 = %d" % idx['puck_off'], "  public final static func Button() -> Int32 = %d" % idx['dealer_button'], "  public final static func Dolly() -> Int32 = %d" % idx['roulette_dolly'],
      "  public final static func Pea() -> Int32 = %d" % idx['roulette_ball'], "  public final static func Wheel() -> Int32 = %d" % idx['wheel'], "  public final static func Pool(n: Int32) -> Int32 = %d + n" % idx['pool_ball_0'],
      "  public final static func Cue() -> Int32 = %d" % idx['pool_cue'], "  /// what lies on the rim to be pressed: " + ', '.join('%d %s' % (k, w) for k, w in enumerate(PLATES)), "  public final static func Plate(word: Int32) -> Int32 = %d + word" % idx['plate_hit'],
      "  /// a lit line on the cloth 80, 40, 20, 10, 5 cm long, the ring at its end, the ring under your next chip", "  public final static func Aim(i: Int32) -> Int32 = %d + i" % idx['aim_80'],
      "  public final static func AimRing() -> Int32 = %d" % idx['aim_ring'], "  public final static func HandRing() -> Int32 = %d" % idx['hand_ring'],
      "  /// the slot machines: the cabinet of each of the four, the frame round what won, a symbol's piece of the drum (Machines.reds: icons)", "  public final static func Reels(look: Int32) -> Int32 = %d + look" % idx['reels_neon'],
      "  public final static func ReelWin() -> Int32 = %d" % idx['reel_win'], "  public final static func Symbol(icon: Int32) -> Int32 = %d + icon" % (idx['reels_neon'] + 4), "  /// so many chips (1 to 5) of the v-th value: 1, 5, 25, 100, 500, 1000, 5000", "  public final static func Chips(v: Int32, count: Int32) -> Int32 = %d + v * 5 + count - 1" % idx['chip_1_1'], "}", ""]
open(OUT + '/Models.reds', 'w').write('\n'.join(o))
# ---- the tables: kind (0 blackjack a, 1 blackjack b, 2 roulette, 3 baccarat, 4 craps, 5 poker, 6 pool), x, y, z, yaw, the least and the most to stake
KIND = {'bj_a': 0, 'bj_b': 1, 'roulette': 2, 'baccarat': 3, 'craps': 4, 'poker': 5, 'pool': 6, 'slots': 7}
T = V(D.tables); rows = []; rooms = []
for t in T:
    lim = V(t.limits) if t.limits else [0, 0]
    if t.room not in rooms: rooms.append(t.room)
    how = {V(t.seats)[k].type for k in range(len(V(t.seats)))}; assert len(how) == 1, (t.id, how)          # all its seats alike: chairs, stools or standing
    rows.append((KIND[t.spots] + 10 * ('chair', 'stool', 'stand').index(how.pop()), t.x + 15000, t.y - 10500, t.z - 15000, t.yaw, lim[0], lim[1] if len(lim) > 1 else lim[0], rooms.index(t.room)))
print(len(rows), 'tables', rooms)
def arr(name, note, vals, per=8):
    v = [f(x) for x in vals]
    return ["  /// " + note, "  public final static func %s() -> array<Float> = [" % name, '    ' + ',\n    '.join(', '.join(v[i:i + per]) for i in range(0, len(v), per)) + ']', ""]
o = ["// Crystal Palace -- the game tables: where each of the %d stands, and where on each kind of felt the cards, the chips and the players go" % len(rows), "// (in the table's own frame: x to the right, y towards the players). Written by tools/felts.py from the multiplayer palace's own", "// tables; change it there.", "module CrystalPalace", "",
     "public struct CPFeltPlace {", "  public let kind: Int32;        // 0, 1 blackjack, 2 roulette, 3 baccarat, 4 craps, 5 hold'em, 6 pool, 7 a slot machine", "  public let eye: Float;         // how high a player's eyes are there: on a chair, on a stool, standing", "  public let x: Float;", "  public let y: Float;", "  public let z: Float;", "  public let yaw: Float;",
     "  public let least: Int32;", "  public let most: Int32;", "  public let room: Int32;", "}", "", "public class CPFelts extends IScriptable {", "  public let tables: array<CPFeltPlace>;", "",
     "  private final func T(kind: Int32, x: Float, y: Float, z: Float, yaw: Float, least: Int32, most: Int32, room: Int32) {", "    let t: CPFeltPlace;", "    t.kind = kind % 10;", "    t.eye = kind >= 20 ? 1.62 : (kind >= 10 ? 1.40 : 1.22);", "    t.x = x - 15000.0;", "    t.y = y + 10500.0;", "    t.z = z + 15000.0;", "    t.yaw = yaw;", "    t.least = least;",
     "    t.most = most;", "    t.room = room;", "    ArrayPush(this.tables, t);", "  }", ""]
c = 60; ch = [rows[i:i + c] for i in range(0, len(rows), c)]
for k, p in enumerate(ch):
    o += ["  private final func Fill%d() {" % k] + ["    this.T(%d, %s, %s, %s, %s, %d, %d, %d);" % (r[0], f(r[1]), f(r[2]), f(r[3]), f(r[4]), r[5], r[6], r[7]) for r in p] + ["  }", ""]
o += ["  public final func Fill() {"] + ["    this.Fill%d();" % k for k in range(len(ch))] + ["  }", "", "  public final static func Room(i: Int32) -> String {", "    let names = [%s];" % ', '.join('"%s"' % r for r in rooms), "    return names[i];", "  }", ""]
K = D.kinds
def xy(t): return [t[1], t[2]]
seats = {}
for name, k in KIND.items(): seats[k] = [c for s in V(K[name].seats) for c in (s.x, s.y)]
o += ["  /// the seats: x, y each", "  public final static func Seats(kind: Int32) -> array<Float> {", "    switch kind {"] + ["      case %d: return [%s];" % (k, ', '.join(f(v) for v in seats[k])) for k in sorted(seats) if k] + ["    }", "    return [%s];" % ', '.join(f(v) for v in seats[0]), "  }", ""]
for name, tag in (('bj_a', 'JackA'), ('bj_b', 'JackB')):
    q = K[name]; vals = []
    for i in range(1, 5): vals += xy(q.bets[i]) + [q.hands[i].x, q.hands[i].y, q.hands[i].yaw] + xy(q.insurance[i])
    vals += [q.dealer.x, q.dealer.y, q.dealer.step, q.dealer.yaw] + xy(q.shoe) + xy(q.rack) + xy(q.card_step) + [q.split_step, q.felt, q.card_z, q.chip_z] + xy(q.center)
    o += arr(tag, "blackjack: for each of the four seats bet x y, hand x y yaw, insurance x y; then the dealer x y step yaw, shoe, rack, card step, split step, felt, cards' and chips' height, middle", vals, 7)
q = K['roulette']; cells = ['n%d' % i for i in range(37)] + ['red', 'black', 'odd', 'even', 'low', 'high', 'doz1', 'doz2', 'doz3', 'col1', 'col2', 'col3']
o += arr('WheelCells', "roulette: the middle of 0 to 36, then red, black, odd, even, 1-18, 19-36, the dozens, the columns", [c for n in cells for c in xy(q.cells[n])], 12)
w = q.wheel
o += arr('WheelSet', "roulette: the wheel x y z, where its zero points, the pocket's and the track's radius and height, chips' height, middle; then each seat's place in a cell", [w.x, w.y, w.z, w.zero_deg, w.pocket_r, w.pocket_z, w.track_r, w.track_z, q.chip_z] + xy(q.center) + [c for i in range(1, 4) for c in xy(q.seat_offset[i])], 11)
o += ["  /// the numbers round the wheel", "  public final static func WheelOrder() -> array<Int32> = [%s]" % ', '.join(str(int(x)) for x in V(w.order)), ""]
q = K['baccarat']; vals = []
for i in range(1, 5):
    for s in ('player', 'banker', 'tie', 'ppair', 'bpair'): vals += xy(q.boxes[i][s])
vals += xy(q.cards.player) + xy(q.cards.banker) + [q.card_gap] + xy(q.shoe) + xy(q.rack) + [q.felt, q.card_z, q.chip_z] + xy(q.center)
o += arr('Punto', "baccarat: for each of the four seats player, banker, tie, player pair, banker pair; then the player's and the banker's cards, their gap, shoe, rack, felt, cards' and chips' height, middle", vals, 10)
q = K['craps']; vals = []
for i in range(1, 5):
    s = q.spots[i]
    for n in ('pass', 'dontpass', 'odds', 'field', 'any7', 'anycraps'): vals += xy(s[n])
    pl = {int(k): v for k, v in s.place.items()}; hd = {int(k): v for k, v in s.hard.items()}
    for n in (4, 5, 6, 8, 9, 10): vals += xy(pl[n])
    for n in (4, 6, 8, 10): vals += xy(hd[n])
on = {int(k): v for k, v in q.puck.on.items()}
for n in (4, 5, 6, 8, 9, 10): vals += xy(on[n])
vals += xy(q.puck.off) + [q.dice.x0, q.dice.x1, q.dice.y0, q.dice.y1, q.dice.from_x, q.felt, q.chip_z] + xy(q.center)
o += arr('Dice', "craps: for each of the four seats pass, don't pass, odds, field, any seven, any craps, place 4 5 6 8 9 10, hard 4 6 8 10; then the puck on 4 5 6 8 9 10 and off, the dice's patch x0 x1 y0 y1, thrown from x, felt, chips' height, middle", vals, 8)
q = K['poker']; vals = []
for i in range(1, 8):
    s = q.seats[i]; vals += xy(s.cards) + xy(s.bet) + xy(s.stack) + xy(s.button) + [s.card_yaw]
for i in range(1, 6): vals += xy(q.board[i])
vals += [q.board_yaw] + xy(q.pot) + xy(q.deck) + [q.felt, q.card_z, q.chip_z] + xy(q.center)
o += arr('Holdem', "hold'em: for each of the seven seats cards, bet, stack, button x y, cards' yaw; then the board's five x y, its yaw, pot, deck, felt, cards' and chips' height, middle", vals, 9)
q = K['pool']
o += arr('Billiard', "pool: the felt's height, a ball's radius", [q.felt, q.ball_r])
o += ["}", ""]
open(OUT + '/Felts.reds', 'w').write('\n'.join(o))
json.dump({'rooms': rooms, 'rows': rows}, open(work('felts.json'), 'w'))
