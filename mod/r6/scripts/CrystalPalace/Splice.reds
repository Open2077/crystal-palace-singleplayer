// Crystal Palace -- SPLICE, the intrusion suite on the security consoles (Vanta.reds): the multiplayer palace's own rules
// (open77_vantaos/server/splice.lua), the same numbers from the same seed. A square of hex pairs; the first pick is in the first row, the next
// in the column of that one, then a row again. Every pick goes onto a short stack; a payload uploads when its sequence stands in the stack.
// Every square can be solved: the payloads are pieces of one way through it.
module CrystalPalace

public class CPPayload extends IScriptable {
  public let kind: Int32;                // 0 ROOT//KEY, 1 SIPHON.cache, 2 GHOST.mask, 3 OVERCLOCK
  public let seq: array<Int32>;
  public let st: Int32;                  // 0 open, 1 uploaded, 2 lost
}

public class CPSplice extends IScriptable {
  public let st: Int32;                  // 0 no run, 1 ready, 2 running, 3 won, 4 a part of it, 5 lost
  public let why: String;
  public let level: Int32;               // 1 to 3
  public let n: Int32;                   // the square's side
  public let grid: array<Int32>;
  public let picks: array<Int32>;
  public let cap: Int32;                 // the stack's places
  public let row: Bool;                  // the next pick is in a row (else in a column) ...
  public let line: Int32;                // ... this one
  public let pays: array<ref<CPPayload>>;
  public let limit: Float;               // seconds
  public let ends: Float;
  private let m_seed: Int32;

  public final static func Sign(i: Int32) -> String {
    let all = ["3F", "A7", "C4", "D2", "9B", "E0"];
    return all[i];
  }

  /// the next number under n (Park and Miller's generator, kept inside 32 bits)
  private final func Next(n: Int32) -> Int32 {
    let t = 48271 * (this.m_seed % 44488) - 3399 * (this.m_seed / 44488);
    this.m_seed = t > 0 ? t : t + 2147483647;
    return this.m_seed % n;
  }

  private final func Cell(row: Bool, line: Int32, i: Int32) -> Int32 = row ? line * this.n + i : i * this.n + line

  /// a way through the square by the rules, as long as the stack (shorter: it got stuck)
  private final func Walk() -> array<Int32> {
    let way: array<Int32>;
    let row = true;
    let line = 0;
    while ArraySize(way) < this.cap {
      let free: array<Int32>;
      let i = 0;
      while i < this.n {
        let c = this.Cell(row, line, i);
        if !ArrayContains(way, c) { ArrayPush(free, c); }
        i += 1;
      }
      if ArraySize(free) == 0 {
        return way;
      }
      let cell = free[this.Next(ArraySize(free))];
      ArrayPush(way, cell);
      line = row ? cell % this.n : cell / this.n;
      row = !row;
    }
    return way;
  }

  private final static func Same(a: array<Int32>, b: array<Int32>) -> Bool {
    if ArraySize(a) != ArraySize(b) {
      return false;
    }
    let i = 0;
    while i < ArraySize(a) {
      if a[i] != b[i] { return false; }
      i += 1;
    }
    return true;
  }

  /// a new run; seed: 1 and more
  public final func Start(seed: Int32, level: Int32) -> Bool {
    let long = level == 1 ? [2, 3, 3] : (level == 2 ? [2, 3, 4] : [3, 3, 4]);
    this.m_seed = seed;
    this.level = level;
    this.n = 4 + level;
    this.cap = 5 + level;
    this.limit = level == 1 ? 40.0 : (level == 2 ? 30.0 : 25.0);
    let tries = 0;
    while tries < 64 {
      tries += 1;
      if this.Make(long) {
        ArrayClear(this.picks);
        this.row = true;
        this.line = 0;
        this.st = 1;
        this.why = "";
        this.ends = 0.0;
        return true;
      }
    }
    this.st = 0;
    return false;
  }

  private final func Make(long: array<Int32>) -> Bool {
    let way = this.Walk();
    if ArraySize(way) < this.cap {
      return false;
    }
    ArrayClear(this.grid);
    ArrayClear(this.pays);
    let i = 0;
    while i < this.n * this.n {
      ArrayPush(this.grid, this.Next(6));
      i += 1;
    }
    i = 0;
    while i < ArraySize(long) {
      // a piece of the way, no two alike
      let t = 0;
      let found = false;
      while t < 24 && !found {
        t += 1;
        let from = this.Next(this.cap - long[i] + 1);
        let seq: array<Int32>;
        let k = 0;
        while k < long[i] {
          ArrayPush(seq, this.grid[way[from + k]]);
          k += 1;
        }
        found = true;
        k = 0;
        while k < i {
          if CPSplice.Same(this.pays[k].seq, seq) { found = false; }
          k += 1;
        }
        if found {
          let p = new CPPayload();
          p.seq = seq;
          ArrayPush(this.pays, p);
        }
      }
      if !found {
        return false;
      }
      i += 1;
    }
    let pool = [0, 1, 2, 3];
    i = 0;
    while i < ArraySize(this.pays) {
      let k = this.Next(ArraySize(pool));
      this.pays[i].kind = pool[k];
      ArrayErase(pool, k);
      i += 1;
    }
    return true;
  }

  private final func Stack() -> array<Int32> {
    let out: array<Int32>;
    let i = 0;
    while i < ArraySize(this.picks) {
      ArrayPush(out, this.grid[this.picks[i]]);
      i += 1;
    }
    return out;
  }

  private final static func Holds(stack: array<Int32>, seq: array<Int32>) -> Bool {
    let from = 0;
    while from + ArraySize(seq) <= ArraySize(stack) {
      let hit = true;
      let k = 0;
      while k < ArraySize(seq) {
        if stack[from + k] != seq[k] { hit = false; }
        k += 1;
      }
      if hit { return true; }
      from += 1;
    }
    return false;
  }

  /// how many of a payload's pairs stand at the stack's end already
  public final func Begun(p: ref<CPPayload>) -> Int32 {
    let stack = this.Stack();
    let n = ArraySize(stack);
    let k = Min(ArraySize(p.seq) - 1, n);
    while k >= 1 {
      let hit = true;
      let i = 0;
      while i < k {
        if stack[n - k + i] != p.seq[i] { hit = false; }
        i += 1;
      }
      if hit { return k; }
      k -= 1;
    }
    return 0;
  }

  /// may this cell be picked now?
  public final func Free(cell: Int32) -> Bool {
    if this.st != 1 && this.st != 2 || ArraySize(this.picks) >= this.cap || ArrayContains(this.picks, cell) {
      return false;
    }
    return (this.row ? cell / this.n : cell % this.n) == this.line;
  }

  public final func Pick(cell: Int32, now: Float) -> Bool {
    if !this.Free(cell) {
      return false;
    }
    if this.st == 1 {
      this.st = 2;
      this.ends = now + this.limit;
    }
    ArrayPush(this.picks, cell);
    this.line = this.row ? cell % this.n : cell / this.n;
    this.row = !this.row;
    let stack = this.Stack();
    let room = this.cap - ArraySize(stack);
    let open = 0;
    let i = 0;
    while i < ArraySize(this.pays) {
      let p = this.pays[i];
      if p.st == 0 {
        if CPSplice.Holds(stack, p.seq) {
          p.st = 1;
        } else {
          if ArraySize(p.seq) - this.Begun(p) > room { p.st = 2; } else { open += 1; }
        }
      }
      i += 1;
    }
    if open == 0 {
      this.Finish("resolved");
      return true;
    }
    if room == 0 {
      this.Finish("buffer_full");
      return true;
    }
    let free = false;
    i = 0;
    while i < this.n {
      if !ArrayContains(this.picks, this.Cell(this.row, this.line, i)) { free = true; }
      i += 1;
    }
    if !free { this.Finish("jammed"); }
    return true;
  }

  public final func Finish(why: String) {
    let done = 0;
    let i = 0;
    while i < ArraySize(this.pays) {
      if this.pays[i].st == 0 { this.pays[i].st = 2; }
      if this.pays[i].st == 1 { done += 1; }
      i += 1;
    }
    this.st = done == ArraySize(this.pays) ? 3 : (done > 0 ? 4 : 5);
    this.why = why;
  }

  /// true: the time ran out just now
  public final func Tick(now: Float) -> Bool {
    if this.st == 2 && now >= this.ends {
      this.Finish("timeout");
      return true;
    }
    return false;
  }

  public final func Left(now: Float) -> Float = this.st == 2 ? MaxF(0.0, this.ends - now) : (this.st == 1 ? this.limit : 0.0)
  public final func Uploaded(kind: Int32) -> Bool {
    let i = 0;
    while i < ArraySize(this.pays) {
      if this.pays[i].kind == kind && this.pays[i].st == 1 { return true; }
      i += 1;
    }
    return false;
  }
}
