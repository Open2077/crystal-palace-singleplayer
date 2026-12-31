// Crystal Palace -- the counters: bars, the Food Hall's six kitchens, the Arms Market, and NCART's stops. The same list as Orbital
// Air's menu. A drink or a dish is had on the spot (it does what the game's own drinks and dishes do); ammunition, grenades and
// medicine go into your backpack.
module CrystalPalace

public struct CPGood {
  public let label: String;     // "": the game's own name of the item
  public let price: Int32;
  public let id: TweakDBID;
  public let count: Int32;
  public let here: Bool;        // had on the spot
}

public class CPShop extends IScriptable {
  public let sys: wref<CPSystem>;
  private let m_open: Bool;
  private let m_kind: Int32;
  private let m_at: Int32;
  private let m_goods: array<CPGood>;
  private let m_halts: array<Int32>;
  private let m_from: Int32;          // NCART: the stop you are at
  private let m_page: Int32;

  public final func Open() -> Bool = this.m_open

  private final func Good(label: String, price: Int32, id: TweakDBID, count: Int32, here: Bool) {
    if !IsDefined(TweakDBInterface.GetItemRecord(id)) {
      CPLog("shop", s"not in this game: \(TDBID.ToStringDEBUG(id))");
      return;
    }
    let g: CPGood;
    g.label = label;
    g.price = price;
    g.id = id;
    g.count = count;
    g.here = here;
    ArrayPush(this.m_goods, g);
  }

  private final static func Title(kind: Int32) -> String {
    switch kind {
      case 2: return "THE BAR";
      case 3: return "RAMEN BAR";
      case 4: return "STEAKHOUSE";
      case 5: return "CAFE";
      case 6: return "SUSHI";
      case 7: return "TACOS";
      case 8: return "NOODLES";
      case 9: return "ARMS MARKET";
    }
    return "NCART";
  }

  private final func Fill(kind: Int32) {
    ArrayClear(this.m_goods);
    switch kind {
      case 2:
        this.Good("", 20, t"Items.GoodQualityAlcohol1", 1, true);
        this.Good("", 25, t"Items.GoodQualityAlcohol3", 1, true);
        this.Good("", 40, t"Items.TopQualityAlcohol1", 1, true);
        this.Good("", 45, t"Items.TopQualityAlcohol3", 1, true);
        this.Good("", 55, t"Items.TopQualityAlcohol5", 1, true);
        this.Good("", 70, t"Items.TopQualityAlcohol8", 1, true);
        this.Good("", 90, t"Items.TopQualityAlcohol10", 1, true);
        this.Good("", 12, t"Items.GoodQualityDrink1", 1, true);
        break;
      case 3:
        this.Good("Tonkotsu Ramen", 55, t"Items.GoodQualityFood1", 1, true);
        this.Good("Spicy Miso Ramen", 55, t"Items.GoodQualityFood2", 1, true);
        this.Good("Gyoza", 30, t"Items.MediumQualityFood3", 1, true);
        this.Good("Edamame", 15, t"Items.MediumQualityFood5", 1, true);
        this.Good("Nicola, ice cold", 12, t"Items.MediumQualityDrink1", 1, true);
        break;
      case 4:
        this.Good("Ribeye Steak, dry-aged", 120, t"Items.GoodQualityFood3", 1, true);
        this.Good("Filet Mignon", 150, t"Items.GoodQualityFood4", 1, true);
        this.Good("Palace Burger", 70, t"Items.GoodQualityFood5", 1, true);
        this.Good("Truffle Fries", 25, t"Items.MediumQualityFood6", 1, true);
        this.Good("Nicola, ice cold", 12, t"Items.MediumQualityDrink1", 1, true);
        break;
      case 5:
        this.Good("Espresso", 12, t"Items.GoodQualityDrink2", 1, true);
        this.Good("Cappuccino", 15, t"Items.GoodQualityDrink3", 1, true);
        this.Good("Croissant", 14, t"Items.MediumQualityFood7", 1, true);
        this.Good("Bagel, cream cheese", 16, t"Items.MediumQualityFood8", 1, true);
        this.Good("Berry Smoothie", 18, t"Items.GoodQualityDrink4", 1, true);
        break;
      case 6:
        this.Good("Salmon Nigiri", 45, t"Items.GoodQualityFood6", 1, true);
        this.Good("Dragon Roll", 60, t"Items.GoodQualityFood7", 1, true);
        this.Good("Spicy Tuna Roll", 52, t"Items.GoodQualityFood8", 1, true);
        this.Good("Miso Soup", 15, t"Items.MediumQualityFood9", 1, true);
        this.Good("Green Tea", 10, t"Items.GoodQualityDrink5", 1, true);
        break;
      case 7:
        this.Good("Carne Asada Tacos", 35, t"Items.GoodQualityFood9", 1, true);
        this.Good("Al Pastor Tacos", 35, t"Items.GoodQualityFood10", 1, true);
        this.Good("Burrito", 40, t"Items.GoodQualityFood11", 1, true);
        this.Good("Nachos", 25, t"Items.MediumQualityFood10", 1, true);
        this.Good("Horchata", 12, t"Items.GoodQualityDrink6", 1, true);
        break;
      case 8:
        this.Good("Pad Thai", 45, t"Items.GoodQualityFood12", 1, true);
        this.Good("Lo Mein", 40, t"Items.GoodQualityFood13", 1, true);
        this.Good("Spring Rolls", 20, t"Items.MediumQualityFood11", 1, true);
        this.Good("Steamed Dumplings", 28, t"Items.MediumQualityFood12", 1, true);
        this.Good("Bubble Tea", 15, t"Items.GoodQualityDrink7", 1, true);
        break;
      case 9:
        this.Good("", 60, t"Ammo.HandgunAmmo", 100, false);
        this.Good("", 90, t"Ammo.RifleAmmo", 150, false);
        this.Good("", 80, t"Ammo.ShotgunAmmo", 50, false);
        this.Good("", 110, t"Ammo.SniperRifleAmmo", 30, false);
        this.Good("", 150, t"Items.GrenadeFragRegular", 2, false);
        this.Good("", 150, t"Items.GrenadeEMPRegular", 2, false);
        this.Good("", 120, t"Items.GrenadeFlashRegular", 2, false);
        this.Good("", 200, t"Items.HealthBooster", 1, false);
        break;
    }
  }

  private final static func NameOf(g: CPGood) -> String {
    if NotEquals(g.label, "") {
      return g.label;
    }
    let r = TweakDBInterface.GetItemRecord(g.id);
    let s = IsDefined(r) ? GetLocalizedItemNameByCName(r.DisplayName()) : "";
    return Equals(s, "") ? "House special" : s;
  }

  public final func Show(kind: Int32) {
    this.m_kind = kind;
    this.m_at = 0;
    this.Fill(kind);
    this.m_open = true;
    this.sys.Root(true);
    this.Draw("");
    CPLog("shop", s"\(CPShop.Title(kind)): open, \(ArraySize(this.m_goods)) things");
  }

  /// NCART's stops, the line you are on first
  public final func Trains(from: Int32) {
    let all = CPSpots.Get();
    this.m_kind = 14;
    this.m_at = 0;
    this.m_page = 0;
    this.m_from = from;
    ArrayClear(this.m_halts);
    let mine = all.halts[from].line;
    let n = ArraySize(all.halts);
    let i = 1;
    while i < n {
      let k = (from + i) % n;
      if Equals(all.halts[k].line, mine) { ArrayPush(this.m_halts, k); }
      i += 1;
    }
    i = 1;
    while i < n {
      let k = (from + i) % n;
      if NotEquals(all.halts[k].line, mine) { ArrayPush(this.m_halts, k); }
      i += 1;
    }
    this.m_open = true;
    this.sys.Root(true);
    this.Draw("");
    CPLog("shop", s"NCART at \(all.halts[from].name): open");
  }

  public final func Close() {
    if !this.m_open {
      return;
    }
    this.m_open = false;
    this.sys.Screen().MenuOff();
    this.sys.Root(false);
  }

  private final func Count() -> Int32 {
    if this.m_kind == 14 {
      let left = ArraySize(this.m_halts) - this.m_page * 7;
      return Min(7, left) + 2;                     // ... and "more", "close"
    }
    return ArraySize(this.m_goods) + 1;
  }

  private final func Draw(word: String) {
    let lines: array<String>;
    let rights: array<String>;
    let i = 0;
    let sub: String;
    if this.m_kind == 14 {
      let all = CPSpots.Get();
      let first = this.m_page * 7;
      while i < 7 && first + i < ArraySize(this.m_halts) {
        let h = all.halts[this.m_halts[first + i]];
        ArrayPush(lines, h.name);
        ArrayPush(rights, h.line);
        i += 1;
      }
      ArrayPush(lines, "More stops ...");
      ArrayPush(lines, "Close");
      let here = all.halts[this.m_from];
      let wait = this.sys.Traffic().Next(this.m_from);
      sub = s"You are at \(here.name), \(here.line). \(wait <= 0.0 ? "A train is at the platform." : s"The next train in \(CeilF(wait)) s.") Rides are free aboard.";
    } else {
      while i < ArraySize(this.m_goods) {
        let g = this.m_goods[i];
        let many = g.count > 1 ? s"  x \(g.count)" : "";
        ArrayPush(lines, s"\(CPShop.NameOf(g))\(many)");
        ArrayPush(rights, s"\(g.price) E$");
        i += 1;
      }
      ArrayPush(lines, "Close");
      sub = Equals(word, "") ? s"You have \(this.sys.Money()) E$" : s"\(word)   You have \(this.sys.Money()) E$";
    }
    this.sys.Screen().Menu(CPShop.Title(this.m_kind), sub, lines, rights, this.m_at, "UP / DOWN or W / S   choose          F or ENTER   take          C or BACKSPACE   close");
  }

  public final func Key(k: EInputKey) {
    let n = this.Count();
    switch k {
      case EInputKey.IK_Down:
      case EInputKey.IK_S:
      case EInputKey.IK_MouseWheelDown:
      case EInputKey.IK_Pad_DigitDown: this.m_at = (this.m_at + 1) % n; this.Draw(""); break;
      case EInputKey.IK_Up:
      case EInputKey.IK_W:
      case EInputKey.IK_MouseWheelUp:
      case EInputKey.IK_Pad_DigitUp: this.m_at = (this.m_at + n - 1) % n; this.Draw(""); break;
      case EInputKey.IK_C:
      case EInputKey.IK_Backspace:
      case EInputKey.IK_Pad_B_CIRCLE: this.Close(); break;
      case EInputKey.IK_F:
      case EInputKey.IK_Enter:
      case EInputKey.IK_Pad_A_CROSS:
      case EInputKey.IK_Pad_X_SQUARE: this.Take(); break;
    }
  }

  private final func Take() {
    let n = this.Count();
    if this.m_at == n - 1 {
      this.Close();
      return;
    }
    if this.m_kind == 14 {
      if this.m_at == n - 2 {
        this.m_page = (this.m_page + 1) * 7 < ArraySize(this.m_halts) ? this.m_page + 1 : 0;
        this.m_at = 0;
        this.Draw("");
        return;
      }
      let to = this.m_halts[this.m_page * 7 + this.m_at];
      this.Close();
      this.sys.Train(this.m_from, to);
      return;
    }
    let g = this.m_goods[this.m_at];
    if this.sys.Money() < g.price {
      this.Draw("Not enough eddies.");
      return;
    }
    let v = this.sys.Player();
    this.sys.Pay(g.price);
    let id = ItemID.FromTDBID(g.id);
    GameInstance.GetTransactionSystem(this.sys.Game()).GiveItem(v, id, g.count);
    if g.here {
      ItemActionsHelper.PerformItemAction(v, id);
    }
    CPLog("shop", s"\(CPShop.Title(this.m_kind)): \(CPShop.NameOf(g)) x \(g.count) for \(g.price) E$\(g.here ? ", had here" : ""); \(this.sys.Money()) E$ left");
    this.Draw(s"\(CPShop.NameOf(g)): \(g.here ? "enjoy." : "in your backpack.")");
  }
}
