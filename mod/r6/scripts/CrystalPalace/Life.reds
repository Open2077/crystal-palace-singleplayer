// Crystal Palace -- what moves by itself: the red train round the Christmas tree on the Sky Deck with its four turning strands of
// lights, and the Terrarium's animals -- three snakes and four iguanas -- on the rounds they have in the multiplayer palace.
module CrystalPalace

public class CPSnake extends IScriptable {
  public let way: ref<CPSnakeWay>;
  public let total: Float;
  public let id: EntityID;
  public let frames: array<ref<MeshComponent>>;
  public let shown: Int32;
}

public class CPIguana extends IScriptable {
  public let way: ref<CPIguanaWay>;
  public let id: EntityID;
}

public class CPLife extends IScriptable {
  public let sys: wref<CPSystem>;
  private let m_t: Float;
  private let m_dt: Float;
  private let m_tree: Bool;
  private let m_wild: Bool;
  private let m_treeId: EntityID;
  private let m_cars: array<ref<MeshComponent>>;
  private let m_strands: array<ref<MeshComponent>>;
  private let m_snakes: array<ref<CPSnake>>;
  private let m_iguanas: array<ref<CPIguana>>;
  private let m_next: Int32;                 // the snake whose entity is put together next

  public final func Busy() -> Bool = this.m_tree || this.m_wild

  public final func Tick(at: Vector4) {
    let t = CPWild.Tree();
    let d = CPGeo.Dist2D(at.X, at.Y, t.X, t.Y);
    let near = AbsF(at.Z - t.Z) < 26.0 && d < (this.m_tree ? 100.0 : 80.0);
    if NotEquals(near, this.m_tree) {
      this.m_tree = near;
      if near { this.TreeOut(); } else { this.TreeIn(); }
    }
    let w = CPWild.Middle();
    d = CPGeo.Dist2D(at.X, at.Y, w.X, w.Y);
    near = AbsF(at.Z - w.Z) < 9.0 && d < (this.m_wild ? 95.0 : 80.0);
    if NotEquals(near, this.m_wild) {
      this.m_wild = near;
      if near { this.WildOut(); } else { this.WildIn(); }
    }
    if this.Busy() { this.sys.Wake(); }
  }

  private final func Spawn(path: ResRef, at: Vector4, tag: CName) -> EntityID {
    let spec = new StaticEntitySpec();
    spec.templatePath = path;
    spec.position = at;
    spec.orientation = CPGeo.Turn(0.0, 0.0, 0.0);
    spec.attached = true;
    spec.tags = [n"CrystalPalace", tag];
    return GameInstance.GetStaticEntitySystem().SpawnEntity(spec);
  }

  // ------------------------------------------------------------------ the tree
  private final func TreeOut() {
    this.m_treeId = this.Spawn(CPStage.Host(), CPWild.Tree(), n"CrystalPalace.Tree");
    CPLog("life", "the train round the Christmas tree is out");
  }

  private final func TreeIn() {
    GameInstance.GetStaticEntitySystem().DespawnEntity(this.m_treeId);
    ArrayClear(this.m_cars);
    ArrayClear(this.m_strands);
  }

  public final func OnTree(e: ref<Entity>) {
    ArrayClear(this.m_cars);
    ArrayClear(this.m_strands);
    let cars = CPWild.Cars();
    let i = 0;
    while i < ArraySize(cars) {
      let m = CPStage.NewMesh(500 + i, StringToName(s"cp_toy_\(i)"), cars[i], n"default");
      m.autoHideDistance = 120.0;
      ArrayPush(this.m_cars, m);
      e.AddComponent(m);
      i += 1;
    }
    let strands = CPWild.Strands();
    i = 0;
    while i < ArraySize(strands) {
      let q = CPStage.NewMesh(520 + i, StringToName(s"cp_strand_\(i)"), strands[i], n"default");
      q.autoHideDistance = 200.0;
      ArrayPush(this.m_strands, q);
      e.AddComponent(q);
      i += 1;
    }
    let g = CPWild.Glows();
    let o = CPWild.Tree();
    i = 0;
    while i < 4 {
      let lamp = new gameLightComponent();
      lamp.name = StringToName(s"cp_glow_\(i)");
      lamp.id = CreateCRUID(7700100540ul + Cast<Uint64>(i));
      lamp.type = ELightType.LT_Point;
      lamp.unit = ELightUnit.LU_Lumen;
      lamp.intensity = 160.0;
      lamp.radius = 7.0;
      let c: Color;
      c.Red = Cast<Uint8>(RoundF(255.0 * MinF(1.0, g[i * 6 + 3])));
      c.Green = Cast<Uint8>(RoundF(255.0 * MinF(1.0, g[i * 6 + 4])));
      c.Blue = Cast<Uint8>(RoundF(255.0 * MinF(1.0, g[i * 6 + 5])));
      c.Alpha = Cast<Uint8>(255);
      lamp.color = c;
      lamp.turnOnByDefault = true;
      lamp.autoHideDistance = 120.0;
      lamp.SetLocalPosition(CPGeo.V(g[i * 6] - o.X, g[i * 6 + 1] - o.Y, g[i * 6 + 2] - o.Z, 1.0));
      e.AddComponent(lamp);
      i += 1;
    }
    this.Tree();
  }

  /// every car a tangent to the circle at its middle, counter-clockwise
  private final func Tree() {
    let r = CPWild.Radius();
    let foot = CPWild.Tree();
    let up = CPWild.Rail() - foot.Z;
    let round = 6.2831853 * r;
    let d = CPWild.Pace() * this.m_t;
    d = d - round * Cast<Float>(FloorF(d / round));
    let long = CPWild.Lengths();
    let i = 0;
    while i < ArraySize(this.m_cars) {
      let deg = 57.2957795 * (d - long[i] * 0.5) / r;
      let a = CPGeo.Rad(deg);
      this.m_cars[i].SetLocalPosition(CPGeo.V(r * CosF(a), r * SinF(a), up, 1.0));
      this.m_cars[i].SetLocalOrientation(CPGeo.Turn(deg + 90.0, 0.0, 0.0));
      d -= long[i];
      i += 1;
    }
    let spins = CPWild.Spins();
    i = 0;
    while i < ArraySize(this.m_strands) {
      let turn = spins[i] * this.m_t;
      this.m_strands[i].SetLocalOrientation(CPGeo.Turn(turn - 360.0 * Cast<Float>(FloorF(turn / 360.0)), 0.0, 0.0));
      i += 1;
    }
  }

  // ------------------------------------------------------------------ the Terrarium
  private final func WildOut() {
    let i = 0;
    while ArraySize(this.m_snakes) < CPWild.Snakes() {
      let s = new CPSnake();
      s.way = CPWild.Snake(ArraySize(this.m_snakes));
      s.total = CPLife.Round(s.way.loop);
      ArrayPush(this.m_snakes, s);
    }
    while ArraySize(this.m_iguanas) < CPWild.Iguanas() {
      let g = new CPIguana();
      g.way = CPWild.Iguana(ArraySize(this.m_iguanas));
      ArrayPush(this.m_iguanas, g);
    }
    this.m_next = 0;
    while i < ArraySize(this.m_snakes) {
      ArrayClear(this.m_snakes[i].frames);
      this.m_snakes[i].shown = -1;
      this.m_snakes[i].id = this.Spawn(CPStage.Host(), CPGeo.V(this.m_snakes[i].way.loop[0] - 15000.0, this.m_snakes[i].way.loop[1] + 10500.0, CPWild.Floor(), 1.0), n"CrystalPalace.Snake");
      i += 1;
    }
    i = 0;
    while i < ArraySize(this.m_iguanas) {
      let w = this.m_iguanas[i].way;
      this.m_iguanas[i].id = this.Spawn(w.mesh, CPGeo.V(w.moves[3] - 15000.0, w.moves[4] + 10500.0, CPWild.Floor() + w.moves[9], 1.0), n"CrystalPalace.Iguana");
      i += 1;
    }
    CPLog("life", s"the Terrarium's animals are out: \(ArraySize(this.m_snakes)) snakes, \(ArraySize(this.m_iguanas)) iguanas");
  }

  private final func WildIn() {
    let sys = GameInstance.GetStaticEntitySystem();
    sys.DespawnTagged(n"CrystalPalace.Snake");
    sys.DespawnTagged(n"CrystalPalace.Iguana");
    let i = 0;
    while i < ArraySize(this.m_snakes) {
      ArrayClear(this.m_snakes[i].frames);
      i += 1;
    }
  }

  /// the twelve frames of a snake's slither: one shows at a time. (Which snake it is does not matter: they are put together one after
  /// another, and each only has to have its own frames.)
  public final func OnSnake(e: ref<Entity>) {
    if this.m_next >= ArraySize(this.m_snakes) {
      return;
    }
    let s = this.m_snakes[this.m_next];
    let i = 0;
    while i < 12 {
      let m = CPStage.NewMesh(540 + i, StringToName(s"cp_snake_\(i)"), s.way.frames[i], n"default");
      m.autoHideDistance = 90.0;
      m.isEnabled = i == 0;
      ArrayPush(s.frames, m);
      e.AddComponent(m);
      i += 1;
    }
    s.shown = 0;
    this.m_next += 1;
  }

  private final static func Round(loop: array<Float>) -> Float {
    let sum = 0.0;
    let n = ArraySize(loop) / 2;
    let i = 0;
    while i < n {
      let k = (i + 1) % n;
      sum += CPGeo.Dist2D(loop[i * 2], loop[i * 2 + 1], loop[k * 2], loop[k * 2 + 1]);
      i += 1;
    }
    return sum;
  }

  private final static func Along(loop: array<Float>, total: Float, s: Float) -> Vector4 {
    let v = s - total * Cast<Float>(FloorF(s / total));
    let n = ArraySize(loop) / 2;
    let i = 0;
    while i < n {
      let k = (i + 1) % n;
      let d = CPGeo.Dist2D(loop[i * 2], loop[i * 2 + 1], loop[k * 2], loop[k * 2 + 1]);
      if v <= d {
        let u = d > 0.0 ? v / d : 0.0;
        return CPGeo.V(loop[i * 2] + (loop[k * 2] - loop[i * 2]) * u, loop[i * 2 + 1] + (loop[k * 2 + 1] - loop[i * 2 + 1]) * u, 0.0, 1.0);
      }
      v -= d;
      i += 1;
    }
    return CPGeo.V(loop[0], loop[1], 0.0, 1.0);
  }

  private final func Put(id: EntityID, at: Vector4, yaw: Float) {
    let e = GameInstance.GetStaticEntitySystem().GetEntity(id);
    if IsDefined(e) && e.IsAttached() {
      let t: WorldTransform;
      WorldTransform.SetPosition(t, at);
      WorldTransform.SetOrientation(t, CPGeo.Turn(yaw, 0.0, 0.0));
      e.SetWorldTransform(t);
    }
  }

  private final func Wild() {
    let i = 0;
    while i < ArraySize(this.m_snakes) {
      let s = this.m_snakes[i];
      let w = s.way;
      if ArraySize(s.frames) == 12 {
        // it goes on, and lies still for a while in every cycle (the head's way so far)
        let t = this.m_t + w.seed;
        let k = Cast<Float>(FloorF(t / w.cycle));
        let on = t - k * w.cycle;
        let move = w.cycle - w.rest;
        let still = move * 0.5;
        let f = on < still ? on : (on < still + w.rest ? still : on - w.rest);
        let d = w.speed * (k * move + f);
        let head = CPLife.Along(w.loop, s.total, d);
        let tail = CPLife.Along(w.loop, s.total, d - w.chord + s.total);
        let part = d / w.wave - Cast<Float>(FloorF(d / w.wave));
        let frame = FloorF(12.0 * part + 0.5) % 12;
        if frame != s.shown {
          if s.shown >= 0 { s.frames[s.shown].Toggle(false); }
          s.frames[frame].Toggle(true);
          s.shown = frame;
        }
        this.Put(s.id, CPGeo.V(head.X - 15000.0, head.Y + 10500.0, CPWild.Floor() + 0.012, 1.0), CPGeo.Atan2(head.Y - tail.Y, head.X - tail.X));
      }
      i += 1;
    }
    i = 0;
    while i < ArraySize(this.m_iguanas) {
      let w = this.m_iguanas[i].way;
      let t = this.m_t - w.period * Cast<Float>(FloorF(this.m_t / w.period));
      let n = ArraySize(w.moves) / 10;
      let k = n - 1;
      while k > 0 && w.moves[k * 10] > t { k -= 1; }
      let o = k * 10;
      let u = 0.0;
      let yaw = w.moves[o + 7];
      if t < w.moves[o + 1] {
        yaw += w.moves[o + 8] * (t - w.moves[o]) / MaxF(0.001, w.moves[o + 1] - w.moves[o]);
      } else {
        yaw += w.moves[o + 8];
        u = CPGeo.Clamp01((t - w.moves[o + 1]) / MaxF(0.001, w.moves[o + 2] - w.moves[o + 1]));
        u = u * u * (3.0 - 2.0 * u);
      }
      let x = w.moves[o + 3] + (w.moves[o + 5] - w.moves[o + 3]) * u;
      let y = w.moves[o + 4] + (w.moves[o + 6] - w.moves[o + 4]) * u;
      this.Put(this.m_iguanas[i].id, CPGeo.V(x - 15000.0, y + 10500.0, CPWild.Floor() + w.moves[o + 9], 1.0), yaw + w.turned);
      i += 1;
    }
  }

  // ------------------------------------------------------------------ a frame
  public final func Step(dt: Float) {
    this.m_dt += 0.15 * (MinF(dt, 0.1) - this.m_dt);
    this.m_t += this.m_dt;
    // (its numbers kept small: a day aboard is no worse than a minute)
    if this.m_t > 40000.0 { this.m_t -= 40000.0; }
    if this.m_tree { this.Tree(); }
    if this.m_wild { this.Wild(); }
  }

  public final func Clear() {
    if this.m_tree { this.TreeIn(); }
    if this.m_wild { this.WildIn(); }
    this.m_tree = false;
    this.m_wild = false;
  }
}
