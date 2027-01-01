// Crystal Palace -- the moving walkways carry you, as on the multiplayer palace (its shared/walkways.lua: the same sums).
//
// The belts are models whose pictures run; nothing in the game moves a body that stands on one. So, every frame you are on a belt, the
// mod reads how fast V goes along it and gives V the push that is missing: the game's own PSMImpulse, a change of speed in metres a
// second, the event its explosions and its road-block traps push V with. Standing still you glide along at the belt's speed; your own
// steps add to it, or take off; the look is free, a jump keeps its speed, and off the belt your legs have you again. Should a game take
// no such push, a V who stands still is set along instead.
module CrystalPalace

public class CPWalkways extends IScriptable {
  public let sys: wref<CPSystem>;
  private let m_all: array<CPWalkway>;
  private let m_near: Int32;             // the walkway you are at, -1: none
  private let m_rides: Int32;
  // what the hands ask for, by the game's own actions
  private let m_x: Float;
  private let m_y: Float;
  private let m_keys: array<Bool>;       // forward, back, left, right
  private let m_heard: Int32;
  // the pace of V's own steps (walking, running, creeping), seen on plain floor
  private let m_pace: array<Float>;
  private let m_gait: Int32;
  private let m_held: Float;
  // the ride
  private let m_on: Int32;               // the walkway's number, -1: on no belt
  private let m_way: Int32;              // 1: along it, -1: back
  private let m_pull: Float;             // the legs' pull, learnt (m/s in a second)
  private let m_dt: Float;
  private let m_at: Float;
  private let m_time: Float;
  private let m_gone: Float;
  private let m_last: Float;
  private let m_frames: Int32;
  private let m_miss: Float;
  private let m_worst: Float;
  private let m_seen: Int32;
  private let m_stood: Float;
  private let m_set: Bool;               // the pushes do nothing in this game: V is set along

  public final func Init(sys: ref<CPSystem>) {
    this.sys = sys;
    this.m_all = CPBelts.All();
    this.m_near = -1;
    this.m_on = -1;
    this.m_pace = [3.6, 6.4, 1.8];
    this.m_keys = [false, false, false, false];
    this.m_dt = 0.016;
    let v = sys.Player();
    v.RegisterInputListener(this, n"MoveX");
    v.RegisterInputListener(this, n"MoveY");
    v.RegisterInputListener(this, n"Forward");
    v.RegisterInputListener(this, n"Back");
    v.RegisterInputListener(this, n"Left");
    v.RegisterInputListener(this, n"Right");
    let m = 0.0;
    let i = 0;
    while i < ArraySize(this.m_all) {
      m += 2.0 * this.m_all[i].long;
      i += 1;
    }
    CPLog("walkways", s"\(ArraySize(this.m_all)) moving walkways, \(CPF(m)) m of belt, \(CPF(CPBelts.Slow(), 1)) to \(CPF(CPBelts.Fast(), 1)) m/s, keep right");
  }

  protected cb func OnAction(action: ListenerAction, consumer: ListenerActionConsumer) -> Bool {
    let v = ListenerAction.GetValue(action);
    let down = AbsF(v) > 0.1 && NotEquals(ListenerAction.GetType(action), gameinputActionType.BUTTON_RELEASED);
    switch ListenerAction.GetName(action) {
      case n"MoveX": this.m_x = v; break;
      case n"MoveY": this.m_y = v; break;
      case n"Forward": this.m_keys[0] = down; break;
      case n"Back": this.m_keys[1] = down; break;
      case n"Left": this.m_keys[2] = down; break;
      case n"Right": this.m_keys[3] = down; break;
    }
    this.m_heard += 1;
    if this.m_heard == 1 { CPLog("walkways", s"the game tells of V's steps: \(NameToString(ListenerAction.GetName(action))) \(CPF(v, 2))"); }
    return false;
  }

  /// what the hands ask for, sideways and ahead (-1..1)
  private final func Ask() -> Vector4 {
    let x = this.m_x;
    let y = this.m_y;
    if AbsF(x) < 0.1 && AbsF(y) < 0.1 {
      x = (this.m_keys[3] ? 1.0 : 0.0) - (this.m_keys[2] ? 1.0 : 0.0);
      y = (this.m_keys[0] ? 1.0 : 0.0) - (this.m_keys[1] ? 1.0 : 0.0);
    }
    let n = SqrtF(x * x + y * y);
    if n < 0.1 { return CPGeo.V(0.0, 0.0, 0.0, 0.0); }
    let k = MinF(1.0, n) / n;
    return CPGeo.V(x * k, y * k, 0.0, 1.0);
  }

  // ------------------------------------------------------------------ the belts' sums (the multiplayer palace's shared/walkways.lua)
  private final static func Ramp(s: Float, a: Float, b: Float, c: Float, d: Float, first: Float) -> Float {
    let slow = CPBelts.Slow();
    let mid = CPBelts.Mid();
    let fast = CPBelts.Fast();
    if s <= 0.0 { return first; }
    if s <= a { return first + (slow - first) * s / a; }
    if s <= b { return slow + (mid - slow) * (s - a) / (b - a); }
    if s <= c { return mid; }
    if s <= d { return mid + (fast - mid) * (s - c) / (d - c); }
    return fast;
  }

  /// the belt's speed s metres from where you get on, on a belt so long
  public final static func SpeedAt(s: Float, long: Float) -> Float {
    return MinF(CPWalkways.Ramp(s, 4.0, 8.0, 13.0, 19.0, CPBelts.Slow()), CPWalkways.Ramp(long - s, 4.5, 9.5, 15.0, 23.0, CPBelts.Slow() * 0.8));
  }

  /// the belt under a place on walkway i: x, the metres from where you get on; y, its length; z, 1 along the walkway or -1 back; w, 1:
  /// there is one
  public final func Belt(i: Int32, at: Vector4) -> Vector4 {
    let w = this.m_all[i];
    let none = CPGeo.V(0.0, 0.0, 0.0, 0.0);
    if at.Z - w.z < -0.5 || at.Z - w.z > 1.3 { return none; }
    let rx = at.X - w.x;
    let ry = at.Y - w.y;
    let s = rx * w.dx + ry * w.dy;
    let t = rx * w.dy - ry * w.dx;
    let side = AbsF(t);
    if side < CPBelts.Inner() - 0.15 || side > CPBelts.Outer() + 0.15 { return none; }
    let way = t > 0.0 ? 1.0 : -1.0;
    let long = w.long - 2.0 * CPBelts.Comb();
    let from = way > 0.0 ? s - CPBelts.Comb() : (w.long - CPBelts.Comb()) - s;
    // (past the comb it still sets you down on the plate)
    if from < 0.0 || from > long + 1.3 { return none; }
    return CPGeo.V(from, long, way, 1.0);
  }

  /// how far a place is from walkway i, over the ground (from its rectangle); other levels are far
  private final func Far(i: Int32, at: Vector4) -> Float {
    let w = this.m_all[i];
    if AbsF(at.Z - w.z) > 8.0 { return 100000.0; }
    let rx = at.X - w.x;
    let ry = at.Y - w.y;
    let s = rx * w.dx + ry * w.dy;
    let t = rx * w.dy - ry * w.dx;
    let a = MaxF(0.0, MaxF(-s, s - w.long));
    let b = MaxF(0.0, AbsF(t) - 1.7);
    return SqrtF(a * a + b * b);
  }

  /// the push along the belt (a change of speed, m/s): a share of what is missing, and the legs' pull, learnt from what keeps missing
  private final func Push(target: Float, now: Float, dt: Float, ground: Bool) -> Float {
    let miss = target - now;
    if ground { this.m_pull = ClampF(this.m_pull + miss * 0.06 / dt, -100.0, 100.0); }
    let j = miss * 0.3 + (ground ? this.m_pull * dt : 0.0);
    let cap = MaxF(1.0, 110.0 * dt);
    return ClampF(j, -cap, cap);
  }

  // ------------------------------------------------------------------ four times a second: are you at one of them?
  public final func Busy() -> Bool = this.m_near >= 0
  public final func Riding() -> Bool = this.m_on >= 0

  public final func Tick(at: Vector4) {
    let best = -1;
    let least = 30.0;
    let i = 0;
    while i < ArraySize(this.m_all) {
      let d = this.Far(i, at);
      if d < least {
        least = d;
        best = i;
      }
      i += 1;
    }
    if best != this.m_near {
      this.m_near = best;
      if best >= 0 { this.sys.Wake(); } else { this.Off("gone from it"); }
    }
  }

  private final func Blackboard() -> ref<IBlackboard> = this.sys.Player().GetPlayerStateMachineBlackboard()

  /// how V goes: 0 walking, 1 running, 2 creeping
  private final func Gait() -> Int32 {
    let bb = this.Blackboard();
    if !IsDefined(bb) { return 0; }
    let l = bb.GetInt(GetAllBlackboardDefs().PlayerStateMachine.Locomotion);
    if l == 1 || l == 11 { return 2; }
    return l == 2 ? 1 : 0;
  }

  private final func Grounded() -> Bool {
    let bb = this.Blackboard();
    return !IsDefined(bb) || (bb.GetInt(GetAllBlackboardDefs().PlayerStateMachine.Fall) == 0 && bb.GetInt(GetAllBlackboardDefs().PlayerStateMachine.Locomotion) != 4);
  }

  // ------------------------------------------------------------------ a frame
  public final func Step(dt0: Float) {
    if this.m_near < 0 {
      return;
    }
    let v = this.sys.Player();
    this.m_dt += 0.2 * (ClampF(dt0, 0.002, 0.1) - this.m_dt);
    let dt = this.m_dt;
    let at = v.GetWorldPosition();
    let free = !this.sys.Moving() && !this.sys.Sit().Busy() && !v.IsDead() && !VehicleComponent.IsMountedToVehicle(this.sys.Game(), v);
    let b = free ? this.Belt(this.m_near, at) : CPGeo.V(0.0, 0.0, 0.0, 0.0);
    let speed = v.GetVelocity();
    let ask = this.Ask();
    let how = this.Gait();
    if b.W < 0.5 {
      if this.m_on >= 0 { this.Off(free ? "off the belt" : "no longer on foot"); }
      this.Pace(ask, how, SqrtF(speed.X * speed.X + speed.Y * speed.Y), dt);
      return;
    }
    let way = b.Z > 0.0 ? 1 : -1;
    if this.m_on != this.m_near || this.m_way != way {
      if this.m_on >= 0 { this.Off("onto the other belt"); }
      this.On(way, b.X);
    }
    let w = this.m_all[this.m_near];
    let mx = w.dx * b.Z;
    let my = w.dy * b.Z;
    let now = speed.X * mx + speed.Y * my;
    let belt = CPWalkways.SpeedAt(b.X, b.Y);
    let target = belt;
    if ask.W > 0.5 {
      let f = v.GetWorldForward();
      let n = MaxF(0.001, SqrtF(f.X * f.X + f.Y * f.Y));
      let fx = f.X / n;
      let fy = f.Y / n;
      target += this.m_pace[how] * ((fx * ask.Y + fy * ask.X) * mx + (fy * ask.Y - fx * ask.X) * my);
    }
    this.m_time += dt;
    this.m_frames += 1;
    if b.X > this.m_last { this.m_gone += b.X - this.m_last; }
    this.m_last = b.X;
    let ground = this.Grounded();
    if this.m_set {
      if ask.W < 0.5 { this.Along(at, mx * belt * dt, my * belt * dt); }
      return;
    }
    let dv = this.Push(target, now, dt, ground);
    // (a game that never told of V's steps: it is not for the mod to hold V back)
    if this.m_heard == 0 && dv < 0.0 { dv = 0.0; }
    if AbsF(dv) > 0.005 {
      let e = new PSMImpulse();
      e.id = n"impulse";
      e.impulse = CPGeo.V(mx * dv, my * dv, 0.0, 0.0);
      v.QueueEvent(e);
    }
    if this.m_time > 0.9 {
      let miss = AbsF(target - now);
      this.m_seen += 1;
      this.m_miss += miss;
      if miss > this.m_worst { this.m_worst = miss; }
      this.m_stood = ask.W < 0.5 && ground && now < target * 0.25 ? this.m_stood + dt : 0.0;
      if this.m_stood > 1.0 {
        this.m_set = true;
        CPLog("walkways", s"the pushes do not move V (\(CPF(now, 2)) m/s of \(CPF(target, 2))): set along instead while standing");
      }
    }
  }

  private final func Along(at: Vector4, dx: Float, dy: Float) {
    let v = this.sys.Player();
    GameInstance.GetTeleportationFacility(this.sys.Game()).Teleport(v, CPGeo.V(at.X + dx, at.Y + dy, at.Z, 1.0), CPGeo.Facing(v.GetWorldYaw()));
  }

  /// V's own pace on plain floor
  private final func Pace(ask: Vector4, how: Int32, v: Float, dt: Float) {
    if ask.W < 0.5 || how != this.m_gait || v < 0.6 || v > 11.0 || !this.Grounded() {
      this.m_held = 0.0;
      this.m_gait = how;
      return;
    }
    this.m_held += dt;
    if this.m_held > 0.7 { this.m_pace[how] += (v - this.m_pace[how]) * MinF(1.0, 3.0 * dt); }
  }

  private final func On(way: Int32, s: Float) {
    this.m_on = this.m_near;
    this.m_way = way;
    this.m_pull = 0.0;
    this.m_time = 0.0;
    this.m_gone = 0.0;
    this.m_last = s;
    this.m_frames = 0;
    this.m_miss = 0.0;
    this.m_worst = 0.0;
    this.m_seen = 0;
    this.m_stood = 0.0;
    this.m_rides += 1;
  }

  private final func Off(why: String) {
    if this.m_on < 0 {
      return;
    }
    let w = this.m_all[this.m_on];
    if this.m_time > 1.5 { CPLog("walkways", s"\(w.id) to \(this.m_way > 0 ? w.to : w.back): \(this.Ride()); \(why)"); }
    this.m_on = -1;
  }

  /// this ride in figures
  public final func Ride() -> String {
    if this.m_time <= 0.0 { return "no ride yet"; }
    return s"\(CPF(this.m_time, 1)) s, \(CPF(this.m_gone)) m (\(CPF(this.m_gone / this.m_time, 1)) m/s), miss mean \(CPF(this.m_seen > 0 ? this.m_miss / Cast<Float>(this.m_seen) : 0.0, 2)) worst \(CPF(this.m_worst, 2)) m/s, the legs pull \(CPF(this.m_pull)) m/s2, \(CPF(Cast<Float>(this.m_frames) / this.m_time)) frames a second, V's pace \(CPF(this.m_pace[0], 1)) / \(CPF(this.m_pace[1], 1)) m/s, \(this.m_heard) words of V's steps\(this.m_set ? ", SET ALONG" : "")";
  }

  /// where a walkway's belt along it begins (the self-test stands V there): w, which way V looks
  public final func Start(i: Int32) -> Vector4 {
    let w = this.m_all[i];
    let s = CPBelts.Comb() + 0.6;
    return CPGeo.V(w.x + w.dx * s + w.dy * 0.82, w.y + w.dy * s - w.dx * 0.82, w.z + 0.03, Rad2Deg(AtanF(-w.dx, w.dy)));
  }

  public final func Clear() {
    this.Off("off the station");
    this.m_near = -1;
  }
}
