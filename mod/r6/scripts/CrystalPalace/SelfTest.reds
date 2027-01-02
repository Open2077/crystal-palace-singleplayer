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
  private let m_walker: EntityID;     // somebody who tries the walking map
  private let m_goal: Vector4;
  private let m_parts: array<Int32>;  // the steps its parts begin with, those still to come
  private let m_game: Int32;          // the kind of table it is at
  private let m_look: Int32;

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
    // the Sky Port, the tour, a drink, a slot machine, a night's sleep, NCART, seats and a walkway, a console, the Sky Studio, blackjack, the other
    // tables, pool, somebody who walks, the rocket down and up
    this.m_parts = this.m_auto && CPConfig.ShortTest() ? [3, 57, 44, 60, 68, 67, 69, 66, 6] : [3, 4, 20, 57, 65, 66, 26, 67, 69, 44, 60, 68, 37, 6];
    this.Next(1, now);
    this.sys.Wake();
  }

  /// the next of its parts
  private final func Part(now: Float) {
    if ArraySize(this.m_parts) == 0 {
      this.Next(10, now);
      return;
    }
    let step = this.m_parts[0];
    ArrayErase(this.m_parts, 0);
    this.Next(step, now);
  }

  private final func Stood(at: Vector4, yaw: Float) {
    GameInstance.GetTeleportationFacility(this.sys.Game()).Teleport(this.sys.Player(), at, CPGeo.Facing(yaw));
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
          if this.sys.Aboard() { this.Stood(CPTravel.Cabin(), 0.0); } else { this.sys.Up(false, 0); }
          this.Next(2, now);
        }
        break;
      case 2:
        if !travel.Busy() {
          CPLog("test", s"straight up took \(CPF(since, 1)) s\(this.sys.Aboard() && since < 1.0 ? " (the save was made aboard)" : "")");
          this.Part(now);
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
          this.Part(now);
        }
        break;
      case 4:
        // the guide's places, one after another
        let list = this.Stops();
        if this.m_stop >= ArraySize(list) {
          this.Part(now);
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
          this.Part(now);
        }
        break;
      // a slot machine of the palace's own
      case 57:
        let one = this.Machine();
        if one < 0 {
          CPLog("test", "no slot machine");
          this.Part(now);
          break;
        }
        let stool = CPSpots.Get().places[one];
        this.m_stop = one;
        this.Stood(CPGeo.V(stool.x, stool.y, stool.z + 0.05, 1.0), Cast<Float>(stool.which / 4) / 10.0 + 180.0);
        this.Say("a slot machine");
        this.Next(58, now);
        break;
      case 58:
        if since > 5.0 {
          let m = CPSpots.Get().places[this.m_stop];
          this.m_money = this.sys.Money();
          this.sys.Slots().Show(m.which % 4, CPGeo.V(m.x, m.y, m.z, 1.0), Cast<Float>(m.which / 4) / 10.0);
          this.m_look = 0;
          this.Next(59, now);
        }
        break;
      case 59:
        // (the drums are put together in the first seconds; then the plate SPIN, by the pointer; what every symbol pays; the bank from the side)
        if since > 4.0 && this.m_look == 0 {
          this.m_look = 1;
          CPLog("test", s"at the slot machine: \(this.sys.Palm().Tell()); the plate SPIN: \(this.sys.Palm().TryPlate(4) ? "pressed by the pointer" : "NOT PRESSED")");
        }
        if since > 9.5 && this.m_look == 1 {
          this.m_look = 2;
          this.sys.Felt().NextView();
        }
        if since > 14.5 {
          CPLog("test", s"a spin: \(this.m_money) E$ before, \(this.sys.Money()) after; \(this.Fps())");
          this.sys.Slots().Close();
          this.Part(now);
        }
        break;
      case 65:
        if since > 1.5 {
          this.Say("a night's sleep");
          this.sys.Places().Try(10);
          this.Next(24, now);
        }
        break;
      case 24:
        if since > 8.0 {
          CPLog("test", s"slept: \(this.sys.Places().Resting() ? "NOT awake again" : "awake again"), rested \(StatusEffectSystem.ObjectHasStatusEffect(this.sys.Player(), t"HousingStatusEffect.Rested") ? "yes" : "NO")");
          this.Part(now);
        }
        break;
      case 66:
        if since > 1.5 {
          this.Say("NCART: Arrivals Hall to the Sky Lounge");
          this.sys.Train(7, 8);
          this.Next(25, now);
        }
        break;
      case 25:
        if !this.sys.Moving() && since > 6.0 {
          CPLog("test", s"NCART took \(CPF(since, 1)) s: \(this.Fps())");
          this.Here("NCART's Sky Lounge");
          this.Part(now);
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
            this.Part(now);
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
          this.Part(now);
        }
        break;
      case 67:
        if since > 1.5 {
          // a security console: its desktop, one program after the other
          let d = CPVanta.Desks();
          let way = Deg2Rad(d[15]);
          GameInstance.GetTeleportationFacility(this.sys.Game()).Teleport(this.sys.Player(), CPGeo.V(d[12] - SinF(way), d[13] + CosF(way), d[14] + 0.03, 1.0), CPGeo.Facing(d[15] + 180.0));
          this.Say("a security console");
          this.m_stop = -1;
          this.Next(35, now);
        }
        break;
      case 35:
        if since > 4.0 && this.m_stop < 0 {
          this.m_stop = 0;
          CPLog("test", s"before the console: \(this.sys.Vanta().Offer(this.sys.Player().GetWorldPosition()) == 4 ? "it is offered" : "NOT OFFERED"), V at \(CPV(this.sys.Player().GetWorldPosition()))");
          this.sys.Vanta().Show(3);
        }
        if since > 13.0 {
          CPLog("test", s"the console: \(this.sys.Vanta().Tell())");
          this.Next(36, now);
        }
        break;
      case 36:
        if since > 1.8 {
          if this.m_stop > 0 { CPLog("test", s"the console: \(this.sys.Vanta().Tell()); \(this.Fps())"); }
          if this.m_stop > 9 {
            this.sys.Vanta().Close();
            this.Part(now);
            break;
          }
          this.sys.Vanta().Launch(this.m_stop);
          this.m_stop += 1;
          this.Next(36, now);
        }
        break;
      // the Sky Studio: down into its pit with V in it, and up again
      case 69:
        if since > 1.5 {
          this.Stood(CPGeo.V(-14998.0, 10520.0, 15416.06, 1.0), 105.0);
          this.Say("the Sky Studio, down and up");
          this.Next(70, now);
        }
        break;
      case 70:
        if since > 6.5 {
          CPLog("test", s"in the Sky Studio: its control post is \(this.sys.Studio().Offer(this.sys.Player().GetWorldPosition()) == 2 ? "offered" : "NOT OFFERED")");
          this.sys.Studio().Use(2);
          this.m_look = 0;
          this.Next(71, now);
        }
        break;
      case 71:
      case 72:
        if since > 4.5 && this.m_look == 0 {
          this.m_look = 1;
          this.Camera("in the Sky Studio on its way");
        }
        if since > 12.0 {
          CPLog("test", s"the Sky Studio: V \(this.m_step == 71 ? "down" : "up") with it at \(CPV(this.sys.Player().GetWorldPosition())), \(this.sys.Studio().Riding() ? "STILL RIDING" : "the ride over"); \(this.Fps())");
          if this.m_step == 71 {
            this.sys.Studio().Use(2);
            this.m_look = 0;
            this.Next(72, now);
          } else {
            this.Part(now);
          }
        }
        break;
      // a hand of blackjack and a stroke at pool, by the pointer alone: it goes where the picture shows the box and the plates
      case 44:
        if since > 1.5 {
          this.AtTable(0, 1);
          this.Say("blackjack, by hand");
          this.Next(45, now);
        }
        break;
      case 45:
        if since > 5.0 {
          this.m_money = this.sys.Money();
          this.sys.Tables().Show(19);
          this.Next(46, now);
        }
        break;
      case 46:
        if since > 5.0 {
          if !this.sys.Tables().Open() {
            CPLog("test", "blackjack: NOT SEATED");
            this.Next(49, now);
            break;
          }
          CPLog("test", s"at the blackjack table: \(this.sys.Palm().Tell())");
          let first = this.sys.Palm().TryBox(0);
          let second = this.sys.Palm().TryBox(0);
          CPLog("test", s"two chips on the box: \(first && second ? "laid by the pointer" : "NOT LAID")");
          this.Next(47, now);
        }
        break;
      case 47:
        if since > 2.5 {
          CPLog("test", s"the plate DEAL: \(this.sys.Palm().TryPlate(7) ? "pressed by the pointer" : "NOT PRESSED")");
          this.m_look = 0;
          this.Next(48, now);
        }
        break;
      case 48:
        // the cards lie: the table from its other sides, and back
        if since > 8.0 + 4.6 * Cast<Float>(this.m_look) && this.m_look < 4 {
          if this.m_look == 0 { CPLog("test", s"the cards lie: \(this.sys.Palm().Tell())"); }
          this.m_look += 1;
          this.sys.Felt().NextView();
        }
        if since > 24.5 {
          let no = this.sys.Palm().TryPlate(6);           // (no insurance, if the dealer asks)
          let stand = this.sys.Palm().TryPlate(2);
          CPLog("test", s"the plate \(no ? "NO" : "STAND"): \(no || stand ? "pressed by the pointer" : "not there (the hand was over)")");
          this.Next(49, now);
        }
        break;
      case 49:
        if since > 7.0 {
          this.sys.Tables().Close();
          CPLog("test", s"got up: \(this.m_money) E$ before, \(this.sys.Money()) after; \(this.Fps())");
          this.Part(now);
        }
        break;
      // roulette, baccarat, craps, hold'em: seated, a chip on the first box that takes one, the plate that starts it
      case 60:
        this.m_game = 2;
        this.Next(61, now);
        break;
      case 61:
        if since > 1.5 {
          this.AtTable(this.m_game, this.m_game);
          this.Say(this.Table());
          this.Next(62, now);
        }
        break;
      case 62:
        if since > 5.0 {
          this.m_money = this.sys.Money();
          if this.m_game == 5 { this.sys.Holdem().Show(); } else { this.sys.Tables().Show(18 + this.m_game); }
          this.m_look = 0;
          this.Next(63, now);
        }
        break;
      case 63:
        if since > 4.5 && this.m_look == 0 {
          this.m_look = 1;
          if !this.sys.Tables().Open() && !this.sys.Holdem().Open() {
            CPLog("test", s"\(this.Table()): NOT SEATED");
            this.Next(64, now);
            break;
          }
          let lies = this.sys.Palm().Tell();
          let on = this.m_game == 5 ? "-" : this.sys.Palm().TryBoxes();
          CPLog("test", s"at the table of \(this.Table()): \(lies)\(this.m_game == 5 ? "" : (Equals(on, "") ? "; a chip: NOT LAID" : "; a chip laid by the pointer on " + on))");
        }
        if since > 7.5 && this.m_look == 1 {
          this.m_look = 2;
          CPLog("test", s"\(this.Table()), the plate \(this.m_game == 5 ? "CALL" : "that starts it"): \(this.sys.Palm().TryPlate(this.m_game == 5 ? 2 : 7) ? "pressed by the pointer" : (this.m_game == 5 ? "not there (not V's turn)" : "NOT PRESSED"))");
        }
        if since > 18.0 { this.Next(64, now); }
        break;
      case 64:
        if this.sys.Tables().Open() { this.sys.Tables().Close(); }
        if this.sys.Holdem().Open() { this.sys.Holdem().Close(); }
        CPLog("test", s"\(this.Table()): \(this.m_money) E$ before, \(this.sys.Money()) after; \(this.Fps())");
        this.m_game += 1;
        if this.m_game > 5 { this.Part(now); } else { this.Next(61, now); }
        break;
      case 68:
        if since > 1.5 {
          this.AtTable(6, 6);
          this.Say("pool: the break");
          this.Next(50, now);
        }
        break;
      case 50:
        if since > 5.0 {
          this.sys.Pool().Show(true);
          this.Next(51, now);
        }
        break;
      case 51:
        if since > 5.0 {
          if !this.sys.Pool().Open() {
            CPLog("test", "pool: NOT SEATED");
          } else {
            CPLog("test", s"at the pool table: \(this.sys.Palm().Tell())");
            CPLog("test", s"the cue drawn back and let go: \(this.sys.Palm().TryStroke() ? "by the pointer" : "NOT DRAWN")");
          }
          this.Next(52, now);
        }
        break;
      case 52:
        if since > 11.0 {
          this.sys.Pool().Close();
          this.Part(now);
        }
        break;
      case 37:
        if since > 1.5 {
          // the walking map: somebody walks through the East casino
          let hall = CPAreas.Guide(13);
          GameInstance.GetTeleportationFacility(this.sys.Game()).Teleport(this.sys.Player(), CPGeo.V(hall.x, hall.y, hall.z, 1.0), CPGeo.Facing(hall.yaw));
          this.Say("somebody walks by the walking map");
          this.Next(38, now);
        }
        break;
      case 38:
        if since > 6.0 {
          let hall = CPAreas.Guide(13);
          let at = CPGeo.V(hall.x, hall.y, hall.z, 1.0);
          let far = CPAreas.Guide(1);
          this.m_goal = CPWays.On(at, hall.yaw, 15.0);
          CPLog("test", s"the walking map: \(CPWays.Here(at) ? "here" : "NOT HERE"); ahead \(CPF(CPWays.Way(at, this.m_goal), 1)) m (15 are right); to the arrivals hall \(CPF(CPWays.Way(at, CPGeo.V(far.x, far.y, far.z, 1.0)), 1)) m");
          this.m_walker = CPWays.Bring(this.sys.People().Someone(3), CPWays.On(at, hall.yaw, 3.0), hall.yaw);
          this.Next(39, now);
        }
        break;
      case 39:
        if since > 5.0 {
          this.m_from = CPWays.At(this.m_walker);
          CPLog("test", s"somebody at \(CPV(this.m_from)): \(CPWays.Send(this.m_walker, this.m_goal) ? "sent to " + CPV(this.m_goal) : "NOT THERE")");
          this.Next(41, now);
        }
        break;
      case 41:
        if since > 14.0 {
          let now_ = CPWays.At(this.m_walker);
          let went = CPGeo.Dist2D(this.m_from.X, this.m_from.Y, now_.X, now_.Y);
          CPLog("test", s"somebody walked \(CPF(went, 1)) m and is \(CPF(CPGeo.Dist2D(this.m_goal.X, this.m_goal.Y, now_.X, now_.Y), 1)) m from there: \(went > 8.0 ? "the walking map works" : "THEY DID NOT WALK"); \(this.Fps())");
          CPWays.Dismiss(this.m_walker);
          this.Part(now);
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
          // the ship on its mount, as the city sees it
          let foot = CPShip.MountFoot();
          CPLog("test", s"on the mount: \(this.sys.Mount().Describe())");
          this.sys.Cameras().Look("the ship on the mount", CPGeo.V(foot.X + 62.0, foot.Y - 118.0, foot.Z + 34.0, 1.0), CPGeo.V(foot.X, foot.Y, foot.Z + 29.0, 1.0), 42.0);
          this.Next(53, now);
        }
        break;
      case 53:
        if since > 13.0 {
          CPLog("test", s"seen from the city's side: \(this.sys.Mount().Describe()); \(this.Fps())");
          this.sys.Cameras().LookDone();
          this.Next(54, now);
        }
        break;
      case 54:
        if since > 2.0 {
          this.Say("up in the rocket");
          this.sys.Up(true, 1);
          this.m_view = 0;
          this.Next(9, now);
        }
        break;
      case 9:
        this.Views(since, 8.0, 10.0);     // (the lift-off from beside the ship)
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

  private final func Table() -> String {
    switch this.m_game {
      case 2: return "roulette";
      case 3: return "baccarat";
      case 4: return "craps";
    }
    return "hold'em";
  }

  /// the slot machine nearest to where V stands
  private final func Machine() -> Int32 {
    let all = CPSpots.Get();
    let at = this.sys.Player().GetWorldPosition();
    let best = -1;
    let least = 1000000.0;
    let i = 0;
    while i < ArraySize(all.places) {
      let p = all.places[i];
      if p.kind == 11 {
        let d = CPGeo.Dist2D(p.x, p.y, at.X, at.Y) + AbsF(p.z - at.Z) * 3.0;
        if d < least {
          least = d;
          best = i;
        }
      }
      i += 1;
    }
    return best;
  }

  /// V beside the nearest table of these kinds (Felts.reds), wherever it stands
  private final func AtTable(lo: Int32, hi: Int32) {
    let all = this.sys.Felt().Tables().tables;
    let at = this.sys.Player().GetWorldPosition();
    let best = -1;
    let least = 1000000.0;
    let i = 0;
    while i < ArraySize(all) {
      let d = CPGeo.Dist2D(all[i].x, all[i].y, at.X, at.Y) + AbsF(all[i].z - at.Z) * 3.0;
      if all[i].kind >= lo && all[i].kind <= hi && d < least {
        least = d;
        best = i;
      }
      i += 1;
    }
    if best < 0 {
      CPLog("test", "table NOT FOUND");
      return;
    }
    let p = this.sys.Felt().BySeat(best);
    GameInstance.GetTeleportationFacility(this.sys.Game()).Teleport(this.sys.Player(), CPGeo.V(p.X, p.Y, p.Z, 1.0), CPGeo.Facing(p.W));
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
    CPLog("test", s"\(what): V at \(CPV(at)), area \(this.sys.Area() >= 0 ? CPAreas.Name(this.sys.Area()) : "none"), floor \(this.sys.Travel().Floor(at) ? "yes" : "NO"), clock \(GameTime.Hours(t)):\(GameTime.Minutes(t)); walking map \(CPWays.Here(at) ? "yes" : "NO"); \(this.Fps()); people: \(this.sys.People().Describe())");
    CPLog("test", s"\(what): \(this.sys.Doors().Describe(at))");
    this.sys.People().Look();
  }
}
