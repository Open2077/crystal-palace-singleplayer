// Crystal Palace -- the Orbital Air rocket itself (1.2.0): its hull, its legs, its lamps, its engines burning, its trail, and the
// clouds round NCX's launch mount.
//
// The game's own entity of this ship hangs on an animated skeleton behind a vehicle's level-of-detail rule: made by a script it
// shows nothing. So the hull is put together here, out of the game's own meshes of it, on an empty object -- as the cabin is
// (Stage.reds). Its lamps, its engines (the effect of the game's own launch), its trail and the clouds are small files of the mod's
// (archive crystal_palace_parts: names of the game's parts, nothing of the game's in them) that go along with it.
// The ship is used twice: round the flight's cabin, looked at from outside, and standing on NCX's mount while nobody flies.
module CrystalPalace

/// what goes along with the hull. kind: 0 lamps, 1 the launch flames, 2 the landing flames, 3 the trail, 4 the vapour of a ship that stands,
/// 5 the mod's own flames in the engines' bells (the game's hang straight down whichever way the ship lies: they are for the city alone)
public struct CPShipPart {
  public let id: EntityID;
  public let kind: Int32;
  public let under: Bool;             // out of sight, under the ground
}

public class CPShip extends IScriptable {
  public let name: String;
  private let m_tag: CName;
  private let m_partTag: CName;
  private let m_id: EntityID;
  private let m_made: Bool;
  private let m_meshes: Int32;
  private let m_legs: ref<MeshComponent>;
  private let m_legsOn: Bool;
  private let m_parts: array<CPShipPart>;
  private let m_parked: Bool;
  private let m_at: Vector4;
  private let m_turn: Quaternion;
  private let m_third: Int32;          // our flames flicker: a third of a turn in every frame

  public final func Init(name: String, tag: CName, partTag: CName) {
    this.name = name;
    this.m_tag = tag;
    this.m_partTag = partTag;
  }

  public final static func File(kind: Int32) -> ResRef {
    switch kind {
      case 0: return r"crystal_palace\\ship\\orbital_air_lamps.ent";
      case 1: return r"crystal_palace\\ship\\orbital_air_fire.ent";
      case 2: return r"crystal_palace\\ship\\orbital_air_brake.ent";
      case 3: return r"crystal_palace\\ship\\orbital_air_trail.ent";
      case 5: return r"crystal_palace\\ship\\orbital_air_flame.ent";
    }
    return r"crystal_palace\\ship\\orbital_air_idle.ent";
  }

  public final static func Word(kind: Int32) -> String {
    switch kind {
      case 0: return "lamps";
      case 1: return "launch flames";
      case 2: return "landing flames";
      case 3: return "trail";
      case 5: return "flames";
    }
    return "vapour";
  }

  /// under the sea and the city: nobody looks there
  private final static func Under(at: Vector4) -> Vector4 = CPGeo.V(at.X, at.Y, -3000.0, 1.0)

  private final static func Spawn(path: ResRef, at: Vector4, turn: Quaternion, tag: CName) -> EntityID {
    let spec = new StaticEntitySpec();
    spec.templatePath = path;
    spec.position = at;
    spec.orientation = turn;
    spec.attached = true;
    spec.tags = [n"CrystalPalace", tag];
    return GameInstance.GetStaticEntitySystem().SpawnEntity(spec);
  }

  /// the ship made with its foot there
  public final func Make(at: Vector4, turn: Quaternion, legs: Bool) {
    this.Gone();
    this.m_at = at;
    this.m_turn = turn;
    this.m_legsOn = legs;
    this.m_made = true;
    this.m_id = CPShip.Spawn(CPStage.Host(), at, turn, this.m_tag);
    CPLog("ship", s"\(this.name): asked for at \(CPV(at))");
  }

  /// the game puts it together: the hull's parts. The passengers' capsule lies in the bay on its side, the doors shut round it
  public final func OnAssemble(e: ref<Entity>) {
    let at = [CPGeo.V(0.0, 0.0, 0.0, 1.0), CPGeo.V(0.0, 0.0, 0.0, 1.0), CPGeo.V(0.0, 0.0, 0.0, 1.0), CPGeo.V(-5.246, 0.0, 146.557, 1.0),
              CPGeo.V(-8.43, 0.0, 156.054, 1.0), CPGeo.V(-9.303, 0.0, 132.441, 1.0), CPGeo.V(0.0, 0.0, 0.0, 1.0), CPGeo.V(0.0, 0.0, 0.0, 1.0), CPGeo.V(-7.35, 0.0, 144.8, 1.0)];
    this.m_meshes = 0;
    let i = 0;
    while i < 9 {
      let m = CPStage.NewMesh(200 + i, StringToName(s"cp_ship_\(i)"), CPShip.Hull(i), n"default");
      m.castShadows = shadowsShadowCastingMode.Always;
      m.castLocalShadows = shadowsShadowCastingMode.Always;
      m.SetLocalPosition(at[i]);
      if i == 8 { m.SetLocalOrientation(CPGeo.Q(0.5, -0.5, -0.5, 0.5)); }
      e.AddComponent(m);
      this.m_meshes += 1;
      i += 1;
    }
    this.m_legs = CPStage.NewMesh(210, n"cp_ship_legs", r"ep1\\vehicles\\special\\orbital_air_rocket\\entities\\meshes\\orbital_air_rocket_ext01_legs.mesh", n"default");
    this.m_legs.castShadows = shadowsShadowCastingMode.Always;
    this.m_legs.isEnabled = this.m_legsOn;
    e.AddComponent(this.m_legs);
    this.m_meshes += 1;
  }

  private final static func Hull(i: Int32) -> ResRef {
    switch i {
      case 0: return r"ep1\\vehicles\\special\\orbital_air_rocket\\entities\\meshes\\orbital_air_rocket_ext01_chassis.mesh";
      case 1: return r"ep1\\vehicles\\special\\orbital_air_rocket\\entities\\meshes\\orbital_air_rocket_ext01_boosters.mesh";
      case 2: return r"ep1\\vehicles\\special\\orbital_air_rocket\\entities\\meshes\\orbital_air_rocket_ext01_chassis_stickers.mesh";
      case 3: return r"ep1\\vehicles\\special\\orbital_air_rocket\\entities\\meshes\\orbital_air_rocket_ext01_capsule_frame.mesh";
      case 4: return r"ep1\\vehicles\\special\\orbital_air_rocket\\entities\\meshes\\orbital_air_rocket_ext01_door_top.mesh";
      case 5: return r"ep1\\vehicles\\special\\orbital_air_rocket\\entities\\meshes\\orbital_air_rocket_ext01_door_bottom.mesh";
      case 6: return r"ep1\\vehicles\\special\\orbital_air_rocket\\entities\\meshes\\orbital_air_rocket_ext01_door_left.mesh";
      case 7: return r"ep1\\vehicles\\special\\orbital_air_rocket\\entities\\meshes\\orbital_air_rocket_ext01_door_right.mesh";
    }
    return r"ep1\\vehicles\\special\\orbital_air_capsule\\entities\\meshes\\orbital_air_capsule_ext01_exterior_01.mesh";
  }

  public final func Entity() -> ref<Entity> = GameInstance.GetStaticEntitySystem().GetEntity(this.m_id)
  public final func Made() -> Bool = this.m_made

  public final func Has(kind: Int32) -> Bool {
    let i = 0;
    while i < ArraySize(this.m_parts) {
      if this.m_parts[i].kind == kind { return true; }
      i += 1;
    }
    return false;
  }

  /// a part that goes along with it. under: made out of sight, to be brought when it is wanted (an effect starts as it is made)
  public final func Want(kind: Int32, under: Bool) {
    if this.Has(kind) { return; }
    let p: CPShipPart;
    p.kind = kind;
    p.under = under;
    p.id = CPShip.Spawn(CPShip.File(kind), under ? CPShip.Under(this.m_at) : this.m_at, this.m_turn, this.m_partTag);
    ArrayPush(this.m_parts, p);
  }

  public final func Drop(kind: Int32) {
    let i = ArraySize(this.m_parts) - 1;
    while i >= 0 {
      if this.m_parts[i].kind == kind {
        GameInstance.GetStaticEntitySystem().DespawnEntity(this.m_parts[i].id);
        ArrayErase(this.m_parts, i);
      }
      i -= 1;
    }
  }

  private final static func Place(id: EntityID, at: Vector4, turn: Quaternion) -> Bool {
    let e = GameInstance.GetStaticEntitySystem().GetEntity(id);
    if !IsDefined(e) || !e.IsAttached() {
      return false;
    }
    let p = e.GetWorldPosition();
    if AbsF(p.X) + AbsF(p.Y) + AbsF(p.Z) < 1.0 {
      return false;                                           // (an entity the game has no place for must not be moved)
    }
    let t: WorldTransform;
    WorldTransform.SetPosition(t, at);
    WorldTransform.SetOrientation(t, turn);
    e.SetWorldTransform(t);
    return true;
  }

  /// where our flames are: as the engines start and stop they slide out of the bells and back in (66 m: they are that long), and they flicker
  private final func Flames(fire: Float, out turn: Quaternion) -> Vector4 {
    let q = this.m_turn;
    let back = 66.0 * (1.0 - MinF(1.0, fire));
    this.m_third = (this.m_third + 1) % 3;
    let a = CPGeo.Rad(60.0 * Cast<Float>(this.m_third));
    // (a turn about the ship's own long way first, then the ship's)
    let s = SinF(a);
    let c = CosF(a);
    turn = CPGeo.Q(q.i * c + q.j * s, q.j * c - q.i * s, q.k * c + q.r * s, q.r * c - q.k * s);
    return CPGeo.V(this.m_at.X + 2.0 * (q.i * q.k + q.r * q.j) * back, this.m_at.Y + 2.0 * (q.j * q.k - q.r * q.i) * back,
      this.m_at.Z + (1.0 - 2.0 * (q.i * q.i + q.j * q.j)) * back, 1.0);
  }

  /// all of it there; fire 0..1 (the engines), space: in orbit, down: on its way down over the city, trail: it leaves one, stands: on the
  /// mount, legs: they are out
  public final func Put(at: Vector4, turn: Quaternion, fire: Float, space: Bool, down: Bool, trail: Bool, stands: Bool, legs: Bool) {
    this.m_at = at;
    this.m_turn = turn;
    this.m_parked = false;
    CPShip.Place(this.m_id, at, turn);
    // (the trail runs out 45 s after it was made: it is made as it begins)
    if trail && !this.Has(3) {
      this.Want(3, false);
      CPLog("ship", s"\(this.name): its trail begins");
    }
    if !trail { this.Drop(3); }
    if NotEquals(legs, this.m_legsOn) && IsDefined(this.m_legs) {
      this.m_legsOn = legs;
      this.m_legs.Toggle(legs);
    }
    let i = 0;
    while i < ArraySize(this.m_parts) {
      let p = this.m_parts[i];
      let on = true;
      let there = at;
      let way = turn;
      if p.kind == 1 { on = fire >= 0.25 && !down && !space; }
      if p.kind == 2 { on = fire >= 0.25 && down; }
      if p.kind == 4 { on = stands && fire < 0.02; }
      if p.kind == 5 {
        on = fire > 0.02;
        if on { there = this.Flames(fire, way); }
      }
      if on || !p.under {
        if CPShip.Place(p.id, on ? there : CPShip.Under(at), way) && Equals(on, p.under) {
          p.under = !on;
          this.m_parts[i] = p;
          if p.kind > 0 { CPLog("ship", s"\(this.name): the \(CPShip.Word(p.kind)) \(on ? "on" : "off")"); }
        }
      }
      i += 1;
    }
  }

  /// out of sight while the view is in the cabin: never in a window
  public final func Park() {
    if this.m_parked || !CPShip.Place(this.m_id, CPShip.Under(this.m_at), this.m_turn) { return; }
    this.m_parked = true;
    let i = 0;
    while i < ArraySize(this.m_parts) {
      let p = this.m_parts[i];
      if !p.under && CPShip.Place(p.id, CPShip.Under(this.m_at), this.m_turn) {
        p.under = true;
        this.m_parts[i] = p;
      } else {
        if !p.under { this.m_parked = false; }                // (not in the world yet: again in the next frame)
      }
      i += 1;
    }
  }

  public final func Describe() -> String {
    let sys = GameInstance.GetStaticEntitySystem();
    let e = sys.GetEntity(this.m_id);
    let o = s"\(this.name) \(!this.m_made ? "none" : (IsDefined(e) ? (e.IsAttached() ? "in the world at " + CPV(e.GetWorldPosition()) : "made, not in the world") : (sys.IsSpawning(this.m_id) ? "being made" : "GONE"))), \(this.m_meshes) meshes";
    let i = 0;
    while i < ArraySize(this.m_parts) {
      let q = sys.GetEntity(this.m_parts[i].id);
      o += s", \(CPShip.Word(this.m_parts[i].kind)) \(IsDefined(q) && q.IsAttached() ? (this.m_parts[i].under ? "ready" : "there") : (sys.IsSpawning(this.m_parts[i].id) ? "being made" : "MISSING"))";
      i += 1;
    }
    return o;
  }

  public final func Gone() {
    let sys = GameInstance.GetStaticEntitySystem();
    if IsDefined(sys) {
      sys.DespawnTagged(this.m_tag);
      sys.DespawnTagged(this.m_partTag);
    }
    ArrayClear(this.m_parts);
    this.m_legs = null;
    this.m_made = false;
    this.m_parked = false;
    this.m_meshes = 0;
  }

  // ------------------------------------------------------------------ the mount
  public final static func MountFoot() -> Vector4 = CPGeo.V(-3831.6, 381.2, 40.99, 1.0)

  /// the clouds round it, from the engines' start or the last seconds down (they thin out by themselves)
  public final static func Clouds(why: String) {
    GameInstance.GetStaticEntitySystem().DespawnTagged(n"CrystalPalace.Clouds");
    CPShip.Spawn(r"crystal_palace\\ship\\mount_smoke.ent", CPShip.MountFoot(), CPGeo.Q(0.0, 0.0, 0.0, 1.0), n"CrystalPalace.Clouds");
    CPLog("ship", s"clouds round the mount (\(why))");
  }

  public final static func NoClouds() {
    GameInstance.GetStaticEntitySystem().DespawnTagged(n"CrystalPalace.Clouds");
  }
}

/// The ship that stands on NCX's launch mount by the Tycho terminal, on its legs, its lamps lit, while V is in that part of the city and
/// nobody flies. While Phantom Liberty's last quest runs there, its own ship has the mount.
public class CPMount extends IScriptable {
  public let sys: wref<CPSystem>;
  private let m_ship: ref<CPShip>;
  private let m_on: Bool;
  private let m_lookAt: Float;
  private let m_said: Bool;
  private let m_cloudsAt: Float;
  private let m_askedAt: Float;

  public final func Init(sys: ref<CPSystem>) {
    this.sys = sys;
    this.m_ship = new CPShip();
    this.m_ship.Init("the ship on the mount", n"CrystalPalace.MountShip", n"CrystalPalace.MountParts");
    this.m_cloudsAt = -1.0;
  }

  public final func OnAssemble(e: ref<Entity>) {
    this.m_ship.OnAssemble(e);
  }

  /// the clouds are away by themselves after this
  public final func CloudsSince(now: Float) {
    this.m_cloudsAt = now;
  }

  private final func Quest() -> Bool {
    let j = GameInstance.GetJournalManager(this.sys.Game());
    if !IsDefined(j) { return false; }
    let c: JournalRequestContext;
    let f: JournalRequestStateFilter;
    f.active = true;
    c.stateFilter = f;
    let quests: array<wref<JournalEntry>>;
    j.GetQuests(c, quests);
    let i = 0;
    while i < ArraySize(quests) {
      if IsDefined(quests[i]) && StrFindFirst(quests[i].GetId(), "q306") >= 0 {
        return true;
      }
      i += 1;
    }
    return false;
  }

  public final func Tick(at: Vector4, now: Float) {
    if this.m_cloudsAt >= 0.0 && now - this.m_cloudsAt > 54.0 {
      this.m_cloudsAt = -1.0;
      CPShip.NoClouds();
    }
    if now - this.m_lookAt < 1.0 { return; }
    this.m_lookAt = now;
    let foot = CPShip.MountFoot();
    let d = CPGeo.Dist2D(at.X, at.Y, foot.X, foot.Y);
    let want = d < (this.m_on ? 3700.0 : 3500.0) && !this.sys.Travel().ShipTaken() && !this.Quest();
    if Equals(want, this.m_on) {
      if this.m_on && !this.m_said && now - this.m_askedAt > 4.0 {
        this.m_said = true;
        CPLog("ship", this.m_ship.Describe());
      }
      return;
    }
    this.m_on = want;
    if want {
      this.m_said = false;
      this.m_askedAt = now;
      // as it stands there: its nose up, tipped over by nothing, its right side to the city
      let p = this.sys.Travel().Stands();
      this.m_ship.Make(CPFlight.ShipFoot(p), CPGeo.Quat(CPFlight.ShipAxes(p)), true);
      this.m_ship.Want(0, false);
      this.m_ship.Want(4, false);
    } else {
      this.m_ship.Gone();
      CPLog("ship", s"the ship on the mount: away (\(d > 3500.0 ? "V is far off" : "it is needed, or the quest has the mount"))");
    }
  }

  public final func Clear() {
    this.m_on = false;
    this.m_ship.Gone();
    CPShip.NoClouds();
    this.m_cloudsAt = -1.0;
  }

  public final func Describe() -> String = this.m_ship.Describe()
}
