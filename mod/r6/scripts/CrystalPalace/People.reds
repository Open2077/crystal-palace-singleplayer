// Crystal Palace -- guests and staff. The station is far too big to fill at once, so the palace fills round you: the places nearest
// to you (Crowd.reds) get someone -- a guest at a bar with a drink, a couple talking, a croupier's audience, a bartender, a guard
// at the VIP rooms' doors -- and those you leave behind are sent home.
//
// Someone is two things of the game's: a person (Codeware's dynamic entities) and an invisible spot with the pose they hold there
// (the game's own workspots). As soon as both are in the world the person takes the pose.
module CrystalPalace

public class CPGuest extends IScriptable {
  public let spot: Int32;
  public let npc: EntityID;
  public let host: EntityID;
  public let since: Float;
  public let posed: Bool;
  public let tries: Int32;
  public let pose: CName;
  public let which: Int32;              // the pose's number
  public let posedAt: Float;
  public let seen: Bool;                // measured
  public let still: Bool;               // their own mind at rest
  public let backAt: Float;             // put back to their place, the pose to come
  public let poseBegan: Float;
  public let ends: Int32;               // how often the pose has ended by itself
}

public class CPPeople extends IScriptable {
  public let sys: wref<CPSystem>;
  private let m_guests: array<ref<CPGuest>>;
  private let m_taken: array<Bool>;
  private let m_cast: array<TweakDBID>;       // who there is, by role
  private let m_role: array<Int32>;
  private let m_lookAt: Float;
  private let m_logAt: Float;
  private let m_made: Int32;
  private let m_posed: Int32;
  private let m_lost: Int32;
  private let m_seed: Int32;
  private let m_measured: Int32;
  private let m_told: Int32;
  private let m_again: Int32;           // how often somebody had to be sat down again

  public final func Init(sys: ref<CPSystem>) {
    this.sys = sys;
    ArrayResize(this.m_taken, ArraySize(CPCrowd.Get().spots));
    this.m_seed = RandRange(0, 997);
    this.Cast();
  }

  private final func Role(role: Int32, id: TweakDBID) -> Int32 {
    if IsDefined(TweakDBInterface.GetCharacterRecord(id)) {
      ArrayPush(this.m_cast, id);
      ArrayPush(this.m_role, role);
      return 0;
    }
    CPLog("people", s"no such person in this game: \(TDBID.ToStringDEBUG(id))");
    return 1;
  }

  /// the roles: 0 guest, 1 bartender, 2 guard, 3 club goer, 4 staff, 5 waitress, 6 dancer, 7 medic, 8 engineer, 9 vendor
  private final func Cast() {
    let bad = 0;
    bad += this.Role(0, t"Character.CitizenRichFemale");
    bad += this.Role(0, t"Character.CitizenRichMale");
    bad += this.Role(0, t"Character.CitizenRichFemaleCasual");
    bad += this.Role(0, t"Character.CitizenRichMaleCasual");
    bad += this.Role(0, t"Character.CorpoManAfterWork");
    bad += this.Role(0, t"Character.CorpoWomanAfterWork");
    bad += this.Role(0, t"Character.q005_hotel_guest_female");
    bad += this.Role(0, t"Character.q005_hotel_guest_male");
    bad += this.Role(0, t"Character.CitizenRichFemale");
    bad += this.Role(0, t"Character.CitizenRichMale");
    bad += this.Role(1, t"Character.q005_hotel_bartender");
    bad += this.Role(1, t"Character.Bartender_NPC_Base");
    bad += this.Role(1, t"Character.Bartender_NPC_Base_Female");
    bad += this.Role(2, t"Character.q000_corpo_arasaka_security");
    bad += this.Role(2, t"Character.q000_corpo_arasaka_security_wa");
    bad += this.Role(2, t"Character.q000_corpo_arasaka_security_mb");
    bad += this.Role(3, t"Character.ep1_combat_zone_citizen_nightlife_ma");
    bad += this.Role(3, t"Character.ep1_combat_zone_citizen_nightlife_wa");
    bad += this.Role(3, t"Character.q005_afterlife_crowd_cyberpunk_female");
    bad += this.Role(3, t"Character.q005_afterlife_crowd_cyberpunk_male");
    bad += this.Role(3, t"Character.LightCrowd_japantown_wa");
    bad += this.Role(3, t"Character.LightCrowd_japantown_ma");
    bad += this.Role(4, t"Character.q000_corpo_arasaka_m_receptionist");
    bad += this.Role(4, t"Character.CorpoWomanArasaka");
    bad += this.Role(4, t"Character.CorpoManArasaka");
    bad += this.Role(5, t"Character.q005_hotel_waitress");
    bad += this.Role(5, t"Character.Waitress");
    bad += this.Role(6, t"Character.ServiceDancerFemale");
    bad += this.Role(9, t"Character.LightCrowd_littlechina_ma");
    bad += this.Role(9, t"Character.LightCrowd_kabuki_ma");
    CPLog("people", s"\(ArraySize(this.m_cast)) kinds of people, \(bad) unknown to this game; \(ArraySize(this.m_taken)) places");
  }

  /// one of the guests (Ways.reds: the self-test's walker)
  public final func Someone(n: Int32) -> TweakDBID = this.Pick(0, n)

  private final func Pick(role: Int32, spot: Int32) -> TweakDBID {
    let n = 0;
    let i = 0;
    while i < ArraySize(this.m_role) {
      if this.m_role[i] == role { n += 1; }
      i += 1;
    }
    let want = role;
    if n == 0 {
      want = 0;
      i = 0;
      while i < ArraySize(this.m_role) {
        if this.m_role[i] == 0 { n += 1; }
        i += 1;
      }
    }
    let k = n > 0 ? (spot * 7 + this.m_seed) % n : 0;
    i = 0;
    while i < ArraySize(this.m_role) {
      if this.m_role[i] == want {
        if k == 0 { return this.m_cast[i]; }
        k -= 1;
      }
      i += 1;
    }
    return t"Character.CitizenRichMale";
  }

  // ------------------------------------------------------------------ the poses: every spot carries them all, a person takes one
  public final static func PoseCount() -> Int32 = 31

  public final static func PosePath(i: Int32) -> ResRef {
    switch i {
      case 0: return r"base\\workspots\\bar\\bar_and_barstool\\generic__sit_barstool_bar__sit_around__01.workspot";
      case 1: return r"base\\workspots\\bar\\bar_and_barstool\\generic__sit_barstool_bar_lean_front_can__drink__01.workspot";
      case 2: return r"base\\workspots\\bar\\bar_and_barstool\\generic__sit_barstool_bar_lean_front_bottle__drink__01.workspot";
      case 3: return r"base\\workspots\\bar\\bar_and_barstool\\generic__sit_barstool__look__01.workspot";
      case 4: return r"base\\workspots\\common\\barstool\\generic__sit_barstool__sit_around__01.workspot";
      case 5: return r"base\\workspots\\common\\chair\\generic__sit_chair__sit_around__01.workspot";
      case 6: return r"base\\workspots\\common\\chair\\generic__sit_chair__sit_around__02.workspot";
      case 7: return r"base\\workspots\\common\\chair\\generic__sit_chair_lean_back__sit_around__01.workspot";
      case 8: return r"base\\workspots\\common\\couch\\generic__sit_couch__sit_around__01.workspot";
      case 9: return r"base\\workspots\\common\\couch\\generic__sit_couch_lean_back_champagne__drink__01.workspot";
      case 10: return r"base\\workspots\\common\\couch\\generic__sit_couch_lean_back_bottle__drink__01.workspot";
      case 11: return r"base\\workspots\\common\\bench\\generic__sit_bench_lean_back__sit_around__01.workspot";
      case 12: return r"base\\workspots\\common\\bench\\generic__sit_bench_lean_back__sit_around__02.workspot";
      case 13: return r"base\\workspots\\common\\ground\\generic__stand_ground__stand_around__01.workspot";
      case 14: return r"base\\workspots\\common\\ground\\generic__stand_ground__stand_around__04.workspot";
      case 15: return r"base\\workspots\\common\\ground\\generic__stand_ground__stand_around__07.workspot";
      case 16: return r"base\\workspots\\common\\ground\\generic__stand_ground_bottle__drink__01.workspot";
      case 17: return r"base\\workspots\\common\\ground\\generic__stand_ground_cup__drink__01.workspot";
      case 18: return r"base\\workspots\\common\\ground\\generic__stand_ground_photo__take__01.workspot";
      case 19: return r"base\\workspots\\bar\\bar\\generic__stand_bar__work__01.workspot";
      case 20: return r"base\\workspots\\bar\\bar\\generic__stand_bar_lean_front_rag__clean__01.workspot";
      case 21: return r"base\\workspots\\bar\\ground\\generic__stand_glass__clean__01.workspot";
      case 22: return r"base\\workspots\\common\\ground\\bodyguard__stand_ground__2h_back__01.workspot";
      case 23: return r"base\\workspots\\common\\ground\\bodyguard__stand_ground__2h_front__01.workspot";
      case 24: return r"base\\workspots\\common\\ground\\generic__stand_ground__dance__01.workspot";
      case 25: return r"base\\workspots\\nightclub\\ground\\generic__stand_ground__dance__02.workspot";
      case 26: return r"base\\workspots\\nightclub\\ground\\generic__stand_ground__sexy_dance__01.workspot";
      case 27: return r"base\\workspots\\office\\chair_table_keyboard\\generic__sit_chair_table_keyboard__work__01.workspot";
      case 28: return r"base\\workspots\\common\\ground\\generic__stand_ground_tablet__use__01.workspot";
      case 29: return r"base\\workspots\\archetype\\waitress\\ground\\waitress__stand_ground_tray__hold__01.workspot";
      case 30: return r"base\\workspots\\common\\bar_and_barstool\\big__sit_barstool_bar_lean_front_asian_takeout__eat__01.workspot";
    }
    return r"base\\workspots\\common\\ground\\generic__stand_ground__stand_around__01.workspot";
  }

  public final static func PoseName(i: Int32) -> CName = StringToName(s"cp_pose_\(i)")

  /// what someone does at a place of this kind
  private final static func PoseFor(kind: Int32, r: Int32) -> Int32 {
    switch kind {
      case 0: return r % 3;                                     // at a bar
      case 1: return 3 + r % 2;                                 // on a stool
      case 2: return 5 + r % 3;                                 // on a chair
      case 3: return 8 + r % 3;                                 // on a sofa
      case 4: return 11 + r % 2;                                // on a bench
      case 5: return 13 + r % 6;                                // standing
      case 6: return 19 + r % 3;                                // behind a bar
      case 7: return 22 + r % 2;                                // on guard
      case 8: return 24 + r % 3;                                // dancing
      case 9: return 27;                                        // at a desk
      case 10: return 28;                                       // with a tablet
      case 11: return 29;                                       // with a tray
      case 12: return r % 3 == 0 ? 0 : 30;                      // eating
    }
    return 13;
  }

  /// the game puts a spot together
  public final func OnSpot(e: ref<Entity>) {
    let i = 0;
    while i < CPPeople.PoseCount() {
      let w = new WorkspotResourceComponent();
      w.name = CPPeople.PoseName(i);
      w.id = CreateCRUID(7700200000ul + Cast<Uint64>(i));
      w.workspotResource *= CPPeople.PosePath(i);
      e.AddComponent(w);
      i += 1;
    }
  }

  // ------------------------------------------------------------------ round the player
  public final func Tick(at: Vector4, now: Float) {
    this.Pose(at, now);
    if now - this.m_lookAt < 0.45 {
      return;
    }
    this.m_lookAt = now;
    let most = CPConfig.People();
    let range = CPConfig.PeopleRange();
    let spots = CPCrowd.Get();
    let add = 0;
    while add < 3 && ArraySize(this.m_guests) < most {
      // the nearest free place on this level
      let best = -1;
      let bestD = range * range;
      let i = 0;
      let n = ArraySize(spots.spots);
      while i < n {
        if !this.m_taken[i] {
          let q = spots.spots[i];
          let dz = AbsF(q.z - at.Z);
          if dz < 7.0 {
            let d = (q.x - at.X) * (q.x - at.X) + (q.y - at.Y) * (q.y - at.Y) + dz * dz * 4.0;
            if d < bestD {
              bestD = d;
              best = i;
            }
          }
        }
        i += 1;
      }
      if best < 0 { break; }
      this.Bring(best, now);
      add += 1;
    }
    if now - this.m_logAt > 20.0 && ArraySize(this.m_guests) > 0 {
      this.m_logAt = now;
      CPLog("people", s"\(this.Describe()) round \(CPV(at))");
    }
  }

  private final func Bring(i: Int32, now: Float) {
    let q = CPCrowd.Get().spots[i];
    let g = new CPGuest();
    g.spot = i;
    g.since = now;
    g.which = CPPeople.PoseFor(q.kind, i * 5 + this.m_seed);
    g.pose = CPPeople.PoseName(g.which);
    let at = CPGeo.V(q.x, q.y, q.z + 0.02, 1.0);
    let turn = CPGeo.Turn(q.yaw, 0.0, 0.0);
    this.Ask(g, q);
    let host = new StaticEntitySpec();
    host.templatePath = CPStage.Host();
    host.position = at;
    host.orientation = turn;
    host.attached = true;
    host.tags = [n"CrystalPalace", n"CrystalPalace.Spot"];
    g.host = GameInstance.GetStaticEntitySystem().SpawnEntity(host);
    ArrayPush(this.m_guests, g);
    this.m_taken[i] = true;
    this.m_made += 1;
  }

  /// someone for this place; at a second and third try somebody else (not everyone in the game's lists can be brought)
  private final func Ask(g: ref<CPGuest>, q: CPSpot) {
    let who = new DynamicEntitySpec();
    who.recordID = this.Pick(g.tries < 3 ? q.cast : 4, g.spot + g.tries);
    who.appearanceName = n"random";
    who.position = CPGeo.V(q.x, q.y, q.z + 0.02, 1.0);
    who.orientation = CPGeo.Turn(q.yaw, 0.0, 0.0);
    who.persistState = false;
    who.persistSpawn = false;
    who.alwaysSpawned = false;
    who.spawnInView = true;
    who.active = true;
    who.tags = [n"CrystalPalace", n"CrystalPalace.Guest"];
    g.npc = GameInstance.GetDynamicEntitySystem().CreateEntity(who);
  }

  private final func SendHome(k: Int32) {
    let g = this.m_guests[k];
    GameInstance.GetDynamicEntitySystem().DeleteEntity(g.npc);
    GameInstance.GetStaticEntitySystem().DespawnEntity(g.host);
    this.m_taken[g.spot] = false;
    ArrayErase(this.m_guests, k);
  }

  private final func Pose(at: Vector4, now: Float) {
    let des = GameInstance.GetDynamicEntitySystem();
    let ses = GameInstance.GetStaticEntitySystem();
    let ws = GameInstance.GetWorkspotSystem(this.sys.Game());
    let spots = CPCrowd.Get();
    let far = CPConfig.PeopleRange() + 14.0;
    let k = ArraySize(this.m_guests) - 1;
    while k >= 0 {
      let g = this.m_guests[k];
      let q = spots.spots[g.spot];
      let d = CPGeo.Dist2D(q.x, q.y, at.X, at.Y);
      if d > far || AbsF(q.z - at.Z) > 9.0 {
        this.SendHome(k);
      } else {
        if !g.posed {
          let npc = des.GetEntity(g.npc) as GameObject;
          let host = ses.GetEntity(g.host) as GameObject;
          if IsDefined(npc) && IsDefined(host) && npc.IsAttached() && host.IsAttached() {
            g.posed = true;
            g.posedAt = now;
            g.poseBegan = now;
            this.m_posed += 1;
            this.Calm(npc);
            ws.PlayInDeviceSimple(host, npc, false, g.pose, n"", n"", 0.0, WorkspotSlidingBehaviour.PlayAtResourcePosition, null);
          } else {
            if now - g.since > 5.0 && !IsDefined(npc) && g.tries < 4 {
              des.DeleteEntity(g.npc);
              g.tries += 1;
              g.since = now;
              this.Ask(g, q);
            } else {
              if now - g.since > 12.0 {
                this.m_lost += 1;
                if this.m_lost < 12 {
                  CPLog("people", s"place \(g.spot): \(IsDefined(npc) ? "the person is there" : "NO PERSON") (role \(q.cast)), \(IsDefined(host) ? "the spot too" : "NO SPOT") after \(g.tries + 1) tries: given up");
                }
                g.posed = true;
                if !IsDefined(npc) { this.SendHome(k); this.m_taken[q.kind >= 0 ? g.spot : 0] = true; }
              }
            }
          }
        } else {
          if !g.seen && g.posedAt > 0.0 && now - g.posedAt > 3.0 {
            g.seen = true;
            this.Measure(g, q, des.GetEntity(g.npc) as NPCPuppet);
          }
          // somebody has got up (their own mind, or V in their way): back to their place, and their mind at rest
          if g.posedAt > 0.0 && now - g.posedAt > 2.5 {
            let one = des.GetEntity(g.npc) as NPCPuppet;
            let spot = ses.GetEntity(g.host) as GameObject;
            if IsDefined(one) && IsDefined(spot) && !ScriptedPuppet.IsDefeated(one) && one.IsAttached() {
              if !g.still {
                g.still = true;
                let mind = one.GetAIControllerComponent();
                if IsDefined(mind) { mind.Toggle(false); }
              }
              if !ws.IsActorInWorkspot(one) {
                // first back to the place itself, the pose at the next look but one: a pose taken on the way there is taken beside it
                if g.backAt <= 0.0 {
                  g.backAt = now;
                  this.m_again += 1;
                  this.Tell(g.which, now - g.poseBegan);
                  GameInstance.GetTeleportationFacility(this.sys.Game()).Teleport(one, CPGeo.V(q.x, q.y, q.z + 0.02, 1.0), CPGeo.Facing(q.yaw));
                } else {
                  if now - g.backAt > 0.4 {
                    g.backAt = 0.0;
                    g.posedAt = now;
                    g.poseBegan = now;
                    g.seen = false;
                    // (a pose that ends by itself is not taken a third time: a standing one instead)
                    g.ends += 1;
                    if g.ends == 2 && q.kind == 11 { g.which = 13 + g.spot % 3; g.pose = CPPeople.PoseName(g.which); }
                    ws.PlayInDeviceSimple(spot, one, false, g.pose, n"", n"", 0.0, WorkspotSlidingBehaviour.PlayAtResourcePosition, null);
                  }
                }
              } else {
                g.backAt = 0.0;
              }
            }
          }
        }
      }
      k -= 1;
    }
  }

  /// a pose has ended: which, after how long (the first dozens, for the log)
  private final func Tell(which: Int32, long: Float) {
    this.m_told += 1;
    if this.m_told <= 60 { CPLog("people", s"pose \(which) ended after \(CPF(long, 1)) s"); }
  }

  /// where somebody's hips are, in the frame of their place: do they sit on their seat?
  private final func Measure(g: ref<CPGuest>, q: CPSpot, npc: ref<NPCPuppet>) {
    if !IsDefined(npc) || this.m_measured > 140 {
      return;
    }
    let slots = npc.GetSlotComponent();
    let t: WorldTransform;
    if !IsDefined(slots) || !slots.GetSlotTransform(n"Hips", t) {
      return;
    }
    this.m_measured += 1;
    let h = WorldPosition.ToVector4(WorldTransform.GetWorldPosition(t));
    let a = CPGeo.Axes(q.yaw, 0.0, 0.0);
    let dx = h.X - q.x;
    let dy = h.Y - q.y;
    CPLog("hips", s"place \(g.spot) kind \(q.kind) pose \(g.which): right \(CPF(dx * a.r.X + dy * a.r.Y, 2)) forward \(CPF(dx * a.f.X + dy * a.f.Y, 2)) up \(CPF(h.Z - q.z, 2))");
  }

  /// has someone this place?
  public final func Near(at: Vector4, reach: Float) -> Bool {
    let spots = CPCrowd.Get();
    let i = 0;
    while i < ArraySize(this.m_guests) {
      let q = spots.spots[this.m_guests[i].spot];
      if AbsF(q.z - at.Z) < 1.5 && CPGeo.Dist2D(q.x, q.y, at.X, at.Y) < reach { return true; }
      i += 1;
    }
    return false;
  }

  /// friendly folk: whoever they are elsewhere, here they are guests and staff
  private final func Calm(npc: ref<GameObject>) {
    let a = npc.GetAttitudeAgent();
    if IsDefined(a) {
      a.SetAttitudeGroup(n"civilian");
      a.SetAttitudeTowards(this.sys.Player().GetAttitudeAgent(), EAIAttitude.AIA_Neutral);
    }
    let p = npc as ScriptedPuppet;
    if IsDefined(p) {
      p.SetReactionPresetID(t"ReactionPresets.NoReaction");
      p.QueueEvent(new ReevaluatePresetEvent());
    }
  }

  public final func Describe() -> String {
    let there = 0;
    let posed = 0;
    let ws = GameInstance.GetWorkspotSystem(this.sys.Game());
    let des = GameInstance.GetDynamicEntitySystem();
    let i = 0;
    while i < ArraySize(this.m_guests) {
      let npc = des.GetEntity(this.m_guests[i].npc) as GameObject;
      if IsDefined(npc) {
        there += 1;
        if ws.IsActorInWorkspot(npc) { posed += 1; }
      }
      i += 1;
    }
    return s"\(ArraySize(this.m_guests)) asked for, \(there) there, \(posed) in their pose (\(this.m_made) brought in so far, \(this.m_lost) lost, \(this.m_again) times back to their places)";
  }

  /// each one there against their place, for the self-test
  public final func Look() {
    let des = GameInstance.GetDynamicEntitySystem();
    let ws = GameInstance.GetWorkspotSystem(this.sys.Game());
    let i = 0;
    while i < ArraySize(this.m_guests) && i < 12 {
      let g = this.m_guests[i];
      let q = CPCrowd.Get().spots[g.spot];
      let npc = des.GetEntity(g.npc) as GameObject;
      if IsDefined(npc) {
        let p = npc.GetWorldPosition();
        CPLog("people", s"  place \(g.spot) kind \(q.kind): \(NameToString(npc.GetCurrentAppearanceName())) off it by \(CPF(p.X - q.x, 2)) \(CPF(p.Y - q.y, 2)) \(CPF(p.Z - q.z, 2)), yaw \(CPF(npc.GetWorldYaw())) for \(CPF(q.yaw)), \(NameToString(g.pose)) \(ws.IsActorInWorkspot(npc) ? "held" : "NOT HELD")");
      } else {
        CPLog("people", s"  place \(g.spot) kind \(q.kind): nobody yet");
      }
      i += 1;
    }
  }

  public final func Clear(why: String) {
    if ArraySize(this.m_guests) > 0 {
      CPLog("people", s"all sent home (\(why)): \(this.Describe())");
    }
    GameInstance.GetDynamicEntitySystem().DeleteTagged(n"CrystalPalace.Guest");
    GameInstance.GetStaticEntitySystem().DespawnTagged(n"CrystalPalace.Spot");
    let i = 0;
    while i < ArraySize(this.m_guests) {
      this.m_taken[this.m_guests[i].spot] = false;
      i += 1;
    }
    ArrayClear(this.m_guests);
  }
}
