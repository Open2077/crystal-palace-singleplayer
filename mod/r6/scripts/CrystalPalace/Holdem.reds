// Crystal Palace -- the poker room: no-limit hold'em at the palace's 52 poker tables, against four of the house's regulars. The blinds
// are the table's; your stack comes out of your eddies and goes back when you get up. The cards, the stacks and the bets lie on the
// table itself (Felt.reds). The regulars play what they hold: each looks at how often his two cards would win from here (tried out
// eighty times), then folds, calls, raises, and now and then bluffs.
module CrystalPalace

public class CPSeatHand extends IScriptable {
  public let seat: Int32;               // of the table's seven
  public let name: String;
  public let stack: Int32;
  public let bet: Int32;                // in this round of betting
  public let all: Int32;                // in this hand
  public let cards: array<Int32>;
  public let out: Bool;                 // folded, or not in this hand
  public let acted: Bool;
  public let shown: Bool;
  public let bold: Float;               // how freely he plays
  public let said: String;
}

public class CPHoldem extends IScriptable {
  public let sys: wref<CPSystem>;
  private let m_open: Bool;
  private let m_seats: array<ref<CPSeatHand>>;    // V is the first
  private let m_deck: array<Int32>;
  private let m_top: Int32;
  private let m_board: array<Int32>;
  private let m_button: Int32;
  private let m_turn: Int32;
  private let m_need: Int32;            // the bet to match
  private let m_step: Int32;            // the least raise
  private let m_small: Int32;
  private let m_big: Int32;
  private let m_phase: Int32;           // 0 between two hands, 1 a round of betting, 2 the showdown
  private let m_due: Float;
  private let m_word: String;
  private let m_at: Int32;
  private let m_size: Int32;            // V's raise: 0 the least, 1 half the pot, 2 the pot, 3 all in
  private let m_hands: Int32;
  private let m_bought: Int32;
  private let m_won: array<Int32>;      // the showdown: what each takes

  public final func Open() -> Bool = this.m_open

  // ------------------------------------------------------------------ the worth of up to seven cards
  /// the best five of them: their class (8 a straight flush .. 0 nothing) and the ranks that decide, in one number
  public final static func Score(c: array<Int32>) -> Int32 {
    let ranks: array<Int32>;             // how many of each rank, 2 .. 14
    ArrayResize(ranks, 15);
    let suits: array<Int32>;
    ArrayResize(suits, 4);
    let n = ArraySize(c);
    let i = 0;
    while i < n {
      let r = c[i] % 13;
      r = r == 0 ? 14 : r + 1;
      ranks[r] += 1;
      suits[c[i] / 13] += 1;
      i += 1;
    }
    let flush = -1;
    i = 0;
    while i < 4 {
      if suits[i] >= 5 { flush = i; }
      i += 1;
    }
    if flush >= 0 {
      let mine: array<Int32>;
      ArrayResize(mine, 15);
      i = 0;
      while i < n {
        if c[i] / 13 == flush {
          let r = c[i] % 13;
          mine[r == 0 ? 14 : r + 1] = 1;
        }
        i += 1;
      }
      let s = CPHoldem.Run(mine);
      if s > 0 { return 8 * 759375 + s; }
      let four = CPHoldem.Most(ranks, 4, 0, 0);
      if four > 0 { return 7 * 759375 + four * 15 + CPHoldem.Most(ranks, 1, four, 0); }
      let house = CPHoldem.House(ranks);
      if house > 0 { return 6 * 759375 + house; }
      return 5 * 759375 + CPHoldem.High(mine, 5, 0, 0);
    }
    let four = CPHoldem.Most(ranks, 4, 0, 0);
    if four > 0 { return 7 * 759375 + four * 15 + CPHoldem.Most(ranks, 1, four, 0); }
    let house = CPHoldem.House(ranks);
    if house > 0 { return 6 * 759375 + house; }
    let run = CPHoldem.Run(ranks);
    if run > 0 { return 4 * 759375 + run; }
    let three = CPHoldem.Most(ranks, 3, 0, 0);
    if three > 0 { return 3 * 759375 + three * 225 + CPHoldem.High(ranks, 2, three, 0); }
    let two = CPHoldem.Most(ranks, 2, 0, 0);
    if two > 0 {
      let other = CPHoldem.Most(ranks, 2, two, 0);
      if other > 0 { return 2 * 759375 + two * 225 + other * 15 + CPHoldem.Most(ranks, 1, two, other); }
      return 759375 + two * 3375 + CPHoldem.High(ranks, 3, two, 0);
    }
    return CPHoldem.High(ranks, 5, 0, 0);
  }

  /// the highest rank there are so many of, but for two ranks
  private final static func Most(ranks: array<Int32>, count: Int32, but: Int32, nor: Int32) -> Int32 {
    let r = 14;
    while r >= 2 {
      if ranks[r] >= count && r != but && r != nor { return r; }
      r -= 1;
    }
    return 0;
  }

  private final static func House(ranks: array<Int32>) -> Int32 {
    let three = CPHoldem.Most(ranks, 3, 0, 0);
    if three == 0 { return 0; }
    let two = CPHoldem.Most(ranks, 2, three, 0);
    return two > 0 ? three * 15 + two : 0;
  }

  /// five in a row: the highest of them
  private final static func Run(ranks: array<Int32>) -> Int32 {
    let r = 14;
    while r >= 5 {
      let k = 0;
      while k < 5 && ranks[r - k == 1 ? 14 : r - k] > 0 { k += 1; }
      if k == 5 { return r; }
      r -= 1;
    }
    return 0;
  }

  private final static func High(ranks: array<Int32>, count: Int32, but: Int32, nor: Int32) -> Int32 {
    let out = 0;
    let k = 0;
    let r = 14;
    while r >= 2 && k < count {
      if ranks[r] > 0 && r != but && r != nor {
        out = out * 15 + r;
        k += 1;
      }
      r -= 1;
    }
    while k < count {
      out *= 15;
      k += 1;
    }
    return out;
  }

  public final static func Says(score: Int32) -> String {
    let names = ["high card", "a pair", "two pairs", "three of a kind", "a straight", "a flush", "a full house", "four of a kind", "a straight flush"];
    return names[score / 759375];
  }

  private final func With(cards: array<Int32>) -> array<Int32> {
    let all = cards;
    let i = 0;
    while i < ArraySize(this.m_board) {
      ArrayPush(all, this.m_board[i]);
      i += 1;
    }
    return all;
  }

  /// how often two cards win against so many others from here: tried out
  private final func Chance(cards: array<Int32>, others: Int32) -> Float {
    let gone: array<Bool>;
    ArrayResize(gone, 52);
    gone[cards[0]] = true;
    gone[cards[1]] = true;
    let i = 0;
    while i < ArraySize(this.m_board) {
      gone[this.m_board[i]] = true;
      i += 1;
    }
    let good = 0.0;
    let t = 0;
    while t < 80 {
      let used = gone;
      let mine = cards;
      let his: array<Int32>;
      i = 0;
      while i < ArraySize(this.m_board) {
        ArrayPush(mine, this.m_board[i]);
        ArrayPush(his, this.m_board[i]);
        i += 1;
      }
      while ArraySize(mine) < 7 {
        let c = CPHoldem.Pick(used);
        used[c] = true;
        ArrayPush(mine, c);
        ArrayPush(his, c);
      }
      while ArraySize(his) < 7 {
        let c = CPHoldem.Pick(used);
        used[c] = true;
        ArrayPush(his, c);
      }
      let a = CPHoldem.Score(mine);
      let b = CPHoldem.Score(his);
      if a > b { good += 1.0; }
      if a == b { good += 0.5; }
      t += 1;
    }
    return PowF(good / 80.0, Cast<Float>(Max(1, others)) * 0.85);
  }

  private final static func Pick(used: array<Bool>) -> Int32 {
    let c = RandRange(0, 52);
    while used[c] { c = (c + 1) % 52; }
    return c;
  }

  // ------------------------------------------------------------------ V sits down, gets up
  public final func Show() {
    let v = this.sys.Player().GetWorldPosition();
    let k = this.sys.Felt().Nearest(v, 5, 5, 3.6);
    if k < 0 {
      return;
    }
    let t = this.sys.Felt().Tables().tables[k];
    this.m_small = Max(1, t.least);
    this.m_big = Max(2, t.most);
    let buy = Min(this.sys.Money(), this.m_big * 60);
    if buy < this.m_big * 10 {
      this.sys.Screen().Note(s"This table's blinds are \(this.m_small) and \(this.m_big) E$: bring at least \(this.m_big * 10).", 4.0);
      this.sys.Wake();
      return;
    }
    this.m_open = true;
    this.sys.Root(true);
    this.sys.Pay(buy);
    this.m_bought = buy;
    this.m_hands = 0;
    this.sys.Felt().Sit(k, v);
    ArrayClear(this.m_seats);
    let names = ["You", "Marisol", "Dex", "Mrs. Okafor", "Teo", "Ines", "Colonel Brandt", "Yuna", "Fitz"];
    let mine = this.sys.Felt().Seat();
    let ways = [0, 1, 3, 4, 6];
    let first = RandRange(1, 9);
    let i = 0;
    while i < 5 {
      let s = new CPSeatHand();
      s.seat = (mine + ways[i]) % 7;
      s.name = i == 0 ? names[0] : names[1 + (first + i * 3) % 8];
      s.stack = i == 0 ? buy : this.m_big * RandRange(40, 90);
      s.bold = RandRangeF(-0.06, 0.10);
      s.out = true;
      ArrayPush(this.m_seats, s);
      i += 1;
    }
    this.m_button = RandRange(0, 5);
    this.m_phase = 0;
    this.m_at = 0;
    this.m_size = 0;
    this.m_word = s"Blinds \(this.m_small) and \(this.m_big). Your stack: \(buy) E$.";
    this.m_due = this.sys.Now() + 1.6;
    this.Draw();
    this.sys.Wake();
    CPLog("poker", s"sat down at table \(k), blinds \(this.m_small) / \(this.m_big), \(buy) E$ on the table");
  }

  public final func Close() {
    if !this.m_open {
      return;
    }
    this.m_open = false;
    let back = this.m_seats[0].stack;
    if back > 0 { GameInstance.GetTransactionSystem(this.sys.Game()).GiveItem(this.sys.Player(), MarketSystem.Money(), back); }
    this.sys.Screen().MenuOff();
    this.sys.Felt().Rise();
    this.sys.Root(false);
    CPLog("poker", s"got up after \(this.m_hands) hands: \(this.m_bought) E$ brought, \(back) taken away");
  }

  // ------------------------------------------------------------------ a hand
  private final func Take() -> Int32 {
    this.m_top += 1;
    return this.m_deck[this.m_top - 1];
  }

  private final func Next(from: Int32) -> Int32 {
    let i = (from + 1) % 5;
    let n = 0;
    while n < 5 && (this.m_seats[i].out || this.m_seats[i].stack == 0) {
      i = (i + 1) % 5;
      n += 1;
    }
    return i;
  }

  private final func Put(s: ref<CPSeatHand>, e: Int32) {
    let k = Min(e, s.stack);
    s.stack -= k;
    s.bet += k;
    s.all += k;
  }

  private final func Deal() {
    if this.m_seats[0].stack < this.m_big {
      this.m_word = "You have no more on the table than a chip or two. The table thanks you.";
      this.Close();
      this.sys.Screen().Note("Your stack is gone.", 4.0);
      this.sys.Wake();
      return;
    }
    ArrayClear(this.m_deck);
    let i = 0;
    while i < 52 {
      ArrayPush(this.m_deck, i);
      i += 1;
    }
    i = 51;
    while i > 0 {
      let k = RandRange(0, i + 1);
      let c = this.m_deck[i];
      this.m_deck[i] = this.m_deck[k];
      this.m_deck[k] = c;
      i -= 1;
    }
    this.m_top = 0;
    this.m_hands += 1;
    ArrayClear(this.m_board);
    ArrayClear(this.m_won);
    i = 0;
    while i < 5 {
      let s = this.m_seats[i];
      // (a regular who is out of chips brings new ones)
      if i > 0 && s.stack < this.m_big * 5 { s.stack = this.m_big * RandRange(40, 80); }
      s.out = false;
      s.bet = 0;
      s.all = 0;
      s.acted = false;
      s.shown = i == 0;
      s.said = "";
      ArrayClear(s.cards);
      i += 1;
    }
    i = 0;
    while i < 10 {
      ArrayPush(this.m_seats[(this.m_button + 1 + i) % 5].cards, this.Take());
      i += 1;
    }
    this.m_button = (this.m_button + 1) % 5;
    let sb = this.Next(this.m_button);
    let bb = this.Next(sb);
    this.Put(this.m_seats[sb], this.m_small);
    this.Put(this.m_seats[bb], this.m_big);
    this.m_seats[sb].said = "small blind";
    this.m_seats[bb].said = "big blind";
    this.m_need = this.m_big;
    this.m_step = this.m_big;
    this.m_phase = 1;
    this.m_turn = this.Next(bb);
    this.m_word = s"Hand \(this.m_hands). \(this.m_seats[this.m_button].name) \(this.m_button == 0 ? "have" : "has") the button.";
    this.Asked(1.4);
  }

  private final func Pot() -> Int32 {
    let p = 0;
    let i = 0;
    while i < 5 {
      p += this.m_seats[i].all;
      i += 1;
    }
    return p;
  }

  private final func In() -> Int32 {
    let n = 0;
    let i = 0;
    while i < 5 {
      if !this.m_seats[i].out { n += 1; }
      i += 1;
    }
    return n;
  }

  /// whose turn it is: V's list, or a regular who thinks for a moment
  private final func Asked(opt more: Float) {
    this.m_at = 0;
    if this.m_turn != 0 {
      this.m_due = this.sys.Now() + 0.9 + RandF() * 0.8 + more;
    } else {
      this.m_due = 0.0;
      this.m_word = this.m_need > this.m_seats[0].bet ? s"\(this.m_need - this.m_seats[0].bet) E$ to call. Your move." : "Your move.";
    }
    this.Draw();
  }

  private final func Onward() {
    if this.In() == 1 {
      this.Finish();
      return;
    }
    // is the round over? everybody who can still bet has, and matches it
    let i = 0;
    let open = false;
    while i < 5 {
      let s = this.m_seats[i];
      if !s.out && s.stack > 0 && (!s.acted || s.bet < this.m_need) { open = true; }
      i += 1;
    }
    if open {
      this.m_turn = this.Next(this.m_turn);
      this.Asked();
      return;
    }
    this.Street();
  }

  /// the next cards on the board; with one or none left who can bet they all come
  private final func Street() {
    let can = 0;
    let i = 0;
    while i < 5 {
      let s = this.m_seats[i];
      s.bet = 0;
      s.acted = false;
      if !s.out && s.stack > 0 { can += 1; }
      if !s.out && NotEquals(s.said, "all in") { s.said = ""; }
      i += 1;
    }
    this.m_need = 0;
    this.m_step = this.m_big;
    let n = ArraySize(this.m_board);
    if n == 5 {
      this.Finish();
      return;
    }
    let k = n == 0 ? 3 : 1;
    this.Take();
    while k > 0 {
      ArrayPush(this.m_board, this.Take());
      k -= 1;
    }
    this.m_word = n == 0 ? "The flop." : (n == 3 ? "The turn." : "The river.");
    GameObject.PlaySoundEvent(this.sys.Player(), n"ui_menu_onpress");
    if can < 2 {
      this.m_turn = -1;
      this.m_due = this.sys.Now() + 1.8;
      this.Draw();
      return;
    }
    this.m_turn = this.Next(this.m_button);
    this.Asked(0.9);
  }

  private final func Act(s: ref<CPSeatHand>, to: Int32) {
    // to: -1 folds; otherwise what his bet is raised to
    s.acted = true;
    if to < 0 {
      s.out = true;
      s.said = "folds";
      return;
    }
    let was = this.m_need;
    let mine = s.bet;
    this.Put(s, to - s.bet);
    if s.bet > was {
      this.m_step = Max(this.m_step, s.bet - was);
      this.m_need = s.bet;
      let i = 0;
      while i < 5 {
        if NotEquals(this.m_seats[i].name, s.name) { this.m_seats[i].acted = false; }
        i += 1;
      }
      s.said = s.stack == 0 ? "all in" : (was == 0 ? s"bets \(s.bet)" : s"raises to \(s.bet)");
    } else {
      s.said = s.stack == 0 && s.bet > mine ? "all in" : (s.bet > mine ? s"calls \(s.bet - mine)" : "checks");
    }
    GameObject.PlaySoundEvent(this.sys.Player(), n"ui_menu_onpress");
  }

  /// a regular's move
  private final func Think(s: ref<CPSeatHand>) {
    let call = Min(s.stack, this.m_need - s.bet);
    let pot = this.Pot();
    let c = this.Chance(s.cards, this.In() - 1) + s.bold * 0.5;
    let fair = 1.0 / Cast<Float>(this.In());
    let dice = RandF();
    let to = -1;
    if call <= 0 {
      to = s.bet;
      if c > fair * 1.55 || dice < 0.06 + s.bold * 0.4 { to = this.m_need + Max(this.m_step, RoundF(Cast<Float>(pot) * RandRangeF(0.45, 0.80))); }
    } else {
      let odds = Cast<Float>(call) / Cast<Float>(pot + call);
      // a big bet is believed
      let fear = MinF(0.10, 0.10 * Cast<Float>(call) / Cast<Float>(Max(1, this.m_big * 14)));
      if c > odds + fear { to = s.bet + call; }
      if (c > fair * 1.9 && dice < 0.75) || (dice < 0.03 + s.bold * 0.2 && call <= this.m_big * 4) { to = this.m_need + Max(this.m_step, RoundF(Cast<Float>(pot) * RandRangeF(0.55, 0.95))); }
    }
    if to > 0 {
      // round sums; nobody keeps a chip or two behind
      if to > this.m_need { to = to / this.m_small * this.m_small; }
      if to - s.bet > s.stack * 4 / 5 && to > this.m_need { to = s.bet + s.stack; }
    }
    this.Act(s, to);
  }

  /// the hand is over: each side pot to the best of those who are in it
  private final func Finish() {
    this.m_phase = 2;
    this.m_turn = -1;
    ArrayClear(this.m_won);
    ArrayResize(this.m_won, 5);
    let left: array<Int32>;
    let i = 0;
    let alone = this.In() == 1;
    while i < 5 {
      ArrayPush(left, this.m_seats[i].all);
      this.m_seats[i].bet = 0;
      if !alone && !this.m_seats[i].out { this.m_seats[i].shown = true; }
      i += 1;
    }
    let scores: array<Int32>;
    i = 0;
    while i < 5 {
      ArrayPush(scores, this.m_seats[i].out ? -1 : (alone ? 1 : CPHoldem.Score(this.With(this.m_seats[i].cards))));
      i += 1;
    }
    let turns = 0;
    while turns < 6 {
      turns += 1;
      let least = 0;
      i = 0;
      while i < 5 {
        if left[i] > 0 && (least == 0 || left[i] < least) { least = left[i]; }
        i += 1;
      }
      if least > 0 {
        let pot = 0;
        let best = -1;
        let many = 0;
        i = 0;
        while i < 5 {
          if left[i] > 0 {
            pot += least;
            if scores[i] == best { many += 1; }
            if scores[i] > best {
              best = scores[i];
              many = 1;
            }
          }
          i += 1;
        }
        let gone = 0;
        i = 0;
        while i < 5 {
          if left[i] > 0 {
            if best >= 0 && scores[i] == best {
              gone += 1;
              this.m_won[i] += pot / many + (gone == 1 ? pot % many : 0);
            }
            left[i] -= least;
          }
          i += 1;
        }
        // (all who put chips in this one have folded: it goes to who is left)
        if best < 0 {
          i = 0;
          while i < 5 {
            if !this.m_seats[i].out && best < 0 {
              this.m_won[i] += pot;
              best = 0;
            }
            i += 1;
          }
        }
      }
    }
    let who = 0;
    i = 0;
    while i < 5 {
      this.m_seats[i].stack += this.m_won[i];
      if this.m_won[i] > this.m_won[who] { who = i; }
      i += 1;
    }
    let hand = alone ? "" : s" with \(CPHoldem.Says(scores[who]))";
    this.m_word = s"\(this.m_seats[who].name) \(who == 0 ? "win" : "wins") \(this.m_won[who]) E$\(hand).";
    if this.m_won[0] > this.m_seats[0].all { GameObject.PlaySoundEvent(this.sys.Player(), n"ui_menu_item_bought"); }
    CPLog("poker", s"hand \(this.m_hands): pot \(this.Pot()), \(this.m_word) V put in \(this.m_seats[0].all), has \(this.m_seats[0].stack)");
    this.m_due = this.sys.Now() + (alone ? 3.0 : 6.0);
    this.Draw();
  }

  // ------------------------------------------------------------------ four times a second
  public final func Tick(now: Float) {
    if !this.m_open || this.m_due <= 0.0 || now < this.m_due {
      return;
    }
    this.m_due = 0.0;
    if this.m_phase == 0 || this.m_phase == 2 {
      this.Deal();
      return;
    }
    if this.m_turn < 0 {
      this.Street();
      return;
    }
    if this.m_turn > 0 {
      this.Think(this.m_seats[this.m_turn]);
      this.Onward();
    }
  }

  // ------------------------------------------------------------------ V's move
  private final func Raise() -> Int32 {
    let s = this.m_seats[0];
    let most = s.bet + s.stack;
    let pot = this.Pot() + Max(0, this.m_need - s.bet);
    let to = this.m_need + this.m_step;
    if this.m_size == 1 { to = this.m_need + Max(this.m_step, pot / 2); }
    if this.m_size == 2 { to = this.m_need + Max(this.m_step, pot); }
    if this.m_size == 3 { to = most; }
    return Min(most, to);
  }

  private final func Mine() -> Bool = this.m_phase == 1 && this.m_turn == 0

  private final func Lines(out rights: array<String>) -> array<String> {
    let lines: array<String>;
    ArrayClear(rights);
    if !this.Mine() {
      return lines;
    }
    let s = this.m_seats[0];
    let call = Min(s.stack, this.m_need - s.bet);
    ArrayPush(lines, call > 0 ? "Call" : "Check");
    ArrayPush(rights, call > 0 ? s"\(call) E$" : "");
    if s.stack > call {
      let names = ["the least", "half the pot", "the pot", "all in"];
      ArrayPush(lines, this.m_need > 0 ? "Raise to" : "Bet");
      ArrayPush(rights, s"<  \(this.Raise()) E$, \(names[this.m_size])  >");
    }
    ArrayPush(lines, "Fold");
    ArrayPush(rights, "");
    return lines;
  }

  public final func Key(k: EInputKey) {
    switch k {
      case EInputKey.IK_C:
      case EInputKey.IK_Backspace:
      case EInputKey.IK_Pad_B_CIRCLE: this.Close(); return;
      case EInputKey.IK_V:
      case EInputKey.IK_Pad_Y_TRIANGLE: this.sys.Felt().NextView(); return;
    }
    if !this.Mine() {
      return;
    }
    let rights: array<String>;
    let can = this.Lines(rights);
    let n = ArraySize(can);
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
      case EInputKey.IK_Pad_DigitRight: this.m_size = (this.m_size + 1) % 4; this.Draw(); break;
      case EInputKey.IK_Left:
      case EInputKey.IK_A:
      case EInputKey.IK_Pad_DigitLeft: this.m_size = (this.m_size + 3) % 4; this.Draw(); break;
      case EInputKey.IK_F:
      case EInputKey.IK_Enter:
      case EInputKey.IK_Pad_A_CROSS:
      case EInputKey.IK_Pad_X_SQUARE: this.Do(n); break;
    }
  }

  private final func Do(n: Int32) {
    let s = this.m_seats[0];
    if this.m_at == 0 {
      this.Act(s, s.bet + Min(s.stack, this.m_need - s.bet));
    } else {
      this.Act(s, this.m_at == n - 1 ? -1 : this.Raise());
    }
    this.m_word = s"You: \(s.said).";
    this.Onward();
  }

  // ------------------------------------------------------------------ on the screen, on the table
  private final func Draw() {
    if !this.m_open {
      return;
    }
    let infos: array<String>;
    let i = 0;
    while i < ArraySize(this.m_seats) {
      let s = this.m_seats[i];
      let mark = i == this.m_turn ? ">  " : "";
      ArrayPush(infos, s"\(mark)\(s.name):   \(s.stack) E$\(Equals(s.said, "") ? "" : "   " + s.said)");
      i += 1;
    }
    let mine = "";
    if this.m_phase > 0 && !this.m_seats[0].out && ArraySize(this.m_seats[0].cards) == 2 {
      mine = s"\(CPTables.Card(this.m_seats[0].cards[0])),  \(CPTables.Card(this.m_seats[0].cards[1]))\(ArraySize(this.m_board) >= 3 ? "   =  " + CPHoldem.Says(CPHoldem.Score(this.With(this.m_seats[0].cards))) : "")";
    }
    ArrayPush(infos, s"Pot \(this.m_phase == 0 ? 0 : this.Pot()) E$      \(mine)");
    let rights: array<String>;
    let lines = this.Lines(rights);
    this.sys.Screen().Side(s"HOLD'EM   \(this.m_small) / \(this.m_big)", this.m_word, infos, lines, rights, ArraySize(lines) > 0 ? this.m_at : -1,
      "W / S  choose     A / D  how much     F  do it     V  view     C  leave (your stack goes with you)");
    this.Lay();
  }

  private final func Lay() {
    let f = this.sys.Felt();
    let p = CPFelts.Holdem();
    let z = p[80];
    f.Begin();
    let bets = 0;
    // the cards go round the table, one each, twice
    let k = 0;
    while k < 2 {
      let i = 0;
      while i < 5 {
        let s = this.m_seats[(this.m_button + 1 + i) % 5];
        if !s.out && ArraySize(s.cards) == 2 {
          let o = s.seat * 9;
          let x = (Cast<Float>(k) - 0.5) * 0.05;
          f.Lay(CPFelt.Key(50, s.seat, k), s.shown ? s.cards[k] : CPModels.Back(), p[o] + CPFelt.RotX(x, 0.0, p[o + 8]), p[o + 1] + CPFelt.RotY(x, 0.0, p[o + 8]), p[79] + Cast<Float>(k + 1) * 0.0004,
            p[o + 8] + (Cast<Float>(k) - 0.5) * 8.0, true, p[76], p[77], p[79] + 0.05, 0.36);
        }
        i += 1;
      }
      k += 1;
    }
    let i = 0;
    while i < 5 {
      let s = this.m_seats[i];
      let o = s.seat * 9;
      f.Chips(51, s.seat, s.stack, p[o + 4], p[o + 5], z, p[o + 4], p[o + 5], z);
      if s.bet > 0 {
        f.Chips(52, s.seat, s.bet, p[o + 2], p[o + 3], z, p[o + 4], p[o + 5], z + 0.04);
        bets += s.bet;
      }
      i += 1;
    }
    if this.m_phase > 0 {
      let o = this.m_seats[this.m_button].seat * 9;
      f.Lay(CPFelt.Key(53, 0, 0), CPModels.Button(), p[o + 6], p[o + 7], z, p[o + 8]);
    }
    i = 0;
    while i < ArraySize(this.m_board) {
      f.Lay(CPFelt.Key(54, 0, i), this.m_board[i], p[63 + i * 2], p[64 + i * 2], p[79], p[73], true, p[76], p[77], p[79] + 0.05, 0.36);
      i += 1;
    }
    if this.m_phase == 1 && this.Pot() > bets { f.Chips(55, 0, this.Pot() - bets, p[74], p[75], z, p[74], p[75], z); }
    f.Done();
    this.sys.Wake();
  }
}
