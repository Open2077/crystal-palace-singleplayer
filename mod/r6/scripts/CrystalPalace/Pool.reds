// Crystal Palace -- the pool tables: 8-ball on the palace's seven, by the multiplayer palace's own reckoning of a shot (its
// shared/pool.lua): the balls slow as they roll, meet by the line of their middles, come back off the cushions and their ends, and
// drop where a pocket catches them. Every meeting is found exactly, a few steps of the reckoning a frame; then the shot is shown on
// the table's own balls. You practise alone -- the whole of the rules, both groups' balls yours to clear one after the other -- or
// play the house: your turn, their turn.
module CrystalPalace

public struct CPSeg {
  public let t: Float;
  public let x: Float;
  public let y: Float;
  public let vx: Float;
  public let vy: Float;
  public let pocket: Int32;             // 0 none
}

public class CPBall extends IScriptable {
  public let n: Int32;
  public let x: Float;
  public let y: Float;
  public let vx: Float;
  public let vy: Float;
  public let on: Bool;
  public let segs: array<CPSeg>;

  public final func Mark(t: Float, pocket: Int32) {
    let s: CPSeg;
    s.t = t;
    s.x = this.x;
    s.y = this.y;
    s.vx = this.vx;
    s.vy = this.vy;
    s.pocket = pocket;
    ArrayPush(this.segs, s);
  }

  public final func Moves() -> Bool = this.on && (this.vx != 0.0 || this.vy != 0.0)
  public final func Speed() -> Float = SqrtF(this.vx * this.vx + this.vy * this.vy)
}

/// one shot, reckoned
public class CPShot extends IScriptable {
  public let balls: array<ref<CPBall>>;
  public let t: Float;
  public let spin: Float;
  public let first: Int32;              // the first ball the cue ball met; -1 none
  public let down: array<Int32>;        // the balls that dropped, in their order
  public let rails: Int32;              // cushions after the first contact
  public let contact: Bool;
  public let steps: Int32;
  private let m_px: array<Float>;
  private let m_py: array<Float>;
  private let m_pr: array<Float>;
  private let m_jx: array<Float>;
  private let m_jy: array<Float>;
  private let m_cu: array<Float>;       // along y (1) or x (0), at, which way it throws back, from, to

  public final static func R() -> Float = 0.0285
  public final static func XL() -> Float = 1.39
  public final static func YL() -> Float = 0.67
  public final static func Slow() -> Float = 0.17

  public final func Set(from: array<ref<CPBall>>, angle: Float, speed: Float, spin: Float) {
    let i = 0;
    while i < 16 {
      let b = new CPBall();
      b.n = i;
      b.x = from[i].x;
      b.y = from[i].y;
      b.on = from[i].on;
      ArrayPush(this.balls, b);
      i += 1;
    }
    this.balls[0].vx = CosF(angle) * speed;
    this.balls[0].vy = SinF(angle) * speed;
    i = 0;
    while i < 16 {
      this.balls[i].Mark(0.0, 0);
      i += 1;
    }
    this.spin = ClampF(spin, -1.0, 1.0);
    this.first = -1;
    let X = CPShot.XL();
    let Y = CPShot.YL();
    this.m_px = [-X - 0.035, -X - 0.035, X + 0.035, X + 0.035, 0.0, 0.0];
    this.m_py = [-Y - 0.035, Y + 0.035, -Y - 0.035, Y + 0.035, -Y - 0.045, Y + 0.045];
    this.m_pr = [0.072, 0.072, 0.072, 0.072, 0.066, 0.066];
    let sx = -1.0;
    while sx < 1.5 {
      let sy = -1.0;
      while sy < 1.5 {
        ArrayPush(this.m_jx, sx * (X - 0.105));
        ArrayPush(this.m_jy, sy * Y);
        ArrayPush(this.m_jx, sx * X);
        ArrayPush(this.m_jy, sy * (Y - 0.105));
        ArrayPush(this.m_jx, sx * 0.07);
        ArrayPush(this.m_jy, sy * Y);
        sy += 2.0;
      }
      sx += 2.0;
    }
    let c = X - CPShot.R();
    let d = Y - CPShot.R();
    this.m_cu = [1.0, -d, 1.0, 0.105 - X, -0.07, 1.0, -d, 1.0, 0.07, X - 0.105, 1.0, d, -1.0, 0.105 - X, -0.07, 1.0, d, -1.0, 0.07, X - 0.105,
                 0.0, -c, 1.0, 0.105 - Y, Y - 0.105, 0.0, c, -1.0, 0.105 - Y, Y - 0.105];
  }

  /// where a ball will be in t seconds and how fast (it does not stop before)
  private final static func Will(b: ref<CPBall>, t: Float, out vx: Float, out vy: Float) -> Vector2 {
    let p: Vector2;
    let s = b.Speed();
    if s < 0.0000001 {
      vx = 0.0;
      vy = 0.0;
      p.X = b.x;
      p.Y = b.y;
      return p;
    }
    let ux = b.vx / s;
    let uy = b.vy / s;
    let k = 0.5 * 0.17 * t * t;
    p.X = b.x + b.vx * t - ux * k;
    p.Y = b.y + b.vy * t - uy * k;
    vx = b.vx - ux * 0.17 * t;
    vy = b.vy - uy * 0.17 * t;
    return p;
  }

  /// the first time within dt that a point passing q by (dx, dy) at (vx, vy) comes within r of it; -1 never
  private final static func Meet(dx: Float, dy: Float, vx: Float, vy: Float, r: Float, dt: Float) -> Float {
    let a = vx * vx + vy * vy;
    let b = 2.0 * (dx * vx + dy * vy);
    if a < 0.000000001 || b >= 0.0 { return -1.0; }
    let c = dx * dx + dy * dy - r * r;
    if c <= 0.0 { return 0.0; }
    let disc = b * b - 4.0 * a * c;
    if disc < 0.0 { return -1.0; }
    let t = (-b - SqrtF(disc)) / (2.0 * a);
    return t >= 0.0 && t <= dt ? t : -1.0;
  }

  /// ... made exact on the slowing ways of both (o none: a fixed point); -1 if they do not touch after all
  private final static func Touch(a: ref<CPBall>, o: ref<CPBall>, qx: Float, qy: Float, r: Float, first: Float) -> Float {
    let t = first;
    let i = 0;
    let f = 1.0;
    let close = false;
    while i < 7 {
      let avx: Float;
      let avy: Float;
      let bvx = 0.0;
      let bvy = 0.0;
      let p = CPShot.Will(a, t, avx, avy);
      let q: Vector2;
      q.X = qx;
      q.Y = qy;
      if IsDefined(o) { q = CPShot.Will(o, t, bvx, bvy); }
      let dx = p.X - q.X;
      let dy = p.Y - q.Y;
      f = dx * dx + dy * dy - r * r;
      let df = 2.0 * (dx * (avx - bvx) + dy * (avy - bvy));
      close = df < 0.0;
      if !close || AbsF(f) < 0.0000002 {
        i = 99;
      } else {
        t = MaxF(0.0, t - f / df);
        i += 1;
      }
    }
    return close && AbsF(f) < 0.00002 ? t : -1.0;
  }

  /// so many steps of it; true when all lies still
  public final func Run(many: Int32) -> Bool {
    let k = 0;
    while k < many {
      if !this.Go() { return true; }
      k += 1;
    }
    if this.steps > 20000 { CPLog("pool", s"a shot without an end: stopped after \(this.steps) steps at \(CPF(this.t, 2)) s"); }
    return this.t > 40.0 || this.steps > 20000;
  }

  private final func Go() -> Bool {
    let B = this.balls;
    let R = CPShot.R();
    let te = 0.05;
    let kind = 0;                        // 1 stops, 2 meets a ball, 3 a cushion, 4 a cushion's end, 5 drops
    let who = -1;
    let what = -1;
    let any = false;
    let n = 0;
    while n < 16 {
      if B[n].Moves() {
        any = true;
        let ts = B[n].Speed() / 0.17;
        if ts < te {
          te = ts;
          kind = 1;
          who = n;
        }
      }
      n += 1;
    }
    if !any || this.t > 40.0 { return false; }
    this.steps += 1;
    n = 0;
    while n < 16 {
      let b = B[n];
      if b.Moves() {
        let m = 0;
        while m < 16 {
          let o = B[m];
          if m != n && o.on && (m > n || !o.Moves()) {
            let t = CPShot.Meet(b.x - o.x, b.y - o.y, b.vx - o.vx, b.vy - o.vy, 2.0 * R + 0.0005, te + 0.001);
            if t >= 0.0 {
              t = CPShot.Touch(b, o, 0.0, 0.0, 2.0 * R, t);
              if t >= 0.0 && t < te {
                te = t;
                kind = 2;
                who = n;
                what = m;
              }
            }
          }
          m += 1;
        }
        let s = b.Speed();
        let c = 0;
        while c < 6 {
          let along = this.m_cu[c * 5] > 0.5;
          let p = along ? b.y : b.x;
          let v = along ? b.vy : b.vx;
          let q = along ? b.x : b.y;
          let w = along ? b.vx : b.vy;
          let at = this.m_cu[c * 5 + 1];
          let back = this.m_cu[c * 5 + 2];
          if v * back < 0.0 {
            // (over such a short step the slowing hardly bends the way: two looks make it exact)
            let u = (at - p) / v;
            u = (at - p + 0.085 * u * u * v / s) / v;
            if u >= -0.0001 && u < te {
              u = MaxF(0.0, u);
              let side = q + w * u - w / s * 0.085 * u * u;
              if side >= this.m_cu[c * 5 + 3] && side <= this.m_cu[c * 5 + 4] {
                te = u;
                kind = 3;
                who = n;
                what = c;
              }
            }
          }
          c += 1;
        }
        // (the cushions' ends and the pockets are out at the edge)
        if AbsF(b.x) > 1.10 || AbsF(b.y) > 0.40 || s > 2.0 {
          let j = 0;
          while j < ArraySize(this.m_jx) {
            let t = CPShot.Meet(b.x - this.m_jx[j], b.y - this.m_jy[j], b.vx, b.vy, R + 0.0003, te + 0.001);
            if t >= 0.0 {
              t = CPShot.Touch(b, null, this.m_jx[j], this.m_jy[j], R, t);
              if t >= 0.0 && t < te {
                te = t;
                kind = 4;
                who = n;
                what = j;
              }
            }
            j += 1;
          }
          j = 0;
          while j < 6 {
            let t = CPShot.Meet(b.x - this.m_px[j], b.y - this.m_py[j], b.vx, b.vy, this.m_pr[j] + 0.0003, te + 0.001);
            if t >= 0.0 {
              t = CPShot.Touch(b, null, this.m_px[j], this.m_py[j], this.m_pr[j], t);
              if t >= 0.0 && t < te {
                te = t;
                kind = 5;
                who = n;
                what = j;
              }
            }
            j += 1;
          }
        }
      }
      n += 1;
    }
    n = 0;
    while n < 16 {
      if B[n].Moves() {
        let vx: Float;
        let vy: Float;
        let p = CPShot.Will(B[n], te, vx, vy);
        B[n].x = p.X;
        B[n].y = p.Y;
        B[n].vx = vx;
        B[n].vy = vy;
      }
      n += 1;
    }
    this.t += te;
    if kind == 1 {
      B[who].vx = 0.0;
      B[who].vy = 0.0;
      B[who].Mark(this.t, 0);
    }
    if kind == 2 { this.Clash(B[who], B[what]); }
    if kind == 3 {
      let b = B[who];
      if this.m_cu[what * 5] > 0.5 {
        b.vy = -b.vy * 0.76;
        b.vx *= 0.94;
        b.y = this.m_cu[what * 5 + 1];
      } else {
        b.vx = -b.vx * 0.76;
        b.vy *= 0.94;
        b.x = this.m_cu[what * 5 + 1];
      }
      if this.contact { this.rails += 1; }
      b.Mark(this.t, 0);
    }
    if kind == 4 {
      let b = B[who];
      let nx = b.x - this.m_jx[what];
      let ny = b.y - this.m_jy[what];
      let d = MaxF(0.000001, SqrtF(nx * nx + ny * ny));
      nx = nx / d;
      ny = ny / d;
      let un = b.vx * nx + b.vy * ny;
      if un < 0.0 {
        b.vx = (b.vx - un * nx) * 0.94 - un * 0.76 * nx;
        b.vy = (b.vy - un * ny) * 0.94 - un * 0.76 * ny;
      }
      if this.contact { this.rails += 1; }
      b.Mark(this.t, 0);
    }
    if kind == 5 { this.Fall(B[who], what + 1); }
    // whatever got past a cushion's line has gone down the nearest pocket
    n = 0;
    while n < 16 {
      let b = B[n];
      if b.on && (AbsF(b.x) > CPShot.XL() + 0.02 || AbsF(b.y) > CPShot.YL() + 0.02) {
        let best = 0;
        let least = 99.0;
        let j = 0;
        while j < 6 {
          let d = CPGeo.Dist2D(b.x, b.y, this.m_px[j], this.m_py[j]);
          if d < least {
            least = d;
            best = j;
          }
          j += 1;
        }
        this.Fall(b, best + 1);
      }
      n += 1;
    }
    return true;
  }

  private final func Fall(b: ref<CPBall>, pocket: Int32) {
    b.on = false;
    b.vx = 0.0;
    b.vy = 0.0;
    ArrayPush(this.down, b.n);
    b.Mark(this.t, pocket);
  }

  private final func Clash(a: ref<CPBall>, b: ref<CPBall>) {
    let nx = b.x - a.x;
    let ny = b.y - a.y;
    let d = SqrtF(nx * nx + ny * ny);
    if d < 0.0000001 {
      nx = 1.0;
      ny = 0.0;
      d = 1.0;
    }
    nx = nx / d;
    ny = ny / d;
    let g = (a.vx - b.vx) * nx + (a.vy - b.vy) * ny;
    if g <= 0.0 {
      return;
    }
    let cue = a.n == 0 ? a : b;
    let fresh = !this.contact && cue.n == 0;
    let s = cue.Speed();
    let cx = s > 0.0 ? cue.vx / s : 0.0;
    let cy = s > 0.0 ? cue.vy / s : 0.0;
    // (balls that lie against each other in the rack push back and forth: a push too weak to see ends it, and they part a hair -- a
    // dead straight break would never come to an end otherwise)
    let k = g < 0.002 ? 0.5 * g + 0.0005 : 0.975 * g;
    a.vx -= k * nx;
    a.vy -= k * ny;
    b.vx += k * nx;
    b.vy += k * ny;
    if fresh {
      this.first = a.n == 0 ? b.n : a.n;
      // follow, or draw
      cue.vx += this.spin * 0.45 * s * cx;
      cue.vy += this.spin * 0.45 * s * cy;
    }
    this.contact = true;
    a.Mark(this.t, 0);
    b.Mark(this.t, 0);
  }

  /// ball n at time t of the shot; false: it has dropped
  public final func At(n: Int32, t: Float, out p: Vector2) -> Bool {
    let b = this.balls[n];
    let i = ArraySize(b.segs) - 1;
    while i > 0 && b.segs[i].t > t { i -= 1; }
    let s = b.segs[i];
    p.X = s.x;
    p.Y = s.y;
    if s.pocket > 0 { return false; }
    let v = SqrtF(s.vx * s.vx + s.vy * s.vy);
    if v > 0.0000001 {
      let u = MinF(t - s.t, v / 0.17);
      let k = 0.085 * u * u / v;
      p.X = s.x + s.vx * u - s.vx * k;
      p.Y = s.y + s.vy * u - s.vy * k;
    }
    return true;
  }
}

public class CPPool extends CPSeated {
  public let sys: wref<CPSystem>;
  private let m_open: Bool;
  private let m_balls: array<ref<CPBall>>;
  private let m_shot: ref<CPShot>;
  private let m_phase: Int32;           // 0 aim, 1 the shot reckoned, 2 the shot shown, 3 over, 4 the house thinks
  private let m_since: Float;
  private let m_shown: Float;
  private let m_angle: Float;
  private let m_power: Float;
  private let m_spin: Float;
  private let m_hand: Bool;             // the cue ball in V's hand
  private let m_kitchen: Bool;
  private let m_break: Bool;
  private let m_mine: Int32;            // the group of whoever is at the table: V [0] and the house [1]; 0 none yet, 1 solids, 2 stripes
  private let m_theirs: Int32;
  private let m_turn: Int32;            // 0 V, 1 the house
  private let m_house: Bool;            // the house plays too
  private let m_word: String;
  private let m_wins: Int32;
  private let m_lost: Int32;
  private let m_racks: Int32;
  private let m_shots: Int32;
  private let m_ok: Bool;               // the cue ball in V's hand may lie where it is
  private let m_pull: Bool;             // the cue is drawn back: from there, with that power before
  private let m_pullX: Float;
  private let m_pullY: Float;
  private let m_was: Float;
  private let m_fixed: Bool;            // a hair's breadth set with the keys holds until the mouse really goes somewhere
  private let m_fixX: Float;
  private let m_fixY: Float;
  private let m_line: array<ref<CPItem>>;  // the lit way of the cue ball on the cloth: 80 80 80 40 20 10 5, its ring, the way of the ball it meets
  private let m_lineAt: Float;          // for the aim it was drawn for

  public final func Open() -> Bool = this.m_open

  // ------------------------------------------------------------------ a rack
  /// the 15 balls as they are racked, the cue ball at the head: x, y each (the same for the same number)
  public final static func Rack(seed: Int32) -> array<Float> {
    let out: array<Float>;
    ArrayResize(out, 32);
    let solids = [1, 2, 3, 4, 5, 6, 7];
    let stripes = [9, 10, 11, 12, 13, 14, 15];
    let r = seed * 7919 + 17;
    let at: array<Int32>;
    ArrayResize(at, 15);
    // the 8 in the middle, one of each group in the back corners
    at[4] = 8;
    r = (r * 1103 + 12345) % 1000003;
    let a = r % ArraySize(solids);
    r = (r * 1103 + 12345) % 1000003;
    let b = r % ArraySize(stripes);
    let swap = r % 2 == 0;
    at[10] = swap ? solids[a] : stripes[b];
    at[14] = swap ? stripes[b] : solids[a];
    ArrayErase(solids, a);
    ArrayErase(stripes, b);
    let rest: array<Int32>;
    let i = 0;
    while i < 6 {
      ArrayPush(rest, solids[i]);
      ArrayPush(rest, stripes[i]);
      i += 1;
    }
    i = 0;
    while i < 15 {
      if at[i] == 0 {
        r = (r * 1103 + 12345) % 1000003;
        let k = r % ArraySize(rest);
        at[i] = rest[k];
        ArrayErase(rest, k);
      }
      i += 1;
    }
    let row = 0;
    i = 0;
    while row < 5 {
      let j = 0;
      while j <= row {
        out[at[i] * 2] = 0.695 + Cast<Float>(row) * 0.049389;
        out[at[i] * 2 + 1] = (Cast<Float>(j) - Cast<Float>(row) * 0.5) * 0.0570285;
        i += 1;
        j += 1;
      }
      row += 1;
    }
    out[0] = -0.945;
    out[1] = 0.0;
    return out;
  }

  private final func NewRack() {
    let r = CPPool.Rack(RandRange(1, 9999));
    ArrayClear(this.m_balls);
    let i = 0;
    while i < 16 {
      let b = new CPBall();
      b.n = i;
      b.x = r[i * 2];
      b.y = r[i * 2 + 1];
      b.on = true;
      ArrayPush(this.m_balls, b);
      i += 1;
    }
    this.m_racks += 1;
    this.m_mine = 0;
    this.m_theirs = 0;
    this.m_break = true;
    this.m_hand = true;
    this.m_kitchen = true;
    this.m_angle = 0.0;
    this.m_power = 0.75;
    this.m_spin = 0.0;
    this.m_shots = 0;
    this.m_turn = this.m_house && this.m_racks % 2 == 0 ? 1 : 0;
    this.Tell(this.m_turn == 0 ? "Yours: put the cue ball down behind the line and break." : "The house breaks.");
    this.Lie();
    this.Next();
  }

  /// every ball where it lies
  private final func Lie() {
    let q = CPFelts.Billiard();
    let i = 0;
    while i < 16 {
      let b = this.m_balls[i];
      this.sys.Felt().Ball(i, b.x, b.y, b.on ? q[0] + q[1] : q[0] - 0.35);
      i += 1;
    }
  }

  public final func Show(house: Bool) {
    if this.m_open {
      return;
    }
    let v = this.sys.Player().GetWorldPosition();
    let k = this.sys.Felt().Nearest(v, 6, 6, 3.4);
    if k < 0 {
      return;
    }
    this.m_open = true;
    this.m_house = house;
    this.m_wins = 0;
    this.m_lost = 0;
    this.m_racks = 0;
    this.sys.Root(true);
    this.sys.Felt().Sit(k, v);
    ArrayClear(this.m_line);
    this.sys.Palm().Sit(this);
    this.NewRack();
    this.sys.Wake();
    CPLog("pool", s"a cue taken up at table \(k)\(house ? ", against the house" : ", alone")");
  }

  public final func Close() {
    if !this.m_open {
      return;
    }
    this.m_open = false;
    this.m_shot = null;
    this.m_pull = false;
    ArrayClear(this.m_line);
    this.sys.Palm().Rise();
    this.sys.Felt().Rise();
    this.sys.Root(false);
    CPLog("pool", s"the cue put down: \(this.m_racks) racks, \(this.m_wins) won, \(this.m_lost) lost");
  }

  // ------------------------------------------------------------------ whose turn
  private final static func Group(n: Int32) -> Int32 = n >= 1 && n <= 7 ? 1 : (n >= 9 ? 2 : 0)
  private final static func GroupName(g: Int32) -> String = g == 1 ? "solids" : (g == 2 ? "stripes" : "open table")

  private final func Left(g: Int32) -> Int32 {
    let k = 0;
    let i = 1;
    while i < 16 {
      if this.m_balls[i].on && CPPool.Group(i) == g { k += 1; }
      i += 1;
    }
    return k;
  }

  private final func Next() {
    this.m_since = this.sys.Now();
    this.m_phase = this.m_turn == 0 ? 0 : 4;
    this.m_spin = 0.0;
    this.m_pull = false;
    this.m_fixed = false;
    this.m_lineAt = -99.0;
    if this.m_turn == 0 {
      this.m_power = this.m_break ? 0.75 : 0.45;
      if this.m_hand { this.Hold(this.m_balls[0].x, this.m_balls[0].y); }
      this.sys.Palm().Sound(1);
    }
    this.sys.Palm().Dirty();
  }

  /// may the cue ball lie here?
  private final func Free(x: Float, y: Float) -> Bool {
    if AbsF(x) > CPShot.XL() - 0.0305 || AbsF(y) > CPShot.YL() - 0.0305 || (this.m_kitchen && x > -0.695) {
      return false;
    }
    let i = 1;
    while i < 16 {
      if this.m_balls[i].on && CPGeo.Dist2D(x, y, this.m_balls[i].x, this.m_balls[i].y) < 0.059 { return false; }
      i += 1;
    }
    return true;
  }

  private final func Tell(text: String, opt style: Int32, opt seconds: Float) {
    this.m_word = text;
    this.sys.Palm().Say(text, style, seconds);
  }

  // ------------------------------------------------------------------ V's hand (Palm.reds)
  private final func Mine() -> Bool = this.m_phase == 0 && this.m_turn == 0

  /// the cue ball in the hand, over x, y: inside the cushions, behind the line for the break
  private final func Hold(x: Float, y: Float) {
    let b = this.m_balls[0];
    let wide = CPShot.XL() - CPShot.R() - 0.003;
    let deep = CPShot.YL() - CPShot.R() - 0.003;
    b.x = ClampF(x, -wide, this.m_kitchen ? -0.6951 : wide);
    b.y = ClampF(y, -deep, deep);
    b.on = true;
    this.m_ok = this.Free(b.x, b.y);
  }

  /// the hand goes over the cloth: the cue ball in it, the cue drawn back, or the aim
  public func Over(x: Float, y: Float) -> Void {
    if !this.Mine() {
      return;
    }
    if this.m_hand {
      this.Hold(x, y);
      return;
    }
    if this.m_pull {
      // drawn back along the cue: half a metre of it is the whole stroke
      let back = -((x - this.m_pullX) * CosF(this.m_angle) + (y - this.m_pullY) * SinF(this.m_angle));
      this.m_power = ClampF(back / 0.45, 0.02, 1.0);
      this.sys.Palm().Dirty();
      return;
    }
    if this.m_fixed {
      if CPGeo.Dist2D(x, y, this.m_fixX, this.m_fixY) < 0.05 {
        return;
      }
      this.m_fixed = false;
    }
    let b = this.m_balls[0];
    if CPGeo.Dist2D(x, y, b.x, b.y) > 0.03 { this.m_angle = CPGeo.Rad(CPGeo.Atan2(y - b.y, x - b.x)); }
    this.m_fixX = x;
    this.m_fixY = y;
  }

  /// the button goes down on the cloth and comes up: the cue ball is put down; or the cue is drawn back and let go
  public func Grip(down: Bool, x: Float, y: Float) -> Void {
    if !this.Mine() {
      this.m_pull = false;
      return;
    }
    if this.m_hand {
      if down {
        if !this.m_ok {
          this.Tell("The cue ball cannot lie there.", 2, 2.0);
          return;
        }
        this.m_hand = false;
        this.m_fixed = false;
        this.Tell("");
        this.sys.Palm().Sound(0);
      }
      return;
    }
    if down {
      this.m_pull = true;
      this.m_pullX = x;
      this.m_pullY = y;
      this.m_was = this.m_power;
      this.m_power = 0.02;
      return;
    }
    if this.m_pull {
      this.m_pull = false;
      if this.m_power > 0.045 { this.Shoot(); } else { this.m_power = 0.45; }
    }
  }

  /// the right button: the cue forward again, no stroke
  public func Back(box: Int32) -> Void {
    if this.m_pull {
      this.m_pull = false;
      this.m_power = this.m_was;
    }
  }

  /// the wheel: the cue's tip above the ball's middle (it follows) or under it (it comes back)
  public func Wheel(up: Int32) -> Bool {
    if this.Mine() {
      this.m_spin = ClampF(0.1 * Cast<Float>(RoundF(10.0 * this.m_spin) + 2 * up), -1.0, 1.0);
      this.Tell(this.m_spin > 0.05 ? s"Follow, \(RoundF(this.m_spin * 100.0))%" : (this.m_spin < -0.05 ? s"Draw, \(RoundF(-this.m_spin * 100.0))%" : "The middle of the ball"), 0, 1.5);
    }
    return true;
  }

  public func Hot(k: EInputKey) -> Bool {
    if !this.Mine() {
      return false;
    }
    switch k {
      case EInputKey.IK_Space:
        if this.m_hand { this.Tell("Put the cue ball down first.", 2, 2.5); } else { this.Shoot(); }
        return true;
      case EInputKey.IK_A:
      case EInputKey.IK_Left:
      case EInputKey.IK_Pad_DigitLeft: this.Hair(1.0); return true;
      case EInputKey.IK_D:
      case EInputKey.IK_Right:
      case EInputKey.IK_Pad_DigitRight: this.Hair(-1.0); return true;
      case EInputKey.IK_W:
      case EInputKey.IK_Up:
      case EInputKey.IK_Pad_DigitUp: this.Stroke(0.05); return true;
      case EInputKey.IK_S:
      case EInputKey.IK_Down:
      case EInputKey.IK_Pad_DigitDown: this.Stroke(-0.05); return true;
      case EInputKey.IK_X: this.Wheel(1); return true;
      case EInputKey.IK_Z: this.Wheel(-1); return true;
      case EInputKey.IK_R: return this.sys.Palm().PressAct(1);
    }
    return false;
  }

  private final func Hair(way: Float) {
    this.m_angle += way * 0.0026;
    this.m_fixed = true;
  }

  private final func Stroke(by: Float) {
    this.m_power = ClampF(this.m_power + by, 0.05, 1.0);
    this.Tell(s"The stroke: \(RoundF(this.m_power * 100.0))%", 0, 1.5);
  }

  /// the plates: 1 a new rack (alone), 2 the game given up (against the house)
  public func Moves() -> array<Int32> {
    return [this.Mine() && !this.m_pull ? (this.m_house ? 220 : 119) : -1];
  }

  public func Press(act: Int32) -> Void {
    if act == 1 {
      this.NewRack();
      return;
    }
    if this.sys.Palm().Sure(3, "Once more to give this game up.") { this.Ends(false, "The game goes to the house."); }
  }

  public func Help() -> String {
    return "Point to aim. Hold the button, draw the cue back, let go: the stroke     Wheel: the tip up (follow) or down (draw)     A / D: a hair's breadth     V: the view";
  }

  public func Quit() -> Void {
    this.Close();
  }

  public func Words() -> Void {
    let p = this.sys.Palm();
    let q = CPFelts.Billiard();
    let side = this.sys.Felt().Seat() == 0 ? -1.0 : 1.0;
    if this.m_pull { p.Word(this.m_balls[0].x, this.m_balls[0].y, q[0] + 0.10, s"\(RoundF(this.m_power * 100.0))%", 2, 0, true); }
    let who = 0;
    while who < (this.m_house ? 2 : 1) {
      let g = who == 0 ? this.m_mine : this.m_theirs;
      let left = g > 0 ? this.Left(g) : 0;
      let t = s"\(who == 0 ? "You" : "The house")\(g > 0 ? s", \(CPPool.GroupName(g)), \(left > 0 ? IntToString(left) + " left" : "the 8")" : "")\(this.m_wins + this.m_lost > 0 ? "   " + IntToString(who == 0 ? this.m_wins : this.m_lost) : "")";
      let at = who == 0 ? side : -side;
      p.Word(0.95 * at, 0.80 * at, q[0] + 0.05, t, this.m_turn == who && (this.m_phase == 0 || this.m_phase == 4) ? 2 : 1);
      who += 1;
    }
  }

  private final func Nearest() -> Int32 {
    let best = 8;
    let least = 99.0;
    let g = this.m_turn == 0 ? this.m_mine : this.m_theirs;
    let i = 1;
    while i < 16 {
      let b = this.m_balls[i];
      if b.on && (g == 0 ? i != 8 : (this.Left(g) == 0 ? i == 8 : CPPool.Group(i) == g)) {
        let d = CPGeo.Dist2D(b.x, b.y, this.m_balls[0].x, this.m_balls[0].y);
        if d < least {
          least = d;
          best = i;
        }
      }
      i += 1;
    }
    return best;
  }

  private final func Towards(n: Int32) -> Float {
    return CPGeo.Rad(CPGeo.Atan2(this.m_balls[n].y - this.m_balls[0].y, this.m_balls[n].x - this.m_balls[0].x));
  }

  private final func Shoot() {
    this.m_shot = new CPShot();
    this.m_shot.Set(this.m_balls, this.m_angle, 0.25 + 8.35 * this.m_power * this.m_power, this.m_spin);
    this.m_phase = 1;
    this.m_since = this.sys.Now();
    this.m_shots += 1;
    this.Tell(this.m_turn == 0 ? "" : "The house shoots.");
    this.Lines(false);
    this.sys.Palm().Dirty();
    this.sys.Wake();
  }

  // ------------------------------------------------------------------ the house at the table: it looks for a ball it can cut into a pocket
  private final func Think() {
    let cue = this.m_balls[0];
    if this.m_hand {
      let k = 0;
      while k < 60 && !(cue.on && this.Free(cue.x, cue.y) && k > 0) {
        cue.x = this.m_kitchen ? RandRangeF(-1.2, -0.8) : RandRangeF(-1.2, 1.2);
        cue.y = RandRangeF(-0.5, 0.5);
        cue.on = true;
        k += 1;
      }
      this.m_hand = false;
    }
    if this.m_break {
      this.m_angle = this.Towards(this.Nearest()) + RandRangeF(-0.01, 0.01);
      this.m_power = RandRangeF(0.85, 1.0);
      this.Shoot();
      return;
    }
    let px = [-1.41, -1.41, 1.41, 1.41, 0.0, 0.0];
    let py = [-0.69, 0.69, -0.69, 0.69, -0.70, 0.70];
    let g = this.m_theirs;
    let best = -9.0;
    let aim = this.Towards(this.Nearest());
    let far = 1.0;
    let i = 1;
    while i < 16 {
      let b = this.m_balls[i];
      if b.on && (g == 0 ? i != 8 : (this.Left(g) == 0 ? i == 8 : CPPool.Group(i) == g)) {
        let j = 0;
        while j < 6 {
          // where the cue ball must stand as it meets the ball, for that pocket
          let dx = px[j] - b.x;
          let dy = py[j] - b.y;
          let d = MaxF(0.001, SqrtF(dx * dx + dy * dy));
          let gx = b.x - dx / d * 0.057;
          let gy = b.y - dy / d * 0.057;
          let cx = gx - cue.x;
          let cy = gy - cue.y;
          let c = MaxF(0.001, SqrtF(cx * cx + cy * cy));
          let cut = (cx * dx + cy * dy) / (c * d);
          if cut > 0.30 && this.Clear(cue.x, cue.y, gx, gy, i) && this.Clear(b.x, b.y, px[j], py[j], i) {
            let score = cut * 2.0 - 0.35 * c - 0.55 * d;
            if score > best {
              best = score;
              aim = CPGeo.Rad(CPGeo.Atan2(cy, cx));
              far = c + d / MaxF(0.35, cut);
            }
          }
          j += 1;
        }
      }
      i += 1;
    }
    // a good player, not a machine
    this.m_angle = aim + RandRangeF(-0.012, 0.012);
    this.m_power = ClampF(0.30 + 0.16 * far, 0.32, 0.72);
    this.m_spin = 0.0;
    this.Shoot();
  }

  /// is the way free for a ball from a to b, but for ball "but"?
  private final func Clear(ax: Float, ay: Float, bx: Float, by: Float, but: Int32) -> Bool {
    let dx = bx - ax;
    let dy = by - ay;
    let l = MaxF(0.001, SqrtF(dx * dx + dy * dy));
    let i = 1;
    while i < 16 {
      let o = this.m_balls[i];
      if i != but && o.on {
        let u = ((o.x - ax) * dx + (o.y - ay) * dy) / (l * l);
        if u > 0.0 && u < 1.0 && CPGeo.Dist2D(ax + dx * u, ay + dy * u, o.x, o.y) < 0.0575 { return false; }
      }
      i += 1;
    }
    return true;
  }

  // ------------------------------------------------------------------ the verdict (8-ball's)
  private final func Judge() {
    let s = this.m_shot;
    let me = this.m_turn == 0;
    let g = me ? this.m_mine : this.m_theirs;
    let cleared = g > 0 && this.Left(g) == 0;
    let scratch = ArrayContains(s.down, 0);
    let eight = ArrayContains(s.down, 8);
    let foul = "";
    if scratch {
      foul = "the cue ball dropped";
    } else {
      if s.first < 0 {
        foul = "the cue ball met no ball";
      } else {
        if g > 0 && !cleared && CPPool.Group(s.first) != g { foul = s"the \(s.first) was met first"; }
        if g > 0 && cleared && s.first != 8 { foul = "the 8 must be met first"; }
        if g == 0 && !this.m_break && s.first == 8 { foul = "the 8 may not be met first"; }
        if Equals(foul, "") && !this.m_break && ArraySize(s.down) == 0 && s.rails == 0 { foul = "no ball reached a cushion"; }
      }
    }
    let i = 0;
    while i < 16 {
      this.m_balls[i].x = s.balls[i].x;
      this.m_balls[i].y = s.balls[i].y;
      this.m_balls[i].on = s.balls[i].on;
      i += 1;
    }
    CPLog("pool", s"shot \(this.m_shots) by \(me ? "V" : "the house"): met \(s.first), down \(ArraySize(s.down)), \(s.rails) cushions, \(CPF(s.t, 1)) s, \(s.steps) steps; \(Equals(foul, "") ? "fair" : "foul: " + foul)");
    if eight {
      if this.m_break {
        this.m_balls[8].on = true;
        this.m_balls[8].x = 0.695;
        this.m_balls[8].y = 0.0;
        while !this.Spot(8) { this.m_balls[8].x += 0.01; }
      } else {
        let won = cleared && Equals(foul, "");
        this.Ends(me ? won : !won, me ? (won ? "The 8 is down. You win!" : (cleared ? "The 8 is down, but with a foul: you lose." : "The 8 went down too early: you lose."))
                                     : (won ? "The house sinks the 8 and wins." : "The house sinks the 8 too early: you win!"));
        return;
      }
    }
    let keep = false;
    i = 0;
    while i < ArraySize(s.down) {
      let n = s.down[i];
      if n != 0 && n != 8 && Equals(foul, "") {
        if g == 0 && !this.m_break {
          g = CPPool.Group(n);
          if me {
            this.m_mine = g;
            this.m_theirs = 3 - g;
          } else {
            this.m_theirs = g;
            this.m_mine = 3 - g;
          }
        }
        if this.m_break || CPPool.Group(n) == g { keep = true; }
      }
      i += 1;
    }
    let was = this.m_break;
    this.m_break = false;
    this.m_kitchen = false;
    if NotEquals(foul, "") {
      this.Tell(s"Foul: \(foul). \(this.m_house && me ? "Ball in hand for the house." : "Ball in hand: put the cue ball down.")", 2);
      this.m_hand = true;
      this.m_turn = this.m_house ? 1 - this.m_turn : 0;
      if scratch {
        this.m_balls[0].x = -0.945;
        this.m_balls[0].y = 0.0;
        let k = 0;
        while !this.Free(this.m_balls[0].x, this.m_balls[0].y) && k < 200 {
          this.m_balls[0].x = RandRangeF(-1.2, 0.3);
          this.m_balls[0].y = RandRangeF(-0.5, 0.5);
          k += 1;
        }
        this.m_balls[0].on = true;
      }
    } else {
      this.m_hand = false;
      if keep {
        this.Tell(me ? (was ? "Down on the break. Shoot again." : "Down it goes. Shoot again.") : "The house keeps the table.");
      } else {
        this.m_turn = this.m_house ? 1 - this.m_turn : 0;
        this.Tell(this.m_turn == 0 ? (this.m_house ? "Your turn." : "Nothing down. Your turn again.") : "The house's turn.");
      }
    }
    // alone, one group after the other: when the first is cleared the 8 is next
    this.Lie();
    this.m_angle = this.Towards(this.Nearest());
    this.Next();
  }

  private final func Spot(n: Int32) -> Bool {
    let i = 0;
    while i < 16 {
      if i != n && this.m_balls[i].on && CPGeo.Dist2D(this.m_balls[i].x, this.m_balls[i].y, this.m_balls[n].x, this.m_balls[n].y) < 0.058 { return false; }
      i += 1;
    }
    return true;
  }

  private final func Ends(won: Bool, word: String) {
    if won {
      this.m_wins += 1;
      this.sys.Palm().Sound(2);
    } else {
      this.m_lost += 1;
    }
    this.Tell(word, won ? 1 : 2);
    this.m_phase = 3;
    this.m_since = this.sys.Now();
    this.Lines(false);
    this.sys.Felt().Cue(false, 0.0, 0.0, 0.0, 0.0);
    this.Lie();
    this.sys.Palm().Dirty();
    CPLog("pool", s"\(word) \(this.m_wins) - \(this.m_lost)");
  }

  // ------------------------------------------------------------------ a frame
  public final func Step(dt: Float) {
    if !this.m_open {
      return;
    }
    let now = this.sys.Now();
    let q = CPFelts.Billiard();
    let zb = q[0] + q[1];
    if this.m_phase == 0 || this.m_phase == 4 {
      let b = this.m_balls[0];
      // (in the hand: a little over the cloth, higher where it may not lie)
      this.sys.Felt().Ball(0, b.x, b.y, b.on ? zb + (this.m_hand && this.m_phase == 0 ? (this.m_ok ? 0.03 : 0.075) : 0.0) : q[0] - 0.35);
      let show = b.on && !this.m_hand;
      let back = CPShot.R() + 0.08 + 0.22 * this.m_power;
      this.sys.Felt().Cue(show, b.x - CosF(this.m_angle) * back, b.y - SinF(this.m_angle) * back, zb + 0.004 + 0.011 * this.m_spin, 57.2957795 * this.m_angle);
      if this.m_phase == 0 { this.Line(show); }
      if this.m_phase == 4 && now - this.m_since > 1.6 { this.Think(); }
      return;
    }
    if this.m_phase == 1 {
      if this.m_shot.Run(10) {
        this.m_phase = 2;
        this.m_shown = 0.0;
        this.sys.Felt().Cue(false, 0.0, 0.0, zb, 0.0);
        this.sys.Palm().Sound(0);
      }
      return;
    }
    if this.m_phase == 2 {
      this.m_shown += MinF(dt, 0.1);
      let i = 0;
      while i < 16 {
        if this.m_balls[i].on {
          let p: Vector2;
          let on = this.m_shot.At(i, this.m_shown, p);
          this.sys.Felt().Ball(i, p.X, p.Y, on ? zb : q[0] - 0.35);
        }
        i += 1;
      }
      if this.m_shown > this.m_shot.t + 0.4 { this.Judge(); }
      return;
    }
    if this.m_phase == 3 && now - this.m_since > 5.0 { this.NewRack(); }
  }

  /// the lit pieces on the cloth, or away with them
  private final func Lines(on: Bool) {
    let i = 0;
    while !on && i < ArraySize(this.m_line) {
      this.sys.Felt().Put(this.m_line[i], 0.0, 0.0, -4.0, 0.0, 0.0);
      i += 1;
    }
    if !on { this.m_lineAt = -99.0; }
  }

  /// the way of the cue ball in light on the cloth, a ring where it meets the first ball or the cushion, and that ball's way on
  private final func Line(on: Bool) {
    let f = this.sys.Felt();
    if !on {
      if this.m_lineAt > -90.0 { this.Lines(false); }
      return;
    }
    if this.m_lineAt == this.m_angle {
      return;
    }
    this.m_lineAt = this.m_angle;
    while ArraySize(this.m_line) < 9 {
      let k = ArraySize(this.m_line);
      ArrayPush(this.m_line, f.Own(k == 7 ? CPModels.AimRing() : CPModels.Aim(k < 3 ? 0 : (k < 7 ? k - 2 : 1)), 0.0, 0.0, -4.0, 0.0, 0.0));
    }
    let b = this.m_balls[0];
    let dx = CosF(this.m_angle);
    let dy = SinF(this.m_angle);
    let hit = -1;
    let bt = 99.0;
    let i = 1;
    while i < 16 {
      let o = this.m_balls[i];
      if o.on {
        let ox = o.x - b.x;
        let oy = o.y - b.y;
        let proj = ox * dx + oy * dy;
        let off = ox * ox + oy * oy - proj * proj;
        if proj > 0.0 && off < 0.003249 {
          let t = proj - SqrtF(0.003249 - off);
          if t < bt {
            bt = t;
            hit = i;
          }
        }
      }
      i += 1;
    }
    let X = CPShot.XL() - CPShot.R();
    let Y = CPShot.YL() - CPShot.R();
    let tc = 99.0;
    if dx > 0.0001 { tc = MinF(tc, (X - b.x) / dx); }
    if dx < -0.0001 { tc = MinF(tc, (-X - b.x) / dx); }
    if dy > 0.0001 { tc = MinF(tc, (Y - b.y) / dy); }
    if dy < -0.0001 { tc = MinF(tc, (-Y - b.y) / dy); }
    if hit < 0 || bt > tc {
      hit = -1;
      bt = tc;
    }
    let q = CPFelts.Billiard();
    let z = q[0] + 0.0016;
    let gx = b.x + dx * bt;
    let gy = b.y + dy * bt;
    let way = 57.2957795 * this.m_angle;
    // from the ball's edge on, piece by piece: each as often as it fits
    let long = [0.80, 0.80, 0.80, 0.40, 0.20, 0.10, 0.05];
    let left = MaxF(0.0, bt - CPShot.R());
    let at = CPShot.R();
    i = 0;
    while i < 7 {
      if left >= long[i] - 0.000001 {
        f.Put(this.m_line[i], b.x + dx * at, b.y + dy * at, z, way, 0.0);
        left -= long[i];
        at += long[i];
      } else {
        f.Put(this.m_line[i], 0.0, 0.0, -4.0, 0.0, 0.0);
      }
      i += 1;
    }
    f.Put(this.m_line[7], gx, gy, z, 0.0, 0.0);
    if hit >= 0 {
      let o = this.m_balls[hit];
      let a = CPGeo.Rad(CPGeo.Atan2(o.y - gy, o.x - gx));
      f.Put(this.m_line[8], o.x + CosF(a) * CPShot.R(), o.y + SinF(a) * CPShot.R(), z, 57.2957795 * a, 0.0);
    } else {
      f.Put(this.m_line[8], 0.0, 0.0, -4.0, 0.0, 0.0);
    }
  }
}
