// Crystal Palace -- NCART: a ride from one stop to another of the same line, in the train. Two of the game's own metro cars run on the
// line's way (Rails.reds), the rider's camera is a part of the car (as in the rocket: seat and eye are one thing). The body waits in
// the hall of the stop nearest to the train meanwhile, so the tunnel round the train is always in the world, and stands on the
// platform at the end. Whatever fails: the ride is a cut under black.
module CrystalPalace

public class CPTrain extends IScriptable {
  public let sys: wref<CPSystem>;
  private let m_state: Int32;          // 0 no ride, 1 going black, 2 the cars being made, 3 riding, 4 the end's black
  private let m_since: Float;
  private let m_from: Int32;
  private let m_to: Int32;
  private let m_line: Int32;
  private let m_s0: Float;             // where it starts on the loop, how far it goes, which way round, how long it takes
  private let m_far: Float;
  private let m_way: Float;
  private let m_long: Float;
  private let m_t: Float;
  private let m_dt: Float;
  private let m_cars: array<EntityID>;
  private let m_rider: ref<CameraComponent>;
  private let m_made: Int32;
  private let m_on: Bool;              // the rider's view is on
  private let m_view: Int32;           // 0 the seat, 1 before the train
  private let m_lookYaw: Float;
  private let m_lookUp: Float;
  private let m_skipAt: Float;
  private let m_rest: Int32;           // the stop in whose hall the body waits
  private let m_restFloor: Bool;
  private let m_pinnedAt: Float;
  private let m_restAt: Float;
  private let m_frames: Int32;
  private let m_slow: Float;
  private let m_eyeWorst: Float;
  private let m_slowed: Bool;
  private let m_tries: Int32;
  private let m_askedAt: Float;
  private let m_stand: Bool;           // up from the seat, walking in the car: where (its own frame, from its middle), the keys held
  private let m_walkX: Float;
  private let m_walkY: Float;
  private let m_held: array<Bool>;     // forward, back, left, right
  private let m_stops: array<Int32>;   // the stops on the way, the first and the last too, and how far each is

  private let m_marks: array<Float>;

  public final func Busy() -> Bool = this.m_state > 0
  public final func Riding() -> Bool = this.m_state == 3
  public final func Line() -> Int32 = this.m_state >= 2 ? this.m_line : -1

  private final static func Pitch() -> Float = 21.247            // a car and the gap to the next
  private final static func Pivot() -> Float = -0.6675           // the car's model stands this far off its middle
  private final static func Bogie() -> Float = 6.5

  private final func Go(state: Int32) {
    this.m_state = state;
    this.m_since = this.sys.Now();
  }

  /// can there be a ride in the train between these stops?
  public final static func Same(from: Int32, to: Int32) -> Bool {
    let r = CPRails.Get();
    return from != to && r.stations[from].line == r.stations[to].line;
  }

  public final func Begin(from: Int32, to: Int32) -> Bool {
    if this.m_state != 0 || !CPTrain.Same(from, to) {
      return false;
    }
    let r = CPRails.Get();
    this.m_from = from;
    this.m_to = to;
    this.m_line = r.stations[from].line;
    let whole = r.length[this.m_line];
    let on = r.stations[to].s - r.stations[from].s;
    if on < 0.0 { on += whole; }
    this.m_s0 = r.stations[from].s;
    if on <= whole * 0.5 {
      this.m_way = 1.0;
      this.m_far = on;
    } else {
      this.m_way = -1.0;                                          // the shorter way round
      this.m_far = whole - on;
    }
    // away and to a stand without a jolt (a curve of the fifth degree): at most 32 m/s, 1.5 m/s each second
    this.m_long = MaxF(1.875 * this.m_far / 32.0, SqrtF(5.7735 * this.m_far / 1.5));
    this.m_t = 0.0;
    this.m_dt = 0.0166;
    this.m_view = 0;
    this.m_lookYaw = 0.0;
    this.m_lookUp = 0.0;
    this.m_skipAt = -10.0;
    this.m_stand = false;
    this.m_held = [false, false, false, false];
    this.Way();
    this.m_rest = -1;
    this.m_frames = 0;
    this.m_slow = 0.0;
    this.m_eyeWorst = 0.0;
    this.sys.Hold(true);
    this.sys.Screen().PromptOff();
    this.sys.Screen().Veil(0, 1.0, 0.5);
    GameObject.PlaySoundEvent(this.sys.Player(), n"dev_elevator_01_doors_close");
    this.Go(1);
    CPLog("train", s"\(CPSpots.Get().halts[from].name) to \(CPSpots.Get().halts[to].name): \(CPF(this.m_far)) m \(this.m_way > 0.0 ? "on round the loop" : "back round the loop"), \(CPF(this.m_long, 1)) s");
    return true;
  }

  /// the stops between here and there, in their order on the way
  private final func Way() {
    let r = CPRails.Get();
    let whole = r.length[this.m_line];
    ArrayClear(this.m_stops);
    ArrayClear(this.m_marks);
    let i = 0;
    while i < ArraySize(r.stations) {
      if r.stations[i].line == this.m_line {
        let d = this.m_way * (r.stations[i].s - this.m_s0);
        d = d - whole * Cast<Float>(FloorF(d / whole));
        if i == this.m_to { d = this.m_far; }
        if i == this.m_from { d = 0.0; }
        if d <= this.m_far + 0.5 {
          let k = 0;
          while k < ArraySize(this.m_marks) && this.m_marks[k] < d { k += 1; }
          ArrayInsert(this.m_marks, k, d);
          ArrayInsert(this.m_stops, k, i);
        }
      }
      i += 1;
    }
  }

  // ------------------------------------------------------------------ the cars
  /// a car of a train whose middle is at s (u: 0 the first, 1 the second; way: 1 on round the loop, -1 back): where its model stands
  public final static func Car(rail: Int32, u: Int32, s: Float, way: Float, out turn: Float) -> Vector4 {
    let r = CPRails.Get();
    let m = s + way * (0.5 - Cast<Float>(u)) * CPTrain.Pitch();
    let a = r.At(rail, m - way * CPTrain.Bogie());
    let b = r.At(rail, m + way * CPTrain.Bogie());
    let dx = b.X - a.X;
    let dy = b.Y - a.Y;
    let d = SqrtF(dx * dx + dy * dy);
    turn = CPGeo.Atan2(-dx, dy);
    return CPGeo.V((a.X + b.X) * 0.5 + dx / d * CPTrain.Pivot(), (a.Y + b.Y) * 0.5 + dy / d * CPTrain.Pivot(), a.Z, 1.0);
  }

  /// the rider's own car is the city metro's inside: its model stands 0.92 m before the car's middle, 0.48 m over the train's
  private final func Place(u: Int32, s: Float, out turn: Float) -> Vector4 {
    let at = CPTrain.Car(this.m_line, u, s, this.m_way, turn);
    if u == 0 {
      let a = CPGeo.Axes(turn, 0.0, 0.0);
      let on = 0.92 - CPTrain.Pivot();
      return CPGeo.V(at.X + a.f.X * on, at.Y + a.f.Y * on, at.Z + 0.48, 1.0);
    }
    return at;
  }

  /// a seat by the window, and before the train, in the rider's car's own frame
  private final static func Seat() -> Vector4 = CPGeo.V(1.45, -3.78, 0.80, 1.0)
  private final static func Nose() -> Vector4 = CPGeo.V(0.0, 11.3, 1.35, 1.0)

  private final func Make() {
    this.Gone();
    this.m_made = 0;
    let u = 0;
    while u < 2 {
      let yaw: Float;
      let at = this.Place(u, this.m_s0, yaw);
      let spec = new StaticEntitySpec();
      spec.templatePath = u == 0 ? r"base\\open_world\\metro\\ue_metro\\entities\\appearances\\ue_metro_train_01.ent" : CPStage.Host();
      spec.position = at;
      spec.orientation = CPGeo.Turn(yaw, 0.0, 0.0);
      spec.attached = true;
      spec.tags = [n"CrystalPalace", u == 0 ? n"CrystalPalace.Car0" : n"CrystalPalace.Car1"];
      ArrayPush(this.m_cars, GameInstance.GetStaticEntitySystem().SpawnEntity(spec));
      u += 1;
    }
  }

  /// the outside of a car: the metro train's three parts
  public final static func Outside(e: ref<Entity>, n: Int32) {
    e.AddComponent(CPStage.NewMesh(n, n"cp_car_back", r"base\\vehicles\\special\\public_train\\entities\\meshes\\public_train_a_back.mesh", n"on"));
    e.AddComponent(CPStage.NewMesh(n + 1, n"cp_car_mid", r"base\\vehicles\\special\\public_train\\entities\\meshes\\public_train_a.mesh", n"on"));
    e.AddComponent(CPStage.NewMesh(n + 2, n"cp_car_front", r"base\\vehicles\\special\\public_train\\entities\\meshes\\public_train_a_front.mesh", n"on"));
  }

  /// the game puts a car together
  public final func OnCar(e: ref<Entity>, u: Int32) {
    if u == 1 {
      CPTrain.Outside(e, 220);
      this.m_made += 1;
      return;
    }
    let ys = [-6.5, 0.0, 6.5];
    let i = 0;
    while i < 3 {
      let lamp = new gameLightComponent();
      lamp.name = StringToName(s"cp_car_lamp_\(i)");
      lamp.id = CreateCRUID(7700100600ul + Cast<Uint64>(u * 10 + i));
      lamp.type = ELightType.LT_Point;
      lamp.unit = ELightUnit.LU_Lumen;
      lamp.intensity = 420.0;
      lamp.radius = 6.5;
      let c: Color;
      c.Red = Cast<Uint8>(235);
      c.Green = Cast<Uint8>(242);
      c.Blue = Cast<Uint8>(255);
      c.Alpha = Cast<Uint8>(255);
      lamp.color = c;
      lamp.turnOnByDefault = true;
      lamp.autoHideDistance = 200.0;
      lamp.SetLocalPosition(CPGeo.V(0.0, ys[i], 1.95, 1.0));
      e.AddComponent(lamp);
      i += 1;
    }
    this.m_rider = new CameraComponent();
    this.m_rider.name = n"cp_train_rider";
    this.m_rider.id = CreateCRUID(7700100690ul);
    this.m_rider.SetLocalPosition(CPTrain.Seat());
    e.AddComponent(this.m_rider);
    this.m_made += 1;
  }

  private final func Move(s: Float) {
    let sys = GameInstance.GetStaticEntitySystem();
    let u = 0;
    while u < ArraySize(this.m_cars) {
      let e = sys.GetEntity(this.m_cars[u]);
      if IsDefined(e) && e.IsAttached() {
        let yaw: Float;
        let at = this.Place(u, s, yaw);
        let t: WorldTransform;
        WorldTransform.SetPosition(t, at);
        WorldTransform.SetOrientation(t, CPGeo.Turn(yaw, 0.0, 0.0));
        e.SetWorldTransform(t);
      }
      u += 1;
    }
    if IsDefined(this.m_rider) {
      if this.m_stand && this.m_view == 0 {
        // (the car's inside stands 0.92 m before its middle, its floor 0.41 m under its own zero)
        this.m_rider.SetLocalPosition(CPGeo.V(this.m_walkX, this.m_walkY - 0.92, 1.24, 1.0));
        this.m_rider.SetLocalOrientation(CPGeo.Turn(this.m_lookYaw, this.m_lookUp, 0.0));
        return;
      }
      if this.m_view == 0 {
        this.m_rider.SetLocalPosition(CPTrain.Seat());
        this.m_rider.SetLocalOrientation(CPGeo.Turn(68.0 + this.m_lookYaw, -2.0 + this.m_lookUp, 0.0));
      } else {
        this.m_rider.SetLocalPosition(CPTrain.Nose());
        this.m_rider.SetLocalOrientation(CPGeo.Turn(this.m_lookYaw, this.m_lookUp, 0.0));
      }
    }
  }

  private final func Ready() -> Bool {
    let sys = GameInstance.GetStaticEntitySystem();
    let u = 0;
    while u < ArraySize(this.m_cars) {
      let e = sys.GetEntity(this.m_cars[u]);
      if !IsDefined(e) || !e.IsAttached() {
        return false;
      }
      u += 1;
    }
    return this.m_made >= 2 && IsDefined(this.m_rider);
  }

  private final func See(on: Bool) {
    if Equals(on, this.m_on) {
      return;
    }
    this.m_on = on;
    if !IsDefined(this.m_rider) {
      return;
    }
    if on {
      this.m_rider.SetFOV(72.0);
      this.m_rider.Activate(0.0, false);
    } else {
      this.m_rider.Deactivate(0.0, false);
    }
  }

  private final func Gone() {
    this.See(false);
    let sys = GameInstance.GetStaticEntitySystem();
    if IsDefined(sys) {
      sys.DespawnTagged(n"CrystalPalace.Car0");
      sys.DespawnTagged(n"CrystalPalace.Car1");
    }
    ArrayClear(this.m_cars);
    this.m_rider = null;
    this.m_made = 0;
  }

  // ------------------------------------------------------------------ the body waits in a hall by the way
  private final func Rest(s: Float, now: Float) {
    let r = CPRails.Get();
    let whole = r.length[this.m_line];
    if now - this.m_restAt > 0.5 || this.m_rest < 0 {
      this.m_restAt = now;
      let best = -1;
      let least = 99999.0;
      let i = 0;
      while i < ArraySize(r.stations) {
        if r.stations[i].line == this.m_line {
          let d = AbsF(r.stations[i].s - (s - whole * Cast<Float>(FloorF(s / whole))));
          d = MinF(d, whole - d);
          // (the one it is at keeps it a little longer: no going to and fro half way)
          if i == this.m_rest { d -= 30.0; }
          if d < least {
            least = d;
            best = i;
          }
        }
        i += 1;
      }
      if best != this.m_rest {
        this.m_rest = best;
        this.m_restFloor = false;
        this.m_pinnedAt = -1.0;
      }
    }
    if this.m_restFloor {
      return;
    }
    let q = r.stations[this.m_rest];
    let at = CPGeo.V(q.hallX, q.hallY, q.hallZ + 0.05, 1.0);
    if this.sys.Travel().Floor(at) {
      this.m_restFloor = true;
      this.Body(at, q.hallYaw);
      return;
    }
    if now - this.m_pinnedAt > 0.12 {
      this.m_pinnedAt = now;
      this.Body(at, q.hallYaw);
    }
  }

  private final func Body(at: Vector4, yaw: Float) {
    GameInstance.GetTeleportationFacility(this.sys.Game()).Teleport(this.sys.Player(), at, CPGeo.Facing(yaw));
  }

  // ------------------------------------------------------------------ keys and the mouse
  public final func Look(dx: Float, dy: Float) {
    if this.m_state == 3 {
      this.m_lookYaw = this.m_stand ? CPGeo.Wrap(this.m_lookYaw - dx * 0.05) : ClampF(this.m_lookYaw - dx * 0.05, -165.0, 165.0);
      this.m_lookUp = ClampF(this.m_lookUp + dy * 0.05, -70.0, 70.0);
    }
  }

  // ------------------------------------------------------------------ up from the seat, along the car
  /// a key goes down or comes up
  public final func Hand(k: EInputKey, down: Bool) {
    switch k {
      case EInputKey.IK_W:
      case EInputKey.IK_Up:
      case EInputKey.IK_Pad_DigitUp: this.m_held[0] = down; break;
      case EInputKey.IK_S:
      case EInputKey.IK_Down:
      case EInputKey.IK_Pad_DigitDown: this.m_held[1] = down; break;
      case EInputKey.IK_A:
      case EInputKey.IK_Left:
      case EInputKey.IK_Pad_DigitLeft: this.m_held[2] = down; break;
      case EInputKey.IK_D:
      case EInputKey.IK_Right:
      case EInputKey.IK_Pad_DigitRight: this.m_held[3] = down; break;
      case EInputKey.IK_G:
      case EInputKey.IK_Pad_B_CIRCLE: if down { this.Up(); } break;
    }
  }

  private final func Up() {
    if this.m_state != 3 || this.m_view != 0 {
      return;
    }
    this.m_stand = !this.m_stand;
    if this.m_stand {
      let seat = CPTrain.Seat();
      this.m_walkX = 0.5;
      this.m_walkY = seat.Y + 0.92;
      this.m_lookYaw = 0.0;
      this.m_lookUp = -4.0;
    } else {
      this.m_lookYaw = 0.0;
      this.m_lookUp = 0.0;
    }
    CPLog("train", s"\(this.m_stand ? "up from the seat" : "in the seat again") at \(CPF(this.m_t, 1)) s");
  }

  /// where one may stand in the car (the multiplayer palace's measures): the aisle, and the three door bays to the doors
  public final static func Within(x: Float, y: Float) -> Vector2 {
    let o: Vector2;
    o.X = ClampF(x, -0.9, 0.9);
    o.Y = ClampF(y, -8.51, 7.41);
    let least = (o.X - x) * (o.X - x) + (o.Y - y) * (o.Y - y);
    let from = [-5.80, -1.16, 3.48];
    let i = 0;
    while i < 3 {
      let a = ClampF(x, -1.7, 1.7);
      let b = ClampF(y, from[i], from[i] + 1.28);
      let d = (a - x) * (a - x) + (b - y) * (b - y);
      if d < least {
        least = d;
        o.X = a;
        o.Y = b;
      }
      i += 1;
    }
    return o;
  }

  private final func Walk(dt: Float) {
    let on = (this.m_held[0] ? 1.0 : 0.0) - (this.m_held[1] ? 1.0 : 0.0);
    let side = (this.m_held[3] ? 1.0 : 0.0) - (this.m_held[2] ? 1.0 : 0.0);
    if on == 0.0 && side == 0.0 {
      return;
    }
    let a = CPGeo.Rad(this.m_lookYaw);
    let l = SqrtF(on * on + side * side);
    let step = 1.5 * MinF(dt, 0.1) / l;
    let p = CPTrain.Within(this.m_walkX + (side * CosF(a) - on * SinF(a)) * step, this.m_walkY + (side * SinF(a) + on * CosF(a)) * step);
    this.m_walkX = p.X;
    this.m_walkY = p.Y;
  }

  public final func NextView() {
    if this.m_state == 3 {
      this.m_view = 1 - this.m_view;
      this.m_lookYaw = 0.0;
      this.m_lookUp = 0.0;
      CPLog("train", s"view \(this.m_view) at \(CPF(this.m_t, 1)) s");
    }
  }

  public final func Skip() {
    if this.m_state != 3 {
      return;
    }
    let now = this.sys.Now();
    if now - this.m_skipAt < 4.0 {
      CPLog("train", s"left at \(CPF(this.m_t, 1)) s");
      this.End();
      return;
    }
    this.m_skipAt = now;
  }

  // ------------------------------------------------------------------ a frame
  private final func Along(t: Float) -> Float {
    let u = CPGeo.Clamp01(t / this.m_long);
    return this.m_s0 + this.m_way * this.m_far * u * u * u * (10.0 - 15.0 * u + 6.0 * u * u);
  }

  public final func Step(dt: Float) {
    let now = this.sys.Now();
    let since = now - this.m_since;
    let screen = this.sys.Screen();
    if this.m_state == 1 {
      if since < 0.6 {
        return;
      }
      this.Make();
      this.m_tries = 1;
      this.m_askedAt = now;
      this.Go(2);
      return;
    }
    if this.m_state == 2 {
      this.Rest(this.m_s0, now);
      this.Move(this.m_s0);
      if this.Ready() && since > 1.0 && (this.m_restFloor || since > 6.0) {
        CPLog("train", s"in the train after \(CPF(since, 1)) s; the body \(this.m_restFloor ? "waits in the hall" : "HAS NO FLOOR")");
        this.See(true);
        screen.Flight(true);
        screen.Veil(0, 0.0, 0.8);
        GameObject.PlaySoundEvent(this.sys.Player(), n"v_metro_ue_int_enter");
        GameObject.PlaySoundEvent(this.sys.Player(), n"v_metro_ue_int_speed_up");
        this.m_slowed = false;
        this.Go(3);
        return;
      }
      if !this.Ready() && now - this.m_askedAt > 2.5 && this.m_tries < 4 {
        CPLog("train", s"no whole train in 2.5 s (\(this.m_made) cars): asked for again, \(this.m_tries)");
        this.Make();
        this.m_tries += 1;
        this.m_askedAt = now;
        return;
      }
      if since > 11.0 {
        CPLog("train", s"no train in 11 s (\(this.m_made) cars): straight there");
        this.Over();
      }
      return;
    }
    if this.m_state == 3 {
      this.m_dt += 0.2 * (MinF(dt, 0.1) - this.m_dt);
      this.m_t += this.m_dt;
      this.m_frames += 1;
      if dt > this.m_slow { this.m_slow = dt; }
      let s = this.Along(this.m_t);
      if this.m_stand { this.Walk(dt); }
      this.Rest(s, now);
      this.Move(s);
      this.Words(now);
      if !this.m_slowed && this.m_t > this.m_long * 0.55 {
        this.m_slowed = true;
        GameObject.PlaySoundEvent(this.sys.Player(), n"v_metro_ue_int_slow_down");
      }
      if this.m_view == 0 && !this.m_stand && this.m_frames > 5 && IsDefined(this.m_rider) {
        let yaw: Float;
        let at = this.Place(0, s, yaw);
        let a = CPGeo.Axes(yaw, 0.0, 0.0);
        let q = CPTrain.Seat();
        let d = CPGeo.Dir(a, q.X, q.Y, q.Z);
        let e = Matrix.GetTranslation(this.m_rider.GetLocalToWorld());
        let off = SqrtF((e.X - at.X - d.X) * (e.X - at.X - d.X) + (e.Y - at.Y - d.Y) * (e.Y - at.Y - d.Y) + (e.Z - at.Z - d.Z) * (e.Z - at.Z - d.Z));
        if off > this.m_eyeWorst { this.m_eyeWorst = off; }
      }
      if this.m_t >= this.m_long + 0.8 { this.End(); }
      return;
    }
    if this.m_state == 4 {
      this.m_t += dt;
      this.Move(this.Along(this.m_t));
      if since > 0.55 { this.Over(); }
    }
  }

  private final func Words(now: Float) {
    let u = CPGeo.Clamp01(this.m_t / this.m_long);
    let v = this.m_far / this.m_long * 30.0 * u * u * (1.0 - u) * (1.0 - u);
    let left = MaxF(0.0, this.m_long - this.m_t);
    let h = CPSpots.Get().halts[this.m_to];
    this.sys.Screen().FlightWords("", s"NEXT STOP: \(h.name)", s"NCART  /  \(h.line)", s"\(FloorF(left / 60.0)):\(FloorF(left) % 60 < 10 ? "0" : "")\(FloorF(left) % 60)", s"\(CPF(v * 3.6)) km/h",
      now - this.m_skipAt < 4.0 ? "F AGAIN TO SKIP THE RIDE" : (this.m_stand ? "W A S D  WALK     MOUSE  LOOK ROUND     G  SIT DOWN     F  SKIP THE RIDE" : "V  VIEW     MOUSE  LOOK ROUND     G  STAND UP     F  SKIP THE RIDE"));
    // the way at the top: the stops, how far you are
    let far = this.m_way * (this.Along(this.m_t) - this.m_s0);
    let n = ArraySize(this.m_marks);
    let names: array<String>;
    let k = 0;
    let part = 0.0;
    while k < n {
      ArrayPush(names, CPSpots.Get().halts[this.m_stops[k]].name);
      if k > 0 {
        let long = MaxF(1.0, this.m_marks[k] - this.m_marks[k - 1]);
        part += CPGeo.Clamp01((far - this.m_marks[k - 1]) / long) / Cast<Float>(n - 1);
      }
      k += 1;
    }
    this.sys.Screen().Route(names, part);
  }

  private final func End() {
    this.sys.Screen().Veil(0, 1.0, 0.5);
    this.Go(4);
  }

  /// the train is left behind the black, the rest is the journey's business
  private final func Over() {
    this.sys.Screen().RouteOff();
    this.sys.Screen().Flight(false);
    this.Gone();
    GameObject.PlaySoundEvent(this.sys.Player(), n"v_metro_ue_int_exit");
    GameObject.PlaySoundEvent(this.sys.Player(), n"dev_elevator_01_doors_open");
    CPLog("train", s"\(this.m_frames) frames, the longest \(CPF(this.m_slow * 1000.0)) ms, the eye at most \(CPF(this.m_eyeWorst, 3)) m off its seat");
    this.m_state = 0;
    this.sys.Hop(this.m_to);
  }

  public final func Abort(why: String) {
    if this.m_state == 0 {
      return;
    }
    CPLog("train", s"stopped (\(why)) in state \(this.m_state)");
    this.m_state = 0;
    this.Gone();
    GameObject.PlaySoundEvent(this.sys.Player(), n"v_metro_ue_int_exit");
    this.sys.Screen().RouteOff();
    this.sys.Screen().Flight(false);
    this.sys.Screen().VeilsOff(0.3);
    this.sys.Hold(false);
  }
}
