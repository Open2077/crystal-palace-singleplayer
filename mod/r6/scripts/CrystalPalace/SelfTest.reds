// Crystal Palace -- the self-test: the whole mod walked through by itself, every step written to the log. For the mod's makers and
// for bug reports (Config.reds: TestBuild).
module CrystalPalace

public class CPSelfTest extends IScriptable {
  public let sys: wref<CPSystem>;
  private let m_step: Int32;          // 0 not running
  private let m_since: Float;
  private let m_n: Int32;             // frames since the last count, their time, the longest
  private let m_t: Float;
  private let m_max: Float;
  private let m_stop: Int32;
  private let m_from: Vector4;
  private let m_money: Int32;
  private let m_auto: Bool;           // the test kit's run: more places, each looked at both ways, the ride from outside, the game quits at its end
  private let m_turned: Bool;
  private let m_view: Int32;

  public final func Running() -> Bool = this.m_step > 0

  public final func Begin(now: Float) {
    if this.m_step > 0 {
      return;
    }
    CPLog("test", s"SELF-TEST begins, \(CPVersion())");
    this.m_from = this.sys.Player().GetWorldPosition();
    let layers = "";
    let list = GameInstance.GetInkSystem().GetLayers();
    let i = 0;
    while i < ArraySize(list) {
      layers += " " + NameToString(list[i].GetLayerName());
      i += 1;
    }
    CPLog("test", s"layers:\(layers)");
    CPLog("test", CPInstall.Check());
    this.Camera("before");
    this.m_stop = 0;
    this.Next(1, now);
    this.sys.Wake();
  }

  /// the test kit's run (Config.reds: AutoTest)
  public final func BeginAuto(now: Float) {
    this.m_auto = true;
    CPLog("test", "by itself: the test kit's run");
    this.Begin(now);
  }

  /// the guide's places it goes to
  private final func Stops() -> array<Int32> {
    if this.m_auto { return [1, 12, 2, 24, 3, 21, 18, 23, 26, 4, 5, 6, 14, 16, 10]; }
    return [2, 14, 12, 16, 4, 6, 3];
  }

  /// the other way round, for the test kit's second picture of a place
  private final func TurnRound() {
    let p = this.sys.Player();
    let at = p.GetWorldPosition();
    GameInstance.GetTeleportationFacility(this.sys.Game()).Teleport(p, at, CPGeo.Facing(p.GetWorldYaw() + 180.0));
  }

  /// the test kit's run looks at a ride through all its windows: `first` and `second`: the seconds at which the view changes
  private final func Views(since: Float, first: Float, second: Float) {
    if !this.m_auto { return; }
    let want = since > second ? 2 : (since > first ? 1 : 0);
    while this.m_view < want {
      this.m_view += 1;
      this.sys.Travel().NextView();
    }
  }

  private final func Camera(when: String) {
    let t: Transform;
    let cs = GameInstance.GetCameraSystem(this.sys.Game());
    let ok = cs.GetActiveCameraWorldTransform(t);
    CPLog("test", s"camera \(when): \(ok) at \(CPV(t.position)), V at \(CPV(this.sys.Player().GetWorldPosition()))");
  }

  private final func Next(step: Int32, now: Float) {
    this.m_step = step;
    this.m_since = now;
    this.m_n = 0;
    this.m_t = 0.0;
    this.m_max = 0.0;
  }

  public final func Frame(dt: Float) {
    if this.m_step > 0 {
      this.m_n += 1;
      this.m_t += dt;
      if dt > this.m_max { this.m_max = dt; }
    }
  }

  private final func Fps() -> String {
    if this.m_t <= 0.0 { return "no frames"; }
    return s"\(CPF(Cast<Float>(this.m_n) / this.m_t, 1)) frames a second, the longest \(CPF(this.m_max * 1000.0)) ms";
  }

  private final func Say(text: String) {
    this.sys.Screen().Note("SELF-TEST: " + text, 4.0);
  }

  public final func Tick(now: Float) {
    if this.m_step == 0 {
      return;
    }
    let since = now - this.m_since;
    let travel = this.sys.Travel();
    switch this.m_step {
      case 1:
        if since > 2.0 {
          CPLog("test", s"in the city: \(this.Fps())");
          this.Say("straight up to the palace");
          this.sys.Up(false, 0);
          this.Next(2, now);
        }
        break;
      case 2:
        if !travel.Busy() {
          CPLog("test", s"straight up took \(CPF(since, 1)) s");
          this.Next(3, now);
        }
        break;
      case 3:
        if since > 9.0 {
          this.Here("the Sky Port");
          this.Say("the airlock");
          this.sys.Gates().Cycle(CPGeo.V(-14997.5, 10466.49, 15416.0, 1.0), now);
          this.Next(30, now);
        }
        break;
      case 30:
        if since > 9.0 {
          CPLog("test", s"the airlock cycled: \(this.sys.Doors().Describe(CPGeo.V(-14997.5, 10466.49, 15416.0, 1.0)))");
          this.Next(4, now);
        }
        break;
      case 4:
        // the guide's places, one after another
        let list = this.Stops();
        if this.m_stop >= ArraySize(list) {
          this.Next(20, now);
          break;
        }
        let g = CPAreas.Guide(list[this.m_stop]);
        this.Say(g.name);
        this.sys.Ride(list[this.m_stop]);
        this.Next(5, now);
        break;
      case 5:
        if this.m_auto && !this.m_turned && !travel.Busy() && since > 12.0 {
          this.m_turned = true;
          this.TurnRound();
        }
        if !travel.Busy() && since > (this.m_auto ? 19.0 : 13.0) {
          let list2 = this.Stops();
          let was = CPAreas.Guide(list2[this.m_stop]);
          this.m_turned = false;
          this.Here(was.name);
          this.m_stop += 1;
          this.Next(4, now);
        }
        break;
      // the things to do: a drink, a spin, a night's sleep, NCART
      case 20:
        this.Say("a drink at the bar");
        this.m_money = this.sys.Money();
        this.sys.Shop().Show(2);
        this.Next(21, now);
        break;
      case 21:
        if since > 2.5 {
          this.sys.Shop().Key(EInputKey.IK_Down);
          this.sys.Shop().Key(EInputKey.IK_F);
          CPLog("test", s"a drink: \(this.m_money) E$ before, \(this.sys.Money()) after");
          this.Next(22, now);
        }
        break;
      case 22:
        if since > 3.0 {
          this.sys.Shop().Close();
          this.Say("the slot machine");
          this.m_money = this.sys.Money();
          this.sys.Slots().Show(0);
          this.sys.Slots().Key(EInputKey.IK_F);
          this.Next(23, now);
        }
        break;
      case 23:
        if since > 5.0 {
          CPLog("test", s"a spin: \(this.m_money) E$ before, \(this.sys.Money()) after");
          this.sys.Slots().Close();
          this.Say("a night's sleep");
          this.sys.Places().Try(10);
          this.Next(24, now);
        }
        break;
      case 24:
        if since > 8.0 {
          CPLog("test", s"slept: \(this.sys.Places().Resting() ? "NOT awake again" : "awake again"), rested \(StatusEffectSystem.ObjectHasStatusEffect(this.sys.Player(), t"HousingStatusEffect.Rested") ? "yes" : "NO")");
          this.Say("NCART: Arrivals Hall to the Sky Lounge");
          this.sys.Train(7, 8);
          this.Next(25, now);
        }
        break;
      case 25:
        if !this.sys.Moving() && since > 6.0 {
          CPLog("test", s"NCART took \(CPF(since, 1)) s: \(this.Fps())");
          this.Here("NCART's Sky Lounge");
          this.Next(26, now);
        }
        break;
      // a seat: the nearest bench, down and up again
      case 26:
        let bench = this.Bench();
        if bench < 0 {
          CPLog("test", "no bench near");
          this.Next(29, now);
          break;
        }
        let b = CPSpots.Get().places[bench];
        let turn = Deg2Rad(Cast<Float>(b.which) / 10.0);
        GameInstance.GetTeleportationFacility(this.sys.Game()).Teleport(this.sys.Player(), CPGeo.V(b.x - SinF(turn) * 0.9, b.y + CosF(turn) * 0.9, b.z + 0.03, 1.0), CPGeo.Facing(Cast<Float>(b.which) / 10.0));
        this.Say("a seat");
        this.m_stop = bench;
        this.Next(27, now);
        break;
      case 27:
        if since > 3.0 {
          let q = CPSpots.Get().places[this.m_stop];
          this.sys.Sit().Down(CPGeo.V(q.x, q.y, q.z, 1.0), Cast<Float>(q.which) / 10.0, false);
          this.Next(28, now);
        }
        break;
      case 28:
        if since > 7.0 {
          CPLog("test", s"on the bench: \(this.sys.Sit().Seated() ? "seated" : "NOT SEATED"), V at \(CPV(this.sys.Player().GetWorldPosition()))");
          this.Camera("on the bench");
          this.sys.Sit().Up();
          this.Next(29, now);
        }
        break;
      case 29:
        if since > 5.0 {
          CPLog("test", s"off the bench: \(this.sys.Sit().Busy() ? "STILL SITTING" : "up"), V at \(CPV(this.sys.Player().GetWorldPosition()))");
          this.sys.Sit().Abort("the self-test goes on");
          // a moving walkway: V is stood on the belt to the cinema and carried
          let belt = this.sys.Walkways().Start(2);
          GameInstance.GetTeleportationFacility(this.sys.Game()).Teleport(this.sys.Player(), CPGeo.V(belt.X, belt.Y, belt.Z, 1.0), CPGeo.Facing(belt.W));
          this.Say("a moving walkway: let it carry you");
          this.Next(31, now);
        }
        break;
      case 31:
        if since > 16.0 {
          CPLog("test", s"on the walkway: \(this.sys.Walkways().Riding() ? "carried" : "NOT CARRIED"), \(this.sys.Walkways().Ride()); V at \(CPV(this.sys.Player().GetWorldPosition())); \(this.Fps())");
          // a cinema seat
          let c = this.sys.CouchesData();
          let k = 0;
          while k < ArraySize(c.all) && c.all[k].kind != 5 { k += 1; }
          if k >= ArraySize(c.all) {
            CPLog("test", "no cinema seat");
            this.Next(6, now);
            break;
          }
          let way = Deg2Rad(c.all[k].yaw);
          GameInstance.GetTeleportationFacility(this.sys.Game()).Teleport(this.sys.Player(), CPGeo.V(c.all[k].x - SinF(way) * 0.9, c.all[k].y + CosF(way) * 0.9, c.all[k].z + 0.03, 1.0), CPGeo.Facing(c.all[k].yaw));
          this.Say("a seat in the cinema");
          this.Next(32, now);
        }
        break;
      case 32:
        if since > 3.0 {
          let at = this.sys.Player().GetWorldPosition();
          let seat = this.sys.CouchesData().Nearest(at, 2.0, this.sys.People());
          CPLog("test", s"the cinema: a seat \(seat.ok ? "at " + CPV(seat.at) : "NOT FOUND") from \(CPV(at))");
          if seat.ok { this.sys.Sit().Down(seat.at, seat.yaw, false); }
          this.Next(33, now);
        }
        break;
      case 33:
        if since > 7.0 {
          CPLog("test", s"in the cinema: \(this.sys.Sit().Seated() ? "seated" : "NOT SEATED"), V at \(CPV(this.sys.Player().GetWorldPosition()))");
          this.Camera("in the cinema");
          this.sys.Sit().Up();
          this.Next(34, now);
        }
        break;
      case 34:
        if since > 4.0 {
          this.sys.Sit().Abort("the self-test goes on");
          this.Next(6, now);
        }
        break;
      case 6:
        this.Say("down in the rocket: V changes the view, the mouse looks round");
        this.sys.Down(true);
        this.m_view = 0;
        this.Next(7, now);
        break;
      case 7:
        this.Views(since, 8.0, 10.0);     // (from outside while the palace is near)
        if !travel.Busy() {
          CPLog("test", s"the way down took \(CPF(since, 1)) s: \(this.Fps())");
          this.Camera("after the way down");
          this.Next(8, now);
        }
        break;
      case 8:
        if since > 6.0 {
          this.Here("NCX Spaceport");
          this.Say("up in the rocket");
          this.sys.Up(true, 1);
          this.m_view = 0;
          this.Next(9, now);
        }
        break;
      case 9:
        this.Views(since, 42.0, 48.0);
        if !travel.Busy() {
          CPLog("test", s"the way up took \(CPF(since, 1)) s: \(this.Fps())");
          this.Camera("after the way up");
          this.Next(10, now);
        }
        break;
      case 10:
        if since > 8.0 {
          this.Here("the Sky Port again");
          CPLog("test", "SELF-TEST done");
          this.m_step = 0;
          GameInstance.GetInkSystem().SetClipboardText(this.sys.LogText());
          if this.m_auto {
            this.sys.Screen().Note("SELF-TEST DONE. The game closes by itself now.", 20.0);
            this.Next(40, now);
            break;
          }
          this.sys.Screen().Note("SELF-TEST DONE. Look round as long as you like, then quit the game normally.", 20.0);
          this.sys.Wake();
        }
        break;
      case 40:
        if since > 8.0 {
          CPLog("test", "the game is asked to quit");
          this.m_step = 0;
          GameInstance.GetSystemRequestsHandler().ExitGame();
        }
        break;
    }
  }

  /// the nearest bench, on this level if there is one
  private final func Bench() -> Int32 {
    let all = CPSpots.Get();
    let at = this.sys.Player().GetWorldPosition();
    let best = -1;
    let least = 100000.0;
    let i = 0;
    while i < ArraySize(all.places) {
      let p = all.places[i];
      if p.kind == 23 {
        let d = CPGeo.Dist2D(p.x, p.y, at.X, at.Y) + AbsF(p.z - at.Z) * 10.0;
        if d < least {
          least = d;
          best = i;
        }
      }
      i += 1;
    }
    return best;
  }

  private final func Here(what: String) {
    let p = this.sys.Player();
    let at = p.GetWorldPosition();
    let t = GameInstance.GetTimeSystem(this.sys.Game()).GetGameTime();
    CPLog("test", s"\(what): V at \(CPV(at)), area \(this.sys.Area() >= 0 ? CPAreas.Name(this.sys.Area()) : "none"), floor \(this.sys.Travel().Floor(at) ? "yes" : "NO"), clock \(GameTime.Hours(t)):\(GameTime.Minutes(t)); \(this.Fps()); people: \(this.sys.People().Describe())");
    CPLog("test", s"\(what): \(this.sys.Doors().Describe(at))");
    this.sys.People().Look();
  }
}
