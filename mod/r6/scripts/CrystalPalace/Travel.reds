// Crystal Palace -- the journey: Orbital Air's rocket from NCX Spaceport to the Sky Port and back.
//
// While the ship flies the rider's body rests where nothing can happen to it -- in NCX's terminal on the way up as far as the
// clouds, then already in the docked cabin -- and the view rides in the ship (Stage.reds). Behind the clouds the body is moved
// and the station is given the time to come in: the ship comes out of the white only when there is a floor under the rider's feet.
// Whatever fails on the way (the cabin not made, the view refused), the journey goes on without the ride: a cut under black.
module CrystalPalace

public struct CPMark {
  public let at: Float;
  public let word: String;
  public let sub: String;
}

public struct CPCue {
  public let at: Float;
  public let event: CName;
  public let stop: Bool;
}

public class CPTravel extends IScriptable {
  public let game: GameInstance;
  public let sys: wref<CPSystem>;
  private let m_stage: ref<CPStage>;
  private let m_way: ref<CPFlight>;
  private let m_state: Int32;          // 0 no journey, 1 going black, 2 the cabin made, 3 flying, 4 the end's black, 5 the floor waited for, 6 the light back
  private let m_since: Float;          // when this state began
  private let m_up: Bool;
  private let m_ride: Bool;            // with the rocket
  private let m_t: Float;              // the flight's time
  private let m_dt: Float;             // the frames' smoothed length
  private let m_view: Int32;           // 0 the window, 1 the aisle, 2 outside
  private let m_viewWas: Int32;
  private let m_lookYaw: Float;
  private let m_lookUp: Float;
  private let m_calm: Float;
  private let m_jumped: Bool;
  private let m_veil: Int32;           // the veils and sounds done so far
  private let m_cue: Int32;
  private let m_cues: array<CPCue>;
  private let m_marks: array<CPMark>;
  private let m_floorAt: Float;        // since when there is a floor under the body
  private let m_pinnedAt: Float;
  private let m_skipAt: Float;
  private let m_to: Vector4;           // where the body rests or lands
  private let m_toYaw: Float;
  private let m_place: String;
  private let m_placeSub: String;
  private let m_frames: Int32;
  private let m_slow: Float;
  private let m_eyeWorst: Float;
  private let m_loops: array<CName>;
  private let m_roars: Float;            // until when the recording of the engines is loud; less than 0: it is not on
  private let m_startedAt: Float;
  private let m_row: Float;            // the seat's row (metres along the cabin)
  private let m_tries: Int32;          // how often the cabin was asked for
  private let m_askedAt: Float;
  private let m_clouds: Bool;          // the clouds round the mount have been set off

  public final func Init(sys: ref<CPSystem>) {
    this.sys = sys;
    this.game = sys.Game();
    this.m_stage = new CPStage();
    this.m_stage.game = this.game;
    this.m_way = new CPFlight();
    this.m_way.Build();
    this.m_calm = 1.0;
    this.m_row = -1.8;
  }

  public final func Stage() -> ref<CPStage> = this.m_stage
  public final func Busy() -> Bool = this.m_state > 0
  public final func Flying() -> Bool = this.m_state == 3
  public final func State() -> Int32 = this.m_state
  public final func Clock() -> Float = this.m_t

  /// the rocket is this journey's (Ship.reds: the one that stands on NCX's mount makes room): on the way up from the boarding on, on the
  /// way down until it has landed
  public final func ShipTaken() -> Bool = this.m_ride && this.m_state > 0 && (this.m_up ? this.m_state >= 2 : this.m_state < 4)
  /// ... and how it stands there
  public final func Stands() -> CPPose = this.m_way.Clear(true, -12.0)

  public final static func Terminal() -> Vector4 = CPGeo.V(-3576.3, 383.35, 32.12, 1.0)
  /// ... and where you come in from the gate: at the desk
  public final static func Hall() -> Vector4 = CPGeo.V(-3567.1, 383.95, 32.12, 1.0)
  public final static func Cabin() -> Vector4 = CPGeo.V(-14995.2, 10439.7, 15416.05, 1.0)

  private final func Go(state: Int32) {
    this.m_state = state;
    this.m_since = this.sys.Now();
  }

  /// where you sit: a window on the side of the city and of the palace; Business near the door, First Class in the first row
  public final func SeatFor(which: Int32) {
    this.m_row = which == 0 ? -5.8 : (which == 1 ? 0.2 : 6.2);
  }

  /// a journey begins. up: to the palace; ride: in the rocket (else a cut under black); to, yaw: where it ends
  public final func Begin(up: Bool, ride: Bool, to: Vector4, yaw: Float, place: String, placeSub: String) -> Bool {
    if this.m_state != 0 {
      return false;
    }
    this.m_up = up;
    this.m_ride = ride;
    this.m_to = to;
    this.m_toYaw = yaw;
    this.m_place = place;
    this.m_placeSub = placeSub;
    this.m_t = -12.0;
    this.m_dt = 0.0166;
    this.m_view = 0;
    this.m_viewWas = -1;
    this.m_lookYaw = 0.0;
    this.m_lookUp = 0.0;
    this.m_jumped = false;
    this.m_veil = 0;
    this.m_cue = 0;
    this.m_roars = -1.0;
    this.m_floorAt = -1.0;
    this.m_pinnedAt = -1.0;
    this.m_skipAt = -10.0;
    this.m_frames = 0;
    this.m_slow = 0.0;
    this.m_eyeWorst = 0.0;
    this.m_startedAt = this.sys.Now();
    this.m_clouds = false;
    this.Marks();
    this.Cues();
    this.sys.Hold(true);
    this.sys.Screen().PromptOff();
    this.sys.Screen().Veil(0, 1.0, 0.6);
    this.Go(1);
    CPLog("travel", s"\(up ? "up to the palace" : "down to Night City") \(ride ? "in the rocket" : "straight"): to \(CPV(to)) (\(place))");
    return true;
  }

  private final func Body(at: Vector4, yaw: Float) {
    GameInstance.GetTeleportationFacility(this.game).Teleport(this.sys.Player(), at, CPGeo.Facing(yaw));
  }

  /// is there a floor under this place?
  public final func Floor(at: Vector4) -> Bool {
    let q = GameInstance.GetSpatialQueriesSystem(this.game);
    let a = CPGeo.V(at.X, at.Y, at.Z + 1.2, 1.0);
    let b = CPGeo.V(at.X, at.Y, at.Z - 1.5, 1.0);
    let hit: TraceResult;
    if q.SyncRaycastByCollisionGroup(a, b, n"Static", hit, false, false) {
      return true;
    }
    if q.SyncRaycastByCollisionGroup(a, b, n"Terrain", hit, false, false) {
      return true;
    }
    return q.SyncRaycastByCollisionGroup(a, b, n"PlayerBlocker", hit, false, false);
  }

  /// the body kept on its place while the game brings the floor in: true once there has been one for a moment
  private final func Settle(at: Vector4, yaw: Float, now: Float) -> Bool {
    if this.Floor(at) {
      if this.m_floorAt < 0.0 {
        this.m_floorAt = now;
        CPLog("travel", s"a floor under \(CPV(at)) after \(CPF(now - this.m_since, 1)) s");
        this.Body(at, yaw);
      }
      return now - this.m_floorAt > 0.7;
    }
    this.m_floorAt = -1.0;
    if now - this.m_pinnedAt > 0.15 {
      this.m_pinnedAt = now;
      this.Body(at, yaw);
    }
    return false;
  }

  /// (the mod's own sounds are called cp_...)
  private final static func Own(ev: CName) -> Bool = StrBeginsWith(NameToString(ev), "cp_")

  private final func Sound(ev: CName) {
    if CPTravel.Own(ev) { CPVoice.Play(ev); } else { GameObject.PlaySoundEvent(this.sys.Player(), ev); }
  }

  private final func Hush(ev: CName) {
    if CPTravel.Own(ev) { CPVoice.Stop(ev); } else { GameObject.StopSoundEvent(this.sys.Player(), ev); }
    // (the wind has an end of its own)
    if Equals(ev, n"lcm_falling_wind_loop") { GameObject.PlaySoundEvent(this.sys.Player(), n"lcm_falling_wind_loop_end"); }
  }

  private final func Quiet() {
    let i = 0;
    while i < ArraySize(this.m_loops) {
      this.Hush(this.m_loops[i]);
      i += 1;
    }
    ArrayClear(this.m_loops);
  }

  private final func Cue(at: Float, ev: CName, stop: Bool) {
    let c: CPCue;
    c.at = at;
    c.event = ev;
    c.stop = stop;
    ArrayPush(this.m_cues, c);
  }

  /// The palace's own sounds of its rocket, each in its time -- and without them the game's own of its rocket and its shuttle.
  /// Those were measured, second by second: the launch roars for eighteen seconds and is gone after twenty-four, so a second one takes over while
  /// the engines burn, and it is stopped as they stop. All that has to last is of the kind that is heard wherever the listener is: a sound that
  /// hangs on V's body, which stays behind, is lost a hundred metres up. The jump between the city and the orbit silences everything: what goes
  /// on after it is asked for again.
  private final static func Roar() -> CName = n"q306_sc_11_rocket_launch"

  /// for how many seconds a recording of the engines is heard in full; 0: it is of something else
  private final static func Loud(event: CName) -> Float {
    switch event {
      case n"q306_sc_11_rocket_launch": return 14.8;
      case n"q306_sc_11_rocket_startup": return 5.6;
      case n"cp_rocket_launch": return 36.5;
      case n"cp_rocket_burn": return 13.5;
      case n"cp_rocket_landing": return 33.5;
    }
    return 0.0;
  }

  private final func Cues() {
    ArrayClear(this.m_cues);
    let jump = this.m_up ? CPFlight.JumpUp() : CPFlight.JumpDown();
    let roar = CPTravel.Roar();
    let cabin = n"amb_q203_space_shuttle_cockpit";
    if CPVoice.There() {
      this.Cue(-20.0, cabin, false);
      if this.m_up {
        this.Cue(-10.0, n"cp_rocket_count", false);
        this.Cue(-3.4, n"cp_rocket_launch", false);
        this.Cue(jump, roar, true);
        this.Cue(jump, cabin, true);
        this.Cue(jump + 2.0, cabin, false);
        this.Cue(jump + 4.0, n"cp_rocket_cabin", false);
        this.Cue(51.0, n"cp_rocket_thrusters", false);
        this.Cue(65.0, n"cp_rocket_shades", false);
        this.Cue(74.0, n"cp_rocket_thrusters", false);
        this.Cue(82.85, n"cp_rocket_dock", false);
      } else {
        this.Cue(-8.0, n"dev_doors_space_shuttle_close", false);
        this.Cue(-0.2, n"cp_rocket_dock", false);
        this.Cue(0.6, n"cp_rocket_thrusters", false);
        this.Cue(3.0, n"cp_rocket_cabin", false);
        this.Cue(12.3, n"cp_rocket_shades", false);
        this.Cue(14.0, n"cp_rocket_thrusters", false);
        this.Cue(26.6, n"cp_rocket_burn", false);
        this.Cue(jump, roar, true);
        this.Cue(jump, cabin, true);
        this.Cue(jump + 0.5, n"cp_rocket_landing", false);
        this.Cue(jump + 2.0, cabin, false);
        this.Cue(70.5, roar, true);
      }
      return;
    }
    this.Cue(-20.0, cabin, false);
    if this.m_up {
      this.Cue(-11.0, n"q306_sc_11_rocket_pad_idle", false);
      this.Cue(-10.0, n"q306_sc_11_rocket_capsule_door_closing", false);
      this.Cue(-7.0, n"q306_sc_11_rocket_capsule_arm_moving", false);
      this.Cue(-4.0, n"q306_sc_11_rocket_startup", false);
      this.Cue(-0.4, roar, false);
      this.Cue(0.0, n"q306_sc_11_rocket_pad_idle", true);
      this.Cue(jump, roar, true);
      this.Cue(jump, cabin, true);
      this.Cue(jump + 2.0, cabin, false);
      this.Cue(jump + 2.5, n"mus_q203_in_the_shuttle", false);
      this.Cue(51.0, n"q301_sc_03_sf1_thrusters", false);
      this.Cue(74.0, n"q301_sc_03_sf1_thrusters", false);
      this.Cue(82.85, n"q306_sc_11_rocket_capsule_locks_up", false);
      this.Cue(83.5, n"q203_sc_06_decompression_steam", false);
      this.Cue(84.0, n"dev_doors_space_shuttle_open", false);
    } else {
      this.Cue(-8.0, n"dev_doors_space_shuttle_close", false);
      this.Cue(-0.2, n"q306_sc_11_rocket_capsule_locks_up", false);
      this.Cue(0.6, n"q301_sc_03_sf1_thrusters", false);
      this.Cue(14.0, n"q301_sc_03_sf1_thrusters", false);
      this.Cue(25.4, n"q306_sc_11_rocket_startup", false);
      this.Cue(26.9, roar, false);
      this.Cue(34.8, n"q301_sc_03_sf1_descend_to_crash", false);
      this.Cue(jump, roar, true);
      this.Cue(jump, cabin, true);
      // down through the air: the wind, the hull shaking, then the engines until the legs stand
      this.Cue(jump + 0.5, n"lcm_falling_wind_loop", false);
      this.Cue(jump + 2.0, cabin, false);
      this.Cue(jump + 2.4, n"q301_sc_03_sf1_descend_to_crash", false);
      this.Cue(50.7, roar, false);
      this.Cue(67.6, n"q306_sc_11_rocket_launch_pad", false);
      this.Cue(69.6, n"lcm_falling_wind_loop", true);
      this.Cue(70.0, n"mq003_sc_03_orbital_pod_landing", false);
      this.Cue(70.5, roar, true);
    }
  }

  private final func Mark(at: Float, word: String, sub: String) {
    let m: CPMark;
    m.at = at;
    m.word = word;
    m.sub = sub;
    ArrayPush(this.m_marks, m);
  }

  private final func Marks() {
    ArrayClear(this.m_marks);
    if this.m_up {
      this.Mark(-60.0, "BOARDING COMPLETE", "Orbital Air flight OA-7 on the launch mount, NCX Spaceport");
      this.Mark(-9.0, "GO FOR LAUNCH", "Hatch sealed, arm swung back");
      this.Mark(-3.0, "MAIN ENGINES START", "Thrust building");
      this.Mark(0.0, "LIFT-OFF", "Night City falls away");
      this.Mark(9.0, "PITCH PROGRAMME", "Heading north over the bay");
      this.Mark(18.0, "MAX Q", "The hardest push of the air");
      this.Mark(27.0, "THROTTLE UP", "Next stop: orbit");
      this.Mark(34.4, "ENGINE CUT-OFF", "Welcome to orbit: the Crystal Palace, to your right");
      this.Mark(51.0, "FINAL APPROACH", "Sky Port, dock 1");
      this.Mark(65.0, "DOCKING", "The window shades close for the docking");
      this.Mark(83.0, "DOCKED", "Welcome to the Crystal Palace");
    } else {
      this.Mark(-60.0, "BOARDING COMPLETE", "Orbital Air flight OA-8 to NCX Spaceport");
      this.Mark(-8.0, "HATCH CLOSING", "Stand clear of the airlock");
      this.Mark(0.0, "UNDOCKED", "Backing out of dock 1");
      this.Mark(12.3, "SHADES OPEN", "The Crystal Palace, to your right");
      this.Mark(27.0, "DEORBIT BURN", "Next stop: Night City");
      this.Mark(35.8, "ENTRY", "The air takes hold");
      this.Mark(41.6, "NIGHT CITY IN SIGHT", "Falling tail first to NCX Spaceport");
      this.Mark(51.0, "LANDING BURN", "Engines back on");
      this.Mark(64.0, "FINAL METRES", "Over the mount");
      this.Mark(70.0, "TOUCHDOWN", "Welcome home, choom");
    }
  }

  // ------------------------------------------------------------------ keys and the mouse, in flight
  public final func Look(dx: Float, dy: Float) {
    if this.m_state != 3 {
      return;
    }
    this.m_lookYaw = ClampF(this.m_lookYaw - dx * 0.05, -165.0, 165.0);
    this.m_lookUp = ClampF(this.m_lookUp + dy * 0.05, -75.0, 75.0);
  }

  public final func NextView() {
    if this.m_state != 3 {
      return;
    }
    this.m_view = (this.m_view + 1) % 3;
    this.m_lookYaw = 0.0;
    this.m_lookUp = 0.0;
    CPLog("travel", s"view \(this.m_view) at \(CPF(this.m_t, 1)) s");
  }

  public final func Skip() {
    if this.m_state != 3 {
      return;
    }
    let now = this.sys.Now();
    let over = this.m_up ? this.m_t >= CPFlight.EndUp() : this.m_t >= CPFlight.EndDown();
    if over || now - this.m_skipAt < 4.0 {
      CPLog("travel", s"the flight left at \(CPF(this.m_t, 1)) s\(over ? "" : ": skipped")");
      this.End();
      return;
    }
    this.m_skipAt = now;
  }

  // ------------------------------------------------------------------ a frame
  public final func Step(dt: Float) {
    let now = this.sys.Now();
    let since = now - this.m_since;
    let screen = this.sys.Screen();
    if this.m_state == 1 {
      if since < 0.7 {
        return;
      }
      if !this.m_ride {
        this.Body(this.m_to, this.m_toYaw);
        this.sys.SkyFor(this.m_up);
        this.Go(5);
        return;
      }
      this.sys.Rest(true);
      this.Body(this.m_up ? CPTravel.Terminal() : CPTravel.Cabin(), this.m_up ? 90.0 : 0.0);
      this.m_stage.Make(this.m_way.Clear(this.m_up, this.m_t), 2.6, this.m_row);
      this.m_tries = 1;
      this.m_askedAt = now;
      this.Go(2);
      return;
    }
    if this.m_state == 2 {
      this.m_stage.Move(this.m_way.Clear(this.m_up, this.m_t), this.m_up, this.m_t, 0, 0.0, 0.0, 1.0);
      let rested = this.Settle(this.m_up ? CPTravel.Terminal() : CPTravel.Cabin(), this.m_up ? 90.0 : 0.0, now);
      if !this.m_stage.CabinReady() && now - this.m_askedAt > 2.5 && this.m_tries < 4 {
        CPLog("travel", s"no whole cabin in 2.5 s (\(this.m_stage.Describe())): asked for again, \(this.m_tries)");
        this.m_stage.Make(this.m_way.Clear(this.m_up, this.m_t), 2.6, this.m_row);
        this.m_tries += 1;
        this.m_askedAt = now;
        return;
      }
      if this.m_stage.CabinReady() && since > 3.0 && (rested || since > 9.0) {
        CPLog("travel", s"aboard after \(CPF(since, 1)) s (\(this.m_stage.Describe())); the body \(rested ? "rests on a floor" : "HAS NO FLOOR")");
        this.m_stage.See(1);
        screen.Flight(true);
        screen.Veil(0, 0.0, 1.2);
        this.m_floorAt = -1.0;
        this.Go(3);
        return;
      }
      if since > 11.0 {
        CPLog("travel", s"the ride is off: the cabin did not come in 11 s (\(this.m_stage.Describe())): straight on");
        this.m_ride = false;
        this.m_stage.Gone();
        this.sys.Rest(false);
        this.Body(this.m_to, this.m_toYaw);
        this.sys.SkyFor(this.m_up);
        this.m_floorAt = -1.0;
        this.Go(5);
      }
      return;
    }
    if this.m_state == 3 {
      this.Fly(dt, now);
      return;
    }
    if this.m_state == 4 {
      if since < 0.55 {
        this.m_t += dt;
        this.m_stage.Move(this.m_way.Clear(this.m_up, this.m_t), this.m_up, this.m_t, this.m_view, this.m_lookYaw, this.m_lookUp, this.m_calm);
        return;
      }
      screen.Flight(false);
      this.m_stage.Gone();
      this.Quiet();
      this.sys.Rest(false);
      this.sys.SkyFor(this.m_up);
      this.Body(this.m_to, this.m_toYaw);
      this.m_floorAt = -1.0;
      this.Go(5);
      return;
    }
    if this.m_state == 5 {
      if this.Settle(this.m_to, this.m_toYaw, now) || since > 14.0 {
        if this.m_floorAt < 0.0 {
          CPLog("travel", s"NO FLOOR under \(CPV(this.m_to)) in 14 s: set down all the same");
        }
        this.sys.Hold(false);
        screen.VeilsOff(1.2);
        screen.Area(this.m_place, this.m_placeSub, CPScreen.Level(this.m_placeSub, this.m_to.Z));
        this.sys.Arrived(this.m_up);
        CPLog("travel", s"arrived after \(CPF(now - this.m_startedAt, 1)) s: \(this.m_frames) frames in flight, the longest \(CPF(this.m_slow * 1000.0)) ms, the eye at most \(CPF(this.m_eyeWorst, 3)) m off its seat");
        this.Go(6);
      }
      return;
    }
    if this.m_state == 6 && since > 1.3 {
      this.Go(0);
    }
  }

  private final func End() {
    this.sys.Screen().Veil(0, 1.0, 0.5);
    this.Go(4);
  }

  private final func Fly(dt: Float, now: Float) {
    let jump = this.m_up ? CPFlight.JumpUp() : CPFlight.JumpDown();
    let end = this.m_up ? CPFlight.EndUp() : CPFlight.EndDown();
    // even steps at an uneven frame rate; a hitch is not caught up: the flight waits for the game
    this.m_dt += 0.2 * (MinF(dt, 0.1) - this.m_dt);
    let step = this.m_dt;
    this.m_frames += 1;
    if dt > this.m_slow { this.m_slow = dt; }
    // behind the clouds: the ship waits until the station (or the city) has come in -- before any of the sounds of what comes then
    let held = false;
    if this.m_t < jump + 0.4 && this.m_t + step >= jump + 0.4 {
      let ready = this.Settle(this.Resting(), this.RestingYaw(), now);
      if !ready && now - this.m_since < 12.0 {
        held = true;
        step = 0.0;
      } else {
        if !ready { CPLog("travel", s"NO FLOOR behind the clouds in 12 s: the flight goes on"); }
      }
    }
    this.m_t += step;
    let t = this.m_t;
    if !this.m_jumped && t >= jump {
      this.m_jumped = true;
      this.m_since = now;
      this.m_floorAt = -1.0;
      this.m_pinnedAt = -1.0;
      this.sys.SkyFor(this.m_up);
      this.Body(this.Resting(), this.RestingYaw());
      CPLog("travel", s"\(this.m_up ? "out of the clouds into orbit" : "out of orbit into the clouds"): the body to \(CPV(this.Resting()))");
    }
    this.Veils(t, jump, held);
    // the shaking: none at a low frame rate, where it would only be a jitter
    let k = CPGeo.Clamp01((1.0 / MaxF(0.004, this.m_dt) - 24.0) / 26.0);
    this.m_calm += 0.08 * (k - this.m_calm);
    let p = this.m_way.Clear(this.m_up, t);
    let view = this.m_view;
    if view == 2 && p.space && p.togo < 260.0 {
      view = 0;                                              // (at the dock another ship lies in this one's place)
    }
    if view != this.m_viewWas {
      this.m_viewWas = view;
      this.m_stage.See(view == 2 ? 2 : 1);
    }
    this.m_stage.Move(p, this.m_up, t, view, this.m_lookYaw, this.m_lookUp, this.m_calm);
    // the clouds round the mount, from the window too: as the engines start, and for the last seconds down
    if !this.m_clouds && (this.m_up ? t > -3.0 && t < 20.0 : t > end - 7.0) {
      this.m_clouds = true;
      CPShip.Clouds(this.m_up ? "the engines start" : "the landing");
      this.sys.Mount().CloudsSince(now);
    }
    if view == 0 {
      // the eye against its seat, as the game has them now
      let a = CPGeo.Axes(p.yaw, p.pitch, p.roll);
      let d = CPGeo.Dir(a, 2.6, this.m_row + 0.35, 1.25);
      let e = this.m_stage.Eye();
      let off = SqrtF((e.X - p.x - d.X) * (e.X - p.x - d.X) + (e.Y - p.y - d.Y) * (e.Y - p.y - d.Y) + (e.Z - p.z - d.Z) * (e.Z - p.z - d.Z));
      if off > this.m_eyeWorst && this.m_frames > 5 { this.m_eyeWorst = off; }
    }
    if this.m_frames % 300 == 1 {
      CPLog("travel", s"\(CPF(t, 1)) s: the ship at \(CPV(CPGeo.V(p.x, p.y, p.z, 1.0))), \(CPF(p.v)) m/s; \(this.m_stage.Describe()); the eye \(CPV(this.m_stage.Eye())); \(CPF(this.m_dt * 1000.0, 1)) ms a frame");
    }
    while this.m_cue < ArraySize(this.m_cues) && t >= this.m_cues[this.m_cue].at {
      let c = this.m_cues[this.m_cue];
      CPLog("travel", s"\(CPF(t, 1)) s: \(c.stop ? "no more" : "sound") \(NameToString(c.event))");
      if c.stop {
        this.Hush(c.event);
        ArrayRemove(this.m_loops, c.event);
      } else {
        this.Sound(c.event);
        ArrayPush(this.m_loops, c.event);
      }
      if c.stop {
        if Equals(c.event, CPTravel.Roar()) { this.m_roars = -1.0; }
      } else {
        let loud = CPTravel.Loud(c.event);
        if loud > 0.0 { this.m_roars = now + loud; }
      }
      this.m_cue += 1;
    }
    // the game's recording of the engines is loud for eighteen seconds (of their start: for six; the voice pack's are as long as the flight): it is
    // started anew before, for as long as they burn -- by the clock on the wall, for on a slow machine the flight takes longer than its own clock
    // says, and a recording does not wait
    if this.m_roars >= 0.0 && p.fire > 0.3 && now > this.m_roars {
      CPLog("travel", s"\(CPF(t, 1)) s: the engines go on");
      this.Sound(CPTravel.Roar());
      if !ArrayContains(this.m_loops, CPTravel.Roar()) { ArrayPush(this.m_loops, CPTravel.Roar()); }
      this.m_roars = now + 14.8;
    }
    this.Words(p, t, end, now);
    if t >= end + 2.6 {
      this.End();
    }
  }

  private final func Resting() -> Vector4 = this.m_up ? CPTravel.Cabin() : CPTravel.Terminal()
  private final func RestingYaw() -> Float = this.m_up ? 0.0 : 90.0

  private final func Veils(t: Float, jump: Float, held: Bool) {
    let s = this.sys.Screen();
    if this.m_up {
      if this.m_veil == 0 && t >= jump - 1.3 { s.Veil(1, 1.0, 0.95); this.m_veil = 1; }
      if this.m_veil == 1 && t >= jump + 0.15 { s.Veil(0, 1.0, 0.9); this.m_veil = 2; }
      if this.m_veil == 2 && t >= jump + 1.3 { s.Veil(1, 0.0, 0.06); this.m_veil = 3; }
      if this.m_veil == 3 && t >= jump + 1.95 && !held { s.Veil(0, 0.0, 1.3); this.m_veil = 4; }
    } else {
      if this.m_veil == 0 && t >= jump - 3.2 { s.Veil(2, 0.85, 1.7); this.m_veil = 1; }
      if this.m_veil == 1 && t >= jump - 1.1 { s.Veil(1, 1.0, 0.8); this.m_veil = 2; }
      if this.m_veil == 2 && t >= jump + 0.2 { s.Veil(2, 0.0, 0.06); this.m_veil = 3; }
      if this.m_veil == 3 && t >= jump + 1.95 && !held { s.Veil(1, 0.0, 1.3); this.m_veil = 4; }
    }
  }

  private final func Words(p: CPPose, t: Float, end: Float, now: Float) {
    let i = 0;
    let at = 0;
    while i < ArraySize(this.m_marks) {
      if t >= this.m_marks[i].at { at = i; }
      i += 1;
    }
    let big = "";
    if t > -10.0 && t < 0.0 {
      big = IntToString(CeilF(-t));
    }
    let left = "";
    if t < 0.0 {
      left = s"T-\(CeilF(-t))";
    } else {
      left = s"\(FloorF(t / 60.0)):\(FloorF(t) % 60 < 10 ? "0" : "")\(FloorF(t) % 60)";
    }
    let right = "";
    if p.space {
      right = p.togo > 1500.0 ? s"\(CPF(p.togo / 1000.0, 1)) km to the dock" : s"\(CPF(p.togo)) m to the dock";
    } else {
      right = s"\(CPF(MaxF(0.0, p.alt))) m   \(CPF(p.v * 3.6)) km/h";
    }
    let keys = "V  VIEW     MOUSE  LOOK ROUND     F  SKIP THE FLIGHT";
    if t >= end {
      keys = this.m_up ? "F  STAND UP" : "F  STEP OUT";
    } else {
      if now - this.m_skipAt < 4.0 { keys = "F AGAIN TO SKIP THE FLIGHT"; }
    }
    this.sys.Screen().FlightWords(big, this.m_marks[at].word, this.m_marks[at].sub, left, right, keys);
  }

  /// the game takes the session down, or something broke: everything back at once
  public final func Abort(why: String) {
    if this.m_state == 0 {
      return;
    }
    CPLog("travel", s"stopped (\(why)) in state \(this.m_state)");
    this.m_stage.Gone();
    this.Quiet();
    this.sys.Rest(false);
    this.sys.Hold(false);
    this.sys.Screen().Flight(false);
    this.sys.Screen().VeilsOff(0.3);
    this.m_state = 0;
  }
}
