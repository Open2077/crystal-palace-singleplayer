// Crystal Palace -- what lies on the casino's tables, and the view of it: cards dealt from the shoe, chips sliding to their bets, the
// winnings beside them, roulette's wheel and its ball dropping into the number drawn, craps' dice thrown and tumbling to a stop, the
// puck -- the multiplayer palace's own models in the multiplayer palace's own places (Felts.reds). Sit down, and the view goes to your
// own eyes over your hands (Rims.reds; V: from above, across from you, the whole table).
module CrystalPalace

/// one thing on a table: an entity of the game's own with one model
public class CPItem extends IScriptable {
  public let key: Int32;
  public let model: Int32;
  public let size: Float;
  public let id: EntityID;
  public let asked: Float;
  public let tries: Int32;
  public let made: Bool;
  public let want: Bool;
  public let free: Bool;               // moved by its game's own hand (the wheel, the ball, the dice)
  public let at: Vector4;              // now, in the world
  public let yaw: Float;
  public let pitch: Float;
  public let roll: Float;
  public let from: Vector4;
  public let fromYaw: Float;
  public let to: Vector4;
  public let toYaw: Float;
  public let u: Float;                 // how far it has slid: 1 it lies there
  public let long: Float;
  public let hop: Float;
  public let wait: Float;              // seconds until it sets off
  public let turned: Bool;             // it takes the place of another (a card turned over): that one goes when this one is there
  public let old: EntityID;
}

public class CPFelt extends IScriptable {
  public let sys: wref<CPSystem>;
  private let m_felts: ref<CPFelts>;
  private let m_items: array<ref<CPItem>>;
  private let m_own: array<ref<CPItem>>;  // what V's hand plays with (Palm.reds), the machines' reels: each moved by who made it
  private let m_table: Int32;           // the table V sits at; -1 none
  private let m_seat: Int32;
  private let m_place: CPFeltPlace;
  private let m_eye: ref<CPEye>;        // the view of the table (Eye.reds)
  private let m_hostAt: Float;
  private let m_openAt: Float;          // when it opened; it is looked at once: does the picture really come from there?
  private let m_looked: Bool;
  private let m_eyeAt: Vector4;         // where it is and what it looks at: now, from, to
  private let m_eyeOn: Vector4;
  private let m_eyeFov: Float;
  private let m_fromAt: Vector4;
  private let m_fromOn: Vector4;
  private let m_fromFov: Float;
  private let m_toAt: Vector4;
  private let m_toOn: Vector4;
  private let m_toFov: Float;
  private let m_swing: Float;           // how far it has come; 1 it stands
  private let m_swings: Float;          // in so many seconds
  private let m_view: Int32;            // V's choice: 0 V's own eyes over the hands, 1 from above, 2 from across, 3 the whole table
  private let m_shot: Int32;            // what is shown: 0 .. 3, 4 the wheel, 5 the dice
  private let m_on: Bool;
  // roulette: a spin
  private let m_spin: Float;            // seconds into it; -1 none
  private let m_long: Float;
  private let m_number: Int32;
  private let m_wheel0: Float;
  private let m_wheel1: Float;
  // craps: a throw
  private let m_roll: Float;
  private let m_rest: array<Float>;     // x, y, yaw of the two
  private let m_throw: Int32;
  // the wheels and the pool balls on the tables round V
  private let m_round: array<Int32>;
  private let m_lookAt: Float;
  private let m_queue: Int32;           // things set off one after the other

  public final func Init(sys: ref<CPSystem>) {
    this.sys = sys;
    this.m_eye = new CPEye();
    this.m_eye.Init(n"CrystalPalace.Felt");
    this.m_table = -1;
    this.m_spin = -1.0;
    this.m_roll = -1.0;
    this.m_felts = new CPFelts();
    this.m_felts.Fill();
  }

  public final func Tables() -> ref<CPFelts> = this.m_felts
  public final func Place() -> CPFeltPlace = this.m_place
  public final func Seat() -> Int32 = this.m_seat
  public final func Kind() -> Int32 = this.m_place.kind
  public final func Least() -> Int32 = this.m_place.least
  public final func Most() -> Int32 = this.m_place.most
  public final func Seated() -> Bool = this.m_table >= 0
  public final func Busy() -> Bool {
    if this.m_table >= 0 { return true; }
    return false;
  }

  public final static func Key(what: Int32, a: Int32, b: Int32) -> Int32 = what * 10000 + a * 100 + b

  /// the nearest table of these kinds, within so many metres; -1 none
  public final func Nearest(at: Vector4, lo: Int32, hi: Int32, reach: Float) -> Int32 {
    let best = -1;
    let least = reach;
    let i = 0;
    while i < ArraySize(this.m_felts.tables) {
      let t = this.m_felts.tables[i];
      if t.kind >= lo && t.kind <= hi && AbsF(t.z - at.Z) < 2.0 {
        let d = CPGeo.Dist2D(at.X, at.Y, t.x, t.y);
        if d < least {
          least = d;
          best = i;
        }
      }
      i += 1;
    }
    return best;
  }

  /// (the self-test) where V stands to sit down at a table's first seat, and the way they look
  public final func BySeat(table: Int32) -> Vector4 {
    let t = this.m_felts.tables[table];
    let m = CPFelt.Middle(t.kind);
    let q = CPFelts.Seats(t.kind);
    let far = MaxF(CPGeo.Dist2D(q[0], q[1], m.X, m.Y), 0.1);
    let p = CPFelt.Out(t, q[0] + (q[0] - m.X) / far * 0.5, q[1] + (q[1] - m.Y) / far * 0.5, 0.03);
    let o = CPFelt.Out(t, m.X, m.Y, 0.0);
    p.W = CPGeo.Atan2(p.X - o.X, o.Y - p.Y);
    return p;
  }

  // ------------------------------------------------------------------ places: a table's own frame, and the world
  public final static func Out(t: CPFeltPlace, x: Float, y: Float, z: Float) -> Vector4 {
    let a = CPGeo.Rad(t.yaw);
    let c = CosF(a);
    let s = SinF(a);
    return CPGeo.V(t.x + x * c - y * s, t.y + x * s + y * c, t.z + z, 1.0);
  }

  public final static func RotX(x: Float, y: Float, deg: Float) -> Float = x * CosF(CPGeo.Rad(deg)) - y * SinF(CPGeo.Rad(deg))
  public final static func RotY(x: Float, y: Float, deg: Float) -> Float = x * SinF(CPGeo.Rad(deg)) + y * CosF(CPGeo.Rad(deg))

  // ------------------------------------------------------------------ things
  private final func Find(key: Int32) -> ref<CPItem> {
    let i = 0;
    while i < ArraySize(this.m_items) {
      if this.m_items[i].key == key { return this.m_items[i]; }
      i += 1;
    }
    return null;
  }

  private final func Ask(it: ref<CPItem>) {
    let spec = new StaticEntitySpec();
    spec.templatePath = CPStage.Host();
    spec.position = it.at;
    spec.orientation = CPGeo.Turn(it.yaw, it.pitch, it.roll);
    spec.attached = true;
    spec.tags = [n"CrystalPalace", n"CrystalPalace.Item", StringToName(s"cpm.\(it.model)"), StringToName(s"cps.\(RoundF(it.size * 100.0))")];
    it.id = GameInstance.GetStaticEntitySystem().SpawnEntity(spec);
    it.asked = this.sys.Now();
    it.made = false;
  }

  /// the game puts one together: its model is in its tags
  public final static func OnItem(e: ref<Entity>) {
    let tags = GameInstance.GetStaticEntitySystem().GetTags(e.GetEntityID());
    let model = -1;
    let size = 1.0;
    let i = 0;
    while i < ArraySize(tags) {
      let w = NameToString(tags[i]);
      if StrBeginsWith(w, "cpm.") { model = StringToInt(StrMid(w, 4)); }
      if StrBeginsWith(w, "cps.") { size = Cast<Float>(StringToInt(StrMid(w, 4))) / 100.0; }
      i += 1;
    }
    if model < 0 {
      return;
    }
    let m = CPStage.NewMesh(900, n"cp_item", CPModels.Path(model), n"default");
    let v: Vector3;
    v.X = size;
    v.Y = size;
    v.Z = size;
    m.visualScale = v;
    m.autoHideDistance = 60.0;
    e.AddComponent(m);
  }

  private final func Drop(i: Int32) {
    if this.m_items[i].turned { GameInstance.GetStaticEntitySystem().DespawnEntity(this.m_items[i].old); }
    GameInstance.GetStaticEntitySystem().DespawnEntity(this.m_items[i].id);
    ArrayErase(this.m_items, i);
  }

  private final func Set(it: ref<CPItem>, at: Vector4, yaw: Float, pitch: Float, roll: Float) {
    it.at = at;
    it.yaw = yaw;
    it.pitch = pitch;
    it.roll = roll;
    let e = GameInstance.GetStaticEntitySystem().GetEntity(it.id);
    if IsDefined(e) && e.IsAttached() {
      let t: WorldTransform;
      WorldTransform.SetPosition(t, at);
      WorldTransform.SetOrientation(t, CPGeo.Turn(yaw, pitch, roll));
      e.SetWorldTransform(t);
    }
  }

  /// a thing wanted at x, y, z of V's table, coming from fx, fy, fz (nothing: it is simply there)
  public final func Lay(key: Int32, model: Int32, x: Float, y: Float, z: Float, yaw: Float, opt comes: Bool, opt fx: Float, opt fy: Float, opt fz: Float, opt long: Float) {
    this.LayAt(this.m_place, key, model, 1.0, x, y, z, yaw, comes, fx, fy, fz, long, false);
  }

  private final func LayAt(t: CPFeltPlace, key: Int32, model: Int32, size: Float, x: Float, y: Float, z: Float, yaw: Float, comes: Bool, fx: Float, fy: Float, fz: Float, long: Float, free: Bool) {
    let to = CPFelt.Out(t, x, y, z);
    let way = CPGeo.Wrap(t.yaw + yaw);
    let it = this.Find(key);
    let over: ref<CPItem>;
    if IsDefined(it) && it.model != model {
      ArrayRemove(this.m_items, it);
      if it.turned { GameInstance.GetStaticEntitySystem().DespawnEntity(it.old); }
      over = it;
      it = null;
    }
    if !IsDefined(it) {
      let slides = comes && !IsDefined(over);
      it = new CPItem();
      it.key = key;
      it.model = model;
      it.size = size;
      if IsDefined(over) {
        it.turned = true;
        it.old = over.id;
      }
      it.at = slides ? CPFelt.Out(t, fx, fy, fz) : to;
      it.yaw = way;
      it.from = it.at;
      it.fromYaw = way;
      it.to = to;
      it.toYaw = way;
      it.u = slides ? 0.0 : 1.0;
      it.long = long > 0.0 ? long : 0.35;
      if slides && model <= CPModels.Back() {
        it.wait = Cast<Float>(this.m_queue) * 0.24;
        this.m_queue += 1;
      }
      it.hop = 0.02;
      it.free = free;
      ArrayPush(this.m_items, it);
      this.Ask(it);
    } else {
      if !it.free && (AbsF(it.to.X - to.X) + AbsF(it.to.Y - to.Y) + AbsF(it.to.Z - to.Z) > 0.0006 || AbsF(CPGeo.Wrap(it.toYaw - way)) > 0.5) {
        it.from = it.at;
        it.fromYaw = it.yaw;
        it.to = to;
        it.toYaw = way;
        it.u = 0.0;
        it.long = 0.26;
        it.hop = 0.0;
      }
    }
    it.want = true;
  }

  /// a thing of V's own hand on this table: it stays until Away, and moves when Put says so
  public final func Own(model: Int32, x: Float, y: Float, z: Float, yaw: Float, pitch: Float) -> ref<CPItem> {
    let it = new CPItem();
    it.key = -1;
    it.model = model;
    it.size = 1.0;
    it.free = true;
    it.u = 1.0;
    it.at = CPFelt.Out(this.m_place, x, y, z);
    it.yaw = CPGeo.Wrap(this.m_place.yaw + yaw);
    it.pitch = pitch;
    ArrayPush(this.m_own, it);
    this.Ask(it);
    return it;
  }

  public final func Put(it: ref<CPItem>, x: Float, y: Float, z: Float, yaw: Float, pitch: Float) {
    let at = CPFelt.Out(this.m_place, x, y, z);
    let way = CPGeo.Wrap(this.m_place.yaw + yaw);
    if AbsF(at.X - it.at.X) + AbsF(at.Y - it.at.Y) + AbsF(at.Z - it.at.Z) > 0.00005 || AbsF(CPGeo.Wrap(way - it.yaw)) + AbsF(pitch - it.pitch) > 0.005 { this.Set(it, at, way, pitch, 0.0); }
  }

  public final func Away(it: ref<CPItem>) {
    if ArrayContains(this.m_own, it) {
      ArrayRemove(this.m_own, it);
      GameInstance.GetStaticEntitySystem().DespawnEntity(it.id);
    }
  }

  /// what follows is all that lies on V's table; Done() clears the rest away
  public final func Begin() {
    this.m_queue = 0;
    let i = 0;
    while i < ArraySize(this.m_items) {
      this.m_items[i].want = this.m_items[i].key >= 9000000;       // (what stands on the tables round about stays)
      i += 1;
    }
  }

  /// what the game itself moves (the wheel, its ball, the dice) stays where it is
  public final func Keep() {
    let i = 0;
    while i < ArraySize(this.m_items) {
      if this.m_items[i].free { this.m_items[i].want = true; }
      i += 1;
    }
  }

  public final func Done() {
    let i = ArraySize(this.m_items) - 1;
    while i >= 0 {
      if !this.m_items[i].want { this.Drop(i); }
      i -= 1;
    }
  }

  /// a column of chips worth so much: the biggest at the bottom, eight pieces at most; how high it is
  public final func Chips(what: Int32, a: Int32, amount: Int32, x: Float, y: Float, z: Float, fx: Float, fy: Float, fz: Float) -> Float {
    let values = [1, 5, 25, 100, 500, 1000, 5000];
    let left = amount;
    let at = z;
    let i = 0;
    let v = 6;
    while v >= 0 && i < 8 {
      let n = left / values[v];
      left -= n * values[v];
      while n > 0 && i < 8 {
        let k = Min(5, n);
        this.Lay(CPFelt.Key(what, a, i), CPModels.Chips(v, k), x, y, at, Cast<Float>((i * 41 + values[v]) % 360), true, fx, fy, fz);
        at += Cast<Float>(k) * 0.0036;
        n -= k;
        i += 1;
      }
      v -= 1;
    }
    return at - z;
  }

  // ------------------------------------------------------------------ V sits down, gets up
  public final func Sit(table: Int32, at: Vector4) {
    this.Rise();
    this.m_table = table;
    this.m_place = this.m_felts.tables[table];
    // the nearest of its seats
    let s = CPFelts.Seats(this.m_place.kind);
    let least = 99.0;
    let i = 0;
    while i < ArraySize(s) / 2 {
      let p = CPFelt.Out(this.m_place, s[i * 2], s[i * 2 + 1], 0.0);
      let d = CPGeo.Dist2D(at.X, at.Y, p.X, p.Y);
      if d < least {
        least = d;
        this.m_seat = i;
      }
      i += 1;
    }
    this.Dress(table, false);
    ArrayRemove(this.m_round, table);
    this.Settle();
  }

  /// at a slot machine: V's stool, which game it is, and the way the machine faces
  public final func SitAt(stool: Vector4, yaw: Float) {
    this.Rise();
    this.m_table = 100000;
    let far = CPFelts.Seats(7);
    let a = CPGeo.Rad(yaw);
    this.m_place.kind = 7;
    this.m_place.eye = 1.40;
    this.m_place.x = stool.X + SinF(a) * far[1];
    this.m_place.y = stool.Y - CosF(a) * far[1];
    this.m_place.z = stool.Z;
    this.m_place.yaw = yaw;
    this.m_place.least = 10;
    this.m_place.most = 2000;
    this.m_place.room = 0;
    this.m_seat = 0;
    this.Settle();
  }

  /// at one of the security consoles (Vanta.reds): its own spot on the floor, and which way its person looks back at the desk from
  public final func Before(at: Vector4, yaw: Float) {
    this.Rise();
    this.m_table = 100001;
    this.m_place.kind = 8;
    this.m_place.eye = 1.22;
    this.m_place.x = at.X;
    this.m_place.y = at.Y;
    this.m_place.z = at.Z;
    this.m_place.yaw = yaw;
    this.m_place.least = 0;
    this.m_place.most = 0;
    this.m_place.room = 0;
    this.m_seat = 0;
    this.Settle();
  }

  /// the view stands where it is to stand
  public final func Still() -> Bool = this.m_on && this.m_swing >= 1.0

  private final func Settle() {
    this.m_view = 0;
    this.m_shot = 0;
    this.m_on = false;
    this.m_swing = 1.0;
    this.m_looked = false;
    this.m_hidden = false;
    this.m_goneAt = 0.0;
    this.m_hostAt = this.sys.Now();
    let look: Vector4;
    let fov: Float;
    this.m_eyeAt = this.Shot(0, look, fov);
    this.m_eyeOn = look;
    this.m_eyeFov = fov;
    this.m_eye.Make(this.m_eyeAt, this.Yaw(), this.Pitch(), fov);
    CPLog("felt", s"seat \(this.m_seat + 1) at table \(this.m_table), kind \(this.m_place.kind), \(CPFelts.Room(this.m_place.room)), at \(CPV(CPGeo.V(this.m_place.x, this.m_place.y, this.m_place.z, 1.0))); the view from \(CPV(this.m_eyeAt))");
  }

  /// the game puts the view's empty thing together
  public final func OnFelt(e: ref<Entity>) {
    this.m_eye.OnAssemble(e);
  }

  public final func Rise() {
    if this.m_table < 0 {
      return;
    }
    this.m_eye.Shut(0.5);
    if this.m_hidden {
      this.m_hidden = false;
      this.sys.Unseen(false);
    }
    this.m_on = false;
    this.m_table = -1;
    this.m_spin = -1.0;
    this.m_roll = -1.0;
    let i = ArraySize(this.m_items) - 1;
    while i >= 0 {
      if this.m_items[i].key < 9000000 { this.Drop(i); }
      i -= 1;
    }
    i = ArraySize(this.m_own) - 1;
    while i >= 0 {
      this.Away(this.m_own[i]);
      i -= 1;
    }
    this.m_goneAt = this.sys.Now();
  }

  private let m_goneAt: Float;
  private let m_hidden: Bool;           // V's body is out of the picture

  // ------------------------------------------------------------------ the views
  /// where a view stands and what it looks at (the multiplayer palace's own shots: its client/camera.lua)
  private final func Shot(which: Int32, out look: Vector4, out fov: Float) -> Vector4 {
    let at = this.Stand(which, look, fov);
    // (the views are made for 16:9; a picture less wide than that -- 16:10, 4:3 -- shows as much to the sides and more above and below)
    let wide = this.sys.Screen().Aspect();
    if wide < 0.5 { wide = 1.7778; }
    fov = 2.0 * CPGeo.Atan2(TanF(CPGeo.Rad(fov) * 0.5) * MaxF(1.0, MinF(1.5, 1.7778 / wide)), 1.0);
    return at;
  }

  private final func Stand(which: Int32, out look: Vector4, out fov: Float) -> Vector4 {
    let t = this.m_place;
    let k = t.kind;
    if k == 8 {
      // up to the console's middle monitor (the multiplayer palace's open77_vantaos/shared/config.lua: desk)
      look = CPFelt.Out(t, 0.0, -0.50, 1.2175);
      fov = 45.0;
      return CPFelt.Out(t, 0.0, 0.42, 1.2275);
    }
    let mid = CPFelt.Middle(k);
    let c = CPFelt.Out(t, mid.X, mid.Y, mid.Z);
    let q = CPFelts.Seats(k);
    let s = CPFelt.Out(t, q[this.m_seat * 2], q[this.m_seat * 2 + 1], 0.0);
    let dx = c.X - s.X;
    let dy = c.Y - s.Y;
    let d = SqrtF(dx * dx + dy * dy);
    dx = dx / d;
    dy = dy / d;
    let rx = dy;
    let ry = -dx;
    let eye = t.z + t.eye;
    let big = k == 4 || k == 5;
    if which == 0 {
      // V's own eyes over the hands: every seat's, found so that all V plays with is in the picture
      let a = CPRims.Of(k);
      let long = RoundF(a[0]) * 5 + RoundF(a[1]) * 3 + 6;
      let n = 2 + (this.m_seat + 1) * long - 6;
      look = CPFelt.Out(t, a[n + 3], a[n + 4], a[n + 5]);
      fov = CPRims.Fov(k);
      return CPFelt.Out(t, a[n], a[n + 1], a[n + 2]);
    }
    if which == 4 {
      let w = CPFelts.WheelSet();
      let h = CPFelt.Out(t, w[0], w[1], w[2]);
      look = CPGeo.V(h.X, h.Y, h.Z + 0.05, 1.0);
      fov = 48.0;
      return CPGeo.V(h.X - dx * 0.38, h.Y - dy * 0.38, h.Z + 0.95, 1.0);
    }
    if which == 5 {
      let p = CPFelts.Dice();
      let n = ArraySize(p) - 9;
      look = CPFelt.Out(t, (p[n] + p[n + 1]) * 0.5, (p[n + 2] + p[n + 3]) * 0.5, p[n + 5]);
      fov = 46.0;
      return CPGeo.V(look.X - dx * 0.62, look.Y - dy * 0.62, look.Z + 0.92, 1.0);
    }
    if k == 7 {
      // a slot machine: what pays, from the side, the bank
      if which == 1 {
        let r = CPRims.Drums();
        look = CPFelt.Out(t, 0.0, r[8], r[9]);
        fov = r[10];
        return CPFelt.Out(t, 0.0, r[6], r[7]);
      }
      if which == 2 {
        look = CPGeo.V(c.X, c.Y, c.Z + 0.3, 1.0);
        fov = 50.0;
        return CPGeo.V(c.X - dx * 1.2 + rx * 1.1, c.Y - dy * 1.2 + ry * 1.1, c.Z + 0.45, 1.0);
      }
      look = CPGeo.V(c.X, c.Y, c.Z + 0.1, 1.0);
      fov = 52.0;
      return CPGeo.V(s.X - dx * 1.3 - rx * 1.6, s.Y - dy * 1.3 - ry * 1.6, eye + 0.9, 1.0);
    }
    if k == 6 {
      // pool: every view goes under the lamp: along the table from its head, from across, from a corner
      let ax = CPFelt.Out(t, 1.0, 0.0, 0.0);
      let lx = ax.X - t.x;
      let ly = ax.Y - t.y;
      if which == 1 {
        look = CPGeo.V(c.X - lx * 0.10, c.Y - ly * 0.10, c.Z, 1.0);
        fov = 48.0;
        return CPGeo.V(c.X - lx * 2.60 - dx * 0.78, c.Y - ly * 2.60 - dy * 0.78, c.Z + 0.95, 1.0);
      }
      if which == 2 {
        look = CPGeo.V(c.X + dx * 0.2, c.Y + dy * 0.2, c.Z - 0.1, 1.0);
        fov = 58.0;
        return CPGeo.V(c.X + dx * 1.73, c.Y + dy * 1.73, c.Z + 1.45, 1.0);
      }
      look = c;
      fov = 50.0;
      return CPGeo.V(c.X - lx * 2.5 - dx * 1.6, c.Y - ly * 2.5 - dy * 1.6, c.Z + 1.35, 1.0);
    }
    if which == 1 {
      look = CPGeo.V(c.X + dx * 0.05, c.Y + dy * 0.05, c.Z, 1.0);
      fov = big ? 62.0 : 55.0;
      return CPGeo.V(c.X - dx * 0.30, c.Y - dy * 0.30, c.Z + (big ? 3.4 : 2.45), 1.0);
    }
    if which == 2 {
      look = CPGeo.V(s.X, s.Y, c.Z + 0.15, 1.0);
      fov = 52.0;
      return CPGeo.V(c.X + dx * (big ? 1.9 : 1.45), c.Y + dy * (big ? 1.9 : 1.45), eye + 0.35, 1.0);
    }
    let a = CPGeo.Rad(38.0);
    let wx = dx * CosF(a) - dy * SinF(a);
    let wy = dx * SinF(a) + dy * CosF(a);
    let far = big ? 3.6 : 2.9;
    look = c;
    fov = 58.0;
    return CPGeo.V(c.X - wx * far, c.Y - wy * far, c.Z + (big ? 2.4 : 1.9), 1.0);
  }

  /// the middle of a felt, in its own frame
  public final static func Middle(kind: Int32) -> Vector4 {
    let a: array<Float>;
    switch kind {
      case 0: a = CPFelts.JackA(); return CPGeo.V(a[ArraySize(a) - 2], a[ArraySize(a) - 1], 0.813, 1.0);
      case 1: a = CPFelts.JackB(); return CPGeo.V(a[ArraySize(a) - 2], a[ArraySize(a) - 1], 0.813, 1.0);
      case 2: a = CPFelts.WheelSet(); return CPGeo.V(a[9], a[10], 1.02, 1.0);
      case 3: a = CPFelts.Punto(); return CPGeo.V(a[ArraySize(a) - 2], a[ArraySize(a) - 1], 0.813, 1.0);
      case 4: return CPGeo.V(0.0, 0.0, 0.7285, 1.0);
      case 5: return CPGeo.V(0.0, 0.0, 0.745, 1.0);
      case 7: return CPGeo.V(0.0, 0.0, 1.3, 1.0);
    }
    return CPGeo.V(0.0, 0.0, 0.8, 1.0);
  }

  // (a camera's angle is the height of its picture: held against the rocket's outline in the game's own pictures, 2 January 2027)
  private final func Yaw() -> Float = CPGeo.Atan2(this.m_eyeAt.X - this.m_eyeOn.X, this.m_eyeOn.Y - this.m_eyeAt.Y)

  private final func Pitch() -> Float {
    let dx = this.m_eyeOn.X - this.m_eyeAt.X;
    let dy = this.m_eyeOn.Y - this.m_eyeAt.Y;
    return CPGeo.Atan2(this.m_eyeOn.Z - this.m_eyeAt.Z, SqrtF(dx * dx + dy * dy));
  }

  /// a point of the world as the table's view sees it: x and y from -1 to 1 over the picture, z how far before the eye (0 and less: behind it);
  /// w 0: the table has no view of its own now
  public final func Sees(p: Vector4) -> Vector4 {
    let o: Vector4;
    if !this.m_on {
      return o;
    }
    let fx = this.m_eyeOn.X - this.m_eyeAt.X;
    let fy = this.m_eyeOn.Y - this.m_eyeAt.Y;
    let fz = this.m_eyeOn.Z - this.m_eyeAt.Z;
    let flat = MaxF(0.0001, SqrtF(fx * fx + fy * fy));
    let far = SqrtF(flat * flat + fz * fz);
    let rx = fy / flat;
    let ry = -fx / flat;
    fx = fx / far;
    fy = fy / far;
    fz = fz / far;
    let dx = p.X - this.m_eyeAt.X;
    let dy = p.Y - this.m_eyeAt.Y;
    let dz = p.Z - this.m_eyeAt.Z;
    let deep = dx * fx + dy * fy + dz * fz;
    o.Z = deep;
    o.W = 1.0;
    if deep < 0.01 {
      o.Z = MinF(0.0, deep);
      return o;
    }
    let half = TanF(CPGeo.Rad(this.m_eyeFov) * 0.5) * deep;
    o.X = (dx * rx + dy * ry) / (half * MaxF(0.5, this.sys.Screen().Aspect()));
    o.Y = (dz * (rx * fy - ry * fx) + (dx * ry - dy * rx) * fz) / half;
    return o;
  }

  /// once, as the view stands: does the picture really come from there? If not, it is played from V's own eyes: never again from under the city
  private final func LookOnce() {
    this.m_looked = true;
    let off = this.m_eye.Off();
    let c = CPFelt.Middle(this.m_place.kind);
    let mid = CPFelt.Out(this.m_place, c.X, c.Y, c.Z);
    let mine = this.Sees(mid);
    let game = GameInstance.GetCameraSystem(GetGameInstance()).ProjectPoint(mid);
    let own = this.m_eye.Astray();
    CPLog("felt", s"the picture is taken \(CPF(off, 2)) m from the view's place, its camera stands \(CPF(own, 2)) m from it (moved anew \(this.m_eye.Pushes()) times); the middle of the table at \(CPF(mine.X, 3)) \(CPF(mine.Y, 3)) of the picture, by the game \(CPF(game.X, 3)) \(CPF(game.Y, 3))");
    if off > 30.0 || own > 30.0 {
      CPLog("felt", "THE GAME SHOWS ANOTHER PLACE: played from V's own eyes");
      this.OwnEyes();
    }
  }

  /// the table's own view given up: V's own eyes, turned to the table
  private final func OwnEyes() {
    this.m_eye.Shut(0.2);
    this.m_on = false;
    this.m_hostAt = this.sys.Now() + 100000.0;
    if this.m_hidden {
      this.m_hidden = false;
      this.sys.Unseen(false);
    }
    let v = this.sys.Player();
    let p = v.GetWorldPosition();
    GameInstance.GetTeleportationFacility(this.sys.Game()).Teleport(v, p, CPGeo.Facing(CPGeo.Atan2(p.X - this.m_place.x, this.m_place.y - p.Y)));
    this.sys.Palm().Swings(1.0);
  }

  private final func Show(which: Int32, seconds: Float) {
    if !this.m_eye.There() {
      return;
    }
    let look: Vector4;
    let fov: Float;
    let at = this.Shot(which, look, fov);
    this.m_shot = which;
    this.m_toAt = at;
    this.m_toOn = look;
    this.m_toFov = fov;
    this.sys.Palm().Swings(seconds);
    if this.m_on {
      // one eye, which goes over there
      this.m_fromAt = this.m_eyeAt;
      this.m_fromOn = this.m_eyeOn;
      this.m_fromFov = this.m_eyeFov;
      this.m_swing = 0.0;
      this.m_swings = MaxF(0.05, seconds);
      return;
    }
    this.m_eyeAt = at;
    this.m_eyeOn = look;
    this.m_eyeFov = fov;
    this.m_swing = 1.0;
    this.Aim();
    this.m_eye.Open(seconds);
    this.m_on = true;
    this.m_openAt = this.sys.Now() + seconds;
    this.m_hidden = true;
    this.sys.Unseen(true);
  }

  private final func Aim() {
    this.m_eye.Put(this.m_eyeAt, this.Yaw(), this.Pitch(), this.m_eyeFov);
  }

  private final static func Mix(a: Vector4, b: Vector4, u: Float) -> Vector4 = CPGeo.V(a.X + (b.X - a.X) * u, a.Y + (b.Y - a.Y) * u, a.Z + (b.Z - a.Z) * u, 1.0)

  private final func Swing(dt: Float) {
    this.m_swing = MinF(1.0, this.m_swing + dt / this.m_swings);
    let u = CPGeo.SS(this.m_swing);
    this.m_eyeAt = CPFelt.Mix(this.m_fromAt, this.m_toAt, u);
    this.m_eyeOn = CPFelt.Mix(this.m_fromOn, this.m_toOn, u);
    this.m_eyeFov = this.m_fromFov + (this.m_toFov - this.m_fromFov) * u;
    this.Aim();
  }

  public final func NextView() {
    if this.m_table >= 0 {
      this.m_view = (this.m_view + 1) % 4;
      if this.m_shot < 4 { this.Show(this.m_view, 0.65); }
    }
  }

  /// one of the views, or back to V's own eyes from it
  public final func View(which: Int32) {
    if this.m_table >= 0 {
      this.m_view = this.m_view == which ? 0 : which;
      if this.m_shot < 4 { this.Show(this.m_view, 0.65); }
    }
  }

  // ------------------------------------------------------------------ roulette's wheel and ball
  private final static func Order(n: Int32) -> Int32 {
    let o = CPFelts.WheelOrder();
    let i = 0;
    while i < ArraySize(o) {
      if o[i] == n { return i; }
      i += 1;
    }
    return 0;
  }

  /// the wheel turns, the ball will fall into n after so many seconds
  public final func Spin(n: Int32, seconds: Float) {
    this.m_number = n;
    this.m_long = seconds;
    this.m_wheel0 = this.m_wheel1;
    this.m_spin = 0.0;
    this.LayAt(this.m_place, CPFelt.Key(2, 1, 0), CPModels.Pea(), 1.0, 0.0, 0.0, 1.0, 0.0, false, 0.0, 0.0, 0.0, 0.0, true);
    this.Show(4, 0.8);
  }

  public final func Spun() {
    if this.m_shot == 4 { this.Show(this.m_view, 0.9); }
  }

  private final func Turned(u: Float) -> Float {
    let e = 1.0 - (1.0 - u) * (1.0 - u);
    return this.m_wheel0 + 3.0 * 360.0 * e;
  }

  private final func Wheeling() {
    let w = CPFelts.WheelSet();
    let u = CPGeo.Clamp01(this.m_spin / this.m_long);
    let turn = this.Turned(u);
    let it = this.Find(CPFelt.Key(2, 0, 0));
    if IsDefined(it) { this.Set(it, CPFelt.Out(this.m_place, w[0], w[1], w[2]), CPGeo.Wrap(this.m_place.yaw + turn - 360.0 * Cast<Float>(FloorF(turn / 360.0))), 0.0, 0.0); }
    let ball = this.Find(CPFelt.Key(2, 1, 0));
    let pocket = Cast<Float>(CPFelt.Order(this.m_number)) * 360.0 / 37.0;
    let fall = 0.82;
    let a = turn + w[3] + pocket;
    let r = w[4];
    let z = w[5];
    if u < fall {
      let land = this.Turned(fall) + w[3] + pocket;
      let g = 1.0 - (1.0 - u / fall) * (1.0 - u / fall);
      a = land - 8.0 * 360.0 * (g - 1.0);
      r = w[6];
      z = w[7];
      if u > 0.55 {
        let t = (u - 0.55) / (fall - 0.55);
        let m = t * t * (3.0 - 2.0 * t);
        r = w[6] + (w[4] - w[6]) * m;
        z = w[7] + (w[5] - w[7]) * m;
        if u > 0.70 {
          let b = (u - 0.70) / (fall - 0.70);
          z += 0.012 * AbsF(SinF(3.14159265 * 4.0 * b)) * (1.0 - b);
        }
      }
    }
    a = a - 360.0 * Cast<Float>(FloorF(a / 360.0));
    if IsDefined(ball) { this.Set(ball, CPFelt.Out(this.m_place, w[0] + r * CosF(CPGeo.Rad(a)), w[1] + r * SinF(CPGeo.Rad(a)), w[2] + z), 0.0, 0.0, 0.0); }
    if u >= 1.0 {
      this.m_wheel1 = turn - 360.0 * Cast<Float>(FloorF(turn / 360.0));
      this.m_spin = -1.0;
    }
  }

  // ------------------------------------------------------------------ craps' dice
  public final func Throw(d1: Int32, d2: Int32) {
    let p = CPFelts.Dice();
    let n = ArraySize(p) - 9;
    let i = ArraySize(this.m_items) - 1;
    while i >= 0 {
      if this.m_items[i].key / 10000 == 41 { this.Drop(i); }
      i -= 1;
    }
    let x = p[n] + RandF() * MaxF(0.02, p[n + 1] - p[n] - 0.05);
    let y = p[n + 2] + RandF() * (p[n + 3] - p[n + 2]);
    let a = CPGeo.Rad(RandRangeF(35.0, 85.0) * (RandF() < 0.5 ? -1.0 : 1.0));
    let d = 0.0422 * RandRangeF(1.3, 2.0);
    this.m_rest = [x, y, RandRangeF(0.0, 360.0), x + CosF(a) * d, y + SinF(a) * d, RandRangeF(0.0, 360.0)];
    this.m_roll = 0.0;
    this.m_throw += 1;
    this.LayAt(this.m_place, CPFelt.Key(41, 1, this.m_throw % 2), CPModels.Die(d1), 2.2, p[n + 4], 0.0, p[n + 5] + 0.05, 0.0, false, 0.0, 0.0, 0.0, 0.0, true);
    this.LayAt(this.m_place, CPFelt.Key(41, 2, this.m_throw % 2), CPModels.Die(d2), 2.2, p[n + 4], 0.1, p[n + 5] + 0.05, 0.0, false, 0.0, 0.0, 0.0, 0.0, true);
    this.Show(5, 0.7);
  }

  /// between the two where they came to rest
  public final func Rest() -> Vector4 {
    let p = CPFelts.Dice();
    return ArraySize(this.m_rest) < 6 ? CPGeo.V(0.0, 0.0, 0.0, 1.0) : CPGeo.V((this.m_rest[0] + this.m_rest[3]) * 0.5, (this.m_rest[1] + this.m_rest[4]) * 0.5, p[ArraySize(p) - 4], 1.0);
  }

  public final func Thrown() {
    if this.m_shot == 5 { this.Show(this.m_view, 0.9); }
  }

  private final func Rolling() {
    let p = CPFelts.Dice();
    let n = ArraySize(p) - 9;
    let u = CPGeo.Clamp01(this.m_roll / 1.9);
    let i = 0;
    while i < 2 {
      let it = this.Find(CPFelt.Key(41, i + 1, this.m_throw % 2));
      if IsDefined(it) {
        let e = 1.0 - (1.0 - u) * (1.0 - u);
        let sx = p[n + 4] - 0.02 * Cast<Float>(i);
        let sy = i == 0 ? -0.03 : 0.04;
        let x = sx + (this.m_rest[i * 3] - sx) * e;
        let y = sy + (this.m_rest[i * 3 + 1] - sy) * e;
        let hop = 0.22 * AbsF(SinF(3.14159265 * 3.0 * u)) * PowF(1.0 - u, 1.6);
        let yaw = this.m_place.yaw + this.m_rest[i * 3 + 2] + (1.0 - e) * (900.0 + 170.0 * Cast<Float>(i + 1));
        let pitch = (1.0 - e) * (1080.0 + 230.0 * Cast<Float>(i + 1));
        let roll = (1.0 - e) * (720.0 - 190.0 * Cast<Float>(i + 1));
        // the die's middle follows the way; its model stands on its underside
        let half = 0.0211;
        let a = CPGeo.Axes(yaw, pitch, roll);
        let lift = half * (1.0 + 0.75 * MinF(1.0, 3.0 * (1.0 - AbsF(a.u.Z)))) + hop + (1.0 - u) * 0.05;
        let c = CPFelt.Out(this.m_place, x, y, p[n + 5] + lift);
        if u >= 1.0 {
          this.Set(it, CPFelt.Out(this.m_place, x, y, p[n + 5]), CPGeo.Wrap(this.m_place.yaw + this.m_rest[i * 3 + 2]), 0.0, 0.0);
        } else {
          this.Set(it, CPGeo.V(c.X - a.u.X * half, c.Y - a.u.Y * half, c.Z - a.u.Z * half, 1.0), CPGeo.Wrap(yaw), CPGeo.Wrap(pitch), CPGeo.Wrap(roll));
        }
      }
      i += 1;
    }
    if u >= 1.0 { this.m_roll = -1.0; }
  }

  // ------------------------------------------------------------------ a pool ball or the cue, moved by the game
  public final func Ball(n: Int32, x: Float, y: Float, z: Float) {
    let key = CPFelt.Key(6, 1, n);
    let it = this.Find(key);
    if !IsDefined(it) {
      this.LayAt(this.m_place, key, CPModels.Pool(n), 1.0, x, y, z, Cast<Float>((n * 47) % 360), false, 0.0, 0.0, 0.0, 0.0, true);
    } else {
      this.Set(it, CPFelt.Out(this.m_place, x, y, z), it.yaw, 0.0, 0.0);
    }
  }

  public final func Cue(on: Bool, x: Float, y: Float, z: Float, yaw: Float) {
    let key = CPFelt.Key(6, 2, 0);
    let it = this.Find(key);
    if !IsDefined(it) {
      if on { this.LayAt(this.m_place, key, CPModels.Cue(), 1.0, x, y, z, yaw, false, 0.0, 0.0, 0.0, 0.0, true); }
      return;
    }
    if on {
      this.Set(it, CPFelt.Out(this.m_place, x, y, z), CPGeo.Wrap(this.m_place.yaw + yaw), 0.0, 0.0);
      return;
    }
    let i = 0;
    while i < ArraySize(this.m_items) {
      if this.m_items[i].key == key {
        this.Drop(i);
        return;
      }
      i += 1;
    }
  }

  // ------------------------------------------------------------------ four times a second
  public final func Tick(at: Vector4, now: Float) {
    if this.m_goneAt > 0.0 && now - this.m_goneAt > 1.2 && this.m_table < 0 {
      this.m_goneAt = 0.0;
      this.m_eye.Gone();
    }
    if this.m_table >= 0 && !this.m_on && now - this.m_hostAt > 0.3 {
      if this.m_eye.There() {
        this.Show(this.m_view, 0.8);
      } else {
        if now - this.m_hostAt > 4.0 {
          CPLog("felt", "no view of the table: played from V's own eyes");
          this.m_hostAt = now + 100000.0;
        }
      }
    }
    if this.m_on && !this.m_looked && now - this.m_openAt > 0.35 { this.LookOnce(); }
    // a thing that came without its model is asked for again
    let i = 0;
    while i < ArraySize(this.m_own) {
      let it = this.m_own[i];
      if !it.made { this.Come(it); }
      if !it.made && now - it.asked > 1.5 && it.tries < 4 {
        it.tries += 1;
        GameInstance.GetStaticEntitySystem().DespawnEntity(it.id);
        this.Ask(it);
      }
      i += 1;
    }
    i = 0;
    while i < ArraySize(this.m_items) {
      let it = this.m_items[i];
      if !it.made { this.Come(it); }
      if !it.made && now - it.asked > 1.5 && it.tries < 4 {
        it.tries += 1;
        GameInstance.GetStaticEntitySystem().DespawnEntity(it.id);
        this.Ask(it);
      }
      i += 1;
    }
    if now - this.m_lookAt > 1.0 {
      this.m_lookAt = now;
      this.Round(at);
    }
  }

  private final func Come(it: ref<CPItem>) {
    let e = GameInstance.GetStaticEntitySystem().GetEntity(it.id);
    if IsDefined(e) && e.IsAttached() && IsDefined(e.FindComponentByName(n"cp_item")) {
      it.made = true;
      if it.turned {
        it.turned = false;
        GameInstance.GetStaticEntitySystem().DespawnEntity(it.old);
      }
      this.Set(it, it.at, it.yaw, it.pitch, it.roll);
    }
  }

  /// the tables round V: roulette's wheels stand on theirs, the balls lie racked on the pool tables
  private final func Round(at: Vector4) {
    let near: array<Int32>;
    let i = 0;
    while i < ArraySize(this.m_felts.tables) {
      let t = this.m_felts.tables[i];
      if i != this.m_table && (t.kind == 2 || t.kind == 6) && AbsF(t.z - at.Z) < 4.0 && CPGeo.Dist2D(t.x, t.y, at.X, at.Y) < 28.0 && ArraySize(near) < 14 { ArrayPush(near, i); }
      i += 1;
    }
    i = 0;
    while i < ArraySize(near) {
      if !ArrayContains(this.m_round, near[i]) { this.Dress(near[i], true); }
      i += 1;
    }
    i = 0;
    while i < ArraySize(this.m_round) {
      if !ArrayContains(near, this.m_round[i]) { this.Dress(this.m_round[i], false); }
      i += 1;
    }
    this.m_round = near;
  }

  private final func Dress(i: Int32, on: Bool) {
    let t = this.m_felts.tables[i];
    let base = 9000000 + i * 100;
    if !on {
      let k = ArraySize(this.m_items) - 1;
      while k >= 0 {
        if this.m_items[k].key >= base && this.m_items[k].key < base + 100 { this.Drop(k); }
        k -= 1;
      }
      return;
    }
    if t.kind == 2 {
      let w = CPFelts.WheelSet();
      this.LayAt(t, base, CPModels.Wheel(), 1.0, w[0], w[1], w[2], Cast<Float>((i * 37) % 360), false, 0.0, 0.0, 0.0, 0.0, true);
      return;
    }
    let b = CPFelts.Billiard();
    let r = CPPool.Rack(i);
    let n = 0;
    while n < 16 {
      this.LayAt(t, base + n, CPModels.Pool(n), 1.0, r[n * 2], r[n * 2 + 1], b[0] + b[1], Cast<Float>((n * 47) % 360), false, 0.0, 0.0, 0.0, 0.0, true);
      n += 1;
    }
  }

  /// roulette's own wheel on V's table
  public final func OwnWheel() {
    let w = CPFelts.WheelSet();
    this.LayAt(this.m_place, CPFelt.Key(2, 0, 0), CPModels.Wheel(), 1.0, w[0], w[1], w[2], this.m_wheel1, false, 0.0, 0.0, 0.0, 0.0, true);
  }

  public final func Clear() {
    this.Rise();
    GameInstance.GetStaticEntitySystem().DespawnTagged(n"CrystalPalace.Item");
    this.m_eye.Gone();
    ArrayClear(this.m_items);
    ArrayClear(this.m_own);
    ArrayClear(this.m_round);
    this.m_goneAt = 0.0;
  }

  // ------------------------------------------------------------------ a frame
  public final func Step(dt: Float) {
    if this.m_on {
      // (told where it stands in every frame: so the game cannot lose it)
      if this.m_swing < 1.0 { this.Swing(dt); } else { this.Aim(); }
    }
    let i = 0;
    while i < ArraySize(this.m_own) {
      if !this.m_own[i].made { this.Come(this.m_own[i]); }
      i += 1;
    }
    i = 0;
    while i < ArraySize(this.m_items) {
      let it = this.m_items[i];
      if !it.made { this.Come(it); }
      if it.wait > 0.0 {
        it.wait -= dt;
      } else {
        // (a thing starts on its way when its model is there)
        if it.u < 1.0 && !it.free && (it.made || this.sys.Now() - it.asked > 0.35) {
          it.u = MinF(1.0, it.u + dt / it.long);
          let e = 1.0 - (1.0 - it.u) * (1.0 - it.u) * (1.0 - it.u);
          this.Set(it, CPGeo.V(it.from.X + (it.to.X - it.from.X) * e, it.from.Y + (it.to.Y - it.from.Y) * e, it.from.Z + (it.to.Z - it.from.Z) * e + it.hop * 4.0 * it.u * (1.0 - it.u), 1.0),
            it.fromYaw + CPGeo.Wrap(it.toYaw - it.fromYaw) * e, 0.0, 0.0);
        }
      }
      i += 1;
    }
    if this.m_spin >= 0.0 {
      this.m_spin += dt;
      this.Wheeling();
    }
    if this.m_roll >= 0.0 {
      this.m_roll += dt;
      this.Rolling();
    }
  }
}
