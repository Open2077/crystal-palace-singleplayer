// Crystal Palace -- the slot machines' games: the four of the multiplayer palace, one for each look of the machines -- the same reels,
// lines and pays. Written by tools/machines.py from its rules.
module CrystalPalace

public class CPMachine extends IScriptable {
  public let name: String;
  public let tagline: String;
  public let reels: Int32;
  public let lines: Int32;
  public let rows: array<Int32>;       // each line's row on each reel (0 the top one)
  public let strip: array<Int32>;      // the reels' strips one after another, where each begins, how long it is
  public let first: array<Int32>;
  public let long: array<Int32>;
  public let words: array<String>;     // the symbols: their names, what they are (0 plain, 1 stands for all, 2 scatter, 3 jackpot, 4 blank)
  public let kinds: array<Int32>;
  public let icons: array<Int32>;      // the symbols' pieces of the drum (CPModels.Symbol)
  public let pays: array<Int32>;       // symbol * 6 + how many of it from the left: times the line's stake
  public let scatterPays: array<Int32>;  // so many scatters in view: times the whole stake, and free spins
  public let scatterFree: array<Int32>;
  public let times: Int32;             // what every win in a free spin is multiplied by
  public let jackpot: Bool;

  /// (each game in a function of its own, without a branch in it: a branch over more than 32 KB of code cannot be compiled)
  public final static func Make(look: Int32) -> ref<CPMachine> {
    let m = new CPMachine();
    switch look {
      case 0: CPMachine.Make0(m); break;
      case 1: CPMachine.Make1(m); break;
      case 2: CPMachine.Make2(m); break;
      case 3: CPMachine.Make3(m); break;
    }
    return m;
  }

  private final static func Make0(m: ref<CPMachine>) {
    m.name = "NEON SEVENS";
    m.tagline = "Three reels, five lines - the classic";
    m.reels = 3;
    m.lines = 5;
    m.rows = [1, 1, 1, 0, 0, 0, 2, 2, 2, 0, 1, 2, 2, 1, 0];
    m.strip = [4, 5, 6, 3, 2, 1, 4, 5, 6, 3, 4, 5, 0, 6, 2, 4, 5, 3, 6, 1, 4, 5, 2, 3, 6, 4, 5, 4, 5, 6, 3, 2, 1, 4, 5, 6, 3, 4, 5, 0, 6, 2, 4, 5, 3, 6, 1, 4, 5, 2, 3, 6, 4, 5, 4, 6, 5, 3, 2, 1, 4, 6, 5, 3, 4, 6, 0, 5, 2, 4, 6, 3, 5, 1, 4, 6, 2, 3, 5, 4, 6];
    m.first = [0, 27, 54];
    m.long = [27, 27, 27];
    m.words = ["CRYSTAL", "7", "3 BAR", "2 BAR", "BAR", "CHERRY", "-"];
    m.kinds = [1, 0, 0, 0, 0, 0, 4];
    m.icons = [0, 1, 2, 3, 4, 5, 6];
    m.pays = [0, 0, 0, 250, 0, 0, 0, 0, 0, 100, 0, 0, 0, 0, 0, 50, 0, 0, 0, 0, 0, 25, 0, 0, 0, 0, 0, 12, 0, 0, 0, 0, 2, 12, 0, 0, 0, 0, 0, 0, 0, 0];
    m.scatterPays = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
    m.scatterFree = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
    m.times = 1;
    m.jackpot = false;
  }

  private final static func Make1(m: ref<CPMachine>) {
    m.name = "CRYSTAL FORTUNE";
    m.tagline = "Five reels, ten lines, free spins";
    m.reels = 5;
    m.lines = 10;
    m.rows = [1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 2, 2, 2, 2, 2, 0, 1, 2, 1, 0, 2, 1, 0, 1, 2, 1, 0, 0, 0, 1, 1, 2, 2, 2, 1, 0, 0, 1, 2, 2, 2, 2, 1, 0, 0, 1, 2, 1, 0, 1];
    m.strip = [6, 5, 7, 3, 4, 1, 2, 0, 8, 6, 5, 7, 3, 4, 1, 2, 6, 5, 7, 3, 4, 6, 5, 7, 0, 8, 1, 2, 3, 4, 6, 5, 7, 7, 6, 4, 5, 3, 1, 2, 0, 8, 7, 9, 6, 4, 5, 3, 7, 1, 2, 6, 4, 5, 7, 3, 0, 6, 4, 5, 7, 8, 9, 1, 2, 3, 6, 4, 5, 7, 7, 6, 4, 5, 3, 1, 2, 0, 8, 7, 9, 6, 4, 5, 3, 7, 1, 2, 6, 4, 5, 7, 3, 0, 6, 4, 5, 7, 8, 9, 1, 2, 3, 6, 4, 5, 7, 6, 7, 4, 5, 3, 1, 2, 0, 8, 6, 7, 9, 4, 5, 3, 6, 7, 1, 2, 4, 5, 6, 7, 3, 0, 4, 5, 8, 6, 7, 9, 1, 2, 3, 4, 5, 6, 7, 6, 7, 4, 5, 3, 1, 2, 0, 6, 7, 8, 4, 5, 3, 6, 7, 1, 2, 4, 5, 6, 7, 3, 4, 5, 0, 6, 7, 8, 1, 2, 3, 4, 5, 6, 7];
    m.first = [0, 33, 70, 107, 145];
    m.long = [33, 37, 37, 38, 36];
    m.words = ["PALACE", "CROWN", "DIAMOND", "ACE", "KING", "QUEEN", "JACK", "TEN", "STAR", "CRYSTAL"];
    m.kinds = [0, 0, 0, 0, 0, 0, 0, 0, 2, 1];
    m.icons = [7, 8, 9, 10, 11, 12, 13, 14, 15, 16];
    m.pays = [0, 0, 0, 50, 200, 1000, 0, 0, 0, 30, 100, 400, 0, 0, 0, 20, 60, 250, 0, 0, 0, 10, 30, 120, 0, 0, 0, 8, 25, 100, 0, 0, 0, 6, 18, 80, 0, 0, 0, 5, 15, 60, 0, 0, 0, 5, 12, 50, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
    m.scatterPays = [0, 0, 0, 2, 10, 50, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
    m.scatterFree = [0, 0, 0, 8, 10, 15, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
    m.times = 2;
    m.jackpot = false;
  }

  private final static func Make2(m: ref<CPMachine>) {
    m.name = "COMBAT ZONE";
    m.tagline = "Twenty lines, wild skulls, free spins x3";
    m.reels = 5;
    m.lines = 20;
    m.rows = [1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 2, 2, 2, 2, 2, 0, 1, 2, 1, 0, 2, 1, 0, 1, 2, 1, 0, 0, 0, 1, 1, 2, 2, 2, 1, 0, 0, 1, 2, 2, 2, 2, 1, 0, 0, 1, 2, 1, 0, 1, 1, 0, 1, 2, 1, 0, 1, 1, 1, 0, 2, 1, 1, 1, 2, 0, 1, 0, 1, 0, 2, 1, 2, 1, 2, 1, 1, 0, 1, 1, 1, 1, 2, 1, 1, 0, 0, 2, 0, 0, 2, 2, 0, 2, 2, 0, 2, 0, 2, 0];
    m.strip = [6, 5, 4, 3, 6, 2, 5, 1, 6, 4, 5, 6, 3, 7, 5, 6, 2, 4, 6, 5, 0, 3, 6, 5, 4, 6, 1, 5, 2, 6, 3, 4, 5, 6, 6, 5, 4, 3, 6, 2, 5, 1, 6, 4, 5, 6, 3, 7, 5, 6, 2, 4, 6, 5, 0, 3, 6, 5, 4, 6, 1, 5, 2, 6, 3, 4, 5, 6, 6, 5, 4, 3, 6, 2, 5, 1, 6, 7, 4, 5, 6, 3, 5, 6, 0, 4, 2, 6, 5, 3, 6, 5, 4, 1, 6, 7, 5, 6, 2, 3, 4, 5, 6, 6, 5, 4, 3, 6, 2, 5, 1, 6, 4, 5, 6, 3, 7, 5, 6, 2, 4, 6, 5, 0, 3, 6, 5, 4, 6, 1, 5, 2, 6, 3, 4, 5, 6, 6, 5, 4, 3, 6, 2, 5, 1, 6, 4, 5, 6, 3, 7, 5, 6, 2, 4, 6, 5, 0, 3, 6, 5, 4, 6, 1, 5, 2, 6, 3, 4, 5, 6];
    m.first = [0, 34, 68, 103, 137];
    m.long = [34, 34, 35, 34, 34];
    m.words = ["SKULL", "BADGE", "CHROME", "RIFLE", "PISTOL", "KNIFE", "AMMO", "GRENADE"];
    m.kinds = [1, 0, 0, 0, 0, 0, 0, 2];
    m.icons = [17, 18, 19, 20, 21, 22, 23, 24];
    m.pays = [0, 0, 0, 30, 150, 1000, 0, 0, 0, 25, 100, 500, 0, 0, 0, 20, 75, 300, 0, 0, 0, 15, 50, 200, 0, 0, 0, 10, 30, 100, 0, 0, 0, 5, 15, 60, 0, 0, 0, 3, 10, 40, 0, 0, 0, 0, 0, 0];
    m.scatterPays = [0, 0, 0, 3, 20, 100, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
    m.scatterFree = [0, 0, 0, 10, 12, 15, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
    m.times = 3;
    m.jackpot = false;
  }

  private final static func Make3(m: ref<CPMachine>) {
    m.name = "NIGHT CITY JACKPOT";
    m.tagline = "Twenty-five lines, a progressive jackpot";
    m.reels = 5;
    m.lines = 25;
    m.rows = [1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 2, 2, 2, 2, 2, 0, 1, 2, 1, 0, 2, 1, 0, 1, 2, 1, 0, 0, 0, 1, 1, 2, 2, 2, 1, 0, 0, 1, 2, 2, 2, 2, 1, 0, 0, 1, 2, 1, 0, 1, 1, 0, 1, 2, 1, 0, 1, 1, 1, 0, 2, 1, 1, 1, 2, 0, 1, 0, 1, 0, 2, 1, 2, 1, 2, 1, 1, 0, 1, 1, 1, 1, 2, 1, 1, 0, 0, 2, 0, 0, 2, 2, 0, 2, 2, 0, 2, 0, 2, 0, 2, 0, 2, 0, 2, 1, 0, 2, 0, 1, 1, 2, 0, 2, 1, 0, 2, 2, 2, 0, 2, 0, 0, 0, 2];
    m.strip = [5, 4, 3, 1, 0, 5, 4, 2, 3, 5, 4, 1, 5, 0, 4, 3, 5, 1, 4, 5, 3, 2, 4, 5, 0, 1, 3, 4, 5, 5, 4, 3, 1, 0, 5, 4, 2, 3, 5, 4, 1, 5, 6, 3, 4, 0, 5, 1, 4, 5, 3, 2, 4, 5, 0, 1, 3, 4, 5, 5, 4, 3, 1, 0, 5, 4, 2, 3, 5, 4, 1, 5, 6, 3, 4, 0, 5, 1, 4, 5, 3, 2, 4, 5, 0, 1, 3, 4, 5, 5, 4, 3, 1, 0, 5, 4, 2, 3, 5, 4, 1, 5, 6, 3, 4, 0, 5, 1, 4, 5, 3, 2, 4, 5, 0, 1, 3, 4, 5, 5, 4, 3, 1, 0, 5, 4, 2, 3, 5, 4, 1, 5, 0, 4, 3, 5, 1, 4, 5, 3, 2, 4, 5, 0, 1, 3, 4, 5];
    m.first = [0, 29, 59, 89, 119];
    m.long = [29, 30, 30, 30, 29];
    m.words = ["GOLD", "HORSESHOE", "JACKPOT", "BELL", "DICE", "CHIP", "NEON"];
    m.kinds = [0, 0, 3, 0, 0, 0, 1];
    m.icons = [25, 26, 27, 28, 29, 30, 31];
    m.pays = [0, 0, 0, 30, 120, 600, 0, 0, 0, 20, 75, 300, 0, 0, 0, 20, 200, 0, 0, 0, 0, 12, 40, 150, 0, 0, 0, 7, 20, 80, 0, 0, 0, 7, 16, 50, 0, 0, 0, 0, 0, 0];
    m.scatterPays = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
    m.scatterFree = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
    m.times = 1;
    m.jackpot = true;
  }

  public final func At(reel: Int32, stop: Int32) -> Int32 = this.strip[this.first[reel] + stop % this.long[reel]]

  /// what a line pays, times its stake: the best of its symbol from the left (the wild standing in) and of the wilds alone; many: with so
  /// many of them
  private final func Line(view: array<Int32>, line: Int32, out many: Int32) -> Int32 {
    let best = 0;
    let first = -1;
    let r = 0;
    let wilds = 0;
    let wild = -1;
    let run = 0;
    let going = true;
    while r < this.reels {
      let s = view[r * 3 + this.rows[line * this.reels + r]];
      if this.kinds[s] == 1 {
        if first < 0 {
          wilds += 1;
          wild = s;
        }
        // (a wild does not stand for the jackpot)
        if going && (first < 0 || this.kinds[first] != 3) {
          run += 1;
        } else {
          going = false;
        }
      } else {
        if first < 0 {
          first = s;
          if this.kinds[s] == 3 && run > 0 { going = false; }
        }
        if going && s == first {
          run += 1;
        } else {
          going = false;
        }
      }
      r += 1;
    }
    if wild >= 0 {
      best = this.pays[wild * 6 + wilds];
      many = wilds;
    }
    if first >= 0 && this.kinds[first] != 2 {
      let n = run;
      if this.kinds[first] == 3 && wilds > 0 { n = 0; }
      if this.pays[first * 6 + n] > best {
        best = this.pays[first * 6 + n];
        many = n;
      }
    }
    return best;
  }

  /// the places in view that won something (reel * 3 + row): the lines', three scatters and more, the jackpot's
  public final func Won(view: array<Int32>) -> array<Int32> {
    let out: array<Int32>;
    let i = 0;
    while i < this.lines {
      let n = 0;
      if this.Line(view, i, n) > 0 {
        let r = 0;
        while r < n {
          let c = r * 3 + this.rows[i * this.reels + r];
          if !ArrayContains(out, c) { ArrayPush(out, c); }
          r += 1;
        }
      }
      i += 1;
    }
    let all = this.Reckon(view);
    i = 0;
    while i < this.reels * 3 {
      let kind = this.kinds[view[i]];
      if (kind == 2 && all[1] >= 3 || kind == 3 && all[2] == 1) && !ArrayContains(out, i) { ArrayPush(out, i); }
      i += 1;
    }
    return out;
  }

  /// everything in view reckoned: [the lines' pays together, scatters in view, the jackpot (1) or not]
  public final func Reckon(view: array<Int32>) -> array<Int32> {
    let sum = 0;
    let i = 0;
    while i < this.lines {
      let n = 0;
      sum += this.Line(view, i, n);
      i += 1;
    }
    let scatters = 0;
    let all = 1;
    let r = 0;
    while r < this.reels {
      let here = 0;
      let k = 0;
      while k < 3 {
        let kind = this.kinds[view[r * 3 + k]];
        if kind == 2 { scatters += 1; }
        if kind == 3 { here = 1; }
        k += 1;
      }
      if here == 0 { all = 0; }
      r += 1;
    }
    return [sum, scatters, all];
  }
}
