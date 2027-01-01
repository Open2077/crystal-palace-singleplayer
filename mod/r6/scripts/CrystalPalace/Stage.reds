// Crystal Palace -- the moving things: the rocket's cabin with its seats, shades, hatch, lamps and the rider's own camera, and the
// whole ship seen from outside with its engines' fire.
//
// Each is one entity of the game's own (an empty quest object) that gets its parts while the game puts it together. The camera is
// a part of the cabin: cabin, seat and eye move as one thing, so the rider stays in the seat at any speed and any frame rate.
module CrystalPalace

public class CPStage extends IScriptable {
  public let game: GameInstance;
  private let m_cabin: EntityID;
  private let m_ship: EntityID;
  private let m_rider: ref<CameraComponent>;
  private let m_chase: ref<CameraComponent>;
  private let m_shades: ref<MeshComponent>;
  private let m_fore: ref<MeshComponent>;
  private let m_aft: ref<MeshComponent>;
  private let m_fire: ref<MeshComponent>;
  private let m_lamps: array<ref<gameLightComponent>>;
  private let m_shadeAt: Float;
  private let m_hatchAt: Float;
  private let m_parts: Int32;
  private let m_whole: Bool;              // the ship has its fire and its camera
  private let m_seatX: Float;
  private let m_seatY: Float;
  private let m_spin: Int32;
  private let m_active: Int32;            // 0 the player's own view, 1 the rider's, 2 outside
  private let m_moves: Int32;             // 0 not looked at yet, 1 the game moves these entities, 2 it does not know where they are

  public final static func Host() -> ResRef = r"base\\quest\\minor_quests\\mq061\\entities\\mq061_empty_entity.ent"

  public final static func NewMesh(n: Int32, name: CName, path: ResRef, app: CName) -> ref<MeshComponent> {
    let m = new MeshComponent();
    m.name = name;
    m.id = CreateCRUID(7700100000ul + Cast<Uint64>(n));
    m.mesh *= path;
    m.meshAppearance = app;
    m.isEnabled = true;
    let one: Vector3;
    one.X = 1.0;
    one.Y = 1.0;
    one.Z = 1.0;
    m.visualScale = one;
    m.autoHideDistance = 12000.0;
    m.chunkMask = 18446744073709551615ul;
    m.castShadows = shadowsShadowCastingMode.Never;
    m.castLocalShadows = shadowsShadowCastingMode.Never;
    return m;
  }

  /// where the ship's cabin is made for this seat (11 rows of four: A by the right windows .. D by the left ones)
  public final func Make(p: CPPose, seatX: Float, seatY: Float) {
    this.Gone();
    this.m_moves = 0;
    this.m_seatX = seatX;
    this.m_seatY = seatY;
    this.m_parts = 0;
    this.m_whole = false;
    let spec = new StaticEntitySpec();
    spec.templatePath = CPStage.Host();
    spec.position = CPGeo.V(p.x, p.y, p.z, 1.0);
    spec.orientation = CPGeo.Turn(p.yaw, p.pitch, p.roll);
    spec.attached = true;
    spec.tags = [n"CrystalPalace", n"CrystalPalace.Cabin"];
    this.m_cabin = GameInstance.GetStaticEntitySystem().SpawnEntity(spec);
    let foot = CPFlight.ShipFoot(p);
    let ship = new StaticEntitySpec();
    ship.templatePath = r"ep1\\vehicles\\special\\orbital_air_rocket_basic_01.ent";
    ship.appearanceName = n"orbital_air_rocket_default";
    ship.position = foot;
    ship.orientation = CPGeo.Quat(CPFlight.ShipAxes(p));
    ship.attached = true;
    ship.tags = [n"CrystalPalace", n"CrystalPalace.Ship"];
    this.m_ship = GameInstance.GetStaticEntitySystem().SpawnEntity(ship);
    CPLog("stage", s"the cabin and the ship asked for at \(CPV(foot)), the seat at \(CPF(seatX, 2)) \(CPF(seatY, 2))");
  }

  /// the game puts the cabin together: its parts
  public final func OnCabin(e: ref<Entity>) {
    let shell = CPStage.NewMesh(1, n"cp_shell", r"ncwe\\custom\\cp_shuttle_cabin_bd633c\\cp_shuttle_cabin_bd633c.mesh", n"default");
    e.AddComponent(shell);
    this.m_shades = CPStage.NewMesh(2, n"cp_shades", r"ncwe\\custom\\cp_shuttle_shades_7c4875\\cp_shuttle_shades_7c4875.mesh", n"default");
    e.AddComponent(this.m_shades);
    this.m_fore = CPStage.NewMesh(3, n"cp_hatch_fore", r"ncwe\\custom\\cp_shuttle_leaf_4efaa1\\cp_shuttle_leaf_4efaa1.mesh", n"default");
    this.m_fore.SetLocalPosition(CPGeo.V(3.605, 12.0, 0.0, 1.0));
    this.m_fore.SetLocalOrientation(CPGeo.Turn(90.0, 0.0, 0.0));
    e.AddComponent(this.m_fore);
    this.m_aft = CPStage.NewMesh(4, n"cp_hatch_aft", r"ncwe\\custom\\cp_shuttle_leaf_4efaa1\\cp_shuttle_leaf_4efaa1.mesh", n"default");
    this.m_aft.SetLocalPosition(CPGeo.V(3.605, 12.0, 0.0, 1.0));
    this.m_aft.SetLocalOrientation(CPGeo.Turn(-90.0, 0.0, 0.0));
    e.AddComponent(this.m_aft);
    this.m_parts = 4;
    let rows = CPStage.Rows();
    let cols = [2.6, 1.55, -1.55, -2.6];
    let n = 10;
    let i = 0;
    while i < ArraySize(rows) {
      let k = 0;
      while k < 4 {
        let seat = CPStage.NewMesh(n, StringToName(s"cp_seat_\(n)"), r"ep1\\environment\\decoration\\unique\\space_force_1_interior\\av_space_force_1_interior_seat_a.mesh", n"default");
        seat.SetLocalPosition(CPGeo.V(cols[k], rows[i], 0.0, 1.0));
        e.AddComponent(seat);
        this.m_parts += 1;
        n += 1;
        k += 1;
      }
      i += 1;
    }
    let lampY = [-13.0, -7.0, -1.0, 5.0, 12.0];
    ArrayClear(this.m_lamps);
    i = 0;
    while i < ArraySize(lampY) {
      let lamp = new gameLightComponent();
      lamp.name = StringToName(s"cp_lamp_\(i)");
      lamp.id = CreateCRUID(7700100900ul + Cast<Uint64>(i));
      lamp.type = ELightType.LT_Point;
      lamp.unit = ELightUnit.LU_Lumen;
      lamp.intensity = 650.0;
      lamp.radius = 7.0;
      let c: Color;
      c.Red = Cast<Uint8>(255);
      c.Green = Cast<Uint8>(214);
      c.Blue = Cast<Uint8>(170);
      c.Alpha = Cast<Uint8>(255);
      lamp.color = c;
      lamp.turnOnByDefault = true;
      lamp.autoHideDistance = 400.0;
      lamp.SetLocalPosition(CPGeo.V(0.0, lampY[i], 2.6, 1.0));
      e.AddComponent(lamp);
      ArrayPush(this.m_lamps, lamp);
      i += 1;
    }
    this.m_rider = new CameraComponent();
    this.m_rider.name = n"cp_rider";
    this.m_rider.id = CreateCRUID(7700100990ul);
    this.m_rider.SetLocalPosition(CPGeo.V(this.m_seatX, this.m_seatY + 0.35, 1.25, 1.0));
    e.AddComponent(this.m_rider);
    this.m_shadeAt = -1.0;
    this.m_hatchAt = -1.0;
  }

  /// ... and the ship: its fire (a cone that stands in its engines) and the camera that goes along beside it
  public final func OnShip(e: ref<Entity>) {
    this.m_fire = CPStage.NewMesh(5, n"cp_fire", r"ncwe\\custom\\cp_rocket_flame_d5762d\\cp_rocket_flame_d5762d.mesh", n"default");
    e.AddComponent(this.m_fire);
    this.m_chase = new CameraComponent();
    this.m_chase.name = n"cp_chase";
    this.m_chase.id = CreateCRUID(7700100991ul);
    e.AddComponent(this.m_chase);
    this.m_whole = true;
  }

  public final static func Rows() -> array<Float> = [6.2, 4.2, 2.2, 0.2, -1.8, -3.8, -5.8, -7.8, -9.8, -11.8, -13.8]

  public final func CabinReady() -> Bool {
    let sys = GameInstance.GetStaticEntitySystem();
    let e = sys.GetEntity(this.m_cabin);
    return IsDefined(e) && e.IsAttached() && IsDefined(this.m_rider) && this.m_parts > 40 && this.m_moves != 2;
  }

  public final func Describe() -> String {
    let sys = GameInstance.GetStaticEntitySystem();
    let c = sys.GetEntity(this.m_cabin);
    let s = sys.GetEntity(this.m_ship);
    return s"\(this.m_parts) parts in the cabin, \(ArraySize(this.m_lamps)) lamps, the rider's camera \(IsDefined(this.m_rider) ? "there" : "MISSING"), the ship's fire \(this.m_whole ? "there" : "MISSING"); cabin \(IsDefined(c) ? (c.IsAttached() ? "in the world at " + CPV(c.GetWorldPosition()) : "made, not in the world") : (sys.IsSpawning(this.m_cabin) ? "being made" : "none")), "
      + s"ship \(IsDefined(s) ? (s.IsAttached() ? "in the world at " + CPV(s.GetWorldPosition()) : "made, not in the world") : (sys.IsSpawning(this.m_ship) ? "being made" : "none"))";
  }

  private final func Put(e: ref<Entity>, at: Vector4, turn: Quaternion) {
    if !IsDefined(e) || !e.IsAttached() {
      return;
    }
    if this.m_moves == 0 {
      // an entity the game has no place for (it would say nought) must not be moved
      let p = e.GetWorldPosition();
      this.m_moves = AbsF(p.X) + AbsF(p.Y) + AbsF(p.Z) > 1.0 ? 1 : 2;
      CPLog("stage", s"the game has the ship's parts at \(CPV(p)): \(this.m_moves == 1 ? "they can be moved" : "THEY CANNOT BE MOVED")");
    }
    if this.m_moves != 1 {
      return;
    }
    let t: WorldTransform;
    WorldTransform.SetPosition(t, at);
    WorldTransform.SetOrientation(t, turn);
    e.SetWorldTransform(t);
  }

  /// everything at pose p; outside: the view is beside the ship (the cabin's own shell and lamps stay)
  public final func Move(p: CPPose, up: Bool, t: Float, view: Int32, lookYaw: Float, lookUp: Float, calm: Float) {
    let sys = GameInstance.GetStaticEntitySystem();
    let frame = CPGeo.Axes(p.yaw, p.pitch, p.roll);
    this.Put(sys.GetEntity(this.m_cabin), CPGeo.V(p.x, p.y, p.z, 1.0), CPGeo.Quat(frame));
    if IsDefined(this.m_shades) && AbsF(p.shades - this.m_shadeAt) > 0.0005 {
      this.m_shadeAt = p.shades;
      this.m_shades.SetLocalPosition(CPGeo.V(0.0, 0.0, 1.2 * p.shades, 1.0));
    }
    if IsDefined(this.m_fore) && AbsF(p.hatch - this.m_hatchAt) > 0.0005 {
      this.m_hatchAt = p.hatch;
      this.m_fore.SetLocalPosition(CPGeo.V(3.605, 12.0 + 1.99 * p.hatch, 0.0, 1.0));
      this.m_aft.SetLocalPosition(CPGeo.V(3.605, 12.0 - 1.99 * p.hatch, 0.0, 1.0));
    }
    // the ship: whole from outside; while the view is in the cabin it waits 400 m under it, never in a window
    let foot = CPFlight.ShipFoot(p);
    let axes = CPFlight.ShipAxes(p);
    if view != 2 {
      foot = CPGeo.V(foot.X - frame.u.X * 400.0, foot.Y - frame.u.Y * 400.0, foot.Z - frame.u.Z * 400.0, 1.0);
    }
    this.Put(sys.GetEntity(this.m_ship), foot, CPGeo.Quat(axes));
    if IsDefined(this.m_fire) {
      // off: 34 m up inside the ship; it comes out as the engines start, and flickers by a third of a turn
      this.m_spin = (this.m_spin + 1) % 3;
      let back = 34.0 * (1.0 - p.fire) - 1.2 * Cast<Float>(this.m_spin - 1) * p.fire;
      this.m_fire.SetLocalPosition(CPGeo.V(0.0, 0.0, back, 1.0));
      this.m_fire.SetLocalOrientation(CPGeo.Turn(120.0 * Cast<Float>(this.m_spin), 0.0, 0.0));
    }
    let sh = CPFlight.ShakeTurn(t, p.shake * calm);
    if IsDefined(this.m_rider) {
      let yaw = lookYaw + sh.X;
      let pitch = lookUp + sh.Y;
      if view == 1 {
        this.m_rider.SetLocalPosition(CPGeo.V(0.0, -12.4, 1.62, 1.0));
        pitch -= 4.0;
      } else {
        this.m_rider.SetLocalPosition(CPGeo.V(this.m_seatX, this.m_seatY + 0.35, 1.25, 1.0));
        yaw = yaw + (this.m_seatX >= 0.0 ? -72.0 : 72.0);
        pitch -= 3.0;
      }
      this.m_rider.SetLocalOrientation(CPGeo.Turn(yaw, pitch, sh.Z));
    }
    if view == 2 && IsDefined(this.m_chase) {
      // the camera beside the ship, in the ship's own frame: they move as one
      let at = CPFlight.ChasePlace(up, p, t);
      let mid = CPFlight.ShipMiddle(p);
      let real = CPFlight.ShipFoot(p);
      let dx = mid.X - at.X;
      let dy = mid.Y - at.Y;
      let dz = mid.Z - at.Z;
      let d = SqrtF(dx * dx + dy * dy + dz * dz);
      let lookY = CPGeo.Atan2(-dx, dy) + lookYaw;
      let lookP = 57.2957795 * AsinF(dz / d) + lookUp;
      let world = CPGeo.Axes(lookY, lookP, 0.0);
      let rx = at.X - real.X;
      let ry = at.Y - real.Y;
      let rz = at.Z - real.Z;
      let local = CPGeo.V(
        rx * axes.r.X + ry * axes.r.Y + rz * axes.r.Z,
        rx * axes.f.X + ry * axes.f.Y + rz * axes.f.Z,
        rx * axes.u.X + ry * axes.u.Y + rz * axes.u.Z,
        1.0
      );
      this.m_chase.SetLocalPosition(local);
      this.m_chase.SetLocalOrientation(CPGeo.Quat(CPStage.Into(axes, world)));
    }
  }

  /// a frame of the world's as seen in another one
  public final static func Into(a: CPAxes, w: CPAxes) -> CPAxes {
    let o: CPAxes;
    o.r = CPStage.In(a, w.r);
    o.f = CPStage.In(a, w.f);
    o.u = CPStage.In(a, w.u);
    return o;
  }

  public final static func In(a: CPAxes, d: Vector4) -> Vector4 {
    return CPGeo.V(
      d.X * a.r.X + d.Y * a.r.Y + d.Z * a.r.Z,
      d.X * a.f.X + d.Y * a.f.Y + d.Z * a.f.Z,
      d.X * a.u.X + d.Y * a.u.Y + d.Z * a.u.Z,
      0.0
    );
  }

  /// which view is on: 0 the player's own, 1 the rider's, 2 beside the ship
  public final func See(which: Int32) {
    if which == this.m_active {
      return;
    }
    if this.m_active == 1 && IsDefined(this.m_rider) { this.m_rider.Deactivate(0.0, false); }
    if this.m_active == 2 && IsDefined(this.m_chase) { this.m_chase.Deactivate(0.0, false); }
    if which == 1 && IsDefined(this.m_rider) {
      this.m_rider.SetFOV(72.0);
      this.m_rider.Activate(0.0, false);
    }
    if which == 2 && IsDefined(this.m_chase) {
      this.m_chase.SetFOV(60.0);
      this.m_chase.Activate(0.0, false);
    }
    this.m_active = which;
    CPLog("stage", s"the view: \(which == 0 ? "the player's own" : (which == 1 ? "in the cabin" : "beside the ship"))");
  }

  public final func Eye() -> Vector4 {
    if this.m_active == 1 && IsDefined(this.m_rider) {
      return Matrix.GetTranslation(this.m_rider.GetLocalToWorld());
    }
    if this.m_active == 2 && IsDefined(this.m_chase) {
      return Matrix.GetTranslation(this.m_chase.GetLocalToWorld());
    }
    return CPGeo.V(0.0, 0.0, 0.0, 0.0);
  }

  public final func Gone() {
    this.See(0);
    let sys = GameInstance.GetStaticEntitySystem();
    if IsDefined(sys) {
      sys.DespawnTagged(n"CrystalPalace.Cabin");
      sys.DespawnTagged(n"CrystalPalace.Ship");
    }
    this.m_rider = null;
    this.m_chase = null;
    this.m_shades = null;
    this.m_fore = null;
    this.m_aft = null;
    this.m_fire = null;
    ArrayClear(this.m_lamps);
    this.m_parts = 0;
  }
}
