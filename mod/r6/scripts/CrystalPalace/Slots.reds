// Crystal Palace -- the casino's slot machines: the four games of the multiplayer palace (Machines.reds), one for each look of the
// machines: NEON SEVENS, CRYSTAL FORTUNE, COMBAT ZONE and NIGHT CITY JACKPOT with its growing jackpot. A spin stops every reel at a
// random place of its strip and pays its lines, its scatters, the jackpot; free spins are played at the stake that won them.
module CrystalPalace

public class CPSlots extends IScriptable {
  public let sys: wref<CPSystem>;
  private let m_open: Bool;
  private let m_all: array<ref<CPMachine>>;
  private let m_m: ref<CPMachine>;
  private let m_look: Int32;
  private let m_stake: Int32;
  private let m_stops: array<Int32>;     // where each reel stands
  private let m_left: array<Float>;      // how long each still turns
  private let m_turn: Float;
  private let m_spinning: Bool;
  private let m_isFree: Bool;            // the spin that turns now is a free one
  private let m_free: Int32;             // free spins left, the stake they are played at, what they won
  private let m_freeStake: Int32;
  private let m_freeWon: Int32;
  private let m_won: Int32;              // this sitting: won and staked
  private let m_paid: Int32;
  private let m_spins: Int32;

  public final func Open() -> Bool = this.m_open
  public final func Busy() -> Bool = this.m_open && this.m_spinning

  private final static func Stakes() -> array<Int32> {
    return [10, 20, 50, 100, 200, 500, 1000, 2000];
  }

  public final func Show(look: Int32) {
    while ArraySize(this.m_all) < 4 { ArrayPush(this.m_all, CPMachine.Make(ArraySize(this.m_all))); }
    this.m_look = look;
    this.m_m = this.m_all[look];
    this.m_open = true;
    this.m_spinning = false;
    this.m_won = 0;
    this.m_paid = 0;
    this.m_spins = 0;
    this.m_free = 0;
    ArrayClear(this.m_stops);
    ArrayClear(this.m_left);
    let r = 0;
    while r < this.m_m.reels {
      ArrayPush(this.m_stops, RandRange(0, this.m_m.long[r]));
      ArrayPush(this.m_left, 0.0);
      r += 1;
    }
    this.sys.Root(true);
    this.sys.Screen().Slots(true, this.m_m.name, look, this.m_m.reels);
    this.Draw(this.m_m.tagline);
    CPLog("slots", s"\(this.m_m.name): sat down");
  }

  public final func Close() {
    if !this.m_open {
      return;
    }
    if this.m_spinning { this.Settle(); }
    // free spins left are played out and paid: none is lost
    let guard = 0;
    while this.m_free > 0 && guard < 300 {
      this.m_isFree = true;
      this.m_free -= 1;
      this.Settle();
      guard += 1;
    }
    this.m_open = false;
    this.sys.Screen().Slots(false, "", 0, 0);
    this.sys.Root(false);
    CPLog("slots", s"stood up after \(this.m_spins) spins: \(this.m_paid) E$ in, \(this.m_won) E$ out");
  }

  private final func View() -> array<Int32> {
    let v: array<Int32>;
    let r = 0;
    while r < this.m_m.reels {
      let k = 0;
      while k < 3 {
        ArrayPush(v, this.m_m.At(r, this.m_stops[r] + k));
        k += 1;
      }
      r += 1;
    }
    return v;
  }

  private final func ReelOut(r: Int32) {
    let k = 0;
    while k < 3 {
      let s = this.m_m.At(r, this.m_stops[r] + k);
      this.sys.Screen().Reel(r, k, this.m_m.words[s], this.m_m.kinds[s], s);
      k += 1;
    }
  }

  private final func Draw(word: String) {
    let r = 0;
    while r < this.m_m.reels {
      this.ReelOut(r);
      r += 1;
    }
    let stakes = CPSlots.Stakes();
    let line = s"STAKE  \(stakes[this.m_stake]) E$        YOU HAVE  \(this.sys.Money()) E$";
    if this.m_free > 0 { line = s"FREE SPINS LEFT  \(this.m_free)        AT  \(this.m_freeStake) E$        WON SO FAR  \(this.m_freeWon) E$"; }
    if this.m_m.jackpot { line += s"        JACKPOT  \(this.sys.Jackpot()) E$"; }
    this.sys.Screen().SlotWords(word, line, "F or ENTER   spin          W / S   stake          C or BACKSPACE   leave");
  }

  public final func Key(k: EInputKey) {
    let stakes = CPSlots.Stakes();
    let n = ArraySize(stakes);
    switch k {
      case EInputKey.IK_Up:
      case EInputKey.IK_W:
      case EInputKey.IK_MouseWheelUp:
      case EInputKey.IK_Pad_DigitUp:
        if !this.m_spinning { this.m_stake = Min(this.m_stake + 1, n - 1); this.Draw(""); }
        break;
      case EInputKey.IK_Down:
      case EInputKey.IK_S:
      case EInputKey.IK_MouseWheelDown:
      case EInputKey.IK_Pad_DigitDown:
        if !this.m_spinning { this.m_stake = Max(this.m_stake - 1, 0); this.Draw(""); }
        break;
      case EInputKey.IK_C:
      case EInputKey.IK_Backspace:
      case EInputKey.IK_Pad_B_CIRCLE: this.Close(); break;
      case EInputKey.IK_F:
      case EInputKey.IK_Enter:
      case EInputKey.IK_Pad_A_CROSS:
      case EInputKey.IK_Pad_X_SQUARE:
        if !this.m_spinning { this.Spin(); }
        break;
    }
  }

  private final func Spin() {
    let stakes = CPSlots.Stakes();
    let stake = stakes[this.m_stake];
    if this.m_free > 0 {
      this.m_isFree = true;
      this.m_free -= 1;
    } else {
      this.m_isFree = false;
      if this.sys.Money() < stake {
        this.Draw("Not enough eddies.");
        return;
      }
      this.sys.Pay(stake);
      this.m_paid += stake;
      if this.m_m.jackpot { this.sys.FeedJackpot(stake); }
    }
    this.m_spins += 1;
    this.m_spinning = true;
    let r = 0;
    while r < this.m_m.reels {
      this.m_left[r] = 0.8 + (this.m_m.reels == 3 ? 0.5 : 0.35) * Cast<Float>(r);
      r += 1;
    }
    this.m_turn = 0.0;
    GameObject.PlaySoundEvent(this.sys.Player(), n"ui_menu_onpress");
    this.Draw("");
    this.sys.Wake();
  }

  /// a frame while the reels turn
  public final func Step(dt: Float) {
    if !this.m_open || !this.m_spinning {
      return;
    }
    this.m_turn += dt;
    let step = this.m_turn >= 0.055;
    if step { this.m_turn = 0.0; }
    let going = false;
    let r = 0;
    while r < this.m_m.reels {
      if this.m_left[r] > 0.0 {
        this.m_left[r] -= dt;
        going = true;
        if this.m_left[r] <= 0.0 {
          this.m_stops[r] = RandRange(0, this.m_m.long[r]);
          this.ReelOut(r);
          GameObject.PlaySoundEvent(this.sys.Player(), n"ui_menu_onpress");
        } else {
          if step {
            this.m_stops[r] = (this.m_stops[r] + this.m_m.long[r] - 1) % this.m_m.long[r];
            this.ReelOut(r);
          }
        }
      }
      r += 1;
    }
    if !going { this.Settle(); }
  }

  /// the reels stand: what they pay
  private final func Settle() {
    let m = this.m_m;
    let r = 0;
    while r < m.reels {
      if this.m_left[r] > 0.0 || !this.m_spinning {
        this.m_left[r] = 0.0;
        this.m_stops[r] = RandRange(0, m.long[r]);
      }
      r += 1;
    }
    this.m_spinning = false;
    let stakes = CPSlots.Stakes();
    let stake = this.m_isFree ? this.m_freeStake : stakes[this.m_stake];
    let got = m.Reckon(this.View());
    let win = (got[0] * stake / m.lines + m.scatterPays[got[1]] * stake) * (this.m_isFree ? m.times : 1);
    let word = "";
    if m.jackpot && got[2] == 1 {
      let pot = this.sys.TakeJackpot();
      win += pot;
      word = s"JACKPOT!  \(pot) E$";
      CPLog("slots", s"JACKPOT: \(pot) E$");
    }
    if win > 0 {
      GameInstance.GetTransactionSystem(this.sys.Game()).GiveItem(this.sys.Player(), MarketSystem.Money(), win);
      this.m_won += win;
      GameObject.PlaySoundEvent(this.sys.Player(), n"ui_menu_item_bought");
      if Equals(word, "") { word = s"YOU WIN  \(win) E$"; }
    }
    if this.m_isFree {
      this.m_freeWon += win;
      if this.m_free == 0 { word = s"FREE SPINS OVER  -  \(this.m_freeWon) E$ won"; }
    }
    let more = m.scatterFree[got[1]];
    if more > 0 {
      if this.m_free == 0 && !this.m_isFree {
        this.m_freeStake = stake;
        this.m_freeWon = 0;
      }
      this.m_free += more;
      word = s"\(got[1]) SCATTERS  -  \(more) FREE SPINS, every win times \(m.times)";
    }
    CPLog("slots", s"\(m.name), \(this.m_isFree ? "free spin" : "spin") \(this.m_spins): lines \(got[0]), scatters \(got[1]), stake \(stake), win \(win)");
    this.Draw(Equals(word, "") ? "Nothing this time." : word);
  }
}
