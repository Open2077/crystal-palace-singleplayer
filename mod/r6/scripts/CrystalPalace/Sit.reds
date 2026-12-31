// Crystal Palace -- sitting down: the benches, the Food Hall's stools, the studio's chairs, the Holo Opera House's seats, in the places
// the multiplayer station seats you. V sits in the game's own way: a workspot on an entity of the seat's, one of those the game has for V.
module CrystalPalace

public class CPSit extends IScriptable {
  public let sys: wref<CPSystem>;
  private let m_state: Int32;         // 0 standing, 1 the seat is being made, 2 sitting down, 3 seated, 4 getting up
  private let m_since: Float;
  private let m_id: EntityID;
  private let m_made: Bool;
  private let m_seat: wref<GameObject>;
  private let m_from: Vector4;
  private let m_fromYaw: Float;
  private let m_stool: Bool;
  private let m_tries: Int32;

  public final func Busy() -> Bool = this.m_state > 0
  public final func Seated() -> Bool = this.m_state == 3

  private final func Go(state: Int32) {
    this.m_state = state;
    this.m_since = this.sys.Now();
  }

  private final func Spots() -> ref<WorkspotGameSystem> = GameInstance.GetWorkspotSystem(this.sys.Game())

  /// V sits down: at, the floor under the seat; yaw, the way the seat faces
  public final func Down(at: Vector4, yaw: Float, stool: Bool) {
    if this.m_state > 0 {
      return;
    }
    let v = this.sys.Player();
    if v.IsInCombat() {
      this.sys.Screen().Note("Not now.", 3.0);
      this.sys.Wake();
      return;
    }
    this.m_from = v.GetWorldPosition();
    this.m_fromYaw = v.GetWorldYaw();
    this.m_stool = stool;
    this.m_tries = 0;
    this.m_made = false;
    let spec = new StaticEntitySpec();
    spec.templatePath = CPStage.Host();
    spec.position = at;
    spec.orientation = CPGeo.Turn(yaw, 0.0, 0.0);
    spec.attached = true;
    spec.tags = [n"CrystalPalace", n"CrystalPalace.Seat"];
    this.m_id = GameInstance.GetStaticEntitySystem().SpawnEntity(spec);
    this.sys.Root(true);
    CPLog("sit", s"down on \(stool ? "a stool" : "a seat") at \(CPV(at)), facing \(CPF(yaw)), from \(CPV(this.m_from))");
    this.Go(1);
  }

  /// the game puts the seat's entity together: its workspot
  public final func OnSeat(e: ref<Entity>) {
    if this.m_state != 1 {
      return;
    }
    let w = new WorkspotResourceComponent();
    w.name = n"cp_sit";
    w.id = CreateCRUID(7700300001ul);
    if this.m_stool {
      w.workspotResource *= r"base\\workspots\\player\\bar\\player__sit_barstool_bar_lean_front__sit_around__01.workspot";
    } else {
      w.workspotResource *= r"base\\workspots\\player\\chair\\player__sit_chair__sit_around__01.workspot";
    }
    e.AddComponent(w);
    this.m_seat = e as GameObject;
    this.m_made = true;
  }

  private final func Play() {
    this.m_tries += 1;
    this.Spots().PlayInDeviceSimple(this.m_seat, this.sys.Player(), true, n"cp_sit", n"None", n"None", 0.5, WorkspotSlidingBehaviour.PlayAtResourcePosition);
    this.Go(2);
  }

  /// four times a second
  public final func Tick(now: Float) {
    if this.m_state == 0 {
      return;
    }
    let v = this.sys.Player();
    let since = now - this.m_since;
    if this.m_state == 1 {
      if this.m_made && !IsDefined(this.m_seat) {
        this.Off("the seat's entity is no game object");
        return;
      }
      if IsDefined(this.m_seat) && this.m_seat.IsAttached() && since > 0.4 {
        this.Play();
        return;
      }
      if since > 4.0 { this.Off("the seat did not come"); }
      return;
    }
    if this.m_state == 2 {
      if since < 0.7 {
        return;
      }
      if this.Spots().IsActorInWorkspot(v) {
        CPLog("sit", s"seated at \(CPV(v.GetWorldPosition())) after \(this.m_tries) tries");
        this.sys.Screen().Prompt("F", "Stand up");
        this.Go(3);
        return;
      }
      if since > 1.2 {
        if this.m_tries < 4 { this.Play(); } else { this.Off("the game does not seat V here"); }
      }
      return;
    }
    if this.m_state == 3 {
      if !this.Spots().IsActorInWorkspot(v) { this.Off("up again"); }
      return;
    }
    let still = this.Spots().IsActorInWorkspot(v);
    if !still || since > 2.2 {
      if still { this.Spots().StopInDevice(v); }
      this.Off(still ? "up again, taken off the seat" : "up again");
    }
  }

  /// F, or any step
  public final func Key(k: EInputKey) {
    if this.m_state != 3 {
      return;
    }
    switch k {
      case EInputKey.IK_F:
      case EInputKey.IK_E:
      case EInputKey.IK_W:
      case EInputKey.IK_A:
      case EInputKey.IK_S:
      case EInputKey.IK_D:
      case EInputKey.IK_Space:
      case EInputKey.IK_Pad_X_SQUARE:
      case EInputKey.IK_Pad_B_CIRCLE:
      case EInputKey.IK_Pad_A_CROSS: this.Up(); break;
    }
  }

  public final func Up() {
    if this.m_state != 3 {
      return;
    }
    let ahead: Vector3;
    this.sys.Screen().PromptOff();
    this.Spots().SendFastExitSignal(this.sys.Player(), ahead, false, true, false);
    this.Go(4);
  }

  /// it is over: V stands where V came from, the seat's entity gone
  private final func Off(why: String) {
    let v = this.sys.Player();
    this.m_state = 0;
    this.sys.Screen().PromptOff();
    this.sys.Root(false);
    GameInstance.GetStaticEntitySystem().DespawnEntity(this.m_id);
    this.m_seat = null;
    GameInstance.GetTeleportationFacility(this.sys.Game()).Teleport(v, this.m_from, CPGeo.Facing(this.m_fromYaw));
    CPLog("sit", s"\(why); standing at \(CPV(this.m_from))");
  }

  /// the session ends, a journey begins
  public final func Abort(why: String) {
    if this.m_state == 0 {
      return;
    }
    if this.Spots().IsActorInWorkspot(this.sys.Player()) { this.Spots().StopInDevice(this.sys.Player()); }
    this.Off(why);
  }
}
