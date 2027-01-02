// Crystal Palace -- things to do. The places are in Spots.reds; the nearest one within reach shows its prompt, F (X on a pad) does it.
module CrystalPalace

public class CPPlaces extends IScriptable {
  public let sys: wref<CPSystem>;
  private let m_near: array<Int32>;   // the places round you (their numbers in Spots.reds)
  private let m_scan: Int32;          // how far the look through all of them has come (some at every beat)
  private let m_next: array<Int32>;
  private let m_at: Int32;            // the place within reach; -1 none, -2 Orbital Air's desk, -3 the transfer at NCX's gate, -4 in the terminal,
                                      // -5 a seat of the opera's, -6 a sofa, an armchair, a cinema seat; -31 .. -35 a security console
  private let m_seat: CPSeat;
  private let m_restUntil: Float;     // a rest (bed, sauna) in progress until then
  private let m_rest: Int32;          // 0 none, 1 going to sleep, 2 asleep, 3 waking
  private let m_restKind: Int32;

  public final func Init(sys: ref<CPSystem>) {
    this.sys = sys;
    this.m_at = -1;
  }

  public final func Resting() -> Bool = this.m_rest > 0
  public final func Within() -> Bool = this.m_at != -1

  /// Orbital Air in NCX Spaceport: the desk (where it is on the multiplayer station's side of things too), the transfer between the
  /// spaceport's gate at the end of the bridge and the terminal
  public final static func Desk() -> Vector4 = CPGeo.V(-3564.84, 384.03, 32.12, 1.0)
  public final static func Gate() -> Vector4 = CPGeo.V(-2380.0, 365.0, 31.3, 1.0)

  /// what is said at a place
  private final static func Words(kind: Int32) -> String {
    switch kind {
      case 2: return "Order a drink";
      case 3: return "Ramen Bar: the menu";
      case 4: return "Steakhouse: the menu";
      case 5: return "Cafe: the menu";
      case 6: return "Sushi: the menu";
      case 7: return "Tacos: the menu";
      case 8: return "Noodles: the menu";
      case 9: return "Arms Market: what they sell";
      case 10: return "Sleep";
      case 11: return "Play the slot machine";
      case 12: return "Unwind for a while";
      case 13: return "Have yourself patched up";
      case 14: return "NCART: choose your stop";
      case 15: return "Orbital Air  -  the rocket to Night City";
      case 16: return "The palace's map";
      case 17: return "Cycle the airlock";
      case 18: return "Talk to Brendan";
      case 19: return "Play blackjack";
      case 20: return "Play roulette";
      case 21: return "Play baccarat";
      case 22: return "Play craps";
      case 23:
      case 24: return "Sit down";
    }
    return "";
  }

  public final func Off() {
    this.m_at = -1;
    this.sys.Screen().PromptOff();
  }

  public final func Tick(at: Vector4, now: Float) {
    if this.m_rest > 0 {
      this.Rest(now);
      return;
    }
    let best = -1;
    if this.sys.Aboard() {
      this.Scan(at);
      best = this.Nearest(at);
      if best == -1 && at.Z < 14990.0 && at.Z > 14940.0 && CPGeo.Dist2D(at.X, at.Y, -15003.8, 10640.0) < 80.0 {
        this.m_seat = this.sys.SeatsData().Nearest(at, 1.5);
        if this.m_seat.ok && !this.sys.People().Near(this.m_seat.at, 0.7) { best = -5; }
      }
      // the Sky Studio's pillar, its control post, its chairs
      let up = this.sys.Studio().Offer(at);
      if up > 0 { best = -10 - up; }
      // the poker tables, the pool tables
      if best == -1 || (best >= 0 && CPSpots.Get().places[best].kind >= 23) {
        if this.sys.Felt().Nearest(at, 5, 5, 2.9) >= 0 { best = -21; }
        if this.sys.Felt().Nearest(at, 6, 6, 2.4) >= 0 { best = -22; }
        // the cameras' screens, the DJ booth, the places for clothes
        let more = this.sys.Cameras().Offer(at);
        if more > 0 { best = -100 - more; }
        // the security consoles
        let desk = this.sys.Vanta().Offer(at);
        if desk > 0 { best = -30 - desk; }
      }
      // nothing else to do here: a seat, if there is one
      if best == -1 && !this.sys.Walkways().Riding() {
        this.m_seat = this.sys.CouchesData().Nearest(at, 1.5, this.sys.People());
        if this.m_seat.ok { best = -6; }
      }
    } else {
      let desk = CPPlaces.Desk();
      let gate = CPPlaces.Gate();
      let hall = CPTravel.Terminal();
      if CPGeo.Dist2D(at.X, at.Y, desk.X, desk.Y) < 2.6 && AbsF(at.Z - desk.Z) < 2.5 { best = -2; }
      if CPGeo.Dist2D(at.X, at.Y, gate.X, gate.Y) < 6.0 && AbsF(at.Z - gate.Z) < 3.0 { best = -3; }
      if CPGeo.Dist2D(at.X, at.Y, hall.X, hall.Y) < 2.4 && AbsF(at.Z - hall.Z) < 2.5 { best = -4; }
    }
    if best == this.m_at {
      return;
    }
    this.m_at = best;
    if best == -1 {
      this.sys.Screen().PromptOff();
      return;
    }
    if best == -5 || best == -6 {
      this.sys.Screen().Prompt("F", best == -5 ? "Take your seat" : "Sit down");
      return;
    }
    if best < -100 {
      this.sys.Screen().Prompt("F", this.sys.Cameras().Words(-100 - best));
      return;
    }
    if best < -30 {
      this.sys.Screen().Prompt("F", "Use the console  -  VANTA//OS");
      return;
    }
    if best < -20 {
      this.sys.Screen().Prompt("F", best == -21 ? "Take a seat: hold'em" : "Play pool");
      return;
    }
    if best < -10 {
      this.sys.Screen().Prompt("F", this.sys.Studio().Words(-10 - best));
      return;
    }
    if best < -1 {
      this.sys.Screen().Prompt("F", best == -2 ? "Orbital Air  -  flights to the Crystal Palace" : (best == -3 ? "Orbital Air transfer  -  into the terminal" : "Orbital Air transfer  -  back to the gate"));
      return;
    }
    let p = CPSpots.Get().places[best];
    this.sys.Screen().Prompt("F", CPPlaces.Words(p.kind));
  }

  /// a part of all the places at every beat: those within 16 m are kept
  private final func Scan(at: Vector4) {
    let all = CPSpots.Get();
    let n = ArraySize(all.places);
    let end = Min(n, this.m_scan + 640);
    let i = this.m_scan;
    while i < end {
      let p = all.places[i];
      if AbsF(p.x - at.X) < 16.0 && AbsF(p.y - at.Y) < 16.0 && AbsF(p.z - at.Z) < 4.0 { ArrayPush(this.m_next, i); }
      i += 1;
    }
    this.m_scan = end;
    if end >= n {
      this.m_scan = 0;
      this.m_near = this.m_next;
      ArrayClear(this.m_next);
    }
  }

  private final func Nearest(at: Vector4) -> Int32 {
    let all = CPSpots.Get();
    let best = -1;
    let least = 99.0;
    let i = 0;
    while i < ArraySize(this.m_near) {
      let p = all.places[this.m_near[i]];
      let dz = at.Z - p.z;
      if dz > -1.3 && dz < 1.6 {
        let d = CPGeo.Dist2D(at.X, at.Y, p.x, p.y);
        if d < p.reach {
          // NCART's platforms are wide: anything closer to hand goes first
          let rank = p.kind == 14 ? d + 20.0 : (p.kind >= 23 ? d + 10.0 : d);
          if rank < least && (p.kind < 23 || !this.sys.People().Near(CPGeo.V(p.x, p.y, p.z, 1.0), 0.6)) {
            least = rank;
            best = this.m_near[i];
          }
        }
      }
      i += 1;
    }
    return best;
  }

  public final func Use() {
    let i = this.m_at;
    if i == -1 || this.m_rest > 0 {
      return;
    }
    this.Off();
    if i < -100 {
      let what = -100 - i;
      if what == 1 {
        this.sys.Cameras().Show();
      } else {
        if what == 2 {
          this.sys.Music().Next();
        } else {
          let d = this.sys.Cameras().Data();
          this.sys.Clothes().Show(d.closets[what - 10]);
        }
      }
      return;
    }
    if i < -30 {
      this.sys.Vanta().Show(-31 - i);
      return;
    }
    if i == -21 {
      this.sys.Holdem().Show();
      return;
    }
    if i == -22 {
      this.sys.Pool().Show(true);
      return;
    }
    if i < -10 {
      this.sys.Studio().Use(-10 - i);
      return;
    }
    if i == -2 {
      this.sys.OpenMenu(0);
      return;
    }
    if i == -3 {
      this.sys.Transfer(CPTravel.Hall(), 270.0, "NCX Spaceport");
      return;
    }
    if i == -4 {
      this.sys.Transfer(CPPlaces.Gate(), 270.0, "NCX Spaceport, the gate");
      return;
    }
    if i == -5 || i == -6 {
      this.sys.Sit().Down(this.m_seat.at, this.m_seat.yaw, false);
      return;
    }
    let p = CPSpots.Get().places[i];
    CPLog("place", s"\(CPPlaces.Words(p.kind)) (kind \(p.kind), place \(i)) at \(CPV(this.sys.Player().GetWorldPosition()))");
    switch p.kind {
      case 10:
      case 12:
      case 13: this.Lie(p.kind); break;
      case 11: this.sys.Slots().Show(p.which % 4, CPGeo.V(p.x, p.y, p.z, 1.0), Cast<Float>(p.which / 4) / 10.0); break;
      case 14: this.sys.Shop().Trains(p.which); break;
      case 15: this.sys.OpenMenu(2); break;
      case 16: this.sys.OpenMenu(1); break;
      case 17: this.sys.Gates().Cycle(CPGeo.V(p.x, p.y, p.z, 1.0), this.sys.Now()); break;
      case 18: this.sys.Brendan().Show(); break;
      case 19:
      case 20:
      case 21:
      case 22: this.sys.Tables().Show(p.kind); break;
      case 23:
      case 24: this.sys.Sit().Down(CPGeo.V(p.x, p.y, p.z, 1.0), Cast<Float>(p.which) / 10.0, p.kind == 24); break;
      default: this.sys.Shop().Show(p.kind); break;
    }
  }

  /// (the self-test)
  public final func Try(kind: Int32) {
    if this.m_rest == 0 { this.Lie(kind); }
  }

  // ------------------------------------------------------------------ a rest: black, the hours go by, awake again
  private final func Lie(kind: Int32) {
    if this.sys.Player().IsInCombat() {
      this.sys.Screen().Note("Not now.", 3.0);
      this.sys.Wake();
      return;
    }
    this.m_restKind = kind;
    this.m_rest = 1;
    this.m_restUntil = this.sys.Now() + 1.6;
    this.sys.Root(true);
    this.sys.Screen().Veil(0, 1.0, 1.4);
    this.sys.Wake();
  }

  private final func Rest(now: Float) {
    if now < this.m_restUntil {
      return;
    }
    let v = this.sys.Player();
    let k = this.m_restKind;
    if this.m_rest == 1 {
      this.m_rest = 2;
      this.m_restUntil = now + 2.6;
      this.sys.Screen().Note(k == 10 ? "Eight hours later" : (k == 12 ? "An hour in the warm" : "The palace's medbay"), 3.4);
      GameInstance.GetStatPoolsSystem(this.sys.Game()).RequestSettingStatPoolMaxValue(Cast<StatsObjectID>(v.GetEntityID()), gamedataStatPoolType.Health, v);
      if k == 10 {
        this.sys.HoursAboard(8.0);
        StatusEffectHelper.ApplyStatusEffect(v, t"HousingStatusEffect.Rested");
      }
      if k == 12 {
        this.sys.HoursAboard(1.0);
        StatusEffectHelper.ApplyStatusEffect(v, t"HousingStatusEffect.Refreshed");
      }
      this.sys.Wake();
      return;
    }
    if this.m_rest == 2 {
      this.m_rest = 3;
      this.m_restUntil = now + 1.0;
      this.sys.Screen().Veil(0, 0.0, 1.4);
      this.sys.Wake();
      return;
    }
    this.m_rest = 0;
    this.sys.Root(false);
    CPLog("place", s"rested (kind \(k))");
  }

  /// the session ends, or the journey begins: nothing half done
  public final func Stop() {
    if this.m_rest > 0 {
      this.m_rest = 0;
      this.sys.Screen().Veil(0, 0.0, 0.2);
      this.sys.Root(false);
    }
    this.Off();
  }
}
