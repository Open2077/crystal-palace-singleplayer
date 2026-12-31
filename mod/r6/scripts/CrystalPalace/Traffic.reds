// Crystal Palace -- NCART running: the palace's eight trains (one on each track of its four lines) by the multiplayer palace's own
// timetable -- twenty seconds at a stop, S-shaped changes of speed, 20 m/s between -- and the platform screen doors that open for the
// near track's train. Drawn only round you: a train within 260 m, the doors of the platform you are at.
module CrystalPalace

/// one track's timetable
public class CPTrack extends IScriptable {
  public let rail: Int32;             // its way in Rails.reds
  public let line: Int32;
  public let stops: array<Int32>;     // the stations in their order round the loop
  public let at: array<Float>;        // their places along this track
  public let run: array<Float>;       // metres to the next, seconds to the next
  public let time: array<Float>;
  public let dwell: Float;
  public let cycle: Float;
  public let phase: Float;
  public let stand: Int32;            // the station it stands at (its number in Rails.reds), -1 on the way
  public let left: Float;             // seconds until it leaves
  public let ids: array<EntityID>;
  public let out: Bool;

  private final static func Accel() -> Float = 1.2
  private final static func Speed() -> Float = 20.0

  public final static func RunTime(d: Float) -> Float {
    let a = CPTrack.Accel();
    let v = CPTrack.Speed();
    if v * v / a >= d {
      return 2.0 * SqrtF(d / a);
    }
    return d / v + v / a;
  }

  /// the share of a ramp's metres after the share x of its seconds (an S-shaped change of speed)
  private final static func Ramp(x: Float) -> Float {
    if x <= 0.0 { return 0.0; }
    if x >= 1.0 { return x - 0.5; }
    let k = 0.25;
    let s = 1.3333334;
    if x < k {
      return s * x * x * x / (6.0 * k);
    }
    if x <= 1.0 - k {
      return s * (k * k / 6.0 + (x * x - k * k) / 2.0 - k / 2.0 * (x - k));
    }
    let w = 1.0 - x;
    return x - 0.5 + s * w * w * w / (6.0 * k);
  }

  /// metres gone, t seconds into a run of d metres
  public final static func RunDist(d: Float, t: Float) -> Float {
    if t <= 0.0 { return 0.0; }
    let a = CPTrack.Accel();
    let v = CPTrack.Speed();
    let ta = v / a;
    let da = 0.5 * a * ta * ta;
    if 2.0 * da >= d {
      ta = SqrtF(d / a);
      let vp = a * ta;
      if t <= ta {
        return vp * ta * CPTrack.Ramp(t / ta);
      }
      let u = MinF(t - ta, ta);
      return d / 2.0 + vp * u - vp * ta * CPTrack.Ramp(u / ta);
    }
    let tc = (d - 2.0 * da) / v;
    if t <= ta {
      return v * ta * CPTrack.Ramp(t / ta);
    }
    if t <= ta + tc {
      return da + v * (t - ta);
    }
    let w = MinF(t - ta - tc, ta);
    return da + v * tc + v * w - v * ta * CPTrack.Ramp(w / ta);
  }

  /// rails: 0..3 the platforms' tracks, 4..7 those across; full: the time once round the near track, which this one keeps too
  public final func Build(rail: Int32, full: Float) {
    let r = CPRails.Get();
    this.rail = rail;
    this.line = rail % 4;
    this.stand = -1;
    let far = rail >= 4;
    let i = 0;
    while i < ArraySize(r.stations) {
      if r.stations[i].line == this.line {
        // in the near track's order round the loop
        let k = 0;
        while k < ArraySize(this.stops) && r.stations[this.stops[k]].s < r.stations[i].s { k += 1; }
        ArrayInsert(this.stops, k, i);
      }
      i += 1;
    }
    let n = ArraySize(this.stops);
    let whole = r.length[rail];
    let all = 0.0;
    i = 0;
    while i < n {
      let place = r.stations[this.stops[i]].s;
      if far { place = r.stations[this.stops[i]].sB; }
      ArrayPush(this.at, place);
      i += 1;
    }
    i = 0;
    while i < n {
      let d = this.at[(i + 1) % n] - this.at[i];
      if d <= 0.0 { d += whole; }
      ArrayPush(this.run, d);
      ArrayPush(this.time, CPTrack.RunTime(d));
      all += CPTrack.RunTime(d);
      i += 1;
    }
    this.dwell = 20.0;
    if far { this.dwell = (full - all) / Cast<Float>(n); }
    this.cycle = all + this.dwell * Cast<Float>(n);
    this.phase = 0.0;
    if far { this.phase = this.cycle * 0.5; }
  }

  /// where the train's middle is at a moment, metres along its track
  public final func Where(clock: Float) -> Float {
    let t = clock + this.phase;
    t = t - this.cycle * Cast<Float>(FloorF(t / this.cycle));
    let n = ArraySize(this.stops);
    let i = 0;
    while i < n {
      if t < this.dwell {
        this.stand = this.stops[i];
        this.left = this.dwell - t;
        return this.at[i];
      }
      t -= this.dwell;
      if t < this.time[i] || i == n - 1 {
        this.stand = -1;
        this.left = 0.0;
        return this.at[i] + CPTrack.RunDist(this.run[i], t);
      }
      t -= this.time[i];
      i += 1;
    }
    return this.at[0];
  }
}

public class CPTraffic extends IScriptable {
  public let sys: wref<CPSystem>;
  private let m_tracks: array<ref<CPTrack>>;
  private let m_on: Bool;
  private let m_clock: Float;
  private let m_dt: Float;
  private let m_was: Float;
  private let m_station: Int32;                       // whose platform doors are out
  private let m_leafHost: EntityID;
  private let m_leaves: array<ref<MeshComponent>>;
  private let m_open: Float;
  private let m_shown: Int32;

  public final func Busy() -> Bool = this.m_on

  private final func Ready() {
    if ArraySize(this.m_tracks) > 0 {
      return;
    }
    let i = 0;
    while i < 8 {
      let t = new CPTrack();
      t.Build(i, i >= 4 ? this.m_tracks[i - 4].cycle : 0.0);
      ArrayPush(this.m_tracks, t);
      i += 1;
    }
    this.m_station = -1;
    this.m_dt = 0.0166;
    // the palace's own clock, somewhere in its round
    this.m_clock = 37.0;
  }

  /// four times a second: are you near a platform?
  public final func Tick(at: Vector4, now: Float) {
    if !CPConfig.Trains() {
      return;
    }
    this.Ready();
    // (its clock goes on while no train is drawn)
    if !this.m_on { this.m_clock += ClampF(now - this.m_was, 0.0, 1.0); }
    this.m_was = now;
    let r = CPRails.Get();
    let best = -1;
    let least = this.m_on ? 200.0 : 170.0;
    let i = 0;
    while i < ArraySize(r.stations) {
      let q = r.stations[i];
      if AbsF(at.Z - q.z) < 9.0 {
        let d = CPGeo.Dist2D(at.X, at.Y, q.ox, q.oy);
        if d < least {
          least = d;
          best = i;
        }
      }
      i += 1;
    }
    let on = best >= 0;
    if NotEquals(on, this.m_on) {
      this.m_on = on;
      if on {
        this.sys.Wake();
        CPLog("traffic", s"trains out: near \(CPSpots.Get().halts[best].name)");
      } else {
        this.Clear("away from the platforms");
      }
    }
    if on {
      let near = least < 75.0 ? best : -1;
      if near != this.m_station { this.Leaves(near); }
    }
  }

  // ------------------------------------------------------------------ the trains
  private final func Out(t: ref<CPTrack>, s: Float) {
    let u = 0;
    while u < 2 {
      let yaw: Float;
      let at = CPTrain.Car(t.rail, u, s, 1.0, yaw);
      let spec = new StaticEntitySpec();
      spec.templatePath = CPStage.Host();
      spec.position = at;
      spec.orientation = CPGeo.Turn(yaw, 0.0, 0.0);
      spec.attached = true;
      spec.tags = [n"CrystalPalace", n"CrystalPalace.Traffic"];
      ArrayPush(t.ids, GameInstance.GetStaticEntitySystem().SpawnEntity(spec));
      u += 1;
    }
    t.out = true;
    this.m_shown += 1;
  }

  private final func In(t: ref<CPTrack>) {
    let i = 0;
    while i < ArraySize(t.ids) {
      GameInstance.GetStaticEntitySystem().DespawnEntity(t.ids[i]);
      i += 1;
    }
    ArrayClear(t.ids);
    t.out = false;
  }

  public final func OnCar(e: ref<Entity>) {
    CPTrain.Outside(e, 300);
  }

  /// a frame: the clock, every train that can be seen
  public final func Step(dt: Float, at: Vector4) {
    if !this.m_on {
      return;
    }
    this.m_dt += 0.15 * (MinF(dt, 0.1) - this.m_dt);
    this.m_clock += this.m_dt;
    let r = CPRails.Get();
    let sys = GameInstance.GetStaticEntitySystem();
    let i = 0;
    while i < ArraySize(this.m_tracks) {
      let t = this.m_tracks[i];
      let s = t.Where(this.m_clock);
      let p = r.At(t.rail, s);
      let d = CPGeo.Dist2D(p.X, p.Y, at.X, at.Y) + AbsF(p.Z - at.Z) * 6.0;
      // (the line you ride on is empty but for your own train)
      let hide = this.sys.RidingOn() == t.line;
      if !t.out && d < 250.0 && !hide { this.Out(t, s); }
      if t.out && (d > 290.0 || hide) { this.In(t); }
      if t.out {
        let u = 0;
        while u < ArraySize(t.ids) {
          let e = sys.GetEntity(t.ids[u]);
          if IsDefined(e) && e.IsAttached() {
            let yaw: Float;
            let place = CPTrain.Car(t.rail, u, s, 1.0, yaw);
            let w: WorldTransform;
            WorldTransform.SetPosition(w, place);
            WorldTransform.SetOrientation(w, CPGeo.Turn(yaw, 0.0, 0.0));
            e.SetWorldTransform(w);
          }
          u += 1;
        }
      }
      i += 1;
    }
    this.Slide();
  }

  // ------------------------------------------------------------------ the platform screen doors
  private final func Leaves(station: Int32) {
    if this.m_station >= 0 {
      GameInstance.GetStaticEntitySystem().DespawnEntity(this.m_leafHost);
      ArrayClear(this.m_leaves);
    }
    this.m_station = station;
    this.m_open = -1.0;
    if station < 0 {
      return;
    }
    let q = CPRails.Get().stations[station];
    let spec = new StaticEntitySpec();
    spec.templatePath = CPStage.Host();
    spec.position = CPGeo.V(q.ox, q.oy, q.z, 1.0);
    spec.orientation = CPGeo.Turn(0.0, 0.0, 0.0);
    spec.attached = true;
    spec.tags = [n"CrystalPalace", n"CrystalPalace.Leaves"];
    this.m_leafHost = GameInstance.GetStaticEntitySystem().SpawnEntity(spec);
  }

  public final func OnLeaves(e: ref<Entity>) {
    if this.m_station < 0 {
      return;
    }
    ArrayClear(this.m_leaves);
    let size: Vector3;
    size.X = 1.32 / 3.0;
    size.Y = 0.2;
    size.Z = 2.05 / 6.0;
    let i = 0;
    while i < 8 {
      let m = CPStage.NewMesh(400 + i, StringToName(s"cp_leaf_\(i)"), r"base\\environment\\architecture\\common\\int\\int_mlt_jp_arasaka_a\\int_mlt_jp_arasaka_a_glass_wall_a_h600_l600.mesh", n"default");
      m.visualScale = size;
      m.autoHideDistance = 120.0;
      ArrayPush(this.m_leaves, m);
      i += 1;
    }
    this.m_open = 0.0;
    this.Place(0.0);
    i = 0;
    while i < 8 {
      e.AddComponent(this.m_leaves[i]);
      i += 1;
    }
  }

  private final func Place(open: Float) {
    let q = CPRails.Get().stations[this.m_station];
    let doors = [-18.101, -11.681, 3.146, 9.566];
    let yaw = CPGeo.Atan2(-q.uy, -q.ux);              // a leaf reaches along the platform from its own end
    let i = 0;
    while i < ArraySize(this.m_leaves) {
      let d = q.mirror > 0.0 ? doors[i / 2] : -doors[3 - i / 2];
      let s = i % 2 == 0 ? d - 1.3 - open * 1.24 : d - 0.02 + open * 1.24;
      let t = 2.985;
      this.m_leaves[i].SetLocalPosition(CPGeo.V(q.ux * s + q.nx * t, q.uy * s + q.ny * t, 0.0, 1.0));
      this.m_leaves[i].SetLocalOrientation(CPGeo.Turn(yaw, 0.0, 0.0));
      i += 1;
    }
  }

  /// open for the near track's train: from a second after it stands until four before it leaves
  private final func Slide() {
    if this.m_station < 0 || ArraySize(this.m_leaves) == 0 {
      return;
    }
    let line = CPRails.Get().stations[this.m_station].line;
    let t = this.m_tracks[line];
    let open = 0.0;
    if t.stand == this.m_station && this.sys.RidingOn() != line {
      let since = t.dwell - t.left - 1.0;
      let until = t.left - 4.0;
      open = MinF(CPGeo.Clamp01(since / 1.2), 1.0 - CPGeo.Clamp01(-until / 1.2));
      open = open * open * (3.0 - 2.0 * open);
    }
    if AbsF(open - this.m_open) > 0.002 {
      if this.m_open <= 0.0 && open > 0.0 { GameObject.PlaySoundEvent(this.sys.Player(), n"dev_elevator_01_doors_open"); }
      if this.m_open >= 1.0 && open < 1.0 { GameObject.PlaySoundEvent(this.sys.Player(), n"dev_elevator_01_doors_close"); }
      this.m_open = open;
      this.Place(open);
    }
  }

  /// seconds until a train stands at a stop's platform (0 while one does)
  public final func Next(station: Int32) -> Float {
    this.Ready();
    let t = this.m_tracks[CPRails.Get().stations[station].line];
    let k = 0;
    let w = 0.0;
    while k < ArraySize(t.stops) && t.stops[k] != station {
      w += t.dwell + t.time[k];
      k += 1;
    }
    let now = this.m_clock - t.cycle * Cast<Float>(FloorF(this.m_clock / t.cycle));
    let wait = w - now;
    if wait < 0.0 {
      if wait > -t.dwell { return 0.0; }
      wait += t.cycle;
    }
    return wait;
  }

  /// what a stop's board says of a track (0 along the platform, 1 across from it): 0 next train in, 1 arriving in, 2 leaves in, 3 doors
  /// closing; and the seconds
  public final func Says(station: Int32, k: Int32, out left: Float) -> Int32 {
    this.Ready();
    let t = this.m_tracks[CPRails.Get().stations[station].line + 4 * k];
    let w = 0.0;
    let i = 0;
    while i < ArraySize(t.stops) && t.stops[i] != station {
      w += t.dwell + t.time[i];
      i += 1;
    }
    let now = this.m_clock + t.phase;
    now = now - t.cycle * Cast<Float>(FloorF(now / t.cycle));
    let wait = w - now;
    if wait <= 0.0 && wait > -t.dwell {
      left = t.dwell + wait;
      return left > 4.0 ? 2 : 3;
    }
    if wait <= 0.0 { wait += t.cycle; }
    left = wait;
    return wait <= 25.0 ? 1 : 0;
  }

  public final func Clear(why: String) {
    let i = 0;
    while i < ArraySize(this.m_tracks) {
      if this.m_tracks[i].out { this.In(this.m_tracks[i]); }
      i += 1;
    }
    if this.m_station >= 0 { this.Leaves(-1); }
    if this.m_shown > 0 { CPLog("traffic", s"trains in (\(why)): \(this.m_shown) came by"); }
    this.m_shown = 0;
    this.m_on = false;
  }
}
