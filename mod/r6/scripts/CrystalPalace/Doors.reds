// Crystal Palace -- the station's doors. They are the game's own doors: F opens them as anywhere in Night City. This looks after the
// rest: a door that has not opened a moment after you asked (one that wants a skill you do not have, or gives no prompt) is opened
// for you, and shut again when you have gone on.
module CrystalPalace

public class CPDoors extends IScriptable {
  public let sys: wref<CPSystem>;
  private let m_doors: array<wref<Door>>;
  private let m_forced: array<wref<Door>>;
  private let m_asked: Float;
  private let m_new: array<wref<Door>>;     // those just come: put here by the engine's threads, taken up at the next beat
  private let m_newAt: Int32;
  private let m_took: Int32;
  private let m_told: Int32;

  /// the kinds the station has (its lifts' doors are the lifts' business)
  public final static func Kinds() -> array<ResRef> {
    return [
      r"base\\gameplay\\devices\\doors\\single_door\\single_sliding_door_4.ent",
      r"base\\gameplay\\devices\\doors\\double_door\\double_door_sliding_n.ent",
      r"base\\gameplay\\devices\\doors\\double_door\\glass_double_door.ent",
      r"ep1\\quest\\main_quests\\q305\\entities\\q305_airlock_doors.ent"
    ];
  }

  public final func Init() {
    ArrayResize(this.m_new, 1024);
  }

  /// a door comes into the world
  public final func Came(e: ref<Entity>) {
    let d = e as Door;
    if IsDefined(d) {
      this.m_new[this.m_newAt % 1024] = d;
      this.m_newAt += 1;
    }
  }

  private final func TakeUp() {
    if this.m_newAt - this.m_took > 1024 { this.m_took = this.m_newAt - 1024; }
    while this.m_took < this.m_newAt {
      let d = this.m_new[this.m_took % 1024];
      this.m_took += 1;
      if IsDefined(d) && CPSystem.IsAboard(d.GetWorldPosition()) { ArrayPush(this.m_doors, d); }
    }
    let n = ArraySize(this.m_doors);
    if n > 0 && this.m_told == 0 {
      this.m_told = n;
      let first = this.m_doors[0];
      CPLog("doors", s"the first \(n) of the station's doors are in the world, one at \(CPV(first.GetWorldPosition()))");
    }
  }

  private final static func Of(d: ref<Door>) -> ref<DoorControllerPS> {
    return d.GetDevicePS() as DoorControllerPS;
  }

  /// F, and nothing of the mod's within reach: perhaps at a door
  public final func Asked(now: Float) {
    this.m_asked = now;
  }

  private final func Nearest(at: Vector4, reach: Float) -> Int32 {
    let best = -1;
    let least = reach;
    let i = 0;
    while i < ArraySize(this.m_doors) {
      let d = this.m_doors[i];
      if IsDefined(d) {
        let p = d.GetWorldPosition();
        let far = CPGeo.Dist2D(at.X, at.Y, p.X, p.Y);
        if far < least && AbsF(p.Z - at.Z) < 2.5 {
          least = far;
          best = i;
        }
      }
      i += 1;
    }
    return best;
  }

  private final func Order(d: ref<Door>, open: Bool) {
    let ps = CPDoors.Of(d);
    if !IsDefined(ps) {
      return;
    }
    let sys = GameInstance.GetPersistencySystem(this.sys.Game());
    if open {
      let a = new QuestForceOpen();
      a.clearanceLevel = 99;
      a.SetUp(ps);
      a.SetProperties();
      sys.QueuePSDeviceEvent(a);
    } else {
      let b = new QuestForceClose();
      b.clearanceLevel = 99;
      b.SetUp(ps);
      b.SetProperties(1.0);
      sys.QueuePSDeviceEvent(b);
    }
  }

  /// the door at a place told to open, or to shut (the airlocks)
  public final func OpenAt(p: Vector4) -> Bool {
    let k = this.Nearest(p, 2.5);
    if k < 0 {
      return false;
    }
    this.Order(this.m_doors[k], true);
    return true;
  }

  /// an airlock's door gives no "open" of its own: it opens at the end of a cycle
  public final func SealAt(p: Vector4) {
    let k = this.Nearest(p, 2.5);
    if k < 0 {
      return;
    }
    let ps = CPDoors.Of(this.m_doors[k]);
    if IsDefined(ps) && !ps.IsSealed() && !ps.IsOpen() {
      let a = new QuestForceSeal();
      a.clearanceLevel = 99;
      a.SetUp(ps);
      a.SetProperties();
      GameInstance.GetPersistencySystem(this.sys.Game()).QueuePSDeviceEvent(a);
    }
  }

  public final func ShutAt(p: Vector4) {
    let k = this.Nearest(p, 2.5);
    if k >= 0 { this.Order(this.m_doors[k], false); }
  }

  public final func Tick(at: Vector4, now: Float) {
    this.TakeUp();
    let i = ArraySize(this.m_doors) - 1;
    while i >= 0 {
      if !IsDefined(this.m_doors[i]) { ArrayErase(this.m_doors, i); }
      i -= 1;
    }
    if this.m_asked > 0.0 && now - this.m_asked > 0.8 {
      this.m_asked = 0.0;
      let k = this.Nearest(at, 3.6);
      if k >= 0 {
        let d = this.m_doors[k];
        let ps = CPDoors.Of(d);
        if IsDefined(ps) && !ps.IsOpen() {
          this.Order(d, true);
          ArrayPush(this.m_forced, d);
          CPLog("doors", s"the door at \(CPV(d.GetWorldPosition())) had not opened by itself (locked \(ps.IsLocked()), sealed \(ps.IsSealed())): opened for you");
        }
      }
    }
    i = ArraySize(this.m_forced) - 1;
    while i >= 0 {
      let f = this.m_forced[i];
      if !IsDefined(f) {
        ArrayErase(this.m_forced, i);
      } else {
        let p = f.GetWorldPosition();
        if CPGeo.Dist2D(at.X, at.Y, p.X, p.Y) > 7.0 {
          this.Order(f, false);
          ArrayErase(this.m_forced, i);
        }
      }
      i -= 1;
    }
  }

  /// the doors round a place, for the log
  public final func Describe(at: Vector4) -> String {
    let n = 0;
    let open = 0;
    let out = "";
    let i = 0;
    while i < ArraySize(this.m_doors) {
      let d = this.m_doors[i];
      if IsDefined(d) {
        let p = d.GetWorldPosition();
        let ps = CPDoors.Of(d);
        if IsDefined(ps) {
          n += 1;
          if ps.IsOpen() { open += 1; }
          if CPGeo.Dist2D(at.X, at.Y, p.X, p.Y) < 32.0 && AbsF(p.Z - at.Z) < 3.0 && StrLen(out) < 240 {
            out += s"; \(CPV(p)) \(ps.IsOpen() ? "open" : (ps.IsLocked() ? "LOCKED" : (ps.IsSealed() ? "SEALED" : "shut")))\(ps.HasAnySkillCheckActive() ? " WANTS A SKILL" : "")";
          }
        }
      }
      i += 1;
    }
    return s"\(n) doors here, \(open) open\(out)";
  }
}
