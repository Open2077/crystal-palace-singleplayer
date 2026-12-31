// Crystal Palace -- NCART's departure boards show the trains' times, as they do on the multiplayer palace: for each of a stop's two tracks
// what the time is (next train in, arriving in, leaves in, doors closing) and the minutes and seconds, on strips of numerals that roll
// behind the board's windows. The times are the trains' own (Traffic.reds). Only the boards of the stop you are at run.
module CrystalPalace

/// a window: two strips, one of them in it
public class CPWindow extends IScriptable {
  public let state: Bool;
  public let track: Int32;
  public let digit: Int32;
  public let u: Float;
  public let a: ref<MeshComponent>;
  public let b: ref<MeshComponent>;
  public let shows: Int32;
  public let from: Float;               // the strip's height: rolling from, to, how far
  public let to: Float;
  public let roll: Float;               // 0 .. 1; 1 it stands
}

public class CPBoard extends IScriptable {
  public let place: Int32;
  public let id: EntityID;
  public let asked: Float;
  public let station: Int32;
  public let windows: array<ref<CPWindow>>;
  public let made: Bool;
}

public class CPBoards extends IScriptable {
  public let sys: wref<CPSystem>;
  private let m_places: ref<CPBoardPlaces>;
  private let m_live: array<ref<CPBoard>>;
  private let m_lookAt: Float;
  private let m_told: Bool;

  private final func Ready() {
    if !IsDefined(this.m_places) {
      this.m_places = new CPBoardPlaces();
      this.m_places.Fill();
    }
  }

  private final static func Pitch(w: ref<CPWindow>) -> Float = w.state ? CPBoardPlaces.StatePitch() : CPBoardPlaces.DigitPitch()

  /// the game puts a board's strips together: all of them out of sight behind the dark plate to begin with
  public final func OnBoard(e: ref<Entity>) {
    let tags = GameInstance.GetStaticEntitySystem().GetTags(e.GetEntityID());
    let which = -1;
    let i = 0;
    while i < ArraySize(tags) {
      let w = NameToString(tags[i]);
      if StrBeginsWith(w, "cpb.") { which = StringToInt(StrMid(w, 4)); }
      i += 1;
    }
    let b: ref<CPBoard>;
    i = 0;
    while i < ArraySize(this.m_live) {
      if this.m_live[i].place == which { b = this.m_live[i]; }
      i += 1;
    }
    if !IsDefined(b) {
      return;
    }
    i = 0;
    while i < ArraySize(b.windows) {
      let w = b.windows[i];
      w.shows = -1;
      w.roll = 1.0;
      w.a = CPStage.NewMesh(1000 + i * 2, StringToName(s"cp_strip_\(i)a"), CPBoardPlaces.Strip(w.state, false), n"default");
      w.b = CPStage.NewMesh(1001 + i * 2, StringToName(s"cp_strip_\(i)b"), CPBoardPlaces.Strip(w.state, true), n"default");
      w.a.autoHideDistance = 70.0;
      w.b.autoHideDistance = 70.0;
      w.a.SetLocalPosition(CPBoards.Parked(w));
      w.b.SetLocalPosition(CPBoards.Parked(w));
      e.AddComponent(w.a);
      e.AddComponent(w.b);
      i += 1;
    }
    b.made = true;
  }

  private final static func Parked(w: ref<CPWindow>) -> Vector4 = CPGeo.V(0.0, 0.0075, w.state ? 0.075 : 0.48, 1.0)

  private final func Out(place: Int32, station: Int32) {
    let p = this.m_places.boards[place];
    let b = new CPBoard();
    b.place = place;
    b.station = station;
    let k = 0;
    while k < 2 {
      let j = 0;
      while j < 4 {
        let w = new CPWindow();
        w.track = k;
        w.state = j == 3;
        w.digit = j;
        w.u = CPBoardPlaces.Half(k);
        if j < 3 { w.u += CPBoardPlaces.Digit(j); }
        ArrayPush(b.windows, w);
        j += 1;
      }
      k += 1;
    }
    ArrayPush(this.m_live, b);
    let spec = new StaticEntitySpec();
    spec.templatePath = CPStage.Host();
    spec.position = CPGeo.V(p.x, p.y, p.z, 1.0);
    spec.orientation = CPGeo.Turn(p.yaw, 0.0, 0.0);
    spec.attached = true;
    spec.tags = [n"CrystalPalace", n"CrystalPalace.Board", StringToName(s"cpb.\(place)")];
    b.id = GameInstance.GetStaticEntitySystem().SpawnEntity(spec);
    b.asked = this.sys.Now();
  }

  private final func In(i: Int32) {
    GameInstance.GetStaticEntitySystem().DespawnEntity(this.m_live[i].id);
    ArrayErase(this.m_live, i);
  }

  /// the stop a board is by: its platform's number in Rails.reds
  private final func Station(p: CPBoardPlace) -> Int32 {
    let r = CPRails.Get();
    let best = 0;
    let least = 99999.0;
    let i = 0;
    while i < ArraySize(r.stations) {
      // (two stops lie one over the other)
      let d = CPGeo.Dist2D(p.ox, p.oy, r.stations[i].ox, r.stations[i].oy) + 10.0 * AbsF(p.oz - r.stations[i].z);
      if d < least {
        least = d;
        best = i;
      }
      i += 1;
    }
    return best;
  }

  /// four times a second: which boards are near, what each window shows
  public final func Tick(at: Vector4, now: Float) {
    if !CPConfig.Trains() {
      return;
    }
    this.Ready();
    if now - this.m_lookAt > 0.8 || now < this.m_lookAt {
      this.m_lookAt = now;
      let i = 0;
      while i < ArraySize(this.m_places.boards) {
        let p = this.m_places.boards[i];
        let d = CPGeo.Dist2D(p.x, p.y, at.X, at.Y) + 2.0 * AbsF(p.z - at.Z);
        let has = -1;
        let k = 0;
        while k < ArraySize(this.m_live) {
          if this.m_live[k].place == i { has = k; }
          k += 1;
        }
        if has < 0 && d < 45.0 && ArraySize(this.m_live) < 6 { this.Out(i, this.Station(p)); }
        if has >= 0 && d > 55.0 { this.In(has); }
        i += 1;
      }
    }
    let i = 0;
    while i < ArraySize(this.m_live) {
      let b = this.m_live[i];
      if b.made {
        this.Say(b);
        // (no frames up in the penthouses' halls: the strips jump there)
        if !this.sys.Traffic().Busy() { this.Step(1.0); }
      } else {
        // (a board that did not come is asked for again)
        if now - b.asked > 4.0 {
          this.In(i);
          i -= 1;
        }
      }
      i += 1;
    }
  }

  private final func Say(b: ref<CPBoard>) {
    let k = 0;
    while k < 2 {
      let left: Float;
      let state = this.sys.Traffic().Says(b.station, k, left);
      let s = Clamp(CeilF(left - 0.001), 0, 599);
      let j = 0;
      while j < 4 {
        let w = b.windows[k * 4 + j];
        this.Turn(w, j == 3 ? state : (j == 0 ? s / 60 : (j == 1 ? s % 60 / 10 : s % 10)));
        j += 1;
      }
      if !this.m_told && k == 1 {
        this.m_told = true;
        CPLog("boards", s"\(CPSpots.Get().halts[b.station].name): the boards run; across the platform state \(state), \(s) s");
      }
      k += 1;
    }
  }

  /// the window shows v: its strip rolls there; the other strip comes in from a quarter of a cell off
  private final func Turn(w: ref<CPWindow>, v: Int32) {
    if w.shows == v {
      return;
    }
    let per = w.state ? 2 : 5;
    let cell = v % per;
    let pitch = CPBoards.Pitch(w);
    let same = w.shows >= 0 && w.shows / per == v / per;
    if same {
      w.from = w.from + (w.to - w.from) * CPGeo.SS(w.roll);
    } else {
      w.from = (Cast<Float>(cell) + (cell == 0 ? -0.25 : 0.25)) * pitch;
      if v / per == 0 { w.b.SetLocalPosition(CPBoards.Parked(w)); } else { w.a.SetLocalPosition(CPBoards.Parked(w)); }
    }
    w.to = Cast<Float>(cell) * pitch;
    w.roll = 0.0;
    w.shows = v;
    this.Put(w);
  }

  private final func Put(w: ref<CPWindow>) {
    let z = w.from + (w.to - w.from) * CPGeo.SS(w.roll);
    let at = CPGeo.V(-w.u, w.state ? CPBoardPlaces.StateY() : CPBoardPlaces.DigitY(), (w.state ? CPBoardPlaces.StateZ() : CPBoardPlaces.DigitZ()) + z, 1.0);
    if w.shows / (w.state ? 2 : 5) == 0 { w.a.SetLocalPosition(at); } else { w.b.SetLocalPosition(at); }
  }

  /// a frame: the strips that roll
  public final func Step(dt: Float) {
    let i = 0;
    while i < ArraySize(this.m_live) {
      let b = this.m_live[i];
      let k = 0;
      while k < ArraySize(b.windows) {
        let w = b.windows[k];
        if b.made && w.shows >= 0 && w.roll < 1.0 {
          w.roll = MinF(1.0, w.roll + dt / 0.26);
          this.Put(w);
        }
        k += 1;
      }
      i += 1;
    }
  }

  public final func Clear() {
    let i = ArraySize(this.m_live) - 1;
    while i >= 0 {
      this.In(i);
      i -= 1;
    }
  }
}
