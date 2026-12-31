// Crystal Palace -- the casino's tables: blackjack, roulette, baccarat and craps by the multiplayer palace's rules (Rules.reds), played
// for eddies against the house, on the table itself (Felt.reds): the cards come out of the shoe, your chips lie where you put them, the
// ball drops into the wheel, the dice tumble down the felt. Blackjack's moves stand in a list (W / S, F); on the other felts your next
// chip hangs over a box and W A S D move it from box to box: F puts it down, Q and E change it, the space bar spins, deals or rolls.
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

public class CPTables extends IScriptable {
  public let sys: wref<CPSystem>;
  private let m_open: Bool;
  private let m_game: Int32;              // 19 blackjack, 20 roulette, 21 baccarat, 22 craps
  private let m_at: Int32;
  private let m_word: String;
  private let m_info: array<String>;
  private let m_lines: array<String>;
  private let m_rights: array<String>;
  private let m_acts: array<Int32>;
  private let m_chip: Int32;              // which chip of Chips()
  private let m_shoe: array<Int32>;
  private let m_dealt: Int32;
  private let m_due: Float;               // something comes then: the ball, the dealer's next card
  private let m_step: Int32;
  // blackjack
  private let m_phase: Int32;             // 0 the bets, 1 insurance, 2 your hands, 3 the dealer's
  private let m_dealer: array<Int32>;
  private let m_hands: array<ref<CPHand>>;
  private let m_hand: Int32;
  private let m_insured: Int32;
  // roulette, baccarat, craps: what lies on the table
  private let m_bets: array<Int32>;
  private let m_spots: array<Int32>;
  private let m_group: Int32;
  private let m_number: Int32;
  private let m_place: Int32;
  private let m_hard: Int32;
  private let m_point: Int32;
  private let m_last: array<Int32>;
  private let m_cur: Int32;               // the box your next chip hangs over
  private let m_result: Int32;            // roulette's number to come, or come; -1 none
  private let m_d1: Int32;
  private let m_d2: Int32;
  private let m_paidOn: array<Int32>;     // the round before: where the bets that won lie, how much, what they won
  private let m_paidBet: array<Int32>;
  private let m_paidWon: array<Int32>;
  private let m_in: Int32;                // this sitting: staked, given back
  private let m_out: Int32;

  public final func Open() -> Bool = this.m_open

  /// the stakes this table takes
  private final func Chips() -> array<Int32> {
    let all = [5, 10, 25, 50, 100, 250, 500, 1000, 2500, 5000, 10000];
    let t = this.sys.Felt().Place();
    let on = this.sys.Felt().Seated();
    let out: array<Int32>;
    let i = 0;
    while i < ArraySize(all) {
      if on ? (all[i] >= t.least && all[i] <= t.most) : (all[i] >= 10 && all[i] <= 1000) { ArrayPush(out, all[i]); }
      i += 1;
    }
    return out;
  }

  private final func Chip() -> Int32 {
    let c = this.Chips();
    return c[Min(this.m_chip, ArraySize(c) - 1)];
  }

  public final static func Name(game: Int32) -> String {
    switch game {
      case 19: return "BLACKJACK";
      case 20: return "ROULETTE";
      case 21: return "BACCARAT";
    }
    return "CRAPS";
  }

  public final static func Card(c: Int32) -> String {
    let ranks = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"];
    let suits = ["spades", "hearts", "diamonds", "clubs"];
    return s"\(ranks[c % 13]) \(suits[c / 13])";
  }

  private final static func Cards(cards: array<Int32>) -> String {
    let out = "";
    let i = 0;
    while i < ArraySize(cards) {
      out += (i > 0 ? ",  " : "") + CPTables.Card(cards[i]);
      i += 1;
    }
    return out;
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
    this.m_game = game;
    this.m_open = true;
    this.m_at = 0;
    this.m_phase = 0;
    this.m_due = 0.0;
    this.m_point = 0;
    this.m_in = 0;
    this.m_out = 0;
    this.m_number = 17;
    this.m_result = -1;
    this.m_cur = game == 20 ? 17 : 0;
    this.m_chip = 2;
    this.Forget();
    ArrayClear(this.m_info);
    ArrayClear(this.m_hands);
    ArrayClear(this.m_dealer);
    ArrayClear(this.m_bets);
    ArrayClear(this.m_spots);
    if game == 22 {
      let i = 0;
      while i < 16 { ArrayPush(this.m_bets, 0); i += 1; }
    }
    if game == 21 {
      let i = 0;
      while i < 5 { ArrayPush(this.m_bets, 0); i += 1; }
    }
    if game == 19 { this.Shuffle(6); }
    if game == 21 { this.Shuffle(8); }
    this.m_word = game == 19 ? "Six packs. The dealer stands on every 17, blackjack pays 3 to 2." : (game == 20 ? "One zero. Place your bets, please." : (game == 21 ? "Eight packs. Punto banco: the nearer to nine wins." : "A new shooter: you. Pass or don't pass?"));
    this.sys.Root(true);
    let v = this.sys.Player().GetWorldPosition();
    let k = this.sys.Felt().Nearest(v, game == 19 ? 0 : game - 18, game == 19 ? 1 : game - 18, 5.0);
    if k >= 0 { this.sys.Felt().Sit(k, v); }
    this.Fill();
    this.Draw();
    this.sys.Wake();
    CPLog("tables", s"\(CPTables.Name(game)): sat down\(k < 0 ? " (no table found: the list only)" : "")");
  }

  public final func Close() {
    if !this.m_open {
      return;
    }
    if this.m_game == 19 && this.m_phase > 0 { this.Rush(); }
    // what lies on the table and has not been played goes back
    let back = 0;
    let i = 0;
    while i < ArraySize(this.m_bets) {
      if this.m_game != 22 || this.m_point == 0 || i != 0 { back += this.m_bets[i]; }
      i += 1;
    }
    if back > 0 { this.Give(back); }
    this.m_open = false;
    this.m_due = 0.0;
    this.sys.Screen().MenuOff();
    this.sys.Felt().Rise();
    this.sys.Root(false);
    CPLog("tables", s"\(CPTables.Name(this.m_game)): got up, \(this.m_in) E$ staked, \(this.m_out) E$ back");
  }

  private final func Take(e: Int32) -> Bool {
    if this.sys.Money() < e {
      this.m_word = "Not enough eddies.";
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

  private final func Line(text: String, right: String, act: Int32) {
    ArrayPush(this.m_lines, text);
    ArrayPush(this.m_rights, right);
    ArrayPush(this.m_acts, act);
  }

  private final static func E(v: Int32) -> String = v > 0 ? s"\(v) E$" : ""

  private final func Draw() {
    if !this.m_open {
      return;
    }
    let n = ArraySize(this.m_lines);
    if this.m_at >= n { this.m_at = Max(0, n - 1); }
    if this.sys.Felt().Seated() {
      this.Lay();
      if this.Boxes() {
        this.DrawBoxes();
      } else {
        this.sys.Screen().Side(CPTables.Name(this.m_game), this.m_word, this.m_info, this.m_lines, this.m_rights, this.m_at,
          s"You have \(this.sys.Money()) E$.\nW / S  choose     A / D  the stake     F  do it     V  view     C  leave");
      }
      return;
    }
    this.sys.Screen().Table(CPTables.Name(this.m_game), s"\(this.m_word)   You have \(this.sys.Money()) E$.", this.m_info, this.m_lines, this.m_rights, this.m_at,
      "W / S   choose          A / D   change          F or ENTER   do it          C or BACKSPACE   leave");
  }

  private final func Fill() {
    ArrayClear(this.m_lines);
    ArrayClear(this.m_rights);
    ArrayClear(this.m_acts);
    if this.m_due > 0.0 {
      return;
    }
    switch this.m_game {
      case 19: this.FillJack(); break;
      case 20: this.FillWheel(); break;
      case 21: this.FillPunto(); break;
      case 22: this.FillDice(); break;
    }
  }

  public final func Key(k: EInputKey) {
    let n = ArraySize(this.m_lines);
    switch k {
      case EInputKey.IK_C:
      case EInputKey.IK_Backspace:
      case EInputKey.IK_Pad_B_CIRCLE: if this.m_due <= 0.0 { this.Close(); } return;
    }
    if Equals(k, EInputKey.IK_V) || Equals(k, EInputKey.IK_Pad_Y_TRIANGLE) {
      this.sys.Felt().NextView();
      return;
    }
    if n == 0 || this.m_due > 0.0 {
      return;
    }
    if this.Boxes() {
      this.BoxKey(k);
      return;
    }
    switch k {
      case EInputKey.IK_Down:
      case EInputKey.IK_S:
      case EInputKey.IK_MouseWheelDown:
      case EInputKey.IK_Pad_DigitDown: this.m_at = (this.m_at + 1) % n; this.Draw(); break;
      case EInputKey.IK_Up:
      case EInputKey.IK_W:
      case EInputKey.IK_MouseWheelUp:
      case EInputKey.IK_Pad_DigitUp: this.m_at = (this.m_at + n - 1) % n; this.Draw(); break;
      case EInputKey.IK_Right:
      case EInputKey.IK_D:
      case EInputKey.IK_Pad_DigitRight: this.Turn(1); break;
      case EInputKey.IK_Left:
      case EInputKey.IK_A:
      case EInputKey.IK_Pad_DigitLeft: this.Turn(-1); break;
      case EInputKey.IK_F:
      case EInputKey.IK_Enter:
      case EInputKey.IK_Pad_A_CROSS:
      case EInputKey.IK_Pad_X_SQUARE: this.Do(this.m_acts[this.m_at]); break;
    }
  }

  /// A / D: the chip, or what a line stands for (a number, a dozen, a point)
  private final func Turn(by: Int32) {
    let act = this.m_acts[this.m_at];
    if act == 31 {
      this.m_group = (this.m_group + 6 + by) % 6;
    } else {
      if act == 32 {
        this.m_number = (this.m_number + 37 + by) % 37;
      } else {
        if act == 51 {
          this.m_place = (this.m_place + 6 + by) % 6;
        } else {
          if act == 52 {
            this.m_hard = (this.m_hard + 4 + by) % 4;
          } else {
            let chips = this.Chips();
            this.m_chip = Clamp(this.m_chip + by, 0, ArraySize(chips) - 1);
            if this.m_game == 19 && this.m_phase == 0 { this.Sweep(); }
          }
        }
      }
    }
    this.Fill();
    this.Draw();
  }

  private final func Do(act: Int32) {
    if act == 0 {
      this.Close();
      return;
    }
    if act == 1 {
      let chips = this.Chips();
      this.m_chip = (this.m_chip + 1) % ArraySize(chips);
      if this.m_game == 19 && this.m_phase == 0 { this.Sweep(); }
      this.Fill();
      this.Draw();
      return;
    }
    switch this.m_game {
      case 19: this.DoJack(act); break;
      case 20: this.DoWheel(act); break;
      case 21: this.DoPunto(act); break;
      case 22: this.DoDice(act); break;
    }
    this.Fill();
    this.Draw();
  }

  /// four times a second: the ball, the dealer's cards, the dice
  public final func Tick(now: Float) {
    if !this.m_open || this.m_due <= 0.0 || now < this.m_due {
      return;
    }
    this.m_due = 0.0;
    switch this.m_game {
      case 19: this.DealerPlays(now); break;
      case 20: this.BallStops(); break;
      case 21: this.Coup(now); break;
      case 22: this.DiceStop(); break;
    }
    this.Fill();
    this.Draw();
  }

  private final func Later(seconds: Float) {
    this.m_due = this.sys.Now() + seconds;
  }

  // ------------------------------------------------------------------ blackjack
  private final static func Says(cards: array<Int32>) -> String {
    let t = CPRules.Total(cards);
    if t % 100 == 21 && ArraySize(cards) == 2 {
      return "blackjack";
    }
    return t >= 100 ? s"soft \(t % 100)" : IntToString(t);
  }

  private final func JackInfo(hide: Bool) {
    ArrayClear(this.m_info);
    if ArraySize(this.m_dealer) == 0 {
      return;
    }
    if hide {
      ArrayPush(this.m_info, s"Dealer:   \(CPTables.Card(this.m_dealer[0])),  and one face down");
    } else {
      ArrayPush(this.m_info, s"Dealer:   \(CPTables.Cards(this.m_dealer))   =  \(CPTables.Says(this.m_dealer))");
    }
    let i = 0;
    while i < ArraySize(this.m_hands) {
      let h = this.m_hands[i];
      let mark = ArraySize(this.m_hands) > 1 ? s"Hand \(i + 1)\(i == this.m_hand && this.m_phase == 2 ? " (now)" : "")" : "You";
      ArrayPush(this.m_info, s"\(mark):   \(CPTables.Cards(h.cards))   =  \(CPTables.Says(h.cards))      \(h.stake) E$");
      i += 1;
    }
  }

  private final func FillJack() {
    if this.m_phase == 0 {
      this.Line("Deal", s"\(this.Chip()) E$", 20);
      this.Line("The stake", s"<  \(this.Chip()) E$  >", 1);
      this.Line("Get up", "", 0);
      return;
    }
    if this.m_phase == 1 {
      this.Line("No insurance", "", 21);
      this.Line("Insurance against a blackjack, 2 to 1", s"\(this.m_hands[0].stake / 2) E$", 22);
      return;
    }
    let h = this.m_hands[this.m_hand];
    this.Line("Hit", "", 23);
    this.Line("Stand", "", 24);
    if ArraySize(h.cards) == 2 { this.Line("Double down: one card more", s"+ \(h.stake) E$", 25); }
    if ArraySize(h.cards) == 2 && ArraySize(this.m_hands) < 4 && CPRules.Value(h.cards[0]) == CPRules.Value(h.cards[1]) { this.Line("Split", s"+ \(h.stake) E$", 26); }
  }

  private final func DoJack(act: Int32) {
    if act == 20 {
      if this.m_dealt > ArraySize(this.m_shoe) * 3 / 4 { this.Shuffle(6); }
      if !this.Take(this.Chip()) {
        return;
      }
      ArrayClear(this.m_dealer);
      ArrayClear(this.m_hands);
      let h = new CPHand();
      h.stake = this.Chip();
      ArrayPush(h.cards, this.Deal());
      ArrayPush(this.m_dealer, this.Deal());
      ArrayPush(h.cards, this.Deal());
      ArrayPush(this.m_dealer, this.Deal());
      ArrayPush(this.m_hands, h);
      this.m_hand = 0;
      this.m_insured = 0;
      this.m_at = 0;
      this.m_word = "Your move.";
      this.m_phase = this.m_dealer[0] % 13 == 0 ? 1 : 2;
      this.JackInfo(true);
      if this.m_phase == 2 { this.Peek(); }
      return;
    }
    if act == 21 || act == 22 {
      if act == 22 {
        let half = this.m_hands[0].stake / 2;
        if !this.Take(half) {
          return;
        }
        this.m_insured = half;
      }
      this.m_phase = 2;
      this.m_at = 0;
      this.Peek();
      return;
    }
    let h = this.m_hands[this.m_hand];
    switch act {
      case 23:
        ArrayPush(h.cards, this.Deal());
        if CPRules.Total(h.cards) % 100 >= 21 { h.done = true; }
        break;
      case 24: h.done = true; break;
      case 25:
        if !this.Take(h.stake) {
          return;
        }
        h.stake *= 2;
        h.doubled = true;
        ArrayPush(h.cards, this.Deal());
        h.done = true;
        break;
      case 26:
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
        // split aces get one card each
        if h.cards[0] % 13 == 0 {
          h.done = true;
          g.done = true;
        }
        ArrayInsert(this.m_hands, this.m_hand + 1, g);
        break;
    }
    this.m_at = 0;
    this.Onward();
  }

  /// a blackjack at once ends the hand (the dealer looks at his face-down card)
  private final func Peek() {
    let mine = CPRules.Total(this.m_hands[0].cards) % 100 == 21;
    let his = CPRules.Total(this.m_dealer) % 100 == 21;
    if mine || his {
      this.m_hands[0].done = true;
      this.m_phase = 3;
      this.JackInfo(false);
      this.SettleJack();
    }
  }

  private final func Onward() {
    while this.m_hand < ArraySize(this.m_hands) && this.m_hands[this.m_hand].done { this.m_hand += 1; }
    if this.m_hand < ArraySize(this.m_hands) {
      this.JackInfo(true);
      return;
    }
    this.m_phase = 3;
    this.JackInfo(false);
    this.m_word = "The dealer plays.";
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

  private final func DealerPlays(now: Float) {
    if this.Live() && CPRules.Total(this.m_dealer) % 100 < 17 {
      ArrayPush(this.m_dealer, this.Deal());
      this.JackInfo(false);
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
    this.m_word = back > staked ? s"You win \(back - staked) E$." : (back == staked ? "A push: your stake back." : (back > 0 ? s"You lose \(staked - back) E$." : "The house wins."));
    if back > staked { GameObject.PlaySoundEvent(this.sys.Player(), n"ui_menu_item_bought"); }
    CPLog("tables", s"blackjack: dealer \(d), \(ArraySize(this.m_hands)) hands, \(staked) E$ staked, \(back) back");
    this.m_phase = 0;
    this.m_insured = 0;
    this.m_at = 0;
    this.JackInfo(false);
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
  private final static func Group(i: Int32) -> String {
    let names = ["1st dozen, 1 to 12", "2nd dozen, 13 to 24", "3rd dozen, 25 to 36", "1st column", "2nd column", "3rd column"];
    return names[i];
  }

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

  private final func FillWheel() {
    this.Line("Spin the wheel", s"\(this.Lying()) E$ on the table", 30);
    this.Line("Red", CPTables.E(this.On(0)), 40);
    this.Line("Black", CPTables.E(this.On(1)), 41);
    this.Line("Odd", CPTables.E(this.On(2)), 42);
    this.Line("Even", CPTables.E(this.On(3)), 43);
    this.Line("1 to 18", CPTables.E(this.On(4)), 44);
    this.Line("19 to 36", CPTables.E(this.On(5)), 45);
    this.Line(s"<  \(CPTables.Group(this.m_group))  >", CPTables.E(this.On(6 + this.m_group)), 31);
    this.Line(s"<  Number \(this.m_number)  >    35 to 1", CPTables.E(this.On(100 + this.m_number)), 32);
    this.Line("The chip", s"<  \(this.Chip()) E$  >", 1);
  }

  private final func DoWheel(act: Int32) {
    if act == 30 {
      if this.Lying() == 0 {
        this.m_word = "Nothing on the table yet.";
        return;
      }
      this.m_word = "No more bets. The ball runs ...";
      this.m_result = RandRange(0, 37);
      if this.sys.Felt().Seated() {
        this.Forget();
        this.Lay();
        this.sys.Felt().Spin(this.m_result, 7.0);
        this.Later(7.6);
      } else {
        this.Later(3.0);
      }
      return;
    }
    let spot = act - 40;
    if act == 31 { spot = 6 + this.m_group; }
    if act == 32 { spot = 100 + this.m_number; }
    if !this.Room(this.On(spot)) || !this.Take(this.Chip()) {
      return;
    }
    if this.m_result >= 0 {
      this.m_result = -1;
      this.Forget();
    }
    let i = 0;
    while i < ArraySize(this.m_spots) && this.m_spots[i] != spot { i += 1; }
    if i == ArraySize(this.m_spots) {
      ArrayPush(this.m_spots, spot);
      ArrayPush(this.m_bets, 0);
    }
    this.m_bets[i] += this.Chip();
    this.m_word = s"\(this.Chip()) E$ down.";
    GameObject.PlaySoundEvent(this.sys.Player(), n"ui_menu_onpress");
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
        this.Paid(this.m_spots[i] >= 100 ? this.m_spots[i] - 100 : 37 + this.m_spots[i], this.m_bets[i], this.m_bets[i] * pays);
      }
      i += 1;
    }
    this.sys.Felt().Spun();
    this.Give(back);
    ArrayClear(this.m_spots);
    ArrayClear(this.m_bets);
    let colour = n == 0 ? "zero" : (CPRules.Red(n) ? "red" : "black");
    this.sys.Screen().Note(s"\(n)   \(StrUpper(colour))", 3.5);
    this.m_word = s"\(n), \(colour).   \(back > staked ? s"You win \(back - staked) E$." : (back > 0 ? s"\(back) E$ back." : "The house wins."))";
    if back > staked { GameObject.PlaySoundEvent(this.sys.Player(), n"ui_menu_item_bought"); }
    CPLog("tables", s"roulette: \(n), \(staked) E$ staked, \(back) back");
    this.m_at = 0;
  }

  // ------------------------------------------------------------------ baccarat
  private final func FillPunto() {
    this.Line("Deal the coup", s"\(this.Lying()) E$ on the table", 60);
    this.Line("Player    1 to 1", CPTables.E(this.m_bets[0]), 61);
    this.Line("Banker    19 to 20", CPTables.E(this.m_bets[1]), 62);
    this.Line("Tie    8 to 1", CPTables.E(this.m_bets[2]), 63);
    this.Line("Player pair    11 to 1", CPTables.E(this.m_bets[3]), 64);
    this.Line("Banker pair    11 to 1", CPTables.E(this.m_bets[4]), 65);
    this.Line("The chip", s"<  \(this.Chip()) E$  >", 1);
    this.Line("Get up", "", 0);
  }

  private final func DoPunto(act: Int32) {
    if act == 60 {
      if this.Lying() == 0 {
        this.m_word = "Nothing on the table yet.";
        return;
      }
      if this.m_dealt > ArraySize(this.m_shoe) * 4 / 5 { this.Shuffle(8); }
      ArrayClear(this.m_info);
      this.m_word = "No more bets.";
      this.Forget();
      this.m_step = 0;
      let p = new CPHand();
      let b = new CPHand();
      ArrayPush(p.cards, this.Deal());
      ArrayPush(b.cards, this.Deal());
      ArrayPush(p.cards, this.Deal());
      ArrayPush(b.cards, this.Deal());
      ArrayClear(this.m_hands);
      ArrayPush(this.m_hands, p);
      ArrayPush(this.m_hands, b);
      this.Later(this.sys.Felt().Seated() ? 1.9 : 1.0);
      return;
    }
    if !this.Room(this.m_bets[act - 61]) || !this.Take(this.Chip()) {
      return;
    }
    if ArraySize(this.m_hands) > 0 {
      ArrayClear(this.m_hands);
      ArrayClear(this.m_info);
      this.Forget();
    }
    this.m_bets[act - 61] += this.Chip();
    this.m_word = s"\(this.Chip()) E$ down.";
    GameObject.PlaySoundEvent(this.sys.Player(), n"ui_menu_onpress");
  }

  private final func PuntoInfo() {
    ArrayClear(this.m_info);
    ArrayPush(this.m_info, s"Player:   \(CPTables.Cards(this.m_hands[0].cards))   =  \(CPRules.Points(this.m_hands[0].cards))");
    ArrayPush(this.m_info, s"Banker:   \(CPTables.Cards(this.m_hands[1].cards))   =  \(CPRules.Points(this.m_hands[1].cards))");
  }

  private final func Coup(now: Float) {
    let p = this.m_hands[0];
    let b = this.m_hands[1];
    if this.m_step == 0 {
      this.m_step = 1;
      this.PuntoInfo();
      if CPRules.Points(p.cards) < 8 && CPRules.Points(b.cards) < 8 {
        this.Later(1.2);
        return;
      }
    } else {
      let third = -1;
      if CPRules.Points(p.cards) <= 5 {
        let c = this.Deal();
        ArrayPush(p.cards, c);
        third = CPRules.Value(c) % 10;
      }
      if CPRules.BankDraws(CPRules.Points(b.cards), third) { ArrayPush(b.cards, this.Deal()); }
      this.PuntoInfo();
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
    this.m_word = s"\(x > y ? "Player wins" : (y > x ? "Banker wins" : "A tie")), \(x) to \(y).   \(back > staked ? s"You win \(back - staked) E$." : (back > 0 ? s"\(back) E$ back." : "The house wins."))";
    if back > staked { GameObject.PlaySoundEvent(this.sys.Player(), n"ui_menu_item_bought"); }
    CPLog("tables", s"baccarat: \(x) to \(y), \(staked) E$ staked, \(back) back");
    this.m_at = 0;
  }

  // ------------------------------------------------------------------ craps
  private final static func PlaceOf(i: Int32) -> Int32 {
    return i < 3 ? 4 + i : 5 + i;
  }

  private final func FillDice() {
    this.Line("Roll the dice", this.m_point > 0 ? s"the point is \(this.m_point)" : "come-out roll", 50);
    this.Line("Pass line    1 to 1", CPTables.E(this.m_bets[0]), 70);
    this.Line("Don't pass    1 to 1", CPTables.E(this.m_bets[1]), 71);
    this.Line("Odds behind the pass", CPTables.E(this.m_bets[2]), 72);
    this.Line("Field    one roll", CPTables.E(this.m_bets[3]), 73);
    this.Line("Any seven    4 to 1, one roll", CPTables.E(this.m_bets[4]), 74);
    this.Line("Any craps    7 to 1, one roll", CPTables.E(this.m_bets[5]), 75);
    this.Line(s"<  Place \(CPTables.PlaceOf(this.m_place))  >", CPTables.E(this.m_bets[6 + this.m_place]), 51);
    this.Line(s"<  Hard \(4 + 2 * this.m_hard)  >    \(CPRules.HardPays(4 + 2 * this.m_hard)) to 1", CPTables.E(this.m_bets[12 + this.m_hard]), 52);
    this.Line("The chip", s"<  \(this.Chip()) E$  >", 1);
  }

  private final func DoDice(act: Int32) {
    if act == 50 {
      if this.m_point == 0 && this.m_bets[0] + this.m_bets[1] == 0 {
        this.m_word = "The shooter needs a bet on pass or don't pass.";
        return;
      }
      this.m_word = "The dice are out ...";
      this.m_d1 = RandRange(1, 7);
      this.m_d2 = RandRange(1, 7);
      if this.sys.Felt().Seated() {
        this.sys.Felt().Throw(this.m_d1, this.m_d2);
        this.Later(3.0);
      } else {
        this.Later(1.6);
      }
      return;
    }
    let k = act - 70;
    if act == 51 { k = 6 + this.m_place; }
    if act == 52 { k = 12 + this.m_hard; }
    if k <= 1 && this.m_point > 0 {
      this.m_word = "The line is closed until the next come-out roll.";
      return;
    }
    if k == 2 {
      if this.m_point == 0 || this.m_bets[0] == 0 {
        this.m_word = "Odds go behind a pass bet once there is a point.";
        return;
      }
      let most = this.m_point == 4 || this.m_point == 10 ? 3 : (this.m_point == 5 || this.m_point == 9 ? 4 : 5);
      if this.m_bets[2] + this.Chip() > this.m_bets[0] * most {
        this.m_word = s"At most \(most) times your pass bet on this point.";
        return;
      }
    }
    if !this.Room(this.m_bets[k]) || !this.Take(this.Chip()) {
      return;
    }
    this.m_bets[k] += this.Chip();
    this.m_word = s"\(this.Chip()) E$ down.";
    GameObject.PlaySoundEvent(this.sys.Player(), n"ui_menu_onpress");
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
    this.sys.Screen().Note(s"\(d1) + \(d2) = \(sum)", 3.0);
    this.m_word = s"\(d1) and \(d2): \(sum), \(say)\(back > 0 ? s"   \(back) E$ for you." : "")";
    if back > 0 { GameObject.PlaySoundEvent(this.sys.Player(), n"ui_menu_item_bought"); }
    CPLog("tables", s"craps: \(d1) \(d2), point \(was) -> \(this.m_point), \(lay) E$ lay there, \(back) back, \(this.Lying()) stay");
    this.m_at = 0;
  }

  // ------------------------------------------------------------------ the boxes of a felt (roulette, baccarat, craps)
  private final func Boxes() -> Bool = this.m_game != 19 && this.sys.Felt().Seated()

  private final func BoxCount() -> Int32 = this.m_game == 20 ? 49 : (this.m_game == 21 ? 5 : 16)

  /// where a box of V's lies on the felt (the table's own frame)
  private final func BoxAt(i: Int32) -> Vector4 {
    let seat = this.sys.Felt().Seat();
    let a: array<Float>;
    if this.m_game == 20 {
      a = CPFelts.WheelCells();
      let w = CPFelts.WheelSet();
      return CPGeo.V(a[i * 2] + w[11 + seat * 2], a[i * 2 + 1] + w[12 + seat * 2], w[8], 1.0);
    }
    if this.m_game == 21 {
      a = CPFelts.Punto();
      return CPGeo.V(a[seat * 10 + i * 2], a[seat * 10 + i * 2 + 1], a[51], 1.0);
    }
    a = CPFelts.Dice();
    return CPGeo.V(a[seat * 32 + i * 2], a[seat * 32 + i * 2 + 1], a[148], 1.0);
  }

  private final func BoxName(i: Int32) -> String {
    if this.m_game == 20 {
      if i < 37 { return s"Number \(i),  35 to 1"; }
      let names = ["Red,  1 to 1", "Black,  1 to 1", "Odd,  1 to 1", "Even,  1 to 1", "1 to 18,  1 to 1", "19 to 36,  1 to 1", "1st dozen,  2 to 1", "2nd dozen,  2 to 1", "3rd dozen,  2 to 1", "1st column,  2 to 1", "2nd column,  2 to 1", "3rd column,  2 to 1"];
      return names[i - 37];
    }
    if this.m_game == 21 {
      let names = ["Player,  1 to 1", "Banker,  19 to 20", "Tie,  8 to 1", "Player pair,  11 to 1", "Banker pair,  11 to 1"];
      return names[i];
    }
    let names = ["Pass line,  1 to 1", "Don't pass,  1 to 1", "Odds behind the pass", "Field,  one roll", "Any seven,  4 to 1, one roll", "Any craps,  7 to 1, one roll",
                 "Place 4,  9 to 5", "Place 5,  7 to 5", "Place 6,  7 to 6", "Place 8,  7 to 6", "Place 9,  7 to 5", "Place 10,  9 to 5",
                 "Hard 4,  7 to 1", "Hard 6,  9 to 1", "Hard 8,  9 to 1", "Hard 10,  7 to 1"];
    return names[i];
  }

  private final func BoxBet(i: Int32) -> Int32 {
    if this.m_game == 20 { return this.On(i < 37 ? 100 + i : i - 37); }
    return this.m_bets[i];
  }

  /// one chip more on a box that has so much on it?
  private final func Room(lies: Int32) -> Bool {
    if this.sys.Felt().Seated() {
      let t = this.sys.Felt().Place();
      if lies + this.Chip() > t.most {
        this.m_word = s"At most \(t.most) E$ on a box of this table.";
        return false;
      }
    }
    return true;
  }

  private final func BoxKey(k: EInputKey) {
    let chips = this.Chips();
    switch k {
      case EInputKey.IK_W:
      case EInputKey.IK_Up:
      case EInputKey.IK_Pad_DigitUp: this.Move(0.0, 1.0); break;
      case EInputKey.IK_S:
      case EInputKey.IK_Down:
      case EInputKey.IK_Pad_DigitDown: this.Move(0.0, -1.0); break;
      case EInputKey.IK_A:
      case EInputKey.IK_Left:
      case EInputKey.IK_Pad_DigitLeft: this.Move(-1.0, 0.0); break;
      case EInputKey.IK_D:
      case EInputKey.IK_Right:
      case EInputKey.IK_Pad_DigitRight: this.Move(1.0, 0.0); break;
      case EInputKey.IK_Q:
      case EInputKey.IK_MouseWheelDown:
      case EInputKey.IK_Pad_LeftShoulder: this.m_chip = Max(0, this.m_chip - 1); this.Draw(); break;
      case EInputKey.IK_E:
      case EInputKey.IK_MouseWheelUp:
      case EInputKey.IK_Pad_RightShoulder: this.m_chip = Min(ArraySize(chips) - 1, this.m_chip + 1); this.Draw(); break;
      case EInputKey.IK_X:
      case EInputKey.IK_Pad_LeftTrigger: this.TakeBack(); break;
      case EInputKey.IK_Space:
      case EInputKey.IK_Enter:
      case EInputKey.IK_Pad_X_SQUARE: this.Do(this.m_game == 20 ? 30 : (this.m_game == 21 ? 60 : 50)); break;
      case EInputKey.IK_F:
      case EInputKey.IK_LeftMouse:
      case EInputKey.IK_Pad_A_CROSS: this.PutDown(); break;
    }
  }

  private final func PutDown() {
    let i = this.m_cur;
    if this.m_game == 20 {
      if i < 37 {
        this.m_number = i;
        this.Do(32);
      } else {
        this.Do(40 + i - 37);
      }
      return;
    }
    if this.m_game == 21 {
      this.Do(61 + i);
      return;
    }
    if i < 6 {
      this.Do(70 + i);
      return;
    }
    if i < 12 {
      this.m_place = i - 6;
      this.Do(51);
    } else {
      this.m_hard = i - 12;
      this.Do(52);
    }
  }

  /// the bets back, but a pass bet once there is a point
  private final func TakeBack() {
    let back = 0;
    let i = 0;
    while i < ArraySize(this.m_bets) {
      if this.m_game != 22 || this.m_point == 0 || i != 0 {
        back += this.m_bets[i];
        this.m_bets[i] = 0;
      }
      i += 1;
    }
    if this.m_game == 20 {
      ArrayClear(this.m_bets);
      ArrayClear(this.m_spots);
    }
    this.Give(back);
    this.m_word = back > 0 ? s"\(back) E$ taken back." : "Nothing of yours to take back.";
    this.Draw();
  }

  /// the next box that way, as V sees the felt
  private final func Move(right: Float, up: Float) {
    let t = this.sys.Felt().Place();
    let q = CPFelts.Seats(t.kind);
    let seat = this.sys.Felt().Seat();
    let at = this.BoxAt(this.m_cur);
    // straight across the table from the seat, along the nearer of the felt's two ways
    let fx = 0.0;
    let fy = 0.0;
    if this.m_game == 22 {
      fx = q[seat * 2] < 0.0 ? 1.0 : -1.0;
    } else {
      fy = q[seat * 2 + 1] < 0.0 ? 1.0 : -1.0;
    }
    let dx = fy * right + fx * up;
    let dy = -fx * right + fy * up;
    let best = -1;
    let least = 99.0;
    let i = 0;
    let n = this.BoxCount();
    while i < n {
      if i != this.m_cur {
        let p = this.BoxAt(i);
        let along = (p.X - at.X) * dx + (p.Y - at.Y) * dy;
        let across = AbsF((p.X - at.X) * dy - (p.Y - at.Y) * dx);
        if along > 0.012 && across < along * 3.0 {
          let score = along + 2.4 * across;
          if score < least {
            least = score;
            best = i;
          }
        }
      }
      i += 1;
    }
    if best >= 0 {
      this.m_cur = best;
      this.Draw();
    }
  }

  private final func DrawBoxes() {
    let lines: array<String>;
    let rights: array<String>;
    ArrayPush(lines, this.BoxName(this.m_cur));
    ArrayPush(rights, CPTables.E(this.BoxBet(this.m_cur)));
    ArrayPush(lines, "Your next chip");
    ArrayPush(rights, s"<  \(this.Chip()) E$  >");
    ArrayPush(lines, "On the table");
    ArrayPush(rights, s"\(this.Lying()) E$");
    ArrayPush(lines, "You have");
    ArrayPush(rights, s"\(this.sys.Money()) E$");
    if this.m_game == 22 {
      ArrayPush(lines, "The point");
      ArrayPush(rights, this.m_point > 0 ? IntToString(this.m_point) : "off");
    }
    this.sys.Screen().Side(CPTables.Name(this.m_game), this.m_word, this.m_info, lines, rights, ArraySize(this.m_info),
      s"W A S D  the box     F  bet     Q / E  chip     X  take back     SPACE  \(this.m_game == 20 ? "spin" : (this.m_game == 21 ? "deal" : "roll"))     V  view     C  leave");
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

  /// the hand before is swept off the felt
  private final func Sweep() {
    ArrayClear(this.m_hands);
    ArrayClear(this.m_dealer);
    ArrayClear(this.m_info);
    this.m_word = "Your stake?";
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

  /// the next chip, over its box
  private final func Hang(f: ref<CPFelt>, high: Float) {
    if this.m_due > 0.0 {
      return;
    }
    let p = this.BoxAt(this.m_cur);
    let values = [1, 5, 25, 100, 500, 1000, 5000];
    let v = 6;
    while v > 0 && values[v] > this.Chip() { v -= 1; }
    f.Lay(CPFelt.Key(3, 0, v), CPModels.Chips(v, 1), p.X, p.Y, p.Z + high + 0.030, 0.0);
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
    if ArraySize(this.m_hands) == 0 {
      f.Chips(12, 0, this.Chip(), p[s], p[s + 1], z, sx, sy, z + 0.05);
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
          f.Lay(CPFelt.Key(10, h, round), g.cards[round], p[s + 2] + CPFelt.RotX(ax, ay, yaw), p[s + 3] + CPFelt.RotY(ax, ay, yaw), p[40] + Cast<Float>(round) * 0.0004, yaw, true, p[32], p[33], p[40] + 0.06, 0.38);
        }
        h += 1;
      }
      if round < ArraySize(this.m_dealer) {
        let hidden = round == 1 && (this.m_phase == 1 || this.m_phase == 2);
        f.Lay(CPFelt.Key(11, 0, round), hidden ? CPModels.Back() : this.m_dealer[round], p[28] + Cast<Float>(round) * p[30], p[29], p[40] + Cast<Float>(round + 1) * 0.0004, p[31], true, p[32], p[33], p[40] + 0.06, 0.38);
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
    let high = 0.0;
    let i = 0;
    while i < ArraySize(this.m_spots) {
      let box = this.m_spots[i] >= 100 ? this.m_spots[i] - 100 : 37 + this.m_spots[i];
      let p = this.BoxAt(box);
      let h = f.Chips(20, box, this.m_bets[i], p.X, p.Y, p.Z, sx * 0.4 + p.X * 0.6, sy * 0.4 + p.Y * 0.6, p.Z + 0.06);
      if box == this.m_cur { high = h; }
      i += 1;
    }
    let top = 0.0;
    i = 0;
    while i < ArraySize(this.m_paidOn) {
      let p = this.BoxAt(this.m_paidOn[i]);
      let h = f.Chips(20, this.m_paidOn[i], this.m_paidBet[i], p.X, p.Y, p.Z, sx * 0.4 + p.X * 0.6, sy * 0.4 + p.Y * 0.6, p.Z + 0.06);
      f.Chips(21, this.m_paidOn[i], this.m_paidWon[i], p.X + 0.03, p.Y - 0.02, p.Z, p.X, p.Y - 0.4, p.Z + 0.05);
      if this.m_paidOn[i] == this.m_result { top = h; }
      if this.m_paidOn[i] == this.m_cur { high = h; }
      i += 1;
    }
    if this.m_result >= 0 && this.m_due <= 0.0 {
      let p = this.BoxAt(this.m_result);
      f.Lay(CPFelt.Key(2, 2, 0), CPModels.Dolly(), p.X, p.Y, p.Z + top + 0.0004, 0.0);
      if this.m_result == this.m_cur { high = top + 0.03; }
    }
    this.Hang(f, high);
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
    let high = 0.0;
    let i = 0;
    while i < 5 {
      let b = this.BoxAt(i);
      let h = f.Chips(31, i, this.m_bets[i], b.X, b.Y, b.Z, sx * 0.5 + b.X * 0.5, sy * 0.5 + b.Y * 0.5, b.Z + 0.05);
      if i == this.m_cur { high = MaxF(high, h); }
      i += 1;
    }
    i = 0;
    while i < ArraySize(this.m_paidOn) {
      let b = this.BoxAt(this.m_paidOn[i]);
      let h = f.Chips(31, this.m_paidOn[i], this.m_paidBet[i], b.X, b.Y, b.Z, sx * 0.5 + b.X * 0.5, sy * 0.5 + b.Y * 0.5, b.Z + 0.05);
      f.Chips(32, this.m_paidOn[i], this.m_paidWon[i], b.X + 0.045, b.Y, b.Z, p[47], p[48], b.Z + 0.04);
      if this.m_paidOn[i] == this.m_cur { high = h; }
      i += 1;
    }
    this.Hang(f, high);
  }

  private final func LayDice(f: ref<CPFelt>) {
    f.Keep();
    let p = CPFelts.Dice();
    let q = CPFelts.Seats(4);
    let sx = q[f.Seat() * 2] * 0.4;
    let sy = q[f.Seat() * 2 + 1] * 0.8;
    let high = 0.0;
    let i = 0;
    while i < 16 {
      let b = this.BoxAt(i);
      let h = f.Chips(40, i, this.m_bets[i], b.X, b.Y, b.Z, sx, sy, b.Z + 0.06);
      if i == this.m_cur { high = h; }
      i += 1;
    }
    let on = this.m_point > 0 ? CPRules.Place(this.m_point) - 6 : 6;
    f.Lay(CPFelt.Key(42, 0, 0), this.m_point > 0 ? CPModels.PuckOn() : CPModels.PuckOff(), p[128 + on * 2], p[129 + on * 2], p[148], -90.0);
    this.Hang(f, high);
  }
}
