// Crystal Palace -- a view of the mod's own that stands where it is put: over the hands at a table, before a slot machine, up to a console.
//
// Seen in the game on 2 January 2027: a camera that is shifted inside a thing that stands still loses the station. It looks out of the
// middle of Night City, from under its streets -- whoever sat down to play found himself back on the map. The game reckons a camera's
// place from the thing it belongs to, and only when that thing is moved. So the camera sits at the very middle of an empty thing that
// belongs to nothing else, and that thing is what moves: as the rocket's cabin does, whose camera has always been where it should.
module CrystalPalace

public class CPEye extends IScriptable {
  private let m_tag: CName;
  private let m_id: EntityID;
  private let m_cam: ref<CameraComponent>;
  private let m_cams: array<ref<CameraComponent>>;   // every one the game has put together, and whose it is
  private let m_of: array<EntityID>;
  private let m_at: Vector4;
  private let m_yaw: Float;
  private let m_pitch: Float;
  private let m_fov: Float;
  private let m_open: Bool;
  private let m_pushed: Bool;
  private let m_pushes: Int32;

  public final func Init(tag: CName) {
    this.m_tag = tag;
  }

  /// the empty thing with the camera in it, made where the view is to stand (half a metre below it: its first move is a real one)
  public final func Make(at: Vector4, yaw: Float, pitch: Float, fov: Float) {
    this.Gone();
    this.m_at = at;
    this.m_yaw = yaw;
    this.m_pitch = pitch;
    this.m_fov = fov;
    let spec = new StaticEntitySpec();
    spec.templatePath = CPStage.Host();
    spec.position = CPGeo.V(at.X, at.Y, at.Z - 0.5, 1.0);
    spec.orientation = CPGeo.Turn(yaw, pitch, 0.0);
    spec.attached = true;
    spec.tags = [n"CrystalPalace", this.m_tag];
    this.m_id = GameInstance.GetStaticEntitySystem().SpawnEntity(spec);
  }

  /// the game puts it together
  public final func OnAssemble(e: ref<Entity>) {
    let c = new CameraComponent();
    c.name = n"cp_eye";
    c.id = CreateCRUID(7700100994ul);
    e.AddComponent(c);
    ArrayPush(this.m_cams, c);
    ArrayPush(this.m_of, e.GetEntityID());
  }

  private final func Thing() -> ref<Entity> = GameInstance.GetStaticEntitySystem().GetEntity(this.m_id)

  /// it is in the world, and the game knows where
  public final func There() -> Bool {
    let e = this.Thing();
    if !IsDefined(e) || !e.IsAttached() {
      return false;
    }
    if !IsDefined(this.m_cam) {
      let i = 0;
      while i < ArraySize(this.m_of) {
        if this.m_of[i] == this.m_id { this.m_cam = this.m_cams[i]; }
        i += 1;
      }
      if !IsDefined(this.m_cam) { return false; }
    }
    let p = e.GetWorldPosition();
    return AbsF(p.X) + AbsF(p.Y) + AbsF(p.Z) > 1.0;
  }

  /// how far the game has the camera itself from where it should be, in metres; less than 0: there is none yet
  public final func Astray() -> Float {
    if !IsDefined(this.m_cam) {
      return -1.0;
    }
    return CPEye.Far(Matrix.GetTranslation(this.m_cam.GetLocalToWorld()), this.m_at);
  }

  private final static func Far(a: Vector4, b: Vector4) -> Float {
    let dx = a.X - b.X;
    let dy = a.Y - b.Y;
    let dz = a.Z - b.Z;
    return SqrtF(dx * dx + dy * dy + dz * dz);
  }

  public final func Pushes() -> Int32 = this.m_pushes

  public final func Put(at: Vector4, yaw: Float, pitch: Float, fov: Float) {
    // (should the game have left the camera behind, its thing goes a hand's breadth away and back: a real move has it reckoned anew)
    let lost = this.m_open && !this.m_pushed && this.m_pushes < 20 && this.Astray() > 3.0;
    this.m_at = at;
    this.m_yaw = yaw;
    this.m_pitch = pitch;
    if !this.There() {
      return;
    }
    this.m_pushed = lost;
    if lost { this.m_pushes += 1; }
    let t: WorldTransform;
    WorldTransform.SetPosition(t, lost ? CPGeo.V(at.X, at.Y, at.Z - 0.1, 1.0) : at);
    WorldTransform.SetOrientation(t, CPGeo.Turn(yaw, pitch, 0.0));
    let e = this.Thing();
    e.SetWorldTransform(t);
    if fov != this.m_fov {
      this.m_fov = fov;
      this.m_cam.SetFOV(fov);
    }
  }

  /// once more where it is
  public final func Stand() {
    this.Put(this.m_at, this.m_yaw, this.m_pitch, this.m_fov);
  }

  public final func Open(seconds: Float) {
    if !this.There() {
      return;
    }
    this.Stand();
    this.m_cam.SetFOV(this.m_fov);
    this.m_cam.Activate(seconds, false);
    this.m_open = true;
  }

  public final func Shut(seconds: Float) {
    if this.m_open && IsDefined(this.m_cam) { this.m_cam.Deactivate(seconds, false); }
    this.m_open = false;
  }

  public final func IsOpen() -> Bool = this.m_open

  /// how far the picture on the screen is taken from where it should be, in metres; less than 0: the game does not say
  public final func Off() -> Float {
    let t: Transform;
    if !GameInstance.GetCameraSystem(GetGameInstance()).GetActiveCameraWorldTransform(t) {
      return -1.0;
    }
    return CPEye.Far(t.position, this.m_at);
  }

  public final func Gone() {
    this.Shut(0.0);
    GameInstance.GetStaticEntitySystem().DespawnTagged(this.m_tag);
    this.m_cam = null;
    this.m_pushed = false;
    this.m_pushes = 0;
    ArrayClear(this.m_cams);
    ArrayClear(this.m_of);
  }
}
