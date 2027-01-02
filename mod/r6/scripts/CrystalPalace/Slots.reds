// Crystal Palace -- the casino's slot machines: the four games of the multiplayer palace (Machines.reds), one for each look of the
// machines: NEON SEVENS, CRYSTAL FORTUNE, COMBAT ZONE and NIGHT CITY JACKPOT with its growing jackpot. Sit down at one and its glass
// becomes a cabinet with real reels behind a window: every symbol is a curved piece of a drum half a metre in radius, turned about the
// drum's axis. A spin stops every reel at a random place of its strip (drawn as the plate is pressed) and pays its lines, its scatters,
// the jackpot; the pieces that won get a gold frame; free spins are played at the stake that won them. The plates lie on the ledge under
// the window (- + AUTO SPIN, Palm.reds), the strip over it says the stake, the win and your eddies, the glass under it what every
// symbol pays (V, or P).
module CrystalPalace

public class CPSlots extends CPSeated {
  public let sys: wref<CPSystem>;
  private let m_open: Bool;
  private let m_all: array<ref<CPMachine>>;
  private let m_m: ref<CPMachine>;
  private let m_look: Int32;
  private let m_stake: Int32;
  private let m_stops: array<Int32>;     // where each reel stands
  private let m_isFree: Bool;            // the spin that turns now is a free one
  private let m_free: Int32;             // free spins left, the stake they are played at, what they won, how many were played
  private let m_freeStake: Int32;
  private let m_freeWon: Int32;
  private let m_freeDone: Int32;
  private let m_won: Int32;              // this sitting: won and staked
  private let m_paid: Int32;
  private let m_spins: Int32;
  // the pieces of the drums
  private let m_drums: array<Float>;     // Rims.reds: Drums
  private let m_pieces: array<ref<CPItem>>;
  private let m_at: array<Int32>;        // reel * symbols + symbol: its first piece, how many there are
  private let m_many: array<Int32>;
  private let m_todo: array<Int32>;      // pieces still to be made: reel * 100 + symbol
  private let m_frames: array<ref<CPItem>>;
  // a spin
  private let m_turning: Bool;
  private let m_t: Float;
  private let m_from: array<Int32>;
  private let m_long: array<Float>;      // each reel's seconds, and how many pieces go by
  private let m_rows: array<Int32>;
  private let m_still: array<Int32>;     // 0 turns, 1 has struck its stop, 2 stands
  // after it
  private let m_cells: array<Int32>;
  private let m_lit: Bool;
  private let m_last: Int32;             // what the last spin won, when it stood
  private let m_lastAt: Float;
  private let m_due: Float;              // the next spin by itself
  private let m_auto: Int32;             // so many more

  public final func Open() -> Bool = this.m_open
  public final func Busy() -> Bool = this.m_open

  private final static func Stakes() -> array<Int32> = [10, 20, 50, 100, 200, 500, 1000, 2000]

  private final func Stake() -> Int32 {
    let s = CPSlots.Stakes();
    return s[this.m_stake];
  }

  /// V sits down at a machine: its look, V's stool, the way the machine faces
  public final func Show(look: Int32, stool: Vector4, yaw: Float) {
    if this.m_open {
      return;
    }
    while ArraySize(this.m_all) < 4 { ArrayPush(this.m_all, CPMachine.Make(ArraySize(this.m_all))); }
    this.m_look = look;
    this.m_m = this.m_all[look];
    this.m_open = true;
    this.m_turning = false;
    this.m_won = 0;
    this.m_paid = 0;
    this.m_spins = 0;
    this.m_free = 0;
    this.m_auto = 0;
    this.m_last = 0;
    this.m_due = 0.0;
    ArrayClear(this.m_stops);
    ArrayClear(this.m_cells);
    ArrayClear(this.m_frames);
    let r = 0;
    while r < this.m_m.reels {
      ArrayPush(this.m_stops, RandRange(0, this.m_m.long[r]));
      r += 1;
    }
    this.sys.Root(true);
    this.sys.Felt().SitAt(stool, yaw);
    this.sys.Palm().Sit(this);
    this.sys.Felt().Own(CPModels.Reels(look), 0.0, 0.0, 0.0, 0.0, 0.0);
    this.Fill();
    this.sys.Palm().Say(s"\(this.m_m.name)   \(this.m_m.tagline)", 0);
    this.sys.Wake();
    CPLog("slots", s"\(this.m_m.name): sat down; \(ArraySize(this.m_todo)) pieces of \(this.m_m.reels) drums to come");
  }

  public final func Close() {
    if !this.m_open {
      return;
    }
    if this.m_turning { this.Settle(); }
    // free spins left are played out and paid: none is lost
    let guard = 0;
    while this.m_free > 0 && guard < 300 {
      this.m_isFree = true;
      this.m_free -= 1;
      this.Draw();
      this.Settle();
      guard += 1;
    }
    this.m_open = false;
    this.m_auto = 0;
    ArrayClear(this.m_pieces);
    ArrayClear(this.m_frames);
    ArrayClear(this.m_todo);
    this.sys.Palm().Rise();
    this.sys.Felt().Rise();
    this.sys.Root(false);
    CPLog("slots", s"stood up after \(this.m_spins) spins: \(this.m_paid) E$ in, \(this.m_won) E$ out");
  }

  // ------------------------------------------------------------------ the drums
  /// how many pieces of each symbol a window can hold at once: five stand between its covers
  private final func Fill() {
    let m = this.m_m;
    let n = ArraySize(m.kinds);
    this.m_drums = CPRims.Drums();
    ArrayClear(this.m_pieces);
    ArrayClear(this.m_at);
    ArrayClear(this.m_many);
    ArrayClear(this.m_todo);
    let r = 0;
    while r < m.reels {
      let s = 0;
      while s < n {
        let most = 0;
        let i = 0;
        while i < m.long[r] {
          let here = 0;
          let k = 0;
          while k < 5 {
            if m.At(r, i + k) == s { here += 1; }
            k += 1;
          }
          most = Max(most, here);
          i += 1;
        }
        ArrayPush(this.m_at, ArraySize(this.m_todo));
        ArrayPush(this.m_many, most);
        while most > 0 {
          ArrayPush(this.m_todo, r * 100 + s);
          most -= 1;
        }
        s += 1;
      }
      r += 1;
    }
  }

  private final func X(r: Int32) -> Float = this.m_drums[(this.m_m.reels == 3 ? 11 : 16) + r]

  /// a few pieces a frame: they wait inside the machine's plinth
  private final func Make() {
    let n = 0;
    while n < 6 && ArraySize(this.m_pieces) < ArraySize(this.m_todo) {
      let t = this.m_todo[ArraySize(this.m_pieces)];
      ArrayPush(this.m_pieces, this.sys.Felt().Own(CPModels.Symbol(this.m_m.icons[t % 100]), this.X(t / 100), -0.65, 0.14, 0.0, 0.0));
      n += 1;
    }
  }

  private final func Made() -> Bool = ArraySize(this.m_pieces) == ArraySize(this.m_todo)

  /// the symbol that stands j rows under the top of reel r's window (a spin: the strip as it goes by -- what stood there, then what leads
  /// to the stop; they meet at full speed)
  private final func Sym(r: Int32, j: Int32) -> Int32 {
    let n = this.m_m.long[r];
    if this.m_turning && j >= this.m_rows[r] - 1 { return this.m_m.At(r, this.m_from[r] + j - this.m_rows[r] + 2 * n); }
    return this.m_m.At(r, this.m_stops[r] + j + 2 * n);
  }

  /// reel r with its strip moved by q rows: the pieces in the window turned into place, the others away
  private final func Reel(r: Int32, q: Float) {
    let f = this.sys.Felt();
    let n = ArraySize(this.m_m.kinds);
    let used: array<Int32>;
    ArrayResize(used, n);
    let x = this.X(r);
    let j = CeilF(q - 1.14);
    let to = FloorF(q + 3.14);
    while j <= to {
      let s = this.Sym(r, j);
      let k = r * n + s;
      if used[s] < this.m_many[k] {
        f.Put(this.m_pieces[this.m_at[k] + used[s]], x, this.m_drums[0], this.m_drums[1], 0.0, (1.0 - (Cast<Float>(j) - q)) * this.m_drums[2]);
        used[s] += 1;
      }
      j += 1;
    }
    let s = 0;
    while s < n {
      let k = r * n + s;
      let i = used[s];
      while i < this.m_many[k] {
        f.Put(this.m_pieces[this.m_at[k] + i], x, -0.65, 0.14, 0.0, 0.0);
        i += 1;
      }
      s += 1;
    }
  }

  /// how far a reel has come, 0 to 1, a part u into its time: it gathers speed for a tenth of it, slows for the last quarter
  public final static func Way(u: Float) -> Float {
    let a = 0.10;
    let b = 0.72;
    let v = 1.0 / (a * 0.5 + (b - a) + (1.0 - b) * 0.5);
    if u <= 0.0 { return 0.0; }
    if u >= 1.0 { return 1.0; }
    if u < a { return v * u * u / (2.0 * a); }
    if u < b { return v * (a * 0.5 + u - a); }
    let s = (u - b) / (1.0 - b);
    return v * (a * 0.5 + b - a + (1.0 - b) * (s - s * s * 0.5));
  }

  // ------------------------------------------------------------------ a spin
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

  /// where the reels will stop
  private final func Draw() {
    let r = 0;
    while r < this.m_m.reels {
      this.m_stops[r] = RandRange(0, this.m_m.long[r]);
      r += 1;
    }
  }

  private final func Spin() {
    if this.m_turning || !this.Made() {
      return;
    }
    let p = this.sys.Palm();
    this.m_due = 0.0;
    if this.m_free > 0 {
      this.m_isFree = true;
      this.m_free -= 1;
      this.m_freeDone += 1;
    } else {
      this.m_isFree = false;
      if this.sys.Money() < this.Stake() {
        this.m_auto = 0;
        p.Say("Not enough eddies for this stake.", 2, 4.0);
        p.Dirty();
        return;
      }
      this.sys.Pay(this.Stake());
      this.m_paid += this.Stake();
      if this.m_m.jackpot { this.sys.FeedJackpot(this.Stake()); }
    }
    this.Dark();
    p.Say("");
    this.m_spins += 1;
    this.m_from = this.m_stops;
    this.Draw();
    // (a win of free spins or the jackpot takes its time)
    let all = this.m_m.Reckon(this.View());
    let seconds = this.m_m.scatterFree[all[1]] > 0 || this.m_m.jackpot && all[2] == 1 ? 4.2 : 2.4;
    ArrayClear(this.m_long);
    ArrayClear(this.m_rows);
    ArrayClear(this.m_still);
    let r = 0;
    while r < this.m_m.reels {
      let t = seconds * (0.42 + 0.48 * Cast<Float>(r) / Cast<Float>(this.m_m.reels - 1)) - 0.12;
      ArrayPush(this.m_long, t);
      ArrayPush(this.m_rows, FloorF(t * 15.0 + 0.5));
      ArrayPush(this.m_still, 0);
      r += 1;
    }
    this.m_t = 0.0;
    this.m_turning = true;
    p.Dirty();
    this.sys.Wake();
  }

  private final func Turn(dt: Float) {
    this.m_t += dt;
    let going = false;
    let r = 0;
    while r < this.m_m.reels {
      if this.m_still[r] < 2 {
        let t = this.m_t;
        let long = this.m_long[r];
        if t < long {
          this.Reel(r, Cast<Float>(this.m_rows[r]) * (1.0 - CPSlots.Way(t / long)));
          going = true;
        } else {
          if this.m_still[r] == 0 {
            this.m_still[r] = 1;
            this.sys.Palm().Sound(0);
          }
          if t < long + 0.17 {
            // it strikes its stop and comes back a hair
            this.Reel(r, -0.10 * SinF(3.14159265 * (t - long) / 0.17));
            going = true;
          } else {
            this.m_still[r] = 2;
            this.Reel(r, 0.0);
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
    let now = this.sys.Now();
    let p = this.sys.Palm();
    this.m_turning = false;
    let r = 0;
    while r < m.reels && this.Made() {
      this.Reel(r, 0.0);
      r += 1;
    }
    let stake = this.m_isFree ? this.m_freeStake : this.Stake();
    let view = this.View();
    let got = m.Reckon(view);
    let win = (got[0] * stake / m.lines + m.scatterPays[got[1]] * stake) * (this.m_isFree ? m.times : 1);
    let big = win >= stake * 20;
    let pot = 0;
    if m.jackpot && got[2] == 1 {
      pot = this.sys.TakeJackpot();
      win += pot;
      CPLog("slots", s"JACKPOT: \(pot) E$");
    }
    if win > 0 {
      GameInstance.GetTransactionSystem(this.sys.Game()).GiveItem(this.sys.Player(), MarketSystem.Money(), win);
      this.m_won += win;
    }
    if this.m_isFree { this.m_freeWon += win; }
    let more = m.scatterFree[got[1]];
    if more > 0 {
      if this.m_free == 0 && !this.m_isFree {
        this.m_freeStake = stake;
        this.m_freeWon = 0;
        this.m_freeDone = 0;
      }
      this.m_free += more;
    }
    this.m_last = win;
    this.m_lastAt = now;
    this.m_cells = m.Won(view);
    this.m_lit = false;
    if pot > 0 {
      p.Say(s"JACKPOT!  \(CPPalm.E(pot)) E$", 1, 9.0);
    } else {
      if more > 0 {
        p.Say(s"\(more) free spins, every win times \(m.times).", 1, 5.0);
      } else {
        if this.m_isFree && this.m_free == 0 {
          p.Say(s"The free spins are over: \(CPPalm.E(this.m_freeWon)) E$ in \(this.m_freeDone) spins.", 1, 6.0);
        } else {
          if big { p.Say(s"\(CPPalm.E(win)) E$!", 1, 4.0); }
        }
      }
    }
    if win > 0 || more > 0 { p.Sound(2); }
    // what comes by itself: the free spins; AUTO's, until something big
    if this.m_free > 0 {
      this.m_due = now + (more > 0 ? 2.2 : 0.9);
    } else {
      if this.m_auto > 0 {
        this.m_auto = big || pot > 0 ? 0 : this.m_auto - 1;
        if this.m_auto > 0 { this.m_due = now + (win > 0 ? 1.2 : 0.45); }
      }
    }
    CPLog("slots", s"\(m.name), \(this.m_isFree ? "free spin" : "spin") \(this.m_spins): lines \(got[0]), scatters \(got[1]), stake \(stake), win \(win)");
    p.Dirty();
  }

  /// the gold frames away
  private final func Dark() {
    let i = 0;
    while i < ArraySize(this.m_frames) {
      this.sys.Felt().Put(this.m_frames[i], 0.0, -0.65, 0.14, 0.0, 0.0);
      i += 1;
    }
    ArrayClear(this.m_cells);
    this.m_last = 0;
    this.m_lit = false;
  }

  /// they blink round what won
  private final func Blink(now: Float) {
    let t = now - this.m_lastAt;
    let on = t - 0.62 * Cast<Float>(FloorF(t / 0.62)) < 0.43;
    if ArraySize(this.m_cells) == 0 || Equals(on, this.m_lit) {
      return;
    }
    this.m_lit = on;
    let f = this.sys.Felt();
    while ArraySize(this.m_frames) < ArraySize(this.m_cells) { ArrayPush(this.m_frames, f.Own(CPModels.ReelWin(), 0.0, -0.65, 0.14, 0.0, 0.0)); }
    let i = 0;
    while i < ArraySize(this.m_cells) {
      let c = this.m_cells[i];
      if on {
        f.Put(this.m_frames[i], this.X(c / 3), this.m_drums[0], this.m_drums[1], 0.0, Cast<Float>(1 - c % 3) * this.m_drums[2]);
      } else {
        f.Put(this.m_frames[i], 0.0, -0.65, 0.14, 0.0, 0.0);
      }
      i += 1;
    }
  }

  // ------------------------------------------------------------------ V's hand: 1 less, 2 more, 3 auto, 4 spin
  public func Moves() -> array<Int32> = [122, 223, 324, 409]

  public func Press(act: Int32) -> Void {
    if act < 3 {
      if !this.m_turning && this.m_free == 0 {
        let all = CPSlots.Stakes();
        this.m_stake = Clamp(this.m_stake + (act == 2 ? 1 : -1), 0, ArraySize(all) - 1);
        this.Dark();
      }
      return;
    }
    if act == 3 {
      this.m_auto = this.m_auto > 0 ? 0 : 50;
      CPLog("slots", s"auto-spin \(this.m_auto > 0 ? "on (50)" : "off")");
      if this.m_auto == 0 {
        if this.m_free == 0 { this.m_due = 0.0; }
        return;
      }
    }
    this.Spin();
  }

  public func Wheel(up: Int32) -> Bool {
    this.Press(up > 0 ? 2 : 1);
    return true;
  }

  public func Hot(k: EInputKey) -> Bool {
    switch k {
      case EInputKey.IK_Space: return this.sys.Palm().PressAct(4);
      case EInputKey.IK_A: return this.sys.Palm().PressAct(3);
      case EInputKey.IK_Up:
      case EInputKey.IK_W:
      case EInputKey.IK_Pad_DigitUp: return this.sys.Palm().PressAct(2);
      case EInputKey.IK_Down:
      case EInputKey.IK_S:
      case EInputKey.IK_Pad_DigitDown: return this.sys.Palm().PressAct(1);
      case EInputKey.IK_P: this.sys.Felt().View(1); return true;
    }
    return false;
  }

  public func Help() -> String {
    return "Press SPIN     + and -: the stake     V: what every symbol pays";
  }

  public func Quit() -> Void {
    this.Close();
  }

  /// on the strip over the ledge: the stake, the win (it counts up), your eddies
  public func Words() -> Void {
    let p = this.sys.Palm();
    let y = this.m_drums[3] + 0.004;
    let z = this.m_drums[4];
    let high = this.m_drums[5] * 0.66;
    let t = this.sys.Felt().Place();
    let a = this.sys.Screen().Seen(CPFelt.Out(t, 0.0, y, z - high * 0.5));
    let b = this.sys.Screen().Seen(CPFelt.Out(t, 0.0, y, z + high * 0.5));
    if a.Z <= 0.0 || b.Z <= 0.0 {
      return;
    }
    let size = Max(12, RoundF(AbsF(a.Y - b.Y)));
    let free = this.m_free > 0 || this.m_turning && this.m_isFree;
    p.Word(0.42, y, z, s"STAKE  \(CPPalm.E(free ? this.m_freeStake : this.Stake()))", 5, size);
    p.Word(-0.42, y, z, s"EDDIES  \(CPPalm.E(this.sys.Money()))", 5, size);
    if this.m_last > 0 {
      let u = MinF(1.0, this.sys.Now() - this.m_lastAt);
      let left = (1.0 - u) * (1.0 - u) * (1.0 - u);
      p.Word(0.0, y, z, s"WIN  \(CPPalm.E(RoundF(Cast<Float>(this.m_last) * (1.0 - left))))", 5, size);
    } else {
      if free {
        p.Word(0.0, y, z, s"FREE SPINS  \(this.m_free)   x\(this.m_m.times)", 5, size);
      } else {
        if this.m_m.jackpot { p.Word(0.0, y, z, s"JACKPOT  \(CPPalm.E(this.sys.Jackpot()))", 5, size); }
      }
    }
    if this.m_auto > 0 { p.Word(0.0105, 0.06, 1.385, IntToString(this.m_auto), 2); }
  }

  // ------------------------------------------------------------------ a frame
  public final func Step(dt: Float) {
    if !this.m_open {
      return;
    }
    if !this.Made() {
      this.Make();
      if this.Made() {
        let r = 0;
        while r < this.m_m.reels {
          this.Reel(r, 0.0);
          r += 1;
        }
      }
      return;
    }
    if this.m_turning {
      this.Turn(dt);
      return;
    }
    let now = this.sys.Now();
    this.Blink(now);
    if this.m_last > 0 && now - this.m_lastAt < 1.1 { this.sys.Palm().Dirty(); }
    if this.m_due > 0.0 && now >= this.m_due {
      this.m_due = 0.0;
      if this.m_free > 0 || this.m_auto > 0 { this.Spin(); }
    }
  }
}
