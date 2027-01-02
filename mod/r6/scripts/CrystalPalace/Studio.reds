// Crystal Palace -- the Sky Studio: the glass DJ booth that rises out of the Sky Deck's floor and sinks back into its pit, its roof the
// deck's white floor again. One entity of the game's own (an empty quest object) carries all of it -- the booth, its glass, Cloud
// Nine's clouds under its ceiling, the lamps, the club chairs, the door, the visualizer's bars -- so it moves as one thing. What is
// solid in it is a second one, there only while it stands still. Send it down or call it up at the white pillar beside its door;
// inside, the control post takes it down with you in it. The multiplayer palace's Sky Studio, part for part (StudioData.reds).
module CrystalPalace

public class CPStudio extends IScriptable {
  public let sys: wref<CPSystem>;
  private let m_id: EntityID;
  private let m_solid: EntityID;
  private let m_out: Bool;                 // it is in the world
  private let m_outAt: Float;
  private let m_tries: Int32;
  private let m_made: Int32;               // parts put on it
  private let m_hard: Bool;                // what is solid is there
  private let m_state: Int32;              // 0 up, 1 going down, 2 down, 3 coming up
  private let m_t: Float;
  private let m_dt: Float;
  private let m_ride: Bool;                // V rides in it
  private let m_at: Vector4;               // where V stood in it (its own frame), and how high
  private let m_eye: ref<CameraComponent>;
  private let m_eyeAt: Vector4;
  private let m_lookYaw: Float;
  private let m_lookUp: Float;
  private let m_left: Float;               // the view goes back to V after so long
  private let m_frame: ref<MeshComponent>;
  private let m_glass: ref<MeshComponent>;
  private let m_door: Float;               // 0 shut, 1 open
  private let m_doorTo: Float;
  private let m_bars: array<ref<MeshComponent>>;
  private let m_heights: array<Float>;
  private let m_beat: Float;
  private let m_barAt: Float;
  private let m_near: Bool;
  private let m_rides: Int32;

  public final static func Ride() -> Float = 9.0          // seconds, up or down

  public final func Busy() -> Bool = this.m_out && (this.m_near || this.m_state % 2 == 1 || this.m_left > 0.0 || this.m_door != this.m_doorTo)
  public final func Riding() -> Bool = this.m_ride

  /// how far under its place on the deck it is now
  private final func Off() -> Float {
    if this.m_state == 0 { return 0.0; }
    if this.m_state == 2 { return -CPStudioData.Drop(); }
    let u = CPGeo.Clamp01(this.m_t / CPStudio.Ride());
    let e = u * u * (3.0 - 2.0 * u);
    return this.m_state == 1 ? -CPStudioData.Drop() * e : -CPStudioData.Drop() * (1.0 - e);
  }

  /// a place in the world in the studio's own frame (it stands turned half round), its height over the studio's floor on the deck
  private final static func In(p: Vector4) -> Vector4 {
    let o = CPStudioData.Place();
    return CPGeo.V(o.X - p.X, o.Y - p.Y, p.Z - o.Z, 1.0);
  }

  private final static func World(l: Vector4) -> Vector4 {
    let o = CPStudioData.Place();
    return CPGeo.V(o.X - l.X, o.Y - l.Y, o.Z + l.Z, 1.0);
  }

  /// is this place inside it?
  private final func Inside(p: Vector4) -> Bool {
    let l = CPStudio.In(p);
    let h = l.Z - this.Off();
    return AbsF(l.X) < CPStudioData.Wide() * 0.5 - 0.05 && AbsF(l.Y) < CPStudioData.Deep() * 0.5 - 0.05 && h > -0.7 && h < 3.2;
  }

  // ------------------------------------------------------------------ in the world
  private final func Spawn(tag: CName) -> EntityID {
    let o = CPStudioData.Place();
    let spec = new StaticEntitySpec();
    spec.templatePath = CPStage.Host();
    spec.position = CPGeo.V(o.X, o.Y, o.Z + this.Off(), 1.0);
    spec.orientation = CPGeo.Turn(CPStudioData.Yaw(), 0.0, 0.0);
    spec.attached = true;
    spec.tags = [n"CrystalPalace", tag];
    return GameInstance.GetStaticEntitySystem().SpawnEntity(spec);
  }

  private final func Out(now: Float) {
    this.m_out = true;
    this.m_outAt = now;
    this.m_made = 0;
    this.m_door = 0.0;
    this.m_doorTo = 0.0;
    this.m_id = this.Spawn(n"CrystalPalace.Studio");
  }

  private final func Home(why: String) {
    this.Soft();
    this.Eye(false);
    GameInstance.GetStaticEntitySystem().DespawnTagged(n"CrystalPalace.Studio");
    this.m_out = false;
    this.m_near = false;
    this.m_ride = false;
    this.m_left = 0.0;
    // (a ride half done is a ride done)
    if this.m_state == 1 { this.m_state = 2; }
    if this.m_state == 3 { this.m_state = 0; }
    this.m_frame = null;
    this.m_glass = null;
    this.m_eye = null;
    ArrayClear(this.m_bars);
    CPLog("studio", s"put away (\(why)); it is \(this.m_state == 0 ? "up" : "down"), \(this.m_rides) rides so far");
  }

  /// the game puts it together: its parts
  public final func OnStudio(e: ref<Entity>) {
    ArrayClear(this.m_bars);
    ArrayClear(this.m_heights);
    e.AddComponent(CPStage.NewMesh(700, n"cp_studio", CPStudioData.Body(), n"default"));
    let n = 1;
    let c = CPStudioData.Clouds();
    let i = 0;
    while i < ArraySize(c) / 6 {
      let m = CPStage.NewMesh(710 + i, StringToName(s"cp_cloud_\(i)"), CPStudioData.Cloud(RoundF(c[i * 6 + 5])), n"default");
      m.visualScale = CPStudio.Size(c[i * 6 + 4], c[i * 6 + 4], c[i * 6 + 4]);
      m.autoHideDistance = 90.0;
      m.SetLocalPosition(CPGeo.V(c[i * 6], c[i * 6 + 1], c[i * 6 + 2], 1.0));
      m.SetLocalOrientation(CPGeo.Turn(c[i * 6 + 3], 0.0, 0.0));
      e.AddComponent(m);
      n += 1;
      i += 1;
    }
    let p = CPStudioData.Panes();
    i = 0;
    while i < ArraySize(p) / 7 {
      let g = CPStage.NewMesh(760 + i, StringToName(s"cp_pane_\(i)"), CPStudioData.Glass(), n"default");
      g.visualScale = CPStudio.Size(p[i * 7 + 3], p[i * 7 + 4], p[i * 7 + 5]);
      g.autoHideDistance = 160.0;
      g.SetLocalPosition(CPGeo.V(p[i * 7], p[i * 7 + 1], p[i * 7 + 2], 1.0));
      g.SetLocalOrientation(CPGeo.Turn(p[i * 7 + 6], 0.0, 0.0));
      e.AddComponent(g);
      n += 1;
      i += 1;
    }
    let q = CPStudioData.Chairs();
    i = 0;
    while i < ArraySize(q) / 3 {
      let h = CPStage.NewMesh(780 + i, StringToName(s"cp_chair_\(i)"), CPStudioData.Chair(), n"default");
      h.autoHideDistance = 120.0;
      h.SetLocalPosition(CPGeo.V(q[i * 3], q[i * 3 + 1], 0.0, 1.0));
      h.SetLocalOrientation(CPGeo.Turn(q[i * 3 + 2] + 180.0, 0.0, 0.0));
      e.AddComponent(h);
      n += 1;
      i += 1;
    }
    let b = CPStudioData.Bars();
    let s = CPStudioData.Bar();
    i = 0;
    while i < ArraySize(b) / 2 {
      let r = CPStage.NewMesh(800 + i, StringToName(s"cp_bar_\(i)"), CPStudioData.BarMesh(RoundF(b[i * 2 + 1])), n"default");
      r.visualScale = CPStudio.Size(1.0, 1.0, s[2]);
      r.autoHideDistance = 90.0;
      r.SetLocalPosition(CPGeo.V(b[i * 2], s[0], s[1] - s[2] + s[3], 1.0));
      ArrayPush(this.m_bars, r);
      ArrayPush(this.m_heights, s[3]);
      e.AddComponent(r);
      n += 1;
      i += 1;
    }
    let l = CPStudioData.Leaf();
    this.m_frame = CPStage.NewMesh(850, n"cp_door_frame", CPStudioData.Frame(), n"default");
    this.m_glass = CPStage.NewMesh(851, n"cp_door_glass", CPStudioData.Glass(), n"default");
    this.m_glass.visualScale = CPStudio.Size(l[4], l[5], l[6]);
    this.Door(0.0);
    e.AddComponent(this.m_frame);
    e.AddComponent(this.m_glass);
    n += 2;
    let w = CPStudioData.Lights();
    i = 0;
    while i < ArraySize(w) / 8 {
      e.AddComponent(CPStudio.Lamp(i, w[i * 8], w[i * 8 + 1], w[i * 8 + 2], w[i * 8 + 3], w[i * 8 + 4], w[i * 8 + 5], w[i * 8 + 6], w[i * 8 + 7]));
      n += 1;
      i += 1;
    }
    this.m_eye = new CameraComponent();
    this.m_eye.name = n"cp_studio_eye";
    this.m_eye.id = CreateCRUID(7700100992ul);
    e.AddComponent(this.m_eye);
    this.m_made = n;
  }

  private final static func Size(x: Float, y: Float, z: Float) -> Vector3 {
    let v: Vector3;
    v.X = x;
    v.Y = y;
    v.Z = z;
    return v;
  }

  private final static func Lamp(i: Int32, x: Float, y: Float, z: Float, bright: Float, far: Float, r: Float, g: Float, b: Float) -> ref<gameLightComponent> {
    let lamp = new gameLightComponent();
    lamp.name = StringToName(s"cp_studio_lamp_\(i)");
    lamp.id = CreateCRUID(7700100860ul + Cast<Uint64>(i));
    lamp.type = ELightType.LT_Point;
    lamp.unit = ELightUnit.LU_Lumen;
    lamp.intensity = bright;
    lamp.radius = far;
    let c: Color;
    c.Red = Cast<Uint8>(RoundF(255.0 * r));
    c.Green = Cast<Uint8>(RoundF(255.0 * g));
    c.Blue = Cast<Uint8>(RoundF(255.0 * b));
    c.Alpha = Cast<Uint8>(255);
    lamp.color = c;
    lamp.turnOnByDefault = true;
    lamp.autoHideDistance = 140.0;
    lamp.SetLocalPosition(CPGeo.V(x, y, z, 1.0));
    return lamp;
  }

  // ------------------------------------------------------------------ what is solid in it (only while it stands still)
  private final func Hard() {
    if this.m_hard {
      return;
    }
    this.m_hard = true;
    this.m_solid = this.Spawn(n"CrystalPalace.StudioSolid");
  }

  private final func Soft() {
    if this.m_hard {
      this.m_hard = false;
      GameInstance.GetStaticEntitySystem().DespawnTagged(n"CrystalPalace.StudioSolid");
    }
  }

  public final func OnSolid(e: ref<Entity>) {
    let p = CPStudioData.Panes();
    let i = 0;
    while i < ArraySize(p) / 7 {
      e.AddComponent(CPStudio.Box(i, p[i * 7], p[i * 7 + 1], p[i * 7 + 2], p[i * 7 + 3], 0.06, p[i * 7 + 5], p[i * 7 + 6]));
      i += 1;
    }
    let s = CPStudioData.Solids();
    let k = 0;
    while k < ArraySize(s) / 7 {
      e.AddComponent(CPStudio.Box(20 + k, s[k * 7], s[k * 7 + 1], s[k * 7 + 2], s[k * 7 + 3], s[k * 7 + 4], s[k * 7 + 5], s[k * 7 + 6]));
      k += 1;
    }
  }

  /// a solid box standing on x, y, z
  public final static func Box(i: Int32, x: Float, y: Float, z: Float, wide: Float, deep: Float, high: Float, yaw: Float) -> ref<ColliderComponent> {
    let c = new ColliderComponent();
    c.name = StringToName(s"cp_solid_\(i)");
    c.id = CreateCRUID(7700100900ul + Cast<Uint64>(i) + 100ul);
    let box = new physicsColliderBox();
    box.halfExtents = CPStudio.Size(wide * 0.5, deep * 0.5, high * 0.5);
    box.material = n"glass.physmat";
    let list: array<ref<physicsICollider>>;
    ArrayPush(list, box);
    c.colliders = list;
    let f = new physicsFilterData();
    f.preset = n"World Static";
    let q: QueryFilter;
    q.mask1 = 0ul;
    q.mask2 = 70107400ul;
    let m: SimulationFilter;
    m.mask1 = 114696ul;
    m.mask2 = 23627ul;
    f.queryFilter = q;
    f.simulationFilter = m;
    c.filterData = f;
    c.SetLocalPosition(CPGeo.V(x, y, z + high * 0.5, 1.0));
    c.SetLocalOrientation(CPGeo.Turn(yaw, 0.0, 0.0));
    return c;
  }

  // ------------------------------------------------------------------ four times a second
  public final func Tick(at: Vector4, now: Float) {
    let o = CPStudioData.Place();
    let d = CPGeo.Dist2D(at.X, at.Y, o.X, o.Y);
    let near = AbsF(at.Z - o.Z) < 60.0 && d < (this.m_out ? 175.0 : 150.0);
    if near && !this.m_out {
      this.m_tries = 0;
      this.Out(now);
    }
    if !near && this.m_out {
      this.Home("far away");
      return;
    }
    if !this.m_out {
      return;
    }
    let e = GameInstance.GetStaticEntitySystem().GetEntity(this.m_id);
    if this.m_made == 0 && now - this.m_outAt > 3.0 && this.m_tries < 4 {
      this.m_tries += 1;
      CPLog("studio", s"no parts in 3 s (\(IsDefined(e) ? "it is there, empty" : "it is not there")): asked for again, \(this.m_tries)");
      GameInstance.GetStaticEntitySystem().DespawnTagged(n"CrystalPalace.Studio");
      this.Out(now);
      return;
    }
    if this.m_made > 0 && this.m_tries < 100 && IsDefined(e) {
      CPLog("studio", s"in the world after \(CPF(now - this.m_outAt, 1)) s: \(this.m_made) parts, \(this.m_state == 0 ? "up" : "down")");
      this.m_tries = 100;
    }
    this.m_near = d < 40.0;
    let still = this.m_state % 2 == 0 && this.m_left <= 0.0;
    let l = CPStudio.In(at);
    let h = l.Z - this.Off();
    if still && d < 16.0 && h > -2.0 && h < 4.0 && (this.m_state == 0 || this.Inside(at)) { this.Hard(); } else { this.Soft(); }
    // the door: open for whoever comes near it while the studio stands
    let leaf = CPStudioData.Leaf();
    let to = still && AbsF(h) < 2.2 && CPGeo.Dist2D(l.X, l.Y, leaf[0], CPStudioData.Deep() * 0.5) < leaf[3] ? 1.0 : 0.0;
    if to != this.m_doorTo {
      this.m_doorTo = to;
      GameObject.PlaySoundEvent(this.sys.Player(), to > 0.5 ? n"dev_elevator_01_doors_open" : n"dev_elevator_01_doors_close");
    }
    if this.Busy() { this.sys.Wake(); }
  }

  // ------------------------------------------------------------------ the pillar outside, the control post inside, its chairs
  /// what can be done here: 0 nothing, 1 at the pillar, 2 at the control post, 3 a chair (which is in Seat)
  public final func Offer(at: Vector4) -> Int32 {
    if !this.m_out || this.m_state % 2 == 1 || this.m_left > 0.0 || this.m_made == 0 {
      return 0;
    }
    let p = CPStudioData.Pillar();
    if CPGeo.Dist2D(at.X, at.Y, p.X, p.Y) < 2.2 && AbsF(at.Z - p.Z) < 1.6 && !this.Inside(at) { return 1; }
    if this.Inside(at) {
      let b = CPStudioData.Post();
      if CPGeo.Dist2D(at.X, at.Y, b.X, b.Y) < 1.6 { return 2; }
      if this.Chair(at) >= 0 { return 3; }
    }
    return 0;
  }

  public final func Words(what: Int32) -> String {
    switch what {
      case 1: return this.m_state == 2 ? "Call the Sky Studio up" : "Send the Sky Studio down";
      case 2: return this.m_state == 2 ? "Take the Sky Studio up" : "Take the Sky Studio down (with you)";
    }
    return "Sit down";
  }

  private final func Chair(at: Vector4) -> Int32 {
    let q = CPStudioData.Chairs();
    let l = CPStudio.In(at);
    let best = -1;
    let least = 1.0;
    let i = 0;
    while i < ArraySize(q) / 3 {
      let d = CPGeo.Dist2D(l.X, l.Y, q[i * 3], q[i * 3 + 1]);
      if d < least {
        least = d;
        best = i;
      }
      i += 1;
    }
    return best;
  }

  public final func Use(what: Int32) {
    let v = this.sys.Player();
    if what == 3 {
      let q = CPStudioData.Chairs();
      let i = this.Chair(v.GetWorldPosition());
      if i >= 0 {
        let a = CPGeo.Rad(q[i * 3 + 2]);
        let seat = CPStudio.World(CPGeo.V(q[i * 3] - SinF(a) * 0.317, q[i * 3 + 1] + CosF(a) * 0.317, this.Off(), 1.0));
        this.sys.Sit().Down(seat, CPGeo.Wrap(q[i * 3 + 2] + CPStudioData.Yaw()), false);
      }
      return;
    }
    this.Go(what == 2);
  }

  private final func Go(ride: Bool) {
    let v = this.sys.Player();
    let at = v.GetWorldPosition();
    let inside = this.Inside(at);
    // whoever calls it up from the deck must not stand on its roof
    if this.m_state == 2 && !inside {
      let l = CPStudio.In(at);
      if AbsF(l.X) < CPStudioData.Wide() * 0.5 + 0.3 && AbsF(l.Y) < CPStudioData.Deep() * 0.5 + 0.3 {
        GameInstance.GetTeleportationFacility(this.sys.Game()).Teleport(v, CPStudioData.Out(), CPGeo.Facing(0.0));
      }
    }
    this.Soft();
    this.m_t = 0.0;
    this.m_dt = 0.0166;
    this.m_state = this.m_state == 0 ? 1 : 3;
    this.m_ride = inside;
    this.m_doorTo = 0.0;
    this.m_rides += 1;
    GameObject.PlaySoundEvent(v, n"dev_elevator_01_doors_close");
    GameObject.PlaySoundEvent(v, n"dev_elevator_01_start");
    if inside {
      let q = CPStudio.In(at);
      this.m_at = CPGeo.V(q.X, q.Y, 0.0, 1.0);
      this.m_lookYaw = CPGeo.Wrap(v.GetWorldYaw() - CPStudioData.Yaw());
      this.m_lookUp = 0.0;
      this.sys.Root(true);
      this.Eye(true);
      this.Stand();                           // (a camera shifted in a thing that stands still looks out of Night City: Eye.reds)
    }
    CPLog("studio", s"\(this.m_state == 1 ? "down" : "up")\(inside ? ", V rides in it" : "") from \(CPV(at))");
    this.sys.Wake();
  }

  /// the view of the one who rides: an eye that is a part of the studio, where V's head is
  private final func Eye(on: Bool) {
    if !IsDefined(this.m_eye) {
      return;
    }
    if on {
      this.m_eye.SetLocalPosition(CPGeo.V(this.m_at.X, this.m_at.Y, 1.65, 1.0));
      this.m_eye.SetLocalOrientation(CPGeo.Turn(this.m_lookYaw, this.m_lookUp, 0.0));
      this.m_eye.SetFOV(75.0);
      this.m_eye.Activate(0.15, false);
    } else {
      this.m_eye.Deactivate(0.15, false);
    }
  }

  /// all of it where it is now (and with it the camera that is a part of it)
  private final func Stand() {
    let e = GameInstance.GetStaticEntitySystem().GetEntity(this.m_id);
    if IsDefined(e) && e.IsAttached() {
      let o = CPStudioData.Place();
      let t: WorldTransform;
      WorldTransform.SetPosition(t, CPGeo.V(o.X, o.Y, o.Z + this.Off(), 1.0));
      WorldTransform.SetOrientation(t, CPGeo.Turn(CPStudioData.Yaw(), 0.0, 0.0));
      e.SetWorldTransform(t);
    }
  }

  public final func Look(dx: Float, dy: Float) {
    if this.m_ride {
      this.m_lookYaw = CPGeo.Wrap(this.m_lookYaw - dx * 0.05);
      this.m_lookUp = ClampF(this.m_lookUp + dy * 0.05, -70.0, 70.0);
    }
  }

  // ------------------------------------------------------------------ a frame
  private final func Door(u: Float) {
    let l = CPStudioData.Leaf();
    let e = u * u * (3.0 - 2.0 * u);
    let x = l[0] - l[2] * e;
    this.m_door = u;
    if IsDefined(this.m_frame) {
      this.m_frame.SetLocalPosition(CPGeo.V(x, l[1], 0.0, 1.0));
      this.m_glass.SetLocalPosition(CPGeo.V(x, l[1], l[7], 1.0));
    }
  }

  private final func Bars(dt: Float, now: Float) {
    this.m_barAt += dt;
    if this.m_barAt < 0.033 || ArraySize(this.m_bars) == 0 {
      return;
    }
    let step = this.m_barAt;
    this.m_barAt = 0.0;
    this.m_beat += step;
    let s = CPStudioData.Bar();
    let kick = PowF(MaxF(0.0, SinF(this.m_beat * 13.09)), 6.0);              // 125 beats a minute
    let n = ArraySize(this.m_bars);
    let i = 0;
    while i < n {
      let x = Cast<Float>(i);
      let mid = AbsF(x - 0.5 * Cast<Float>(n - 1)) / (0.5 * Cast<Float>(n));
      let v = 0.30 + 0.55 * kick * (1.0 - mid) + 0.22 * SinF(this.m_beat * 5.3 + x * 0.71) + 0.20 * SinF(this.m_beat * 8.9 - x * 1.37) + 0.12 * SinF(this.m_beat * 17.0 + x * 2.9);
      let h = s[3] + (s[4] - s[3]) * CPGeo.Clamp01(v);
      let was = this.m_heights[i];
      // up at once, down slowly
      h = h > was ? was + (h - was) * MinF(1.0, step * 22.0) : was + (h - was) * MinF(1.0, step * 6.0);
      if AbsF(h - was) > 0.002 {
        this.m_heights[i] = h;
        let b = CPStudioData.Bars();
        this.m_bars[i].SetLocalPosition(CPGeo.V(b[i * 2], s[0], s[1] - s[2] + h, 1.0));
      }
      i += 1;
    }
  }

  public final func Step(dt: Float, now: Float) {
    if !this.m_out || this.m_made == 0 {
      return;
    }
    if this.m_door != this.m_doorTo {
      let d = MinF(dt, 0.1) / 0.6;
      this.Door(this.m_door < this.m_doorTo ? MinF(this.m_doorTo, this.m_door + d) : MaxF(this.m_doorTo, this.m_door - d));
    }
    if this.m_near { this.Bars(MinF(dt, 0.1), now); }
    if this.m_left > 0.0 {
      this.m_left -= dt;
      if this.m_left <= 0.0 {
        this.Eye(false);
        this.m_ride = false;
        this.sys.Root(false);
      }
      return;
    }
    if this.m_state % 2 == 0 {
      return;
    }
    this.m_dt += 0.2 * (MinF(dt, 0.1) - this.m_dt);
    this.m_t += this.m_dt;
    let over = this.m_t >= CPStudio.Ride();
    if over { this.m_state = this.m_state == 1 ? 2 : 0; }
    if this.m_ride && IsDefined(this.m_eye) {
      this.m_eye.SetLocalOrientation(CPGeo.Turn(this.m_lookYaw, this.m_lookUp, 0.0));
    }
    this.Stand();
    if over {
      let v = this.sys.Player();
      GameObject.StopSoundEvent(v, n"dev_elevator_01_start");
      GameObject.PlaySoundEvent(v, n"dev_elevator_01_stop");
      if this.m_ride {
        // V's own body to where the ride has gone, then the view back to it
        let at = CPStudio.World(CPGeo.V(this.m_at.X, this.m_at.Y, this.Off() + 0.04, 1.0));
        GameInstance.GetTeleportationFacility(this.sys.Game()).Teleport(v, at, CPGeo.Facing(CPGeo.Wrap(this.m_lookYaw + CPStudioData.Yaw())));
        this.m_left = 0.35;
      }
      CPLog("studio", s"\(this.m_state == 2 ? "down in its pit" : "up on the deck")\(this.m_ride ? ", V with it" : "")");
    }
  }

  public final func Clear() {
    if this.m_out {
      if this.m_ride { this.sys.Root(false); }
      this.Home("off the station");
    }
  }
}
