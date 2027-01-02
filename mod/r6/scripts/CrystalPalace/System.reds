// Crystal Palace -- the mod's heart: one system of the game session. It watches where you are, keeps the sky, the names of the
// places, the people and the things to do, opens Orbital Air's menu, and hands you over to the journey (Travel.reds).
module CrystalPalace

public class CPTickCall extends DelayCallback {
  public let sys: wref<CPSystem>;
  public func Call() -> Void {
    if IsDefined(this.sys) { this.sys.Tick(); }
  }
}

public class CPFrameCall extends DelayCallback {
  public let sys: wref<CPSystem>;
  public let chain: Int32;
  public func Call() -> Void {
    if IsDefined(this.sys) { this.sys.Frame(this.chain); }
  }
}

/// the engine's own beat: an event to V in every frame, for as long as asked (the game's race clock and its projectiles run on it)
public class CPFrameEvent extends TickableEvent {
}

@addMethod(PlayerPuppet)
protected cb func OnCPFrameEvent(evt: ref<CPFrameEvent>) -> Bool {
  let sys = CPSystem.Get();
  if IsDefined(sys) { sys.Beat(evt.GetState()); }
}

public class CPSystem extends ScriptableSystem {
  // kept in the save: Night City's clock while you are aboard
  public persistent let m_skySaved: Int32;
  public persistent let m_skySince: Int32;
  private persistent let m_visits: Int32;
  private persistent let m_pot: Int32;          // NIGHT CITY JACKPOT's pool, over its seed; what it has not got a whole eddie of yet
  private persistent let m_potRest: Int32;
  private persistent let m_told: Bool;

  private let m_player: wref<PlayerPuppet>;
  private let m_screen: ref<CPScreen>;
  private let m_travel: ref<CPTravel>;
  private let m_sky: ref<CPSky>;
  private let m_menu: ref<CPMenu>;
  private let m_people: ref<CPPeople>;
  private let m_places: ref<CPPlaces>;
  private let m_shop: ref<CPShop>;
  private let m_slots: ref<CPSlots>;
  private let m_palm: ref<CPPalm>;
  private let m_doors: ref<CPDoors>;
  private let m_train: ref<CPTrain>;
  private let m_gates: ref<CPGates>;
  private let m_studio: ref<CPStudio>;
  private let m_traffic: ref<CPTraffic>;
  private let m_life: ref<CPLife>;
  private let m_brendan: ref<CPBrendan>;
  private let m_tables: ref<CPTables>;
  private let m_felt: ref<CPFelt>;
  private let m_boards: ref<CPBoards>;
  private let m_moss: ref<CPMoss>;
  private let m_cameras: ref<CPCameras>;
  private let m_vanta: ref<CPVanta>;
  private let m_clothes: ref<CPClothes>;
  private let m_music: ref<CPMusic>;
  private let m_pool: ref<CPPool>;
  private let m_holdem: ref<CPHoldem>;
  private let m_sit: ref<CPSit>;
  private let m_walkways: ref<CPWalkways>;
  private let m_air: ref<CPAir>;
  private let m_mount: ref<CPMount>;
  private let m_seats: ref<CPSeats>;
  private let m_couches: ref<CPCouches>;
  private let m_ready: Bool;
  private let m_aboard: Bool;
  private let m_aboardTime: Float;
  private let m_factSaid: Int32;       // what other mods were told last (Fact); -1 nothing yet
  private let m_fresh: Bool;          // just come up from the city
  private let m_area: Int32;
  private let m_areaSeen: array<Float>;
  private let m_frameOn: Bool;
  private let m_frameAt: Float;
  private let m_chain: Int32;
  private let m_beat: DelayID;        // the engine's beat to V: on, how many came; how many frames came by the clock's calls
  private let m_beatOn: Bool;
  private let m_beats: Int32;
  private let m_calls: Int32;
  private let m_steps: Int32;
  private let m_wokeAt: Float;
  private let m_counted: Bool;
  private let m_due: Float;           // the clock's call is due after so many seconds
  private let m_framesSeen: Int32;
  private let m_still: Int32;
  private let m_restarts: Int32;
  private let m_scan: Int32;          // the hand on the scanner: 0 no, 1 being scanned, 2 confirmed
  private let m_scanAt: Float;
  private let m_scanClass: Int32;
  private let m_pins: array<NewMappinID>;
  private let m_tickAt: Float;
  private let m_held: Bool;
  private let m_rooted: Bool;         // V stands still at one of the mod's windows, on a seat, in a bed
  private let m_safe: Vector4;        // the last floor under V aboard
  private let m_safeYaw: Float;
  private let m_lastZ: Float;
  private let m_rested: Bool;
  private let m_input: Bool;
  private let m_startedAt: Float;
  private let m_test: ref<CPSelfTest>;
  private let m_autoTested: Bool;
  private let m_plan: ref<CPPlan>;          // the station's data: read once a session, as each is first asked for
  private let m_spots: ref<CPSpots>;
  private let m_crowd: ref<CPCrowd>;
  private let m_rails: ref<CPRails>;
  private let m_log: array<String>;         // this session's lines of the log

  // ------------------------------------------------------------------ life
  public func OnAttach() -> Void {
    let cb = GameInstance.GetCallbackSystem();
    cb.RegisterCallback(n"Entity/Initialize", this, n"OnCabinAssemble").AddTarget(StaticEntityTarget.Tag(n"CrystalPalace.Cabin"));
    cb.RegisterCallback(n"Entity/Initialize", this, n"OnShipAssemble").AddTarget(StaticEntityTarget.Tag(n"CrystalPalace.Ship"));
    cb.RegisterCallback(n"Entity/Initialize", this, n"OnMountAssemble").AddTarget(StaticEntityTarget.Tag(n"CrystalPalace.MountShip"));
    cb.RegisterCallback(n"Entity/Initialize", this, n"OnCar0Assemble").AddTarget(StaticEntityTarget.Tag(n"CrystalPalace.Car0"));
    cb.RegisterCallback(n"Entity/Initialize", this, n"OnCar1Assemble").AddTarget(StaticEntityTarget.Tag(n"CrystalPalace.Car1"));
    cb.RegisterCallback(n"Entity/Initialize", this, n"OnTrafficAssemble").AddTarget(StaticEntityTarget.Tag(n"CrystalPalace.Traffic"));
    cb.RegisterCallback(n"Entity/Initialize", this, n"OnLeavesAssemble").AddTarget(StaticEntityTarget.Tag(n"CrystalPalace.Leaves"));
    cb.RegisterCallback(n"Entity/Initialize", this, n"OnTreeAssemble").AddTarget(StaticEntityTarget.Tag(n"CrystalPalace.Tree"));
    cb.RegisterCallback(n"Entity/Initialize", this, n"OnSnakeAssemble").AddTarget(StaticEntityTarget.Tag(n"CrystalPalace.Snake"));
    cb.RegisterCallback(n"Entity/Initialize", this, n"OnSeatAssemble").AddTarget(StaticEntityTarget.Tag(n"CrystalPalace.Seat"));
    cb.RegisterCallback(n"Entity/Initialize", this, n"OnSpotAssemble").AddTarget(StaticEntityTarget.Tag(n"CrystalPalace.Spot"));
    cb.RegisterCallback(n"Entity/Initialize", this, n"OnStudioAssemble").AddTarget(StaticEntityTarget.Tag(n"CrystalPalace.Studio"));
    cb.RegisterCallback(n"Entity/Initialize", this, n"OnStudioSolidAssemble").AddTarget(StaticEntityTarget.Tag(n"CrystalPalace.StudioSolid"));
    cb.RegisterCallback(n"Entity/Initialize", this, n"OnItemAssemble").AddTarget(StaticEntityTarget.Tag(n"CrystalPalace.Item"));
    cb.RegisterCallback(n"Entity/Initialize", this, n"OnBoardAssemble").AddTarget(StaticEntityTarget.Tag(n"CrystalPalace.Board"));
    cb.RegisterCallback(n"Entity/Initialize", this, n"OnMossAssemble").AddTarget(StaticEntityTarget.Tag(n"CrystalPalace.Moss"));
    cb.RegisterCallback(n"Entity/Initialize", this, n"OnEyeAssemble").AddTarget(StaticEntityTarget.Tag(n"CrystalPalace.Eye"));
    cb.RegisterCallback(n"Entity/Initialize", this, n"OnFeltAssemble").AddTarget(StaticEntityTarget.Tag(n"CrystalPalace.Felt"));
    cb.RegisterCallback(n"Session/BeforeEnd", this, n"OnSessionEnd");
    let doors = cb.RegisterCallback(n"Entity/AfterAttach", this, n"OnDoor");
    let kinds = CPDoors.Kinds();
    let i = 0;
    while i < ArraySize(kinds) {
      doors.AddTarget(EntityTarget.Template(kinds[i]));
      i += 1;
    }
    this.m_doors = new CPDoors();
    this.m_doors.sys = this;
    this.m_doors.Init();
  }

  private final func OnPlayerAttach(request: ref<PlayerAttachRequest>) -> Void {
    let player = GameInstance.GetPlayerSystem(this.GetGameInstance()).GetLocalPlayerMainGameObject() as PlayerPuppet;
    if !IsDefined(player) || GameInstance.GetSystemRequestsHandler().IsPreGame() {
      return;
    }
    this.m_player = player;
    if !this.m_ready {
      this.m_ready = true;
      CPLog("mod", s"a session begins; \(CPLogService.State())");
      this.m_factSaid = -1;
      this.m_startedAt = this.Now();
      this.m_screen = new CPScreen();
      this.m_sky = new CPSky();
      this.m_sky.game = this.GetGameInstance();
      this.m_travel = new CPTravel();
      this.m_travel.Init(this);
      this.m_mount = new CPMount();
      this.m_mount.Init(this);
      this.m_menu = new CPMenu();
      this.m_menu.sys = this;
      this.m_places = new CPPlaces();
      this.m_places.Init(this);
      this.m_train = new CPTrain();
      this.m_train.sys = this;
      this.m_life = new CPLife();
      this.m_life.sys = this;
      this.m_studio = new CPStudio();
      this.m_studio.sys = this;
      this.m_traffic = new CPTraffic();
      this.m_traffic.sys = this;
      this.m_gates = new CPGates();
      this.m_gates.sys = this;
      this.m_brendan = new CPBrendan();
      this.m_brendan.sys = this;
      this.m_tables = new CPTables();
      this.m_tables.sys = this;
      this.m_felt = new CPFelt();
      this.m_felt.Init(this);
      this.m_screen.Through(this.m_felt);
      this.m_boards = new CPBoards();
      this.m_boards.sys = this;
      this.m_moss = new CPMoss();
      this.m_moss.sys = this;
      this.m_cameras = new CPCameras();
      this.m_cameras.sys = this;
      this.m_vanta = new CPVanta();
      this.m_vanta.sys = this;
      this.m_clothes = new CPClothes();
      this.m_clothes.sys = this;
      this.m_music = new CPMusic();
      this.m_music.sys = this;
      this.m_pool = new CPPool();
      this.m_pool.sys = this;
      this.m_holdem = new CPHoldem();
      this.m_holdem.sys = this;
      this.m_sit = new CPSit();
      this.m_sit.sys = this;
      this.m_walkways = new CPWalkways();
      this.m_walkways.Init(this);
      this.m_air = new CPAir();
      this.m_air.sys = this;
      this.m_shop = new CPShop();
      this.m_shop.sys = this;
      this.m_slots = new CPSlots();
      this.m_slots.sys = this;
      this.m_palm = new CPPalm();
      this.m_palm.sys = this;
      this.m_people = new CPPeople();
      this.m_people.Init(this);
      this.m_area = -1;
      this.m_areaSeen = CPAreas.Seen();
      this.m_test = new CPSelfTest();
      this.m_test.sys = this;
      this.Input();
      this.Pins();
      this.Again(1.0);
      CPLog("mod", s"session: V at \(CPV(player.GetWorldPosition())); game \(GameInstance.GetSystemRequestsHandler().GetGameVersion()); visits so far \(this.m_visits); \(CPInstall.Check())");
    }
  }

  public func OnDetach() -> Void {
    this.m_ready = false;
  }

  private cb func OnSessionEnd(evt: ref<GameSessionEvent>) {
    if this.m_ready {
      this.CloseAll();
      this.m_air.Stop();
      this.m_music.Stop();
      this.m_travel.Abort("the session ends");
      this.m_mount.Clear();
      this.m_train.Abort("the session ends");
      this.m_people.Clear("the session ends");
      this.m_traffic.Clear("the session ends");
      this.m_life.Clear();
      this.m_studio.Clear();
      this.m_felt.Clear();
      this.m_boards.Clear();
      this.m_moss.Clear();
      this.m_walkways.Clear();
      CPLog("mod", "session over");
      this.m_ready = false;
    }
  }

  /// no save in the middle of a journey, or while V is held still at a window of the mod's: a save must never keep V held
  public func IsSavingLocked() -> Bool {
    return this.m_ready && (this.Moving() || this.m_held || this.m_rooted);
  }

  private cb func OnCabinAssemble(evt: ref<EntityLifecycleEvent>) {
    if this.m_ready { this.m_travel.Stage().OnCabin(evt.GetEntity()); }
  }

  private cb func OnShipAssemble(evt: ref<EntityLifecycleEvent>) {
    if this.m_ready { this.m_travel.Stage().OnShip(evt.GetEntity()); }
  }

  private cb func OnMountAssemble(evt: ref<EntityLifecycleEvent>) {
    if this.m_ready { this.m_mount.OnAssemble(evt.GetEntity()); }
  }

  private cb func OnCar0Assemble(evt: ref<EntityLifecycleEvent>) {
    if this.m_ready { this.m_train.OnCar(evt.GetEntity(), 0); }
  }

  private cb func OnCar1Assemble(evt: ref<EntityLifecycleEvent>) {
    if this.m_ready { this.m_train.OnCar(evt.GetEntity(), 1); }
  }

  private cb func OnTrafficAssemble(evt: ref<EntityLifecycleEvent>) {
    if this.m_ready { this.m_traffic.OnCar(evt.GetEntity()); }
  }

  private cb func OnLeavesAssemble(evt: ref<EntityLifecycleEvent>) {
    if this.m_ready { this.m_traffic.OnLeaves(evt.GetEntity()); }
  }

  private cb func OnTreeAssemble(evt: ref<EntityLifecycleEvent>) {
    if this.m_ready { this.m_life.OnTree(evt.GetEntity()); }
  }

  private cb func OnSnakeAssemble(evt: ref<EntityLifecycleEvent>) {
    if this.m_ready { this.m_life.OnSnake(evt.GetEntity()); }
  }

  private cb func OnSeatAssemble(evt: ref<EntityLifecycleEvent>) {
    if this.m_ready { this.m_sit.OnSeat(evt.GetEntity()); }
  }

  private cb func OnStudioAssemble(evt: ref<EntityLifecycleEvent>) {
    if this.m_ready { this.m_studio.OnStudio(evt.GetEntity()); }
  }

  private cb func OnStudioSolidAssemble(evt: ref<EntityLifecycleEvent>) {
    if this.m_ready { this.m_studio.OnSolid(evt.GetEntity()); }
  }

  private cb func OnItemAssemble(evt: ref<EntityLifecycleEvent>) {
    if this.m_ready { CPFelt.OnItem(evt.GetEntity()); }
  }

  private cb func OnBoardAssemble(evt: ref<EntityLifecycleEvent>) {
    if this.m_ready { this.m_boards.OnBoard(evt.GetEntity()); }
  }

  private cb func OnMossAssemble(evt: ref<EntityLifecycleEvent>) {
    if this.m_ready { this.m_moss.OnBed(evt.GetEntity()); }
  }

  private cb func OnEyeAssemble(evt: ref<EntityLifecycleEvent>) {
    if this.m_ready { this.m_cameras.OnEye(evt.GetEntity()); }
  }

  private cb func OnFeltAssemble(evt: ref<EntityLifecycleEvent>) {
    if this.m_ready { this.m_felt.OnFelt(evt.GetEntity()); }
  }

  private cb func OnDoor(evt: ref<EntityLifecycleEvent>) {
    if IsDefined(this.m_doors) { this.m_doors.Came(evt.GetEntity()); }
  }

  private cb func OnSpotAssemble(evt: ref<EntityLifecycleEvent>) {
    if this.m_ready { this.m_people.OnSpot(evt.GetEntity()); }
  }

  // ------------------------------------------------------------------ the station's data
  public final func Plan() -> ref<CPPlan> {
    if !IsDefined(this.m_plan) {
      this.m_plan = new CPPlan();
      this.m_plan.Fill();
    }
    return this.m_plan;
  }

  public final func SpotsData() -> ref<CPSpots> {
    if !IsDefined(this.m_spots) {
      this.m_spots = new CPSpots();
      this.m_spots.Fill();
    }
    return this.m_spots;
  }

  public final func CrowdData() -> ref<CPCrowd> {
    if !IsDefined(this.m_crowd) {
      this.m_crowd = new CPCrowd();
      this.m_crowd.Fill();
    }
    return this.m_crowd;
  }

  public final func RailsData() -> ref<CPRails> {
    if !IsDefined(this.m_rails) {
      this.m_rails = new CPRails();
      this.m_rails.Fill();
    }
    return this.m_rails;
  }

  public final func CouchesData() -> ref<CPCouches> {
    if !IsDefined(this.m_couches) {
      this.m_couches = new CPCouches();
      this.m_couches.Fill();
    }
    return this.m_couches;
  }

  public final func SeatsData() -> ref<CPSeats> {
    if !IsDefined(this.m_seats) {
      this.m_seats = new CPSeats();
      this.m_seats.Fill();
    }
    return this.m_seats;
  }

  // ------------------------------------------------------------------ this session's log
  public final func Keep(line: String) {
    ArrayPush(this.m_log, line);
    if ArraySize(this.m_log) > 1000 {
      let kept: array<String>;
      let i = 200;
      while i < ArraySize(this.m_log) {
        ArrayPush(kept, this.m_log[i]);
        i += 1;
      }
      this.m_log = kept;
    }
  }

  /// the log for the clipboard: this session's lines, and before them the last ones Codeware has kept from earlier sessions
  public final func LogText() -> String {
    let text = s"Crystal Palace \(CPVersion())\(CPConfig.TestBuild() ? " (test build)" : ""), Codeware \(Codeware.Version()), game \(GameInstance.GetSystemRequestsHandler().GetGameVersion())\r\n";
    let service = CPLogService.Get();
    if IsDefined(service) {
      let mine = ArraySize(this.m_log);
      if service.Count() > mine { text += "-- before this session --\r\n" + service.Text(mine + 150, mine); }
    } else {
      text += "-- Codeware's service of the log is missing --\r\n";
    }
    text += "-- this session --\r\n";
    let i = 0;
    while i < ArraySize(this.m_log) {
      text += this.m_log[i] + "\r\n";
      i += 1;
    }
    return text;
  }

  // ------------------------------------------------------------------ small things the parts ask for
  public final func Game() -> GameInstance = this.GetGameInstance()
  public final func Player() -> ref<PlayerPuppet> = this.m_player
  public final func Screen() -> ref<CPScreen> = this.m_screen
  public final func Travel() -> ref<CPTravel> = this.m_travel
  public final func Mount() -> ref<CPMount> = this.m_mount
  public final func People() -> ref<CPPeople> = this.m_people
  public final func Shop() -> ref<CPShop> = this.m_shop
  public final func Slots() -> ref<CPSlots> = this.m_slots
  public final func Doors() -> ref<CPDoors> = this.m_doors
  public final func Gates() -> ref<CPGates> = this.m_gates
  public final func Traffic() -> ref<CPTraffic> = this.m_traffic
  public final func Studio() -> ref<CPStudio> = this.m_studio
  public final func RidingOn() -> Int32 = this.m_train.Line()
  public final func Brendan() -> ref<CPBrendan> = this.m_brendan
  public final func Tables() -> ref<CPTables> = this.m_tables
  public final func Sit() -> ref<CPSit> = this.m_sit
  public final func Walkways() -> ref<CPWalkways> = this.m_walkways
  public final func Felt() -> ref<CPFelt> = this.m_felt
  public final func Palm() -> ref<CPPalm> = this.m_palm
  public final func Pool() -> ref<CPPool> = this.m_pool
  public final func Holdem() -> ref<CPHoldem> = this.m_holdem
  public final func Cameras() -> ref<CPCameras> = this.m_cameras
  public final func Vanta() -> ref<CPVanta> = this.m_vanta
  public final func Clothes() -> ref<CPClothes> = this.m_clothes
  public final func Music() -> ref<CPMusic> = this.m_music

  /// on the way: in the rocket, in the train, or under the black between two places
  public final func Moving() -> Bool {
    return this.m_travel.Busy() || this.m_train.Busy();
  }
  public final func Places() -> ref<CPPlaces> = this.m_places

  public final func Money() -> Int32 {
    return GameInstance.GetTransactionSystem(this.GetGameInstance()).GetItemQuantity(this.m_player, MarketSystem.Money());
  }

  public final func Pay(eddies: Int32) {
    GameInstance.GetTransactionSystem(this.GetGameInstance()).RemoveItem(this.m_player, MarketSystem.Money(), eddies);
  }

  /// NIGHT CITY JACKPOT: every stake on one of its machines puts 1.5 % into the pool; it begins at 25,000
  public final func Jackpot() -> Int32 = 25000 + this.m_pot
  public final func FeedJackpot(stake: Int32) {
    this.m_potRest += stake * 15;
    this.m_pot += this.m_potRest / 1000;
    this.m_potRest = this.m_potRest % 1000;
  }
  public final func TakeJackpot() -> Int32 {
    let all = this.Jackpot();
    this.m_pot = 0;
    return all;
  }

  /// hours that go by aboard (a night's sleep): Night City's clock gets them when you are back (Sky.reds: 8 s of its time a second)
  public final func HoursAboard(h: Float) {
    this.m_aboardTime += h * 450.0;
  }

  /// every window of the mod's shut, nothing half done
  public final func CloseAll() {
    this.m_scan = 0;
    this.m_sit.Abort("everything shut");
    this.m_menu.Close();
    this.m_shop.Close();
    this.m_brendan.Close();
    this.m_tables.Close();
    this.m_pool.Close();
    this.m_holdem.Close();
    this.m_clothes.Close();
    this.m_cameras.Stop();
    this.m_vanta.Close();
    this.m_slots.Close();
    this.m_places.Stop();
  }
  public final func Aboard() -> Bool = this.m_aboard
  public final func Area() -> Int32 = this.m_area
  public final func Visits() -> Int32 = this.m_visits

  /// Night City's time in seconds while V is aboard, where its clock stands still (Sky.reds: it gets these seconds when V is back)
  public final func CityTime() -> Int32 {
    if this.m_skySaved > 0 { return this.m_skySaved + Cast<Int32>(MaxF(0.0, this.m_aboardTime) * 8.0); }
    return GameTime.GetSeconds(GameInstance.GetTimeSystem(this.GetGameInstance()).GetGameTime());
  }

  /// the game's own seconds: they stand still while it is paused
  public final func Now() -> Float {
    return EngineTime.ToFloat(GameInstance.GetSimTime(this.GetGameInstance()));
  }

  public final static func IsAboard(p: Vector4) -> Bool {
    return p.Z > 13800.0 && p.Z < 16500.0 && CPGeo.Dist2D(p.X, p.Y, -15000.0, 10500.0) < 3500.0;
  }

  public final static func Get() -> ref<CPSystem> {
    return GameInstance.GetScriptableSystemsContainer(GetGameInstance()).Get(n"CrystalPalace.CPSystem") as CPSystem;
  }

  // ------------------------------------------------------------------ the beat: four times a second, and every frame while something moves
  private final func Again(seconds: Float) {
    let c = new CPTickCall();
    c.sys = this;
    GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(c, seconds, false);
  }

  /// the frames wanted: something moves. Two clocks drive them, each enough by itself: the engine's beat to V, and a call that is due
  /// in a millisecond. (The game's own "next frame" call must not be used for a chain: one asked for from within a call never comes)
  public final func Wake() {
    if this.m_frameOn {
      return;
    }
    this.m_frameOn = true;
    this.m_frameAt = this.Now();
    this.m_wokeAt = this.m_frameAt;
    this.m_beats = 0;
    this.m_calls = 0;
    this.m_steps = 0;
    this.m_framesSeen = 0;
    this.m_counted = false;
    if this.m_due <= 0.0 { this.m_due = 0.001; }
    this.Drive();
  }

  private final func Drive() {
    this.m_chain += 1;
    this.NextFrame();
    this.BeatOff();
    this.m_beat = GameInstance.GetDelaySystem(this.GetGameInstance()).TickOnEvent(this.m_player, new CPFrameEvent(), 600.0);
    this.m_beatOn = true;
  }

  private final func BeatOff() {
    if this.m_beatOn {
      this.m_beatOn = false;
      GameInstance.GetDelaySystem(this.GetGameInstance()).CancelTick(this.m_beat);
    }
  }

  private final func NextFrame() {
    let c = new CPFrameCall();
    c.sys = this;
    c.chain = this.m_chain;
    GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(c, this.m_due, false);
  }

  /// the engine's beat
  public final func Beat(state: gameTickableEventState) {
    if !this.m_frameOn || Equals(state, gameTickableEventState.Canceled) {
      return;
    }
    this.m_beats += 1;
    this.OneFrame();
  }

  /// the clock's call
  public final func Frame(chain: Int32) {
    if chain != this.m_chain || !this.m_frameOn {
      return;
    }
    this.m_calls += 1;
    this.OneFrame();
    if this.m_frameOn {
      this.NextFrame();
    }
  }

  /// four times a second: do the frames still come? If not, a frame's work is done from here, so that nothing ever stands still,
  /// and both clocks are started again, the calls a little later each time. A flight without frames is called off: V is let go
  private final func Watch(now: Float) {
    if !this.m_frameOn {
      this.m_still = 0;
      this.m_restarts = 0;
      this.BeatOff();
      return;
    }
    let came = this.m_beats + this.m_calls;
    if !this.m_counted && now - this.m_wokeAt > 1.0 {
      this.m_counted = true;
      CPLog("frames", s"\(CPF(now - this.m_wokeAt, 1)) s: \(this.m_steps) frames; \(this.m_beats) by the engine's beat, \(this.m_calls) by the clock's calls (due in \(CPF(this.m_due, 3)) s)");
    }
    if came != this.m_framesSeen {
      this.m_framesSeen = came;
      this.m_still = 0;
      return;
    }
    this.OneFrame();
    this.m_still += 1;
    if this.m_still < 4 || !this.m_frameOn {
      return;
    }
    this.m_still = 0;
    this.m_restarts += 1;
    this.m_due = MinF(this.m_due * 3.0, 0.03);
    CPLog("frames", s"none in a second (\(this.m_steps) so far; \(this.m_beats) beats, \(this.m_calls) calls): both clocks started again, calls due in \(CPF(this.m_due, 3)) s, \(this.m_restarts); \(this.State())");
    if this.m_restarts == 5 && (this.m_travel.Flying() || this.m_train.Busy()) {
      this.m_travel.Abort("no frames");
      this.m_train.Abort("no frames");
      this.m_screen.Still();
      return;
    }
    if this.m_restarts < 40 { this.Drive(); }
  }

  /// a frame's work (once a frame, whichever clock was first)
  private final func OneFrame() {
    if !this.m_ready || !IsDefined(this.m_player) {
      this.m_frameOn = false;
      return;
    }
    let now = this.Now();
    let dt = now - this.m_frameAt;
    if dt <= 0.0 {
      return;
    }
    this.m_frameAt = now;
    this.m_steps += 1;
    this.m_test.Frame(dt);
    if this.m_travel.Busy() {
      this.m_travel.Step(dt);
    }
    if this.m_train.Busy() {
      this.m_train.Step(dt);
    }
    if this.m_traffic.Busy() {
      this.m_traffic.Step(dt, this.m_player.GetWorldPosition());
      this.m_boards.Step(dt);
    }
    if this.m_life.Busy() {
      this.m_life.Step(dt);
    }
    if this.m_studio.Busy() {
      this.m_studio.Step(dt, now);
    }
    if this.m_walkways.Busy() {
      this.m_walkways.Step(dt);
    }
    this.m_pool.Step(dt);
    this.m_felt.Step(dt);
    this.m_slots.Step(MinF(dt, 0.1));
    this.m_palm.Step(MinF(dt, 0.1));
    this.m_vanta.Step(MinF(dt, 0.1));
    let moving = this.m_screen.Step(MinF(dt, 0.1));
    if !moving && !this.Moving() && !this.m_test.Running() && !this.m_slots.Busy() && !this.m_traffic.Busy() && !this.m_life.Busy() && !this.m_studio.Busy() && !this.m_felt.Busy() && !this.m_walkways.Busy() {
      this.m_frameOn = false;
    }
  }

  public final func Tick() {
    if !this.m_ready {
      return;
    }
    this.Again(0.25);
    if !IsDefined(this.m_player) || !this.m_player.IsAttached() {
      return;
    }
    let now = this.Now();
    let dt = ClampF(now - this.m_tickAt, 0.0, 1.0);
    this.m_tickAt = now;
    if dt <= 0.0 {
      return;
    }
    this.Watch(now);
    this.m_screen.Fit();
    if CPConfig.AutoTest() && !this.m_autoTested && now - this.m_startedAt > 12.0 && !this.InMenu() {
      this.m_autoTested = true;
      this.m_test.BeginAuto(now);
    }
    this.m_test.Tick(now);
    this.Scanning(now);
    this.m_tables.Tick(now);
    this.m_brendan.Tick(now);
    this.m_holdem.Tick(now);
    this.m_cameras.Tick(now);
    this.m_sit.Tick(now);
    let at = this.m_player.GetWorldPosition();
    let aboard = CPSystem.IsAboard(at);
    if NotEquals(aboard, this.m_aboard) && !this.Moving() {
      this.m_aboard = aboard;
      CPLog("mod", s"\(aboard ? "aboard the station" : "off the station") at \(CPV(at))");
      if aboard {
        this.m_sky.Hold(this, now, "aboard");
      } else {
        this.m_sky.Release(this, this.m_aboardTime, "off the station");
        this.m_aboardTime = 0.0;
        this.m_area = -1;
        this.m_people.Clear("off the station");
        this.m_traffic.Clear("off the station");
        this.m_life.Clear();
        this.m_studio.Clear();
        this.m_felt.Clear();
        this.m_boards.Clear();
        this.m_moss.Clear();
        this.m_walkways.Clear();
      }
    }
    this.Fact();
    if this.m_aboard {
      this.m_aboardTime += dt;
      this.m_sky.Check(this, now);
    }
    if this.m_aboard && !this.Moving() {
      this.Areas(at, now);
      this.m_people.Tick(at, now);
      this.m_doors.Tick(at, now);
      this.m_gates.Tick(at, now);
      this.m_traffic.Tick(at, now);
      this.m_life.Tick(at);
      this.m_studio.Tick(at, now);
      this.m_felt.Tick(at, now);
      this.m_boards.Tick(at, now);
      this.m_moss.Tick(at, now);
      this.m_walkways.Tick(at);
      this.Catch(at, dt);
    } else {
      this.m_lastZ = 0.0;
      this.m_safe.Z = 0.0;
    }
    this.m_mount.Tick(at, now);
    this.m_air.Tick(this.m_aboard && !this.Moving() ? this.m_area : -1, now);
    this.m_music.Tick(this.m_aboard && !this.Moving() ? this.m_area : -1, now);
    if !this.Moving() && this.m_scan == 0 && !this.m_sit.Busy() && !this.m_menu.Open() && !this.m_shop.Open() && !this.m_slots.Open() && !this.m_brendan.Open() && !this.m_tables.Open() && !this.m_pool.Open() && !this.m_holdem.Open() && !this.m_cameras.Open() && !this.m_vanta.Open() && !this.m_clothes.Open() {
      this.m_places.Tick(at, now);
    } else {
      // (who plays, reads or looks through a camera is not asked to)
      if !this.m_sit.Busy() { this.m_places.Off(); }
    }
    if !this.m_told && now - this.m_startedAt > 25.0 && !this.m_aboard && !this.m_player.IsInCombat() && this.m_screen.Ready() {
      this.m_told = true;
      this.m_screen.Note("ORBITAL AIR  -  flights to the Crystal Palace. Book at the desk in NCX Spaceport (see your map).", 10.0);
      this.Wake();
    }
  }

  /// Orbital Air on the map: the desk in the terminal, the transfer at the spaceport's gate
  private final func Pins() {
    let ms = GameInstance.GetMappinSystem(this.GetGameInstance());
    let i = 0;
    while i < 2 {
      let d: MappinData;
      d.mappinType = t"Mappins.DefaultStaticMappin";
      d.variant = gamedataMappinVariant.Zzz19_DelamainTaxiVariant;
      d.active = true;
      d.visibleThroughWalls = false;
      ArrayPush(this.m_pins, ms.RegisterMappin(d, i == 0 ? CPPlaces.Desk() : CPPlaces.Gate()));
      i += 1;
    }
    CPLog("mod", "Orbital Air is on the map: the desk and the gate of NCX Spaceport");
  }

  // ------------------------------------------------------------------ Orbital Air's desk: the hand on the scanner, then aboard
  public final func Scan(which: Int32) {
    this.m_scan = 1;
    this.m_scanAt = this.Now();
    this.m_scanClass = which;
    this.Root(true);
    this.m_screen.PromptOff();
    this.m_screen.Note("ORBITAL AIR  -  Hold your hand on the scanner ...", 3.4);
    GameObject.PlaySoundEvent(this.m_player, n"q303_sc_07_scan_scanner_ready_start");
    CPLog("mod", s"booked: \(CPMenu.Class(which)), \(CPConfig.Fare(which)) E$, \(this.Money()) left; the hand scan");
    this.Wake();
  }

  private final func Scanning(now: Float) {
    if this.m_scan == 0 {
      return;
    }
    if this.m_scan == 1 && now - this.m_scanAt > 3.0 {
      this.m_scan = 2;
      this.m_scanAt = now;
      GameObject.PlaySoundEvent(this.m_player, n"q303_sc_07_scan_scanner_ready_stop");
      GameObject.PlaySoundEvent(this.m_player, n"ui_hacking_access_granted");
      this.m_screen.Note(this.m_scanClass == 2 ? "IDENTITY CONFIRMED  -  Welcome aboard, V." : "IDENTITY CONFIRMED  -  Boarding now.", 2.4);
      this.Wake();
      return;
    }
    if this.m_scan == 2 && now - this.m_scanAt > 1.6 {
      this.m_scan = 0;
      this.Root(false);
      this.Up(true, this.m_scanClass);
    }
  }

  /// the name of the place you walk into (the same place again only after 45 s)
  private final func Areas(at: Vector4, now: Float) {
    let i = CPAreas.At(at);
    if i == this.m_area {
      return;
    }
    this.m_area = i;
    if i < 0 {
      return;
    }
    if this.m_areaSeen[i] > 0.0 && now - this.m_areaSeen[i] < 45.0 {
      this.m_areaSeen[i] = now;
      return;
    }
    this.m_areaSeen[i] = now;
    this.m_screen.Area(CPAreas.Name(i), CPAreas.Part(i), CPScreen.Level(CPAreas.Part(i), at.Z));
    CPLog("area", s"\(CPAreas.Name(i)) at \(CPV(at))");
    this.Wake();
  }

  // ------------------------------------------------------------------ the journey's asks
  /// the player held still and out of the game's hands for the journey, or let go
  public final func Hold(on: Bool) {
    if Equals(on, this.m_held) {
      return;
    }
    this.m_held = on;
    let effects = CPSystem.Restrictions();
    let i = 0;
    while i < ArraySize(effects) {
      if on {
        StatusEffectHelper.ApplyStatusEffect(this.m_player, effects[i]);
      } else {
        StatusEffectHelper.RemoveStatusEffect(this.m_player, effects[i]);
      }
      i += 1;
    }
    let god = GameInstance.GetGodModeSystem(this.GetGameInstance());
    if on {
      god.AddGodMode(this.m_player.GetEntityID(), gameGodModeType.Invulnerable, n"CrystalPalace");
    } else {
      god.RemoveGodMode(this.m_player.GetEntityID(), gameGodModeType.Invulnerable, n"CrystalPalace");
    }
    CPLog("mod", s"the player \(on ? "held for the journey" : "let go")");
    this.Wake();
  }

  public final static func Restrictions() -> array<TweakDBID> {
    return [t"GameplayRestriction.NoMovement", t"GameplayRestriction.NoJump", t"GameplayRestriction.NoWeapons", t"GameplayRestriction.NoScanning",
            t"GameplayRestriction.NoPhone", t"GameplayRestriction.NoRadialMenus", t"GameplayRestriction.BlockFastTravel", t"GameplayRestriction.NoWorldInteractions"];
  }

  /// V stands still (a menu is open, a seat taken), or may walk again
  public final func Root(on: Bool) {
    if Equals(on, this.m_rooted) {
      return;
    }
    this.m_rooted = on;
    let effects = CPSystem.Restrictions();
    let i = 0;
    while i < ArraySize(effects) {
      if on {
        StatusEffectHelper.ApplyStatusEffect(this.m_player, effects[i]);
      } else {
        StatusEffectHelper.RemoveStatusEffect(this.m_player, effects[i]);
      }
      i += 1;
    }
  }

  /// V's own body out of the picture (a view over a table looks past where V stands), or back in it
  public final func Unseen(on: Bool) {
    if !IsDefined(this.m_player) {
      return;
    }
    let parts = this.m_player.GetComponents();
    let n = 0;
    let i = 0;
    while i < ArraySize(parts) {
      let v = parts[i] as IVisualComponent;
      if IsDefined(v) {
        v.TemporaryHide(on);
        n += 1;
      }
      i += 1;
    }
    CPLog("mod", s"V \(on ? "out of the picture" : "in the picture again"): \(n) parts");
  }

  /// V in the air, by the game's own word: not on a floor, not in a lift
  private final func Falling() -> Bool {
    let bb = this.m_player.GetPlayerStateMachineBlackboard();
    if !IsDefined(bb) || bb.GetBool(GetAllBlackboardDefs().PlayerStateMachine.IsPlayerInsideElevator) {
      return false;
    }
    return bb.GetInt(GetAllBlackboardDefs().PlayerStateMachine.Fall) != 0;
  }

  /// nobody falls out of the palace: the last floor under V is remembered, and whoever falls is set down on it again. (Falls, not
  /// lifts: the palace's lifts are fast.)
  private final func Catch(at: Vector4, dt: Float) {
    let speed = this.m_lastZ != 0.0 && dt > 0.01 ? (at.Z - this.m_lastZ) / dt : 0.0;
    this.m_lastZ = at.Z;
    if speed > -3.0 {
      if this.m_travel.Floor(at) {
        this.m_safe = at;
        this.m_safeYaw = this.m_player.GetWorldYaw();
      }
      return;
    }
    if speed < -20.0 && this.m_safe.Z != 0.0 && this.m_safe.Z - at.Z > 20.0 && this.Falling() {
      CPLog("mod", s"V fell: at \(CPV(at)), \(CPF(-speed)) m/s; back to \(CPV(this.m_safe))");
      this.CloseAll();
      if this.m_travel.Begin(true, false, this.m_safe, this.m_safeYaw, "The Crystal Palace", "MIND YOUR STEP") {
        this.Wake();
      }
    }
  }

  /// the body at rest somewhere else while the view rides in the ship
  public final func Rest(on: Bool) {
    this.m_rested = on;
  }

  public final func SkyFor(up: Bool) {
    if up {
      if !this.m_aboard {
        this.m_aboardTime = 0.0;
        this.m_fresh = true;
      }
      this.m_aboard = true;
      this.m_sky.Hold(this, this.Now(), "the journey");
    } else {
      this.m_aboard = false;
      this.m_sky.Release(this, this.m_aboardTime, "the journey");
      this.m_aboardTime = 0.0;
      this.m_people.Clear("the way down");
      this.m_traffic.Clear("the way down");
      this.m_life.Clear();
      this.m_studio.Clear();
      this.m_felt.Clear();
      this.m_boards.Clear();
      this.m_moss.Clear();
      this.m_walkways.Clear();
    }
  }

  public final func Arrived(up: Bool) {
    this.m_area = -1;
    if up && this.m_fresh {
      this.m_fresh = false;
      this.m_visits += 1;
      if this.m_visits == 1 {
        this.m_screen.Note("The map boards show you round. The rocket at dock 1 takes you back to Night City.", 9.0);
      }
    }
  }

  /// for other mods: the game's fact `crystal_palace` is 1 while V belongs to the palace -- from Orbital Air's desk on, in the rocket, aboard, until
  /// they stand in Night City again -- and 0 otherwise. A mod that has a flight of its own from NCX asks it before it takes V along
  private final func Fact() {
    let here = this.m_aboard || this.m_travel.Busy() || this.m_menu.Open() || this.m_scan > 0 ? 1 : 0;
    if here == this.m_factSaid { return; }
    this.m_factSaid = here;
    GameInstance.GetQuestsSystem(this.GetGameInstance()).SetFact(n"crystal_palace", here);
    CPLog("mod", s"for other mods: the fact crystal_palace is \(here)");
  }

  /// up to the palace; the class says where you sit
  public final func Up(ride: Bool, which: Int32) {
    if this.m_aboard || this.Moving() {
      return;
    }
    this.m_travel.SeatFor(which);
    if this.m_travel.Begin(true, ride, CPTravel.Cabin(), 0.0, "The Crystal Palace", "SKY PORT  /  DOCK 1") {
      this.Wake();
    }
  }

  /// down to NCX Spaceport
  public final func Down(ride: Bool) {
    if !this.m_aboard || this.Moving() {
      return;
    }
    this.m_travel.SeatFor(1);
    if this.m_travel.Begin(false, ride, CPTravel.Terminal(), 90.0, "NCX Spaceport", "ORBITAL AIR") {
      this.Wake();
    }
  }

  /// into the docked rocket
  public final func ToDock() {
    if !this.m_aboard || this.Moving() {
      return;
    }
    if this.m_travel.Begin(true, false, CPTravel.Cabin(), 180.0, "Orbital Air", "SKY PORT  /  DOCK 1") {
      this.Wake();
    }
  }

  /// a short way on the ground: between NCX's gate and its terminal
  public final func Transfer(to: Vector4, yaw: Float, name: String) {
    if this.m_aboard || this.Moving() {
      return;
    }
    if this.m_travel.Begin(false, false, to, yaw, name, "ORBITAL AIR TRANSFER") {
      this.Wake();
    }
  }

  /// NCART: from the stop you are at to another one; along the line in the train, onto another line under a cut
  public final func Train(from: Int32, to: Int32) {
    if !this.m_aboard || this.Moving() {
      return;
    }
    if CPConfig.Trains() && this.m_train.Begin(from, to) {
      this.Wake();
      return;
    }
    GameObject.PlaySoundEvent(this.m_player, n"dev_elevator_01_doors_close");
    this.Hop(to);
  }

  /// onto a stop's platform
  public final func Hop(to: Int32) {
    let h = CPSpots.Get().halts[to];
    if this.m_travel.Begin(true, false, CPGeo.V(h.x, h.y, h.z, 1.0), h.yaw, h.name, s"NCART  /  \(h.line)") {
      this.Wake();
    }
  }

  /// a lift car to another part of the palace
  public final func Ride(area: Int32) {
    if !this.m_aboard || this.Moving() {
      return;
    }
    let g = CPAreas.Guide(area);
    if this.m_travel.Begin(true, false, CPGeo.V(g.x, g.y, g.z, 1.0), g.yaw, g.name, g.part) {
      this.Wake();
    }
  }

  // ------------------------------------------------------------------ keys
  private final func Input() {
    if this.m_input {
      return;
    }
    this.m_input = true;
    let cb = GameInstance.GetCallbackSystem();
    cb.RegisterCallback(n"Input/Key", this, n"OnKey");
    cb.RegisterCallback(n"Input/Axis", this, n"OnAxis")
      .AddTarget(InputTarget.Axis(EInputKey.IK_MouseX))
      .AddTarget(InputTarget.Axis(EInputKey.IK_MouseY))
      .AddTarget(InputTarget.Axis(EInputKey.IK_Pad_RightAxisX))
      .AddTarget(InputTarget.Axis(EInputKey.IK_Pad_RightAxisY));
  }

  private cb func OnAxis(evt: ref<AxisInputEvent>) {
    if !this.m_ready || !(this.m_travel.Flying() || this.m_train.Riding() || this.m_studio.Riding() || this.m_palm.On()) {
      return;
    }
    let v = evt.GetValue();
    if AbsF(v) < 0.02 {
      return;
    }
    switch evt.GetKey() {
      case EInputKey.IK_MouseX: this.Look(v, 0.0); break;
      case EInputKey.IK_MouseY: this.Look(0.0, v); break;
      case EInputKey.IK_Pad_RightAxisX: this.Look(v * 30.0, 0.0); break;
      case EInputKey.IK_Pad_RightAxisY: this.Look(0.0, v * 30.0); break;
    }
  }

  private final func Look(x: Float, y: Float) {
    if this.m_palm.On() {
      // (the hand on a table)
      if !this.InMenu() { this.m_palm.Move(x, y); }
      return;
    }
    if this.m_studio.Riding() {
      this.m_studio.Look(x, y);
      return;
    }
    if this.m_train.Riding() {
      this.m_train.Look(x, y);
    } else {
      this.m_travel.Look(x, y);
    }
  }

  /// one of the game's own menus (pause, map, inventory) is on the screen
  public final func InMenu() -> Bool {
    let bb = GameInstance.GetBlackboardSystem(this.GetGameInstance()).Get(GetAllBlackboardDefs().UI_System);
    return IsDefined(bb) && bb.GetBool(GetAllBlackboardDefs().UI_System.IsInMenu);
  }

  /// the test build's keys, and what stands in their way: F6 to the desk (aboard: the map board), F7 the log on the clipboard
  private final func TestKey(k: EInputKey) {
    if NotEquals(k, EInputKey.IK_F6) && NotEquals(k, EInputKey.IK_F7) {
      return;
    }
    CPLog("key", s"\(Equals(k, EInputKey.IK_F6) ? "F6" : "F7"): session \(this.m_ready), V \(IsDefined(this.m_player)), game menu \(this.InMenu()); \(this.State())");
    if Equals(k, EInputKey.IK_F7) {
      GameInstance.GetInkSystem().SetClipboardText(this.LogText());
      if this.m_ready {
        this.m_screen.Note("The mod's log is on the clipboard: paste it into the chat.", 5.0);
        this.Wake();
      }
    }
  }

  /// what the mod is busy with, in a few words
  public final func State() -> String {
    if !this.m_ready { return "no session"; }
    let w = "";
    if this.m_travel.Busy() { w += s" journey \(this.m_travel.State())"; }
    if this.m_train.Busy() { w += " train"; }
    if this.m_menu.Open() { w += " menu"; }
    if this.m_shop.Open() { w += " shop"; }
    if this.m_slots.Open() { w += " slots"; }
    if this.m_brendan.Open() { w += " Brendan"; }
    if this.m_tables.Open() { w += " table"; }
    if this.m_pool.Open() { w += " pool"; }
    if this.m_holdem.Open() { w += " poker"; }
    if this.m_cameras.Open() { w += " cameras"; }
    if this.m_vanta.Open() { w += " console"; }
    if this.m_clothes.Open() { w += " clothes"; }
    if this.m_places.Resting() { w += " resting"; }
    if this.m_sit.Busy() { w += " sitting"; }
    if this.m_studio.Riding() { w += " in the studio's lift"; }
    if this.m_scan > 0 { w += " scan"; }
    if this.m_held { w += " held"; }
    if this.m_rooted { w += " standing still"; }
    if this.m_test.Running() { w += " self-test"; }
    return s"\(this.m_aboard ? "aboard" : "in the city"), \(this.m_frameOn ? "frames on" : "at rest")\(Equals(w, "") ? ", free" : ":" + w)";
  }

  private cb func OnKey(evt: ref<KeyInputEvent>) {
    if CPConfig.TestBuild() && Equals(evt.GetAction(), EInputAction.IACT_Press) {
      this.TestKey(evt.GetKey());
    }
    // (typing to Brendan: every key is his, also while the game thinks of a menu)
    if this.m_ready && this.m_brendan.Typing() && Equals(evt.GetAction(), EInputAction.IACT_Press) {
      this.m_brendan.Key(evt.GetKey(), evt.IsShiftDown());
      return;
    }
    // (and writing on a console)
    if this.m_ready && this.m_vanta.Typing() && Equals(evt.GetAction(), EInputAction.IACT_Press) {
      if !this.m_vanta.Type(evt.GetKey(), evt.IsShiftDown()) { this.m_palm.Key(evt.GetKey()); }
      return;
    }
    if this.m_ready && this.m_train.Riding() { this.m_train.Hand(evt.GetKey(), Equals(evt.GetAction(), EInputAction.IACT_Press)); }
    if this.m_ready && this.m_palm.On() && Equals(evt.GetAction(), EInputAction.IACT_Release) { this.m_palm.Let(evt.GetKey()); }
    if !this.m_ready || NotEquals(evt.GetAction(), EInputAction.IACT_Press) {
      return;
    }
    if !IsDefined(this.m_player) || this.InMenu() {
      return;
    }
    let k = evt.GetKey();
    if this.m_train.Busy() {
      switch k {
        case EInputKey.IK_V:
        case EInputKey.IK_Pad_Y_TRIANGLE: this.m_train.NextView(); break;
        case EInputKey.IK_F:
        case EInputKey.IK_Pad_X_SQUARE: this.m_train.Skip(); break;
      }
      return;
    }
    if this.m_travel.Busy() {
      switch k {
        case EInputKey.IK_V:
        case EInputKey.IK_Pad_Y_TRIANGLE: this.m_travel.NextView(); break;
        case EInputKey.IK_F:
        case EInputKey.IK_Pad_X_SQUARE: this.m_travel.Skip(); break;
      }
      return;
    }
    if this.m_studio.Riding() {
      return;
    }
    if this.m_sit.Busy() {
      this.m_sit.Key(k);
      return;
    }
    if this.m_menu.Open() {
      this.m_menu.Key(k);
      return;
    }
    if this.m_shop.Open() {
      this.m_shop.Key(k);
      return;
    }
    if this.m_palm.On() {
      // the casino's tables and machines, pool, hold'em: V's hand plays them
      this.m_palm.Key(k);
      return;
    }
    if this.m_brendan.Open() {
      this.m_brendan.Key(k, evt.IsShiftDown());
      return;
    }
    if this.m_cameras.Open() {
      this.m_cameras.Key(k);
      return;
    }
    if this.m_clothes.Open() {
      this.m_clothes.Key(k);
      return;
    }
    if this.m_places.Resting() || this.m_scan > 0 {
      return;
    }
    if CPConfig.TestBuild() && Equals(k, EInputKey.IK_F6) {
      // (the test build only: to the desk without the drive)
      if this.m_aboard { this.m_menu.Show(1); } else { this.Transfer(CPTravel.Hall(), 270.0, "NCX Spaceport"); }
      return;
    }
    if Equals(k, EInputKey.IK_F) || Equals(k, EInputKey.IK_Pad_X_SQUARE) {
      if this.m_places.Within() {
        this.m_places.Use();
      } else {
        if this.m_aboard { this.m_doors.Asked(this.Now()); }
      }
    }
  }

  public final func OpenMenu(mode: Int32) {
    this.m_menu.Show(mode);
  }

  public final func Test() {
    this.m_test.Begin(this.Now());
  }
}

/// is the mod whole? its archives, the game's expansion
public abstract class CPInstall {
  public final static func Check() -> String {
    let d = GameInstance.GetResourceDepot();
    let names = ["ncwe_1cc0ba47edc34cdc90f43eb3bb254c31", "ncwe_c2a51e0d4b7e4f0e9a3c7c1a5e8d2f60", "ncwe_5b1c0f6e24a14c7d9e3b1d2f3a4b5c24",
                 "ncwe_7d2e5c1a28a04b8e9c315a3f0b2d6e28", "ncwe_29d5b2e16f4c4a9d8e323a7c0d1f2b29", "ncwe_30a7e5c241d94f6b8c3e7b2d9a1f0e30",
                 "ncwe_29c4a1d05e7a4b8e9d212f6b0c9e1a29"];
    let missing = "";
    let i = 0;
    while i < ArraySize(names) {
      if !d.ArchiveExists(names[i] + ".archive") { missing += " " + names[i]; }
      i += 1;
    }
    let cabin = d.ResourceExists(r"ncwe\\custom\\cp_shuttle_cabin_bd633c\\cp_shuttle_cabin_bd633c.mesh");
    let ship = d.ResourceExists(r"ep1\\vehicles\\special\\orbital_air_rocket\\entities\\meshes\\orbital_air_rocket_ext01_chassis.mesh");
    let parts = d.ResourceExists(CPShip.File(1));
    let desk = d.ResourceExists(r"crystal_palace\\ui\\vanta_room.inkatlas");
    let ways = d.ArchiveExists("crystal_palace_walk.archive");
    let host = d.ResourceExists(CPStage.Host());
    return s"world archives \(Equals(missing, "") ? "all there" : "MISSING:" + missing); the cabin's model \(cabin ? "there" : "MISSING"); Phantom Liberty's rocket \(ship ? "there" : "MISSING"); its lamps and engines \(parts ? "there" : "MISSING (archive crystal_palace_parts)"); the consoles' pictures \(desk ? "there" : "MISSING (archive crystal_palace_ui)"); the walking map \(ways ? "there" : "MISSING (archive crystal_palace_walk)"); host \(host ? "there" : "MISSING")";
  }
}
