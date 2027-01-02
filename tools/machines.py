"""The casino's four slot machine games (Machines.reds) from the palace's own rules (crystal_palace_games/shared/slots.lua)."""
from paths import script
from themes import S, LOOKS, reel_order, icons
def ls(v): return '[' + ', '.join(str(x) for x in v) + ']'
W = ['''// Crystal Palace -- the slot machines' games: the four of the multiplayer palace, one for each look of the machines -- the same reels,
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
''']
for i, id in enumerate(LOOKS):
    G = S.THEMES[id]; syms = reel_order(id)
    ix = {s: k for k, s in enumerate(syms)}
    def kind(s):
        d = G.symbols[s]; return 1 if d.wild else 2 if d.scatter else 3 if d.jackpot else 4 if d.blank else 0
    strips = [[ix[x] for x in G.strips[r + 1].values()] for r in range(G.reels)]
    first = [sum(len(s) for s in strips[:r]) for r in range(G.reels)]
    pays = [0] * (6 * len(syms))
    for s in G.pays.keys():
        for n in G.pays[s].keys(): pays[ix[s] * 6 + n] = G.pays[s][n]
    rows = [G.lines[l + 1][r + 1] - 1 for l in range(len(list(G.lines.keys()))) for r in range(G.reels)]
    sp = [0] * 16; sf = [0] * 16
    if G.scatter:
        for n in G.scatter.pays.keys(): sp[n] = G.scatter.pays[n]
        for n in G.scatter.free.keys(): sf[n] = G.scatter.free[n]
    word = {'Crystal Wild': 'CRYSTAL', 'Seven': '7', 'Triple Bar': '3 BAR', 'Double Bar': '2 BAR', 'Bar': 'BAR', 'Cherry': 'CHERRY', 'Blank': '-', 'Skull Wild': 'SKULL', 'Neon Wild': 'NEON'}
    W.append('''  private final static func Make%d(m: ref<CPMachine>) {
    m.name = "%s";
    m.tagline = "%s";
    m.reels = %d;
    m.lines = %d;
    m.rows = %s;
    m.strip = %s;
    m.first = %s;
    m.long = %s;
    m.words = [%s];
    m.kinds = %s;
    m.icons = %s;
    m.pays = %s;
    m.scatterPays = %s;
    m.scatterFree = %s;
    m.times = %d;
    m.jackpot = %s;
  }
''' % (i, G.name, G.tagline.replace('--', '-'), G.reels, len(list(G.lines.keys())), ls(rows), ls([x for s in strips for x in s]), ls(first), ls([len(s) for s in strips]),
                    ', '.join('"%s"' % word.get(G.symbols[s].name, G.symbols[s].name.upper()) for s in syms), ls([kind(s) for s in syms]), ls(icons(id)), ls(pays), ls(sp), ls(sf), (G.scatter.mult if G.scatter else 1), 'true' if G.jackpot else 'false'))
W.append('''  public final func At(reel: Int32, stop: Int32) -> Int32 = this.strip[this.first[reel] + stop % this.long[reel]]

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
}''')
open(script('Machines.reds'), 'w').write('\n'.join(W) + '\n')
print('machines written')
