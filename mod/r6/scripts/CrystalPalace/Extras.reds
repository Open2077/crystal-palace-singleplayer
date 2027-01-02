// Crystal Palace -- the monitoring office's cameras (you look through any of the palace's nineteen, as on the multiplayer palace), the
// clothing stores, changing rooms and wardrobes (what they sell is worn at once; the outfits are those of your own wardrobe), and the
// DJ booth, which changes the music of the Sky Port.
module CrystalPalace

public class CPCameras extends IScriptable {
  public let sys: wref<CPSystem>;
  private let m_data: ref<CPExtras>;
  private let m_open: Bool;
  private let m_at: Int32;
  private let m_phase: Int32;           // 0 off, 1 going dark, 2 there: the lens comes, 3 watching, 4 going dark to go back, 5 back
  private let m_until: Float;
  private let m_home: Vector4;
  private let m_homeYaw: Float;
  private let m_host: EntityID;
  private let m_eye: ref<CameraComponent>;
  private let m_leave: Bool;
  private let m_desk: Bool;             // asked for at a security console: C goes back to its desktop (Vanta.reds)

  public final func Open() -> Bool = this.m_phase > 0

  public final func Data() -> ref<CPExtras> {
    if !IsDefined(this.m_data) {
      this.m_data = new CPExtras();
      this.m_data.Fill();
    }
    return this.m_data;
  }

  /// 1 the wall of screens, 2 the DJ booth, 10 + n a place for clothes; 0 nothing here
  public final func Offer(at: Vector4) -> Int32 {
    let i = 0;
    while i < 2 {
      let w = CPExtras.Wall(i);
      if AbsF(at.Z - w.Z) < 2.0 && CPGeo.Dist2D(at.X, at.Y, w.X, w.Y) < 1.9 { return 1; }
      i += 1;
    }
    let b = CPExtras.Booth();
    if AbsF(at.Z - b.Z) < 1.5 && CPGeo.Dist2D(at.X, at.Y, b.X, b.Y) < 1.8 { return 2; }
    let d = this.Data();
    i = 0;
    while i < ArraySize(d.closets) {
      let c = d.closets[i];
      if AbsF(at.Z - c.at.Z) < 1.6 && CPGeo.Dist2D(at.X, at.Y, c.at.X, c.at.Y) < 1.7 { return 10 + i; }
      i += 1;
    }
    return 0;
  }

  public final func Words(what: Int32) -> String {
    if what == 1 { return "The security cameras"; }
    if what == 2 { return "DJ booth: change the music"; }
    let c = this.Data().closets[what - 10];
    return c.kind == 0 ? s"\(c.name): clothes" : s"\(c.name): your outfits";
  }

  /// the n-th camera for somebody at a console
  public final func Watch(n: Int32) {
    this.m_at = n;
    this.Show();
    this.m_desk = true;
  }

  public final func At() -> Int32 = this.m_at

  /// (the self-test) a look from one place at another; V stays where they are
  public final func Look(name: String, at: Vector4, to: Vector4, fov: Float) {
    let d = this.Data();
    let c: CPLens;
    c.id = "TEST";
    c.name = name;
    c.at = at;
    c.yaw = CPGeo.Atan2(at.X - to.X, to.Y - at.Y);
    c.pitch = CPGeo.Atan2(to.Z - at.Z, CPGeo.Dist2D(at.X, at.Y, to.X, to.Y));
    c.fov = fov;
    c.stand = this.sys.Player().GetWorldPosition();
    c.facing = this.sys.Player().GetWorldYaw();
    ArrayPush(d.lenses, c);
    this.m_at = ArraySize(d.lenses) - 1;
    this.Show();
  }

  /// ... and back, the place forgotten
  public final func LookDone() {
    this.Stop();
    let d = this.Data();
    if ArraySize(d.lenses) > 19 { ArrayErase(d.lenses, ArraySize(d.lenses) - 1); }
    this.m_at = 0;
  }

  public final func Show() {
    let v = this.sys.Player();
    this.m_desk = false;
    this.Data();
    this.m_home = v.GetWorldPosition();
    this.m_homeYaw = v.GetWorldYaw();
    this.m_leave = false;
    this.sys.Root(true);
    this.Dark(1);
    CPLog("cameras", s"at the screens: \(this.m_data.lenses[this.m_at].id) first");
  }

  private final func Dark(phase: Int32) {
    this.m_phase = phase;
    this.m_until = this.sys.Now() + 0.45;
    this.sys.Screen().Veil(0, 1.0, 0.35);
    this.sys.Wake();
  }

  private final func Move(at: Vector4, yaw: Float) {
    GameInstance.GetTeleportationFacility(this.sys.Game()).Teleport(this.sys.Player(), at, CPGeo.Facing(yaw));
  }

  private final func Lens() {
    let c = this.m_data.lenses[this.m_at];
    this.NoLens();
    let spec = new StaticEntitySpec();
    spec.templatePath = CPStage.Host();
    spec.position = c.at;
    spec.orientation = CPGeo.Turn(0.0, 0.0, 0.0);
    spec.attached = true;
    spec.tags = [n"CrystalPalace", n"CrystalPalace.Eye"];
    this.m_host = GameInstance.GetStaticEntitySystem().SpawnEntity(spec);
  }

  private final func NoLens() {
    this.m_eye = null;
    GameInstance.GetStaticEntitySystem().DespawnTagged(n"CrystalPalace.Eye");
  }

  public final func OnEye(e: ref<Entity>) {
    if !IsDefined(this.m_data) {
      return;
    }
    let c = this.m_data.lenses[this.m_at];
    let eye = new CameraComponent();
    eye.name = n"cp_eye";
    eye.id = CreateCRUID(7700100998ul);
    eye.SetLocalOrientation(CPGeo.Turn(c.yaw, c.pitch, 0.0));
    e.AddComponent(eye);
    this.m_eye = eye;
  }

  /// four times a second
  public final func Tick(now: Float) {
    if this.m_phase == 0 || now < this.m_until {
      return;
    }
    let c = this.m_data.lenses[this.m_at];
    switch this.m_phase {
      case 1:
        // V's body goes to the camera's own spot: the palace is there round it
        if IsDefined(this.m_eye) { this.m_eye.Deactivate(0.0, false); }
        this.Move(c.stand, c.facing);
        this.Lens();
        this.m_phase = 2;
        this.m_until = now + 1.5;
        break;
      case 2:
        if IsDefined(this.m_eye) {
          this.m_eye.SetFOV(c.fov);
          this.m_eye.Activate(0.0, false);
        } else {
          CPLog("cameras", s"\(c.id): no lens; seen from beside it");
        }
        this.m_phase = 3;
        this.sys.Screen().Veil(0, 0.0, 0.4);
        this.Draw();
        this.sys.Wake();
        break;
      case 4:
        if IsDefined(this.m_eye) { this.m_eye.Deactivate(0.0, false); }
        this.Move(this.m_home, this.m_homeYaw);
        this.m_phase = 5;
        this.m_until = now + 1.2;
        break;
      case 5:
        this.NoLens();
        this.m_phase = 0;
        this.sys.Root(false);
        this.sys.Screen().Veil(0, 0.0, 0.5);
        this.sys.Wake();
        if this.m_desk {
          this.m_desk = false;
          this.sys.Vanta().Again();
        }
        break;
    }
  }

  private final func Draw() {
    let c = this.m_data.lenses[this.m_at];
    let none: array<String>;
    this.sys.Screen().Side(s"\(c.id)   LIVE", c.name, none, none, none, -1, s"A / D  the camera before, the next      C  back to \(this.m_desk ? "the console" : "the office")");
  }

  public final func Key(k: EInputKey) {
    if this.m_phase != 3 {
      return;
    }
    let n = ArraySize(this.m_data.lenses);
    switch k {
      case EInputKey.IK_D:
      case EInputKey.IK_Right:
      case EInputKey.IK_F:
      case EInputKey.IK_MouseWheelDown:
      case EInputKey.IK_Pad_DigitRight: this.m_at = (this.m_at + 1) % n; break;
      case EInputKey.IK_A:
      case EInputKey.IK_Left:
      case EInputKey.IK_MouseWheelUp:
      case EInputKey.IK_Pad_DigitLeft: this.m_at = (this.m_at + n - 1) % n; break;
      case EInputKey.IK_C:
      case EInputKey.IK_Backspace:
      case EInputKey.IK_Pad_B_CIRCLE:
        this.sys.Screen().MenuOff();
        this.Dark(4);
        return;
      default: return;
    }
    this.sys.Screen().MenuOff();
    this.Dark(1);
  }

  /// everything shut: V back where the screens are
  public final func Stop() {
    if this.m_phase == 0 {
      return;
    }
    if IsDefined(this.m_eye) { this.m_eye.Deactivate(0.0, false); }
    if this.m_phase < 5 { this.Move(this.m_home, this.m_homeYaw); }
    this.NoLens();
    this.m_phase = 0;
    this.sys.Screen().MenuOff();
    this.sys.Screen().Veil(0, 0.0, 0.3);
    this.sys.Root(false);
    this.sys.Wake();
  }
}

public class CPClothes extends IScriptable {
  public let sys: wref<CPSystem>;
  private let m_open: Bool;
  private let m_at: Int32;
  private let m_closet: CPCloset;
  private let m_outfits: Bool;          // the page of V's own outfits
  private let m_goods: array<CPGood>;
  private let m_sets: array<gameWardrobeClothingSetIndex>;
  private let m_word: String;

  public final func Open() -> Bool = this.m_open

  private final func Good(price: Int32, id: TweakDBID) {
    if IsDefined(TweakDBInterface.GetItemRecord(id)) && ArraySize(this.m_goods) < 8 {
      let g: CPGood;
      g.price = price;
      g.id = id;
      g.count = 1;
      ArrayPush(this.m_goods, g);
    }
  }

  /// what the two houses sell (what this game does not have is left out)
  private final func Fill(second: Bool) {
    ArrayClear(this.m_goods);
    if second {
      this.Good(2400, t"Items.FormalJacket_02_rich_01");
      this.Good(1900, t"Items.FormalJacket_01_basic_01");
      this.Good(1600, t"Items.Dress_01_basic_01");
      this.Good(1700, t"Items.Dress_01_rich_01");
      this.Good(900, t"Items.FormalShirt_01_basic_01");
      this.Good(950, t"Items.FormalPants_01_basic_01");
      this.Good(900, t"Items.FormalSkirt_01_basic_01");
      this.Good(800, t"Items.FormalShoes_01_basic_01");
      this.Good(450, t"Items.Glasses_01_basic_01");
      this.Good(1100, t"Items.Coat_01_basic_01");
      this.Good(700, t"Items.Hat_01_basic_01");
      return;
    }
    this.Good(1400, t"Items.Jacket_01_basic_01");
    this.Good(1500, t"Items.Jacket_02_basic_01");
    this.Good(1600, t"Items.Coat_02_basic_01");
    this.Good(600, t"Items.Shirt_01_basic_01");
    this.Good(450, t"Items.TShirt_01_basic_01");
    this.Good(700, t"Items.Pants_01_basic_01");
    this.Good(750, t"Items.Pants_02_basic_01");
    this.Good(850, t"Items.Boots_01_basic_01");
    this.Good(650, t"Items.CasualShoes_01_basic_01");
    this.Good(400, t"Items.Visor_01_basic_01");
    this.Good(300, t"Items.Cap_01_basic_01");
  }

  private final func Sets() {
    ArrayClear(this.m_sets);
    let all = GameInstance.GetWardrobeSystem(this.sys.Game()).GetClothingSets();
    let i = 0;
    while i < ArraySize(all) {
      if IsDefined(all[i]) && !ClothingSet.IsEmpty(all[i]) { ArrayPush(this.m_sets, all[i].setID); }
      i += 1;
    }
  }

  public final func Show(c: CPCloset) {
    this.m_closet = c;
    this.m_outfits = c.kind != 0;
    this.m_at = 0;
    this.m_word = "";
    this.Fill(Equals(c.name, "Maison Orbitale"));
    this.Sets();
    this.m_open = true;
    this.sys.Root(true);
    this.Draw();
    CPLog("clothes", s"\(c.name): open; \(ArraySize(this.m_goods)) things to buy, \(ArraySize(this.m_sets)) outfits of V's own");
  }

  public final func Close() {
    if this.m_open {
      this.m_open = false;
      this.sys.Screen().MenuOff();
      this.sys.Root(false);
    }
  }

  private final func Count() -> Int32 = this.m_outfits ? ArraySize(this.m_sets) + 2 : ArraySize(this.m_goods) + 2

  private final func Draw() {
    let lines: array<String>;
    let rights: array<String>;
    let i = 0;
    let sub: String;
    if this.m_outfits {
      let on = GameInstance.GetWardrobeSystem(this.sys.Game()).GetActiveClothingSetIndex();
      while i < ArraySize(this.m_sets) {
        ArrayPush(lines, s"Outfit \(WardrobeSystem.WardrobeClothingSetIndexToNumber(this.m_sets[i]) + 1)");
        ArrayPush(rights, Equals(on, this.m_sets[i]) ? "worn" : "");
        i += 1;
      }
      ArrayPush(lines, "No outfit: what you have on yourself");
      ArrayPush(rights, "");
      ArrayPush(lines, this.m_closet.kind == 0 ? "Back to the store" : "Close");
      sub = ArraySize(this.m_sets) == 0 ? "You have put no outfits together yet: that is done at the wardrobe of any of your apartments." : "Your own outfits, out of your wardrobe.";
    } else {
      while i < ArraySize(this.m_goods) {
        let r = TweakDBInterface.GetItemRecord(this.m_goods[i].id);
        let s = GetLocalizedItemNameByCName(r.DisplayName());
        ArrayPush(lines, Equals(s, "") ? "From the house's own line" : s);
        ArrayPush(rights, s"\(this.m_goods[i].price) E$");
        i += 1;
      }
      ArrayPush(lines, "Your own outfits ...");
      ArrayPush(rights, "");
      ArrayPush(lines, "Close");
      sub = s"\(this.m_word)You have \(this.sys.Money()) E$. What you buy is worn at once.";
    }
    this.sys.Screen().Menu(StrUpper(this.m_closet.name), sub, lines, rights, this.m_at, "UP / DOWN or W / S   choose          F or ENTER   take          C or BACKSPACE   close");
  }

  public final func Key(k: EInputKey) {
    let n = this.Count();
    switch k {
      case EInputKey.IK_Down:
      case EInputKey.IK_S:
      case EInputKey.IK_MouseWheelDown:
      case EInputKey.IK_Pad_DigitDown: this.m_at = (this.m_at + 1) % n; this.Draw(); break;
      case EInputKey.IK_Up:
      case EInputKey.IK_W:
      case EInputKey.IK_MouseWheelUp:
      case EInputKey.IK_Pad_DigitUp: this.m_at = (this.m_at + n - 1) % n; this.Draw(); break;
      case EInputKey.IK_C:
      case EInputKey.IK_Backspace:
      case EInputKey.IK_Pad_B_CIRCLE: this.Close(); break;
      case EInputKey.IK_F:
      case EInputKey.IK_Enter:
      case EInputKey.IK_Pad_A_CROSS:
      case EInputKey.IK_Pad_X_SQUARE: this.Take(); break;
    }
  }

  private final func Bare() {
    let off = new UnequipWardrobeSetRequest();
    off.owner = this.sys.Player();
    EquipmentSystem.GetInstance(this.sys.Player()).QueueRequest(off);
  }

  private final func Take() {
    let v = this.sys.Player();
    if this.m_outfits {
      let n = ArraySize(this.m_sets);
      if this.m_at == n + 1 {
        if this.m_closet.kind != 0 {
          this.Close();
          return;
        }
        this.m_outfits = false;
        this.m_at = 0;
      } else {
        if this.m_at == n {
          this.Bare();
          CPLog("clothes", "no outfit");
        } else {
          let on = new EquipWardrobeSetRequest();
          on.owner = v;
          on.setID = this.m_sets[this.m_at];
          EquipmentSystem.GetInstance(v).QueueRequest(on);
          CPLog("clothes", s"outfit \(WardrobeSystem.WardrobeClothingSetIndexToNumber(this.m_sets[this.m_at]) + 1) put on");
        }
        GameObject.PlaySoundEvent(v, n"ui_menu_onpress");
        this.Close();
        this.sys.Screen().Note("It suits you.", 3.0);
        this.sys.Wake();
        return;
      }
      this.Draw();
      return;
    }
    let n = ArraySize(this.m_goods);
    if this.m_at == n + 1 {
      this.Close();
      return;
    }
    if this.m_at == n {
      this.m_outfits = true;
      this.m_at = 0;
      this.Draw();
      return;
    }
    let g = this.m_goods[this.m_at];
    if this.sys.Money() < g.price {
      this.m_word = "Not enough eddies.   ";
      this.Draw();
      return;
    }
    this.sys.Pay(g.price);
    let id = ItemID.FromTDBID(g.id);
    GameInstance.GetTransactionSystem(this.sys.Game()).GiveItem(v, id, 1);
    this.Bare();
    let wear = new EquipRequest();
    wear.owner = v;
    wear.itemID = id;
    wear.addToInventory = false;
    EquipmentSystem.GetInstance(v).QueueRequest(wear);
    this.m_word = "Yours, and on.   ";
    CPLog("clothes", s"\(TDBID.ToStringDEBUG(g.id)) for \(g.price) E$, worn; \(this.sys.Money()) E$ left");
    GameObject.PlaySoundEvent(v, n"ui_menu_item_bought");
    this.Draw();
  }
}

/// the palace's music: a station of the game's own for every place that has music, out of V's own pocket radio's voice. Yours, when it
/// is on, goes first
public class CPMusic extends IScriptable {
  public let sys: wref<CPSystem>;
  private let m_on: CName;
  private let m_deck: Int32;            // the DJ booth's choice for the Sky Port
  private let m_want: CName;
  private let m_since: Float;

  public final static func Station(i: Int32) -> CName {
    let all = [n"radio_station_06_minim_techno", n"radio_station_05_pop", n"radio_station_09_downtempo", n"radio_station_07_aggro_techno", n"radio_station_14_impulse_fm", n"radio_station_10_latino",
               n"radio_station_08_jazz", n"radio_station_04_hiphop", n"radio_station_03_elec_ind", n"radio_station_13_dark_star"];
    return all[i % ArraySize(all)];
  }

  public final static func Name(i: Int32) -> String {
    let all = ["95.2 Samizdat Radio", "98.7 Body Heat Radio", "88.9 Pacific Dreams", "103.5 Radio PEBKAC", "99.9 Impulse", "106.9 30 Principales", "91.9 Royal Blue Radio", "101.9 The Dirge", "92.9 Night FM", "107.5 Dark Star"];
    return all[i % ArraySize(all)];
  }

  private final func Of(name: String) -> CName {
    switch name {
      case "Nightclub": return CPMusic.Station(0);
      case "Cloud Nine": return CPMusic.Station(4);
      case "Sky Lounge": return CPMusic.Station(2);
      case "Sky Port and Sky Deck": return CPMusic.Station(this.m_deck);
      case "Pool deck and Sky Bar": return CPMusic.Station(5);
      case "Galleria Casino":
      case "East casino":
      case "West casino":
      case "High Limit":
      case "Platinum Room":
      case "Private Salon": return CPMusic.Station(6);
    }
    return n"";
  }

  public final func Next() {
    this.m_deck = (this.m_deck + 1) % 10;
    this.sys.Screen().Note(s"The DJ booth plays: \(CPMusic.Name(this.m_deck))", 4.0);
    this.sys.Wake();
  }

  public final func Tick(area: Int32, now: Float) {
    let v = this.sys.Player();
    let own = v.GetPocketRadio();
    let want = area >= 0 && CPConfig.Music() ? this.Of(CPAreas.Name(area)) : n"";
    if IsDefined(own) && own.IsActive() { want = n""; }
    if NotEquals(want, this.m_want) {
      this.m_want = want;
      this.m_since = now;
    }
    if Equals(this.m_want, this.m_on) || now - this.m_since < 0.8 {
      return;
    }
    if !IsNameValid(this.m_want) {
      this.Stop();
      return;
    }
    GameObject.AudioSwitch(v, n"radio_port_station", this.m_want, n"pocket_radio_emitter");
    if !IsNameValid(this.m_on) { GameObject.AudioSwitch(v, n"radio_port_on", n"None", n"pocket_radio_emitter"); }
    this.m_on = this.m_want;
    CPLog("music", NameToString(this.m_on));
  }

  public final func Stop() {
    if IsNameValid(this.m_on) {
      let v = this.sys.Player();
      let own = v.GetPocketRadio();
      // (V's own radio has come on meanwhile: it is left alone)
      if !(IsDefined(own) && own.IsActive()) {
        GameObject.AudioSwitch(v, n"radio_port_station", n"station_none", n"pocket_radio_emitter");
        GameObject.AudioSwitch(v, n"radio_port_off", n"None", n"pocket_radio_emitter");
      }
      this.m_on = n"";
    }
  }
}
