// Crystal Palace -- the casino's tables: blackjack, roulette, baccarat and craps by the multiplayer palace's rules (Rules.reds), played for
// eddies against the house on the table itself, with the hand (Palm.reds): you put your chips on the boxes, the plates on the rim deal,
// spin, roll; the cards come out of the shoe, the ball drops into the wheel, the dice tumble down the felt (Felt.reds).
module CrystalPalace

public class CPHand extends IScriptable {
  public let cards: array<Int32>;
  public let stake: Int32;
  public let done: Bool;
  public let split: Bool;
  public let doubled: Bool;
  public let over: Bool;                  // settled; what came back
  public let back: Int32;
}

public class CPTables extends CPSeated {
  public let sys: wref<CPSystem>;
  private let m_open: Bool;
  private let m_game: Int32;              // 19 blackjack, 20 roulette, 21 baccarat, 22 craps
  private let m_word: String;
  private let m_shoe: array<Int32>;
  private let m_dealt: Int32;
  private let m_due: Float;               // something comes then: the ball, the dealer's next card
  private let m_step: Int32;
  private let m_lands: Float;             // the cards that were dealt lie there then: until that nothing is counted
  // blackjack
  private let m_phase: Int32;             // 0 the bets, 1 insurance, 2 your hands, 3 the dealer's
  private let m_dealer: array<Int32>;
  private let m_hands: array<ref<CPHand>>;
  private let m_hand: Int32;
  private let m_insured: Int32;
  private let m_bet: Int32;               // in your circle
  // roulette, baccarat, craps: what lies on the table (baccarat 5 boxes, craps 16; roulette: whatever lies there, and where)
  private let m_bets: array<Int32>;
  private let m_spots: array<Int32>;
  private let m_put: array<Int32>;        // roulette: the chips as they went down: box, amount
  private let m_last: array<Int32>;       // the round before, for AGAIN: box, amount
  private let m_point: Int32;
  private let m_result: Int32;            // roulette's number to come, or come; -1 none
  private let m_numbers: array<Int32>;    // the last ones
  private let m_d1: Int32;
  private let m_d2: Int32;
  private let m_paidOn: array<Int32>;     // the round before: where the bets that won lie, how much, what they won
  private let m_paidBet: array<Int32>;
  private let m_paidWon: array<Int32>;
  private let m_net: Int32;               // what it brought; told: it stands beside your chips
  private let m_told: Bool;
  private let m_in: Int32;                // this sitting: staked, given back
  private let m_out: Int32;

  public final func Open() -> Bool = this.m_open

  public final static func Name(game: Int32) -> String {
    switch game {
      case 19: return "BLACKJACK";
      case 20: return "ROULETTE";
      case 21: return "BACCARAT";
    }
    return "CRAPS";
  }

  /// so many packs shuffled together
  private final func Shuffle(packs: Int32) {
    ArrayClear(this.m_shoe);
    let i = 0;
    while i < packs * 52 {
      ArrayPush(this.m_shoe, i % 52);
      i += 1;
    }
    i = ArraySize(this.m_shoe) - 1;
    while i > 0 {
      let k = RandRange(0, i + 1);
      let c = this.m_shoe[i];
      this.m_shoe[i] = this.m_shoe[k];
      this.m_shoe[k] = c;
      i -= 1;
    }
    this.m_dealt = 0;
  }

  private final func Deal() -> Int32 {
    if this.m_dealt >= ArraySize(this.m_shoe) { this.Shuffle(this.m_game == 21 ? 8 : 6); }
    this.m_dealt += 1;
    return this.m_shoe[this.m_dealt - 1];
  }

  // ------------------------------------------------------------------ at the table
  public final func Show(game: Int32) {
    if this.m_open {
      return;
    }
    let v = this.sys.Player().GetWorldPosition();
    let k = this.sys.Felt().Nearest(v, game == 19 ? 0 : game - 18, game == 19 ? 1 : game - 18, 5.0);
    if k < 0 {
      CPLog("tables", s"\(CPTables.Name(game)): no table within reach of \(CPV(v))");
      return;
    }
    this.m_game = game;
    this.m_open = true;
    this.m_phase = 0;
    this.m_due = 0.0;
    this.m_lands = 0.0;
    this.m_step = 0;
    this.m_point = 0;
    this.m_in = 0;
    this.m_out = 0;
    this.m_bet = 0;
    this.m_result = -1;
    this.m_d1 = 0;
    this.m_d2 = 0;
    this.Forget();
    ArrayClear(this.m_hands);
    ArrayClear(this.m_dealer);
    ArrayClear(this.m_bets);
    ArrayClear(this.m_spots);
    ArrayClear(this.m_put);
    ArrayClear(this.m_last);
    ArrayClear(this.m_numbers);
    if game >= 21 { ArrayResize(this.m_bets, game == 22 ? 16 : 5); }
    if game == 19 { this.Shuffle(6); }
    if game == 21 { this.Shuffle(8); }
    this.sys.Root(true);
    this.sys.Felt().Sit(k, v);
    this.sys.Palm().Sit(this);
    let t = this.sys.Felt().Place();
    this.Tell(s"\(game == 19 ? "Six packs. The dealer stands on every 17, blackjack pays 3 to 2." : (game == 20 ? "One zero. Place your bets, please." : (game == 21 ? "Eight packs. Punto banco: the nearer to nine wins." : "A new shooter. Your bet on pass or don't pass, then roll.")))  \(CPPalm.E(t.least)) to \(CPPalm.E(t.most)) E$.");
    this.Lay();
    this.sys.Wake();
    CPLog("tables", s"\(CPTables.Name(game)): sat down");
  }

  public final func Close() {
    if !this.m_open {
      return;
    }
    this.Hurry();
    if this.m_game == 19 && this.m_phase > 0 { this.Rush(); }
    // what lies on the table and has not been played goes back
    let back = this.m_bet;
    let i = 0;
    while i < ArraySize(this.m_bets) {
      if this.m_game != 22 || this.m_point == 0 || i != 0 { back += this.m_bets[i]; }
      i += 1;
    }
    if back > 0 { this.Give(back); }
    this.m_open = false;
    this.m_due = 0.0;
    this.sys.Palm().Rise();
    this.sys.Felt().Rise();
    this.sys.Root(false);
    CPLog("tables", s"\(CPTables.Name(this.m_game)): got up, \(this.m_in) E$ staked, \(this.m_out) E$ back");
  }

  /// what is on its way comes at once
  private final func Hurry() {
    let n = 0;
    while this.m_due > 0.0 && n < 30 {
      this.Comes();
      n += 1;
    }
  }

  public func Quit() -> Void {
    if this.m_game == 22 && this.m_point > 0 && this.m_bets[0] > 0 && !this.sys.Palm().Sure(1, "Once more to stand up: your pass line bet stays with the house.") {
      return;
    }
    this.Close();
  }

  private final func Take(e: Int32) -> Bool {
    if this.sys.Money() < e {
      this.Tell("Not enough eddies.", 2);
      return false;
    }
    this.sys.Pay(e);
    this.m_in += e;
    return true;
  }

  private final func Give(e: Int32) {
    if e <= 0 {
      return;
    }
    GameInstance.GetTransactionSystem(this.sys.Game()).GiveItem(this.sys.Player(), MarketSystem.Money(), e);
    this.m_out += e;
  }

  /// the dealer's words; style: 1 won, 2 no
  private final func Tell(text: String, opt style: Int32) {
    this.m_word = text;
    this.sys.Palm().Say(text, style);
  }

  /// what a round brought, in the dealer's words
  private final func Net(staked: Int32, back: Int32, first: String) {
    this.m_net = back - staked;
    this.m_told = staked > 0;
    let more = back > staked ? s"You win \(CPPalm.E(back - staked))." : (back == staked && staked > 0 ? "Your stake comes back." : "");
    this.Tell(Equals(more, "") ? first : s"\(first)   \(more)", back > staked ? 1 : 0);
    if back > staked { this.sys.Palm().Sound(2); }
  }

  /// the picture after a change: what lies on the felt, the plates, the numbers
  private final func Draw() {
    if this.m_open {
      this.Lay();
      this.sys.Palm().Dirty();
    }
  }

  /// four times a second: the ball, the dealer's cards, the dice
  public final func Tick(now: Float) {
    if !this.m_open {
      return;
    }
    if this.m_lands > 0.0 && now >= this.m_lands {
      this.m_lands = 0.0;
      this.sys.Palm().Dirty();
    }
    if this.m_due > 0.0 && now >= this.m_due {
      this.Comes();
      this.Draw();
    }
  }

  private final func Comes() {
    this.m_due = 0.0;
    switch this.m_game {
      case 19: this.DealerPlays(); break;
      case 20: this.BallStops(); break;
      case 21: this.Coup(); break;
      case 22: this.DiceStop(); break;
    }
  }

  private final func Later(seconds: Float) {
    this.m_due = this.sys.Now() + seconds;
  }

  /// so many cards come out of the shoe, one after the other
  private final func Coming(cards: Int32) {
    this.m_lands = MaxF(this.m_lands, this.sys.Now()) + 0.24 * Cast<Float>(cards) + 0.22;
  }

  // ------------------------------------------------------------------ the plates on the rim
  /// 1 hit, 2 stand, 3 double, 4 split, 5 insure, 6 no insurance, 7 deal / spin / roll, 8 again, 9 clear, 10 undo, 11 double the bets
  public func Moves() -> array<Int32> {
    let w: array<Int32>;
    if this.m_due > 0.0 || this.m_lands > 0.0 {
      return w;
    }
    let lies = this.m_bet + this.Lying();
    let more = lies == 0 && ArraySize(this.m_last) > 0;
    switch this.m_game {
      case 19:
        if this.m_phase == 1 { return [504, 605]; }
        if this.m_phase == 2 {
          let h = this.m_hands[this.m_hand];
          let two = ArraySize(h.cards) == 2;
          return [100, 201, two ? 302 : -1, two && ArraySize(this.m_hands) < 4 && CPRules.Value(h.cards[0]) == CPRules.Value(h.cards[1]) ? 403 : -1];
        }
        return [lies > 0 ? 706 : -1, more ? 807 : -1, lies > 0 ? 908 : -1];
      case 20: return [lies > 0 ? 709 : -1, lies > 0 ? 1102 : (more ? 807 : -1), lies > 0 ? 1010 : -1, lies > 0 ? 908 : -1];
      case 21: return [lies > 0 ? 706 : -1, more ? 807 : -1, lies > 0 ? 908 : -1];
      case 22: return [this.m_point > 0 || this.m_bets[0] + this.m_bets[1] > 0 ? 711 : -1];
    }
    return w;
  }

  public func Press(act: Int32) -> Void {
    switch act {
      case 7: this.Go(); break;
      case 8: this.Again(); break;
      case 9: this.TakeBack(); break;
      case 10: this.Undo(); break;
      case 11: this.Twice(); break;
      default: this.DoJack(act); break;
    }
    this.Draw();
  }

  public func Hot(k: EInputKey) -> Bool {
    let p = this.sys.Palm();
    let act = 0;
    switch k {
      case EInputKey.IK_Space: act = 7; break;
      case EInputKey.IK_R: act = 8; break;
      case EInputKey.IK_X: act = 9; break;
      case EInputKey.IK_U: act = 10; break;
      case EInputKey.IK_H: act = 1; break;
      case EInputKey.IK_S: act = 2; break;
      case EInputKey.IK_D: act = this.m_game == 20 ? 11 : 3; break;
      case EInputKey.IK_P: act = 4; break;
      case EInputKey.IK_I: act = 5; break;
      case EInputKey.IK_N: act = 6; break;
    }
    return act > 0 && p.PressAct(act);
  }

  private final func Go() {
    switch this.m_game {
      case 19: this.DealJack(); break;
      case 20: this.Spin(); break;
      case 21: this.DealPunto(); break;
      case 22: this.Roll(); break;
    }
  }

  // ------------------------------------------------------------------ the boxes
  public func Betting() -> Bool = this.m_due <= 0.0 && (this.m_game != 19 || this.m_phase == 0)
  public func Least() -> Int32 = this.sys.Felt().Least()
  public func Most() -> Int32 = this.sys.Felt().Most()
  public func Asks(box: Int32) -> Bool = this.m_game == 19 && box == 1

  public func Box(x: Float, y: Float) -> Int32 {
    switch this.m_game {
      case 19: return this.JackBox(x, y);
      case 20: return this.WheelBox(x, y);
      case 21: return this.PuntoBox(x, y);
    }
    return this.DiceBox(x, y);
  }

  public func BoxAt(box: Int32) -> Vector4 {
    let seat = this.sys.Felt().Seat();
    let a: array<Float>;
    if this.m_game == 19 {
      a = this.sys.Felt().Kind() == 1 ? CPFelts.JackB() : CPFelts.JackA();
      return CPGeo.V(a[seat * 7 + (box == 1 ? 5 : 0)], a[seat * 7 + (box == 1 ? 6 : 1)], a[41], 1.0);
    }
    if this.m_game == 20 {
      a = CPFelts.WheelSet();
      let p = CPTables.WheelAt(box);
      return CPGeo.V(p.X + a[11 + seat * 2], p.Y + a[12 + seat * 2], a[8], 1.0);
    }
    if this.m_game == 21 {
      a = CPFelts.Punto();
      return CPGeo.V(a[seat * 10 + box * 2], a[seat * 10 + box * 2 + 1], a[51], 1.0);
    }
    a = CPFelts.Dice();
    return CPGeo.V(a[seat * 32 + box * 2], a[seat * 32 + box * 2 + 1], a[148], 1.0);
  }

  public func BoxName(box: Int32) -> String {
    switch this.m_game {
      case 19: return box == 1 ? s"Insurance \(CPPalm.E(this.m_hands[0].stake / 2)), 2 to 1" : "";
      case 20: return CPRules.WheelName(box);
      case 21:
        let sides = ["Player, 1 to 1", "Banker, 19 to 20", "Tie, 8 to 1", "Player pair, 11 to 1", "Banker pair, 11 to 1"];
        return sides[box];
    }
    let names = ["Pass line, 1 to 1", "Don't pass, 1 to 1", "Odds behind the line", "Field, one roll", "Any seven, 4 to 1", "Any craps, 7 to 1",
                 "Place 4, 9 to 5", "Place 5, 7 to 5", "Place 6, 7 to 6", "Place 8, 7 to 6", "Place 9, 7 to 5", "Place 10, 9 to 5",
                 "Hard 4, 7 to 1", "Hard 6, 9 to 1", "Hard 8, 9 to 1", "Hard 10, 7 to 1"];
    return names[box];
  }

  public func BoxLies(box: Int32) -> Int32 {
    if this.m_game == 19 { return box == 0 ? this.m_bet : 0; }
    if this.m_game == 20 { return this.On(box); }
    return this.m_bets[box];
  }

  private final func JackBox(x: Float, y: Float) -> Int32 {
    let b = this.BoxAt(0);
    if this.m_phase == 0 && CPGeo.Dist2D(x, y, b.X, b.Y) < 0.115 { return 0; }
    let i = this.BoxAt(1);
    if this.m_phase == 1 && this.m_lands <= 0.0 && CPGeo.Dist2D(x, y, i.X, i.Y) < 0.13 { return 1; }
    return -1;
  }

  private final func PuntoBox(x: Float, y: Float) -> Int32 {
    let best = -1;
    let least = 0.078;
    let i = 0;
    while i < 5 {
      let p = this.BoxAt(i);
      let d = CPGeo.Dist2D(x, y, p.X, p.Y);
      if d < least && (i < 3 || d <= 0.045) {
        least = d;
        best = i;
      }
      i += 1;
    }
    return best;
  }

  /// what a point of roulette's layout bets on: a number, the line between two, a corner, the outer line, an outside box
  private final func WheelBox(x: Float, y: Float) -> Int32 {
    let c = CPFelts.WheelCells();
    let cw = AbsF(c[8] - c[2]);
    let ch = AbsF(c[5] - c[3]);
    let right = c[2] + cw * 0.5;                    // the line between 0 and the numbers (x falls as the numbers rise)
    let left = c[68] - cw * 0.5;
    let near = c[3] + ch * 0.5;                     // the numbers' edge by the players (y rises towards them), and the far one
    let far = c[7] - ch * 0.5;
    let e = 0.24;
    let i = 0;
    if y > near + ch * e * 0.5 {
      // the dozens, then the even chances
      let best = -1;
      let least = 9.0;
      while i < 9 {
        let d = AbsF(x - c[74 + i * 2]);
        if AbsF(y - c[75 + i * 2]) <= ch * 0.5 && d <= (i >= 6 ? 2.0 * cw : cw) && d < least {
          least = d;
          best = i;
        }
        i += 1;
      }
      return best;
    }
    if y < far - 0.02 {
      return -1;
    }
    if x < left {
      i = 9;
      while i < 12 {
        if AbsF(y - c[75 + i * 2]) <= ch * 0.5 && x > c[74 + i * 2] - 0.06 { return i; }
        i += 1;
      }
      return -1;
    }
    if x > right + cw * 0.10 {
      return x < c[0] + 0.075 ? 100 : -1;
    }
    let gx = ClampF(right - x, 0.0, 12.0 * cw - 0.00001) / cw;
    let gy = ClampF(y - far, 0.0, 3.0 * ch - 0.00001) / ch;
    let col = Min(11, FloorF(gx));                   // fx: 0 by the zero's side, 1 by the next column's
    let row = Min(2, FloorF(gy));                    // row 0: 3, 6 ..; fy: 1 towards the players
    let fx = gx - Cast<Float>(col);
    let fy = gy - Cast<Float>(row);
    let n = 3 * col + 3 - row;
    let l = fx < e;
    let r = fx > 1.0 - e;
    let t = fy < e;
    let b = fy > 1.0 - e;
    if row == 2 && (b || y >= near) {
      // the outer line: streets and six lines
      if l && col == 0 { return 3302; }
      if l { return 3100 + 3 * col - 2; }
      if r && col < 11 { return 3100 + 3 * col + 1; }
      return 3000 + 3 * col + 1;
    }
    let other = 0;                                   // the number across the line along the table
    if t && row > 0 { other = n + 1; }
    if b && row < 2 { other = n - 1; }
    if l && col == 0 {
      if other > 0 { return Min(n, other) == 1 ? 3300 : 3301; }
      return 1000 + n;
    }
    let next = 0;
    if l && col > 0 { next = n - 3; }
    if r && col < 11 { next = n + 3; }
    if next > 0 && other > 0 { return 3200 + Min(Min(n, next), Min(other, other + next - n)); }
    if next > 0 { return 1000 + 40 * Min(n, next) + Max(n, next); }
    if other > 0 { return 1000 + 40 * Min(n, other) + Max(n, other); }
    return 100 + n;
  }

  /// where a bet of roulette's lies: in its box, on its line, on its corner
  public final static func WheelAt(spot: Int32) -> Vector4 {
    let c = CPFelts.WheelCells();
    if spot < 100 { return CPGeo.V(c[74 + spot * 2], c[75 + spot * 2], 0.0, 1.0); }
    if spot < 1000 { return CPGeo.V(c[(spot - 100) * 2], c[(spot - 100) * 2 + 1], 0.0, 1.0); }
    let edge = c[3] + AbsF(c[3] - c[5]) * 0.5;       // the line between the numbers and the dozens
    let zero = c[2] + AbsF(c[8] - c[2]) * 0.5;       // the line between 0 and the first column
    let n = CPRules.Covers(spot);
    if spot >= 3000 && spot < 3100 { return CPGeo.V(c[n[0] * 2], edge, 0.0, 1.0); }
    if spot >= 3100 && spot < 3200 { return CPGeo.V((c[n[0] * 2] + c[n[3] * 2]) * 0.5, edge, 0.0, 1.0); }
    if spot == 3302 { return CPGeo.V(zero, edge, 0.0, 1.0); }
    let x = 0.0;
    let y = 0.0;
    let many = 0.0;
    let i = 0;
    while i < ArraySize(n) {
      if n[i] > 0 {
        x += c[n[i] * 2];
        y += c[n[i] * 2 + 1];
        many += 1.0;
      }
      i += 1;
    }
    return CPGeo.V(n[0] == 0 ? zero : x / many, y / many, 0.0, 1.0);
  }

  private final static func Within(x: Float, a: Float, b: Float) -> Bool = x >= a && x <= b

  /// what a point of the craps layout bets on (both halves are printed the same, the middle block once). With a point on, the pass line
  /// takes the odds behind it, as at a real table
  private final func DiceBox(x: Float, y: Float) -> Int32 {
    let a = AbsF(y);
    let line = this.m_point > 0 ? 2 : 0;
    if CPTables.Within(x, -0.645, -0.49) && CPTables.Within(a, 0.41, 1.29) || CPTables.Within(x, -0.645, 0.56) && CPTables.Within(a, 1.285, 1.44) { return line; }
    if CPTables.Within(x, -0.72, -0.645) && CPTables.Within(a, 0.41, 1.29) { return this.m_point > 0 ? 2 : -1; }
    if CPTables.Within(x, -0.49, -0.31) && CPTables.Within(a, 0.41, 1.0) || CPTables.Within(x, -0.18, 0.60) && CPTables.Within(a, 1.115, 1.28) { return 1; }
    if CPTables.Within(x, -0.31, 0.10) && CPTables.Within(a, 0.41, 1.112) { return 3; }
    if CPTables.Within(x, 0.31, 0.655) && CPTables.Within(a, 0.255, 0.955) {
      return a >= 0.84 ? 6 : (a >= 0.725 ? 7 : (a >= 0.61 ? 8 : (a >= 0.49 ? 9 : (a >= 0.37 ? 10 : 11))));
    }
    if a <= 0.272 {
      if CPTables.Within(x, -0.61, -0.515) { return 5; }
      if x >= -0.205 && x < -0.05 { return y > 0.0 ? 13 : 15; }
      if x >= -0.05 && x <= 0.10 { return y > 0.0 ? 14 : 12; }
      if x > 0.10 && x <= 0.255 && a <= 0.2 { return 4; }
    }
    return -1;
  }

  // ------------------------------------------------------------------ chips down, chips back
  private final func On(spot: Int32) -> Int32 {
    let i = 0;
    while i < ArraySize(this.m_spots) {
      if this.m_spots[i] == spot { return this.m_bets[i]; }
      i += 1;
    }
    return 0;
  }

  private final func Lying() -> Int32 {
    let sum = 0;
    let i = 0;
    while i < ArraySize(this.m_bets) {
      sum += this.m_bets[i];
      i += 1;
    }
    return sum;
  }

  /// so much more on a box: does this table take it?
  private final func Room(lies: Int32, e: Int32) -> Bool {
    let t = this.sys.Felt().Place();
    if lies + e > t.most {
      this.Tell(s"At most \(CPPalm.E(t.most)) E$ on a box of this table.", 2);
      return false;
    }
    return true;
  }

  public func Bet(box: Int32) -> Void {
    let p = this.sys.Palm();
    if this.Asks(box) {
      p.PressAct(5);
      return;
    }
    let lies = this.BoxLies(box);
    let e = p.Stake(lies, this.m_game == 22 && box == 2);
    if this.m_game == 22 && !this.MayDice(box, e) || !this.Room(lies, e) || !this.Take(e) {
      this.Draw();
      return;
    }
    this.Fresh();
    this.Put(box, e);
    if this.m_game == 20 {
      ArrayPush(this.m_put, box);
      ArrayPush(this.m_put, e);
    }
    p.Sound(0);
    this.Draw();
  }

  /// the round before is cleared away
  private final func Fresh() {
    this.m_told = false;
    this.Forget();
    if this.m_game == 19 || this.m_game == 21 {
      ArrayClear(this.m_hands);
      ArrayClear(this.m_dealer);
    }
    if this.m_game == 20 { this.m_result = -1; }
  }

  private final func Put(box: Int32, e: Int32) {
    if this.m_game == 19 {
      this.m_bet += e;
      return;
    }
    if this.m_game != 20 {
      this.m_bets[box] += e;
      return;
    }
    let i = 0;
    while i < ArraySize(this.m_spots) && this.m_spots[i] != box { i += 1; }
    if i == ArraySize(this.m_spots) {
      ArrayPush(this.m_spots, box);
      ArrayPush(this.m_bets, 0);
    }
    this.m_bets[i] += e;
    if this.m_bets[i] <= 0 {
      ArrayErase(this.m_bets, i);
      ArrayErase(this.m_spots, i);
    }
  }

  /// the right button: roulette the last chip, craps the box pointed at, the others everything
  public func Back(box: Int32) -> Void {
    if !this.Betting() {
      return;
    }
    if this.m_game == 20 {
      this.Undo();
    } else {
      if this.m_game == 22 {
        if box >= 0 && this.m_bets[box] > 0 {
          if box == 0 && this.m_point > 0 {
            this.Tell("The pass line stays until the seven or the point.", 2);
          } else {
            this.Give(this.m_bets[box]);
            this.m_bets[box] = 0;
          }
        }
      } else {
        this.TakeBack();
      }
    }
    this.Draw();
  }

  private final func TakeBack() {
    let back = this.m_bet + this.Lying();
    let i = 0;
    while i < ArraySize(this.m_bets) {
      this.m_bets[i] = 0;
      i += 1;
    }
    this.m_bet = 0;
    if this.m_game == 20 {
      ArrayClear(this.m_bets);
      ArrayClear(this.m_spots);
      ArrayClear(this.m_put);
    }
    this.Give(back);
  }

  private final func Undo() {
    let n = ArraySize(this.m_put);
    if n < 2 {
      return;
    }
    let e = this.m_put[n - 1];
    this.Put(this.m_put[n - 2], -e);
    ArrayErase(this.m_put, n - 1);
    ArrayErase(this.m_put, n - 2);
    this.Give(e);
  }

  /// every bet on roulette's layout once more on top of itself
  private final func Twice() {
    let all = this.Lying();
    let i = 0;
    while i < ArraySize(this.m_bets) {
      if !this.Room(this.m_bets[i], this.m_bets[i]) { return; }
      i += 1;
    }
    if !this.Take(all) {
      return;
    }
    i = 0;
    while i < ArraySize(this.m_bets) {
      ArrayPush(this.m_put, this.m_spots[i]);
      ArrayPush(this.m_put, this.m_bets[i]);
      this.m_bets[i] *= 2;
      i += 1;
    }
  }

  /// the bets of the round before
  private final func Again() {
    let all = 0;
    let i = 0;
    while i < ArraySize(this.m_last) {
      all += this.m_last[i + 1];
      i += 2;
    }
    if !this.Take(all) {
      return;
    }
    this.Fresh();
    i = 0;
    while i < ArraySize(this.m_last) {
      this.Put(this.m_last[i], this.m_last[i + 1]);
      if this.m_game == 20 {
        ArrayPush(this.m_put, this.m_last[i]);
        ArrayPush(this.m_put, this.m_last[i + 1]);
      }
      i += 2;
    }
  }

  /// what lies there is what AGAIN puts down after this round
  private final func Remember() {
    ArrayClear(this.m_last);
    if this.m_game == 19 {
      this.m_last = [0, this.m_bet];
      return;
    }
    let i = 0;
    while i < ArraySize(this.m_bets) {
      if this.m_bets[i] > 0 {
        ArrayPush(this.m_last, this.m_game == 20 ? this.m_spots[i] : i);
        ArrayPush(this.m_last, this.m_bets[i]);
      }
      i += 1;
    }
  }

  // ------------------------------------------------------------------ blackjack
  /// what a hand counts, as it is said
  private final static func Says(cards: array<Int32>, split: Bool) -> String {
    let t = CPRules.Total(cards);
    let n = t % 100;
    if n == 21 && ArraySize(cards) == 2 && !split { return "BLACKJACK"; }
    if n > 21 { return "BUST"; }
    return t >= 100 && n < 21 ? s"soft \(n)" : IntToString(n);
  }

  private final func DealJack() {
    if this.m_bet <= 0 {
      return;
    }
    if this.m_dealt > ArraySize(this.m_shoe) * 3 / 4 { this.Shuffle(6); }
    this.Fresh();
    this.Remember();
    let h = new CPHand();
    h.stake = this.m_bet;
    this.m_bet = 0;
    ArrayPush(h.cards, this.Deal());
    ArrayPush(this.m_dealer, this.Deal());
    ArrayPush(h.cards, this.Deal());
    ArrayPush(this.m_dealer, this.Deal());
    ArrayPush(this.m_hands, h);
    this.m_hand = 0;
    this.m_insured = 0;
    this.m_step = 0;
    this.Coming(4);
    this.m_phase = this.m_dealer[0] % 13 == 0 ? 1 : 2;
    if this.m_phase == 1 { this.Tell("The dealer shows an ace. Insurance?"); } else { this.Tell(""); }
    if this.m_phase == 2 { this.Peek(); }
  }

  private final func DoJack(act: Int32) {
    if this.m_game != 19 || this.m_phase == 0 {
      return;
    }
    if act == 5 || act == 6 {
      if act == 5 {
        let half = this.m_hands[0].stake / 2;
        if !this.Take(half) {
          return;
        }
        this.m_insured = half;
      }
      this.m_phase = 2;
      this.Tell("");
      this.Peek();
      return;
    }
    let h = this.m_hands[this.m_hand];
    switch act {
      case 1:
        ArrayPush(h.cards, this.Deal());
        this.Coming(1);
        if CPRules.Total(h.cards) % 100 >= 21 { h.done = true; }
        break;
      case 2: h.done = true; break;
      case 3:
        if !this.Take(h.stake) {
          return;
        }
        h.stake *= 2;
        h.doubled = true;
        ArrayPush(h.cards, this.Deal());
        this.Coming(1);
        h.done = true;
        break;
      case 4:
        if !this.Take(h.stake) {
          return;
        }
        let g = new CPHand();
        g.stake = h.stake;
        g.split = true;
        h.split = true;
        ArrayPush(g.cards, h.cards[1]);
        ArrayErase(h.cards, 1);
        ArrayPush(h.cards, this.Deal());
        ArrayPush(g.cards, this.Deal());
        this.Coming(2);
        // split aces get one card each
        if h.cards[0] % 13 == 0 {
          h.done = true;
          g.done = true;
        }
        ArrayInsert(this.m_hands, this.m_hand + 1, g);
        break;
    }
    this.Onward();
  }

  /// a blackjack at once ends the hand (the dealer looks at his face-down card)
  private final func Peek() {
    if CPRules.Total(this.m_hands[0].cards) % 100 == 21 || CPRules.Total(this.m_dealer) % 100 == 21 {
      this.m_hands[0].done = true;
      this.m_phase = 3;
      this.m_step = 9;
      this.Later(this.m_lands > 0.0 ? this.m_lands - this.sys.Now() + 0.3 : 0.5);
    }
  }

  private final func Onward() {
    while this.m_hand < ArraySize(this.m_hands) && this.m_hands[this.m_hand].done { this.m_hand += 1; }
    if this.m_hand < ArraySize(this.m_hands) {
      return;
    }
    this.m_phase = 3;
    this.Later(1.1);
  }

  private final func Live() -> Bool {
    let i = 0;
    while i < ArraySize(this.m_hands) {
      if CPRules.Total(this.m_hands[i].cards) % 100 <= 21 { return true; }
      i += 1;
    }
    return false;
  }

  private final func DealerPlays() {
    if this.m_step != 9 && this.Live() && CPRules.Total(this.m_dealer) % 100 < 17 {
      ArrayPush(this.m_dealer, this.Deal());
      this.Coming(1);
      this.Later(0.9);
      return;
    }
    this.SettleJack();
  }

  private final func SettleJack() {
    let d = CPRules.Total(this.m_dealer) % 100;
    let his = d == 21 && ArraySize(this.m_dealer) == 2;
    let back = 0;
    let staked = this.m_insured;
    if his && this.m_insured > 0 { back += this.m_insured * 3; }
    let i = 0;
    while i < ArraySize(this.m_hands) {
      let h = this.m_hands[i];
      let t = CPRules.Total(h.cards) % 100;
      let mine = t == 21 && ArraySize(h.cards) == 2 && !h.split;
      let before = back;
      staked += h.stake;
      if t <= 21 {
        if mine && !his {
          back += h.stake + h.stake * 3 / 2;
        } else {
          if his {
            if mine { back += h.stake; }
          } else {
            if d > 21 || t > d { back += h.stake * 2; }
            if d <= 21 && t == d { back += h.stake; }
          }
        }
      }
      h.over = true;
      h.back = back - before;
      i += 1;
    }
    this.Give(back);
    this.Net(staked, back, this.Live() || his ? s"The dealer has \(his ? "a blackjack" : (d > 21 ? IntToString(d) + ", too many" : IntToString(d)))." : "Too many.");
    CPLog("tables", s"blackjack: dealer \(d), \(ArraySize(this.m_hands)) hands, \(staked) E$ staked, \(back) back");
    this.m_phase = 0;
    this.m_step = 0;
    this.m_insured = 0;
  }

  /// got up in the middle of a hand: every hand stands, the dealer plays it out
  private final func Rush() {
    this.m_due = 0.0;
    let i = 0;
    while i < ArraySize(this.m_hands) {
      this.m_hands[i].done = true;
      i += 1;
    }
    while this.Live() && CPRules.Total(this.m_dealer) % 100 < 17 { ArrayPush(this.m_dealer, this.Deal()); }
    this.SettleJack();
  }

  // ------------------------------------------------------------------ roulette
  private final func Spin() {
    if this.Lying() == 0 {
      return;
    }
    this.Fresh();
    this.Remember();
    ArrayClear(this.m_put);
    this.Tell("No more bets.");
    this.m_result = RandRange(0, 37);
    this.Lay();
    this.sys.Felt().Spin(this.m_result, 7.0);
    this.Later(7.6);
  }

  private final func BallStops() {
    let n = this.m_result;
    let back = 0;
    let staked = this.Lying();
    let i = 0;
    while i < ArraySize(this.m_spots) {
      let pays = CPRules.Wheel(this.m_spots[i], n);
      if pays > 0 {
        back += this.m_bets[i] * (pays + 1);
        this.Paid(this.m_spots[i], this.m_bets[i], this.m_bets[i] * pays);
      }
      i += 1;
    }
    this.sys.Felt().Spun();
    this.Give(back);
    ArrayClear(this.m_spots);
    ArrayClear(this.m_bets);
    ArrayPush(this.m_numbers, n);
    if ArraySize(this.m_numbers) > 7 { ArrayErase(this.m_numbers, 0); }
    this.Net(staked, back, s"\(n), \(n == 0 ? "zero" : (CPRules.Red(n) ? "red" : "black")).");
    CPLog("tables", s"roulette: \(n), \(staked) E$ staked, \(back) back");
  }

  // ------------------------------------------------------------------ baccarat
  private final func DealPunto() {
    if this.Lying() == 0 {
      return;
    }
    if this.m_dealt > ArraySize(this.m_shoe) * 4 / 5 { this.Shuffle(8); }
    this.Fresh();
    this.Remember();
    this.Tell("No more bets.");
    this.m_step = 0;
    let p = new CPHand();
    let b = new CPHand();
    ArrayPush(p.cards, this.Deal());
    ArrayPush(b.cards, this.Deal());
    ArrayPush(p.cards, this.Deal());
    ArrayPush(b.cards, this.Deal());
    ArrayPush(this.m_hands, p);
    ArrayPush(this.m_hands, b);
    this.Coming(4);
    this.Later(1.9);
  }

  private final func Coup() {
    let p = this.m_hands[0];
    let b = this.m_hands[1];
    if this.m_step == 0 && CPRules.Points(p.cards) < 8 && CPRules.Points(b.cards) < 8 {
      // the third cards
      this.m_step = 1;
      let third = -1;
      let more = 0;
      if CPRules.Points(p.cards) <= 5 {
        let c = this.Deal();
        ArrayPush(p.cards, c);
        third = CPRules.Value(c) % 10;
        more += 1;
      }
      if CPRules.BankDraws(CPRules.Points(b.cards), third) {
        ArrayPush(b.cards, this.Deal());
        more += 1;
      }
      if more > 0 { this.Coming(more); }
      this.Later(more > 0 ? 0.9 + 0.3 * Cast<Float>(more) : 0.5);
      return;
    }
    this.m_step = 2;
    let x = CPRules.Points(p.cards);
    let y = CPRules.Points(b.cards);
    let staked = this.Lying();
    let back = 0;
    if x > y { back += this.m_bets[0] * 2; }
    if y > x { back += this.m_bets[1] * 39 / 20; }
    if x == y { back += this.m_bets[0] + this.m_bets[1] + this.m_bets[2] * 9; }
    if p.cards[0] % 13 == p.cards[1] % 13 { back += this.m_bets[3] * 12; }
    if b.cards[0] % 13 == b.cards[1] % 13 { back += this.m_bets[4] * 12; }
    if this.m_bets[0] > 0 && x >= y { this.Paid(0, this.m_bets[0], x > y ? this.m_bets[0] : 0); }
    if this.m_bets[1] > 0 && y >= x { this.Paid(1, this.m_bets[1], y > x ? this.m_bets[1] * 19 / 20 : 0); }
    if this.m_bets[2] > 0 && x == y { this.Paid(2, this.m_bets[2], this.m_bets[2] * 8); }
    if this.m_bets[3] > 0 && p.cards[0] % 13 == p.cards[1] % 13 { this.Paid(3, this.m_bets[3], this.m_bets[3] * 11); }
    if this.m_bets[4] > 0 && b.cards[0] % 13 == b.cards[1] % 13 { this.Paid(4, this.m_bets[4], this.m_bets[4] * 11); }
    this.Give(back);
    let i = 0;
    while i < 5 {
      this.m_bets[i] = 0;
      i += 1;
    }
    this.Net(staked, back, s"\(x > y ? "Player wins" : (y > x ? "Banker wins" : "A tie")), \(x) to \(y).");
    CPLog("tables", s"baccarat: \(x) to \(y), \(staked) E$ staked, \(back) back");
  }

  // ------------------------------------------------------------------ craps
  /// may chips go down there?
  private final func MayDice(k: Int32, e: Int32) -> Bool {
    if k <= 1 && this.m_point > 0 {
      this.Tell("The line is closed until the next come-out roll.", 2);
      return false;
    }
    if k == 2 {
      if this.m_point == 0 || this.m_bets[0] == 0 {
        this.Tell("Odds go behind a pass line bet.", 2);
        return false;
      }
      let most = this.m_point == 4 || this.m_point == 10 ? 3 : (this.m_point == 5 || this.m_point == 9 ? 4 : 5);
      if this.m_bets[2] + e > this.m_bets[0] * most {
        this.Tell(s"At most \(most) times your pass line bet on this point.", 2);
        return false;
      }
    }
    return true;
  }

  private final func Roll() {
    if this.m_point == 0 && this.m_bets[0] + this.m_bets[1] == 0 {
      this.Tell("The shooter needs a bet on pass or don't pass.", 2);
      return;
    }
    this.Fresh();
    this.Tell("The dice are out.");
    this.m_d1 = RandRange(1, 7);
    this.m_d2 = RandRange(1, 7);
    this.sys.Felt().Throw(this.m_d1, this.m_d2);
    this.Later(3.0);
  }

  private final func DiceStop() {
    let d1 = this.m_d1;
    let d2 = this.m_d2;
    this.sys.Felt().Thrown();
    let was = this.m_point;
    let lay = this.Lying();
    let r = CPRules.Craps(this.m_bets, this.m_point, d1, d2);
    let back = r[16];
    this.m_point = r[17];
    let i = 0;
    while i < 16 {
      this.m_bets[i] = r[i];
      i += 1;
    }
    this.Give(back);
    let sum = d1 + d2;
    let say = "";
    if was == 0 {
      say = sum == 7 || sum == 11 ? "a natural, pass wins." : (sum == 2 || sum == 3 || sum == 12 ? "craps, pass loses." : s"the point is \(sum).");
    } else {
      say = sum == was ? "the point is made, pass wins." : (sum == 7 ? "seven out." : "roll again.");
    }
    // (what is gone from the felt was lost, what came back is more than that or not)
    this.m_net = back + this.Lying() - lay;
    this.m_told = this.m_net != 0;
    this.Tell(s"\(sum), \(say)\(this.m_net > 0 ? s"   You win \(CPPalm.E(this.m_net))." : "")", this.m_net > 0 ? 1 : 0);
    if this.m_net > 0 { this.sys.Palm().Sound(2); }
    CPLog("tables", s"craps: \(d1) \(d2), point \(was) -> \(this.m_point), \(lay) E$ lay there, \(back) back, \(this.Lying()) stay");
  }

  // ------------------------------------------------------------------ all that lies on the felt (the multiplayer palace's own places)
  private final func Forget() {
    ArrayClear(this.m_paidOn);
    ArrayClear(this.m_paidBet);
    ArrayClear(this.m_paidWon);
  }

  private final func Paid(box: Int32, bet: Int32, won: Int32) {
    ArrayPush(this.m_paidOn, box);
    ArrayPush(this.m_paidBet, bet);
    ArrayPush(this.m_paidWon, won);
  }

  private final func Lay() {
    let f = this.sys.Felt();
    f.Begin();
    switch this.m_game {
      case 19: this.LayJack(f); break;
      case 20: this.LayWheel(f); break;
      case 21: this.LayPunto(f); break;
      case 22: this.LayDice(f); break;
    }
    f.Done();
    this.sys.Wake();
  }

  private final func LayJack(f: ref<CPFelt>) {
    let t = f.Place();
    let p = t.kind == 1 ? CPFelts.JackB() : CPFelts.JackA();
    let q = CPFelts.Seats(t.kind);
    let s = f.Seat() * 7;
    let yaw = p[s + 4];
    let z = p[41];
    let sx = q[f.Seat() * 2] * 0.55 + p[s] * 0.45;
    let sy = q[f.Seat() * 2 + 1] * 0.55 + p[s + 1] * 0.45;
    if this.m_bet > 0 { f.Chips(12, 0, this.m_bet, p[s], p[s + 1], z, sx, sy, z + 0.05); }
    if ArraySize(this.m_hands) == 0 {
      return;
    }
    let k = 0;
    // (dealt as the dealer deals: you, him, you, him; the rest as it comes)
    let round = 0;
    while round < 12 {
      let h = 0;
      while h < ArraySize(this.m_hands) {
        let g = this.m_hands[h];
        if round < ArraySize(g.cards) {
          let ax = Cast<Float>(h) * p[38] + Cast<Float>(round) * p[36];
          let ay = Cast<Float>(round) * p[37];
          f.Lay(CPFelt.Key(10, h, round), g.cards[round], p[s + 2] + CPFelt.RotX(ax, ay, yaw), p[s + 3] + CPFelt.RotY(ax, ay, yaw), p[40] + Cast<Float>(round) * 0.0004, yaw, true, p[32], p[33], p[40] + 0.06, 0.42);
        }
        h += 1;
      }
      if round < ArraySize(this.m_dealer) {
        let hidden = round == 1 && (this.m_phase == 1 || this.m_phase == 2 || this.m_phase == 3 && this.m_step == 9);
        f.Lay(CPFelt.Key(11, 0, round), hidden ? CPModels.Back() : this.m_dealer[round], p[28] + Cast<Float>(round) * p[30], p[29], p[40] + Cast<Float>(round + 1) * 0.0004, p[31], true, p[32], p[33], p[40] + 0.06, 0.42);
      }
      round += 1;
    }
    while k < ArraySize(this.m_hands) {
      let g = this.m_hands[k];
      let bx = p[s] + CPFelt.RotX(Cast<Float>(k) * p[38], 0.0, yaw);
      let by = p[s + 1] + CPFelt.RotY(Cast<Float>(k) * p[38], 0.0, yaw);
      if CPRules.Total(g.cards) % 100 <= 21 && !(g.over && g.back == 0) {
        f.Chips(12, k, g.doubled ? g.stake / 2 : g.stake, bx, by, z, sx, sy, z + 0.05);
        if g.doubled { f.Chips(13, k, g.stake / 2, bx + CPFelt.RotX(0.05, 0.0, yaw), by + CPFelt.RotY(0.05, 0.0, yaw), z, sx, sy, z + 0.05); }
        if g.over && g.back > g.stake { f.Chips(14, k, g.back - g.stake, bx + CPFelt.RotX(-0.055, 0.0, yaw), by + CPFelt.RotY(-0.055, 0.0, yaw), z, p[34], p[35], z + 0.04); }
      }
      k += 1;
    }
    if this.m_insured > 0 { f.Chips(15, 0, this.m_insured, p[s + 5], p[s + 6], z, sx, sy, z + 0.05); }
  }

  private final func LayWheel(f: ref<CPFelt>) {
    f.Keep();
    f.OwnWheel();
    let q = CPFelts.Seats(2);
    let sx = q[f.Seat() * 2];
    let sy = q[f.Seat() * 2 + 1];
    let i = 0;
    while i < ArraySize(this.m_spots) {
      let p = this.BoxAt(this.m_spots[i]);
      f.Chips(60 + this.m_spots[i] / 100, this.m_spots[i] % 100, this.m_bets[i], p.X, p.Y, p.Z, sx * 0.4 + p.X * 0.6, sy * 0.4 + p.Y * 0.6, p.Z + 0.06);
      i += 1;
    }
    let top = 0.0;
    i = 0;
    while i < ArraySize(this.m_paidOn) {
      let p = this.BoxAt(this.m_paidOn[i]);
      let h = f.Chips(60 + this.m_paidOn[i] / 100, this.m_paidOn[i] % 100, this.m_paidBet[i], p.X, p.Y, p.Z, sx * 0.4 + p.X * 0.6, sy * 0.4 + p.Y * 0.6, p.Z + 0.06);
      f.Chips(160 + this.m_paidOn[i] / 100, this.m_paidOn[i] % 100, this.m_paidWon[i], p.X + 0.03, p.Y - 0.02, p.Z, p.X, p.Y - 0.4, p.Z + 0.05);
      if this.m_paidOn[i] == 100 + this.m_result { top = h; }
      i += 1;
    }
    if this.m_result >= 0 && this.m_due <= 0.0 {
      let p = this.BoxAt(100 + this.m_result);
      f.Lay(CPFelt.Key(2, 2, 0), CPModels.Dolly(), p.X, p.Y, p.Z + top + 0.0004, 0.0);
    }
  }

  private final func LayPunto(f: ref<CPFelt>) {
    let p = CPFelts.Punto();
    let q = CPFelts.Seats(3);
    let sx = q[f.Seat() * 2];
    let sy = q[f.Seat() * 2 + 1];
    let k = 0;
    while k < 3 && ArraySize(this.m_hands) == 2 {
      let side = 0;
      while side < 2 {
        let h = this.m_hands[side];
        if k < ArraySize(h.cards) {
          let x = p[40 + side * 2];
          let y = p[41 + side * 2];
          if k < 2 {
            f.Lay(CPFelt.Key(30, side, k), h.cards[k], x + Cast<Float>(k - 1) * p[44], y, p[50], 180.0, true, p[45], p[46], p[50] + 0.06, 0.42);
          } else {
            f.Lay(CPFelt.Key(30, side, k), h.cards[k], x + 0.10, y, p[50] + 0.0004, 90.0, true, p[45], p[46], p[50] + 0.06, 0.42);
          }
        }
        side += 1;
      }
      k += 1;
    }
    let i = 0;
    while i < 5 {
      let b = this.BoxAt(i);
      f.Chips(31, i, this.m_bets[i], b.X, b.Y, b.Z, sx * 0.5 + b.X * 0.5, sy * 0.5 + b.Y * 0.5, b.Z + 0.05);
      i += 1;
    }
    i = 0;
    while i < ArraySize(this.m_paidOn) {
      let b = this.BoxAt(this.m_paidOn[i]);
      f.Chips(31, this.m_paidOn[i], this.m_paidBet[i], b.X, b.Y, b.Z, sx * 0.5 + b.X * 0.5, sy * 0.5 + b.Y * 0.5, b.Z + 0.05);
      f.Chips(32, this.m_paidOn[i], this.m_paidWon[i], b.X + 0.045, b.Y, b.Z, p[47], p[48], b.Z + 0.04);
      i += 1;
    }
  }

  private final func LayDice(f: ref<CPFelt>) {
    f.Keep();
    let p = CPFelts.Dice();
    let q = CPFelts.Seats(4);
    let sx = q[f.Seat() * 2] * 0.4;
    let sy = q[f.Seat() * 2 + 1] * 0.8;
    let i = 0;
    while i < 16 {
      let b = this.BoxAt(i);
      f.Chips(40, i, this.m_bets[i], b.X, b.Y, b.Z, sx, sy, b.Z + 0.06);
      i += 1;
    }
    let on = this.m_point > 0 ? CPRules.Place(this.m_point) - 6 : 6;
    f.Lay(CPFelt.Key(42, 0, 0), this.m_point > 0 ? CPModels.PuckOn() : CPModels.PuckOff(), p[128 + on * 2], p[129 + on * 2], p[148], -90.0);
  }

  // ------------------------------------------------------------------ the numbers by the chips and the cards
  public func Words() -> Void {
    let p = this.sys.Palm();
    switch this.m_game {
      case 19: this.JackWords(p); break;
      case 20: this.WheelWords(p); break;
      case 21: this.PuntoWords(p); break;
      case 22: this.DiceWords(p); break;
    }
  }

  private final func NetWord(p: ref<CPPalm>, x: Float, y: Float, z: Float) {
    if this.m_told && this.m_net != 0 { p.Word(x, y, z, (this.m_net > 0 ? "+" : "") + CPPalm.E(this.m_net), this.m_net > 0 ? 2 : 3, this.m_net > 0 ? 1 : 0); }
  }

  private final func JackWords(p: ref<CPPalm>) {
    let a = this.sys.Felt().Kind() == 1 ? CPFelts.JackB() : CPFelts.JackA();
    let s = this.sys.Felt().Seat() * 7;
    let yaw = a[s + 4];
    if this.m_bet > 0 { p.Word(a[s] + CPFelt.RotX(0.050, 0.0, yaw), a[s + 1] + CPFelt.RotY(0.050, 0.0, yaw), a[41] + 0.01, CPPalm.E(this.m_bet), 0); }
    if this.m_lands > 0.0 {
      return;
    }
    let over = false;
    let k = 0;
    while k < ArraySize(this.m_hands) {
      let g = this.m_hands[k];
      let x = Cast<Float>(k) * a[38];
      let c = x + Cast<Float>(ArraySize(g.cards) - 1) * a[36] * 0.5;
      let says = CPTables.Says(g.cards, g.split);
      let now = this.m_phase == 2 && k == this.m_hand;
      let up = k % 2 == 1 ? 0.102 : 0.070;             // (every other hand of a split one a little higher)
      p.Word(a[s + 2] + CPFelt.RotX(c, up, yaw), a[s + 3] + CPFelt.RotY(c, up, yaw), a[40] + 0.004, says, Equals(says, "BUST") ? 3 : (now || Equals(says, "BLACKJACK") ? 2 : 0));
      if g.over { over = true; } else { p.Word(a[s] + CPFelt.RotX(x + 0.050, 0.0, yaw), a[s + 1] + CPFelt.RotY(x + 0.050, 0.0, yaw), a[41] + 0.01, CPPalm.E(g.stake), 0); }
      k += 1;
    }
    if over { this.NetWord(p, a[s] + CPFelt.RotX(0.0, -0.052, yaw), a[s + 1] + CPFelt.RotY(0.0, -0.052, yaw), a[41] + 0.02); }
    if ArraySize(this.m_dealer) > 0 {
      let shown: array<Int32>;
      let hidden = this.m_phase == 1 || this.m_phase == 2 || this.m_phase == 3 && this.m_step == 9;
      let i = 0;
      while i < ArraySize(this.m_dealer) {
        if !hidden || i == 0 { ArrayPush(shown, this.m_dealer[i]); }
        i += 1;
      }
      let says = CPTables.Says(shown, false);
      p.Word(a[28] + Cast<Float>(ArraySize(this.m_dealer) - 1) * a[30] * 0.5, a[29] - 0.068, a[40] + 0.004, says, Equals(says, "BLACKJACK") ? 2 : 0);
    }
  }

  private final func WheelWords(p: ref<CPPalm>) {
    let w = CPFelts.WheelSet();
    let n = ArraySize(this.m_numbers);
    if this.m_due <= 0.0 && n > 0 {
      if this.m_result >= 0 {
        p.Word(w[0] - 0.30, w[1] - 0.02, w[2] + 0.20, IntToString(this.m_result), this.m_result == 0 ? 4 : (CPRules.Red(this.m_result) ? 3 : 0), 2);
      } else {
        let t = "";
        let i = n - 1;
        while i >= 0 {
          t += (i < n - 1 ? "   " : "") + IntToString(this.m_numbers[i]);
          i -= 1;
        }
        p.Word(w[0] - 0.30, w[1] - 0.02, w[2] + 0.20, t, 1);
      }
    }
    let c = this.First();
    if this.m_told { this.NetWord(p, c.X + 0.13, c.Y, c.Z); } else {
      if this.Lying() > 0 { p.Word(c.X + 0.13, c.Y, c.Z, s"\(CPPalm.E(this.Lying())) down", 0); }
    }
  }

  /// where the smallest of V's chips lie (the numbers of the whole table stand beside them)
  private final func First() -> Vector4 {
    let a = CPRims.Of(this.sys.Felt().Kind());
    let at = 2 + this.sys.Felt().Seat() * (RoundF(a[0]) * 5 + RoundF(a[1]) * 3 + 6) + RoundF(a[0]) * 5;
    return CPGeo.V(a[at], a[at + 1], a[at + 2] + 0.01, 1.0);
  }

  private final func PuntoWords(p: ref<CPPalm>) {
    let a = CPFelts.Punto();
    let done = this.m_step == 2;
    let i = 0;
    while i < 2 && ArraySize(this.m_hands) == 2 && this.m_lands <= 0.0 {
      let mine = CPRules.Points(this.m_hands[i].cards);
      p.Word(a[40 + i * 2] - 0.01, a[41 + i * 2] - 0.085, a[50] + 0.004, IntToString(mine), done && mine > CPRules.Points(this.m_hands[1 - i].cards) ? 2 : 0, 1);
      i += 1;
    }
    i = 0;
    while i < 5 {
      if this.m_bets[i] > 0 && !p.Named(i) {
        let b = this.BoxAt(i);
        p.Word(b.X + 0.050, b.Y, b.Z + 0.01, CPPalm.E(this.m_bets[i]), 0);
      }
      i += 1;
    }
    let b = this.BoxAt(0);
    let c = this.BoxAt(2);
    let dx = b.X - c.X;
    let dy = b.Y - c.Y;
    let l = MaxF(0.01, SqrtF(dx * dx + dy * dy));
    this.NetWord(p, b.X + dx / l * 0.115, b.Y + dy / l * 0.115, b.Z + 0.02);
  }

  private final func DiceWords(p: ref<CPPalm>) {
    let i = 0;
    while i < 16 {
      if this.m_bets[i] > 0 && !p.Named(i) {
        let b = this.BoxAt(i);
        p.Word(b.X - 0.034, b.Y, b.Z + 0.01, CPPalm.E(this.m_bets[i]), 0);
      }
      i += 1;
    }
    if this.m_d1 > 0 && this.m_due <= 0.0 {
      let r = this.sys.Felt().Rest();
      p.Word(r.X + 0.055, r.Y, r.Z + 0.05, IntToString(this.m_d1 + this.m_d2), 2, 1);
    }
    let c = this.First();
    this.NetWord(p, c.X, c.Y + 0.13, c.Z);
  }

  public func Help() -> String {
    switch this.m_game {
      case 19: return "Click your circle to bet, right click to take it back     Wheel: the chip     V: the view";
      case 20: return "Click the layout to bet: a number, a line, a corner     Right click: the last chip back     Wheel: the chip     V: the view";
      case 21: return "Click a box to bet, right click to take your bets back     Wheel: the chip     V: the view";
    }
    return "Click a box to bet, right click to take it down     Wheel: the chip     ROLL throws the dice     V: the view";
  }
}
