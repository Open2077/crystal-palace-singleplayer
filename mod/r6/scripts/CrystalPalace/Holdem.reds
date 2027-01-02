// Crystal Palace -- the poker room: no-limit hold'em at the palace's 52 poker tables, against four of the house's regulars. The blinds
// are the table's; your stack comes out of your eddies and goes back when you get up. The cards, the stacks and the bets lie on the
// table itself (Felt.reds); FOLD, CALL, RAISE, ALL IN are plates on its rim, the wheel says how much (Palm.reds). The regulars play what they hold: each looks at how often his two cards would win from here (tried out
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

public class CPHoldem extends CPSeated {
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
  private let m_raise: Int32;           // what V's raise goes to
  private let m_most: Int32;            // how much one may sit down with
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
    if this.m_open {
      return;
    }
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
    this.m_most = this.m_big * 60;
    this.m_hands = 0;
    this.sys.Felt().Sit(k, v);
    ArrayClear(this.m_seats);
    ArrayClear(this.m_board);
    ArrayClear(this.m_won);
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
    this.m_turn = -1;
    this.sys.Palm().Sit(this);
    this.Tell(s"Blinds \(CPPalm.E(this.m_small)) and \(CPPalm.E(this.m_big)). Your stack: \(CPPalm.E(buy)) E$.");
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
    this.sys.Palm().Rise();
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
    this.Tell(s"Hand \(this.m_hands). \(this.m_seats[this.m_button].name) \(this.m_button == 0 ? "have" : "has") the button.");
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
    if this.m_turn != 0 {
      this.m_due = this.sys.Now() + 0.9 + RandF() * 0.8 + more;
    } else {
      let s = this.m_seats[0];
      this.m_due = 0.0;
      this.m_raise = Min(s.bet + s.stack, this.m_need + this.m_step);
      this.Tell(this.m_need > s.bet ? s"\(CPPalm.E(Min(s.stack, this.m_need - s.bet))) to call. Your move." : "Your move.");
      this.sys.Palm().Sound(1);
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
    this.Tell(n == 0 ? "The flop." : (n == 3 ? "The turn." : "The river."));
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
    let mine = this.m_won[0] > this.m_seats[0].all;
    this.Tell(s"\(this.m_seats[who].name) \(who == 0 ? "win" : "wins") \(CPPalm.E(this.m_won[who])) E$\(hand).", mine ? 1 : 0);
    if mine { this.sys.Palm().Sound(2); }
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

  private final func Tell(text: String, opt style: Int32) {
    this.m_word = text;
    this.sys.Palm().Say(text, style);
  }

  // ------------------------------------------------------------------ V's move: the plates (1 fold, 2 check or call, 3 bet or raise, 4 all in, 5 more chips)
  private final func Mine() -> Bool = this.m_phase == 1 && this.m_turn == 0

  /// so much can be put on the table between two hands
  private final func More() -> Int32 {
    return Min(this.m_most - this.m_seats[0].stack, this.sys.Money());
  }

  public func Moves() -> array<Int32> {
    let w: array<Int32>;
    if ArraySize(this.m_seats) == 0 {
      return w;
    }
    let s = this.m_seats[0];
    if this.Mine() {
      let call = this.m_need > s.bet;
      return [112, call ? 214 : 213, s.stack > this.m_need - s.bet ? (this.m_need > 0 ? 316 : 315) : -1, 417];
    }
    if this.m_phase != 1 && this.More() >= this.m_big && s.stack < this.m_most / 2 { return [518]; }
    return w;
  }

  public func Press(act: Int32) -> Void {
    let s = this.m_seats[0];
    if act == 5 {
      let e = this.More();
      if this.m_phase != 1 && e > 0 {
        this.sys.Pay(e);
        this.m_bought += e;
        s.stack += e;
        this.Tell(s"\(CPPalm.E(e)) E$ more on the table.");
        this.Draw();
      }
      return;
    }
    if !this.Mine() {
      return;
    }
    switch act {
      case 1: this.Act(s, -1); break;
      case 2: this.Act(s, s.bet + Min(s.stack, Max(0, this.m_need - s.bet))); break;
      case 3: this.Act(s, this.m_raise); break;
      case 4: this.Act(s, s.bet + s.stack); break;
    }
    this.Onward();
  }

  public func Wheel(up: Int32) -> Bool {
    if this.Mine() {
      let s = this.m_seats[0];
      let most = s.bet + s.stack;
      this.m_raise = Clamp(this.m_raise + up * this.m_big, Min(most, this.m_need + this.m_step), most);
      this.sys.Palm().Sound(1);
    }
    return true;
  }

  public func Hot(k: EInputKey) -> Bool {
    let act = 0;
    switch k {
      case EInputKey.IK_O: act = 1; break;
      case EInputKey.IK_K: act = 2; break;
      case EInputKey.IK_R: act = 3; break;
      case EInputKey.IK_A: act = 4; break;
      case EInputKey.IK_T: act = 5; break;
    }
    return act > 0 && this.sys.Palm().PressAct(act);
  }

  public func Help() -> String {
    return "Press a plate to play     Wheel: how much you raise     V: the view";
  }

  public func Quit() -> Void {
    if this.m_phase == 1 && !this.m_seats[0].out && this.m_seats[0].all > 0 && !this.sys.Palm().Sure(2, "Once more to stand up: your hand is folded.") {
      return;
    }
    this.Close();
  }

  // ------------------------------------------------------------------ the numbers by the chips and the cards
  public func Words() -> Void {
    let p = this.sys.Palm();
    if ArraySize(this.m_seats) < 5 {
      return;
    }
    let a = CPFelts.Holdem();
    let z = a[80];
    let bets = 0;
    let i = 0;
    while this.m_phase == 2 && i < 5 {
      // what somebody has won, over his name (V's over V's cards); what he won it with is in the dealer's words
      let o = this.m_seats[i].seat * 9;
      let out = i == 0 ? 1.0 : 1.16;
      if i < ArraySize(this.m_won) && this.m_won[i] > 0 { p.Word(a[o] * out, a[o + 1] * out, z + (i == 0 ? 0.08 : 0.115), "+" + CPPalm.E(this.m_won[i]), 2, 1, true); }
      i += 1;
    }
    i = 0;
    while i < 5 {
      let s = this.m_seats[i];
      let o = s.seat * 9;
      let won = i < ArraySize(this.m_won) && this.m_won[i] > 0;
      bets += s.bet;
      p.Word(a[o + 4], a[o + 5], z + 0.035, CPPalm.E(s.stack), i == 0 ? 2 : 1);
      if s.bet > 0 { p.Word(a[o + 2], a[o + 3], z + 0.045, CPPalm.E(s.bet), 0); }
      if i > 0 { p.Word(a[o] * 1.16, a[o + 1] * 1.16, z + 0.01, s"\(s.name)\(Equals(s.said, "") ? "" : ", " + s.said)", i == this.m_turn ? 2 : 1); }
      if this.m_phase == 2 && !won && i > 0 && s.shown && ArraySize(this.m_board) == 5 { p.Word(a[o] * 1.16, a[o + 1] * 1.16, z + 0.085, CPHoldem.Says(CPHoldem.Score(this.With(s.cards))), 0); }
      i += 1;
    }
    if this.m_phase == 1 && this.Pot() > bets { p.Word(a[74], a[75], z + 0.045, s"Pot \(CPPalm.E(this.Pot() - bets))", 2); }
    // what V holds, as the board stands (what V has won stands there then; the dealer says with what)
    let me = this.m_seats[0];
    let won = this.m_phase == 2 && ArraySize(this.m_won) > 0 && this.m_won[0] > 0;
    if this.m_phase > 0 && !me.out && ArraySize(me.cards) == 2 && !won {
      let o = me.seat * 9;
      let says = "";
      if ArraySize(this.m_board) >= 3 {
        says = CPHoldem.Says(CPHoldem.Score(this.With(me.cards)));
      } else {
        if me.cards[0] % 13 == me.cards[1] % 13 { says = "a pair"; }
      }
      p.Word(a[o] + CPFelt.RotX(0.0, 0.075, a[o + 8]), a[o + 1] + CPFelt.RotY(0.0, 0.075, a[o + 8]), a[79] + 0.01, says, 0);
    }
    if this.Mine() {
      let call = Min(me.stack, this.m_need - me.bet);
      if call > 0 { p.Over(1, CPPalm.E(call), 0); }
      p.Over(2, CPPalm.E(this.m_raise), 2);
      p.Over(3, CPPalm.E(me.stack), 0);
    }
  }

  // ------------------------------------------------------------------ on the table
  private final func Draw() {
    if this.m_open {
      this.Lay();
      this.sys.Palm().Dirty();
    }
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
