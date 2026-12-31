// Crystal Palace -- Orbital Air's desk in NCX Spaceport (the same desk, the same three classes, the same prices as on the multiplayer
// station), the map boards aboard, and the rocket at its dock.
module CrystalPalace

public class CPMenu extends IScriptable {
  public let sys: wref<CPSystem>;
  private let m_open: Bool;
  private let m_mode: Int32;          // 0 the desk at NCX, 1 a map board of the palace, 2 the rocket at its dock
  private let m_page: Int32;
  private let m_at: Int32;
  private let m_lines: array<String>;
  private let m_rights: array<String>;
  private let m_notes: array<String>; // what is said of a line while it is chosen
  private let m_acts: array<Int32>;

  public final func Open() -> Bool = this.m_open

  public final func Show(mode: Int32) {
    this.m_mode = mode;
    this.m_page = 0;
    this.m_at = 0;
    this.Fill();
    if !this.m_open {
      this.m_open = true;
      this.sys.Root(true);
    }
    this.Draw();
    CPLog("menu", s"\(mode == 0 ? "Orbital Air's desk" : (mode == 1 ? "a map board" : "the rocket at its dock")): open");
  }

  public final func Close() {
    if !this.m_open {
      return;
    }
    this.m_open = false;
    this.sys.Screen().MenuOff();
    this.sys.Root(false);
  }

  private final func Line(text: String, right: String, note: String, act: Int32) {
    ArrayPush(this.m_lines, text);
    ArrayPush(this.m_rights, right);
    ArrayPush(this.m_notes, note);
    ArrayPush(this.m_acts, act);
  }

  private final static func Price(e: Int32) -> String {
    return e > 0 ? s"\(e) E$" : "free";
  }

  private final func Fill() {
    ArrayClear(this.m_lines);
    ArrayClear(this.m_rights);
    ArrayClear(this.m_notes);
    ArrayClear(this.m_acts);
    if this.m_mode == 0 {
      let i = 0;
      while i < 3 {
        this.Line(CPMenu.Class(i), CPMenu.Price(CPConfig.Fare(i)), CPMenu.Perks(i), 1 + i);
        i += 1;
      }
      if CPConfig.TestBuild() {
        this.Line("Straight there, without the flight (test build)", "", "Only in the test build.", 6);
        this.Line("Run the self-test, hands off (test build)", "", "About 8 minutes: up, round the palace, down and up again. Everything goes to the log.", 9);
      }
      this.Line("Copy the mod's log to the clipboard", "", "For a bug report.", 8);
      this.Line("Close", "", "", 0);
      return;
    }
    if this.m_mode == 2 {
      this.Line("Board the rocket to NCX Spaceport", "included", "A window seat, the way down through the entry, the landing on the mount.", 4);
      this.Line("Straight to NCX Spaceport, without the flight", "included", "The short way.", 5);
      this.Line("Close", "", "", 0);
      return;
    }
    let first = this.m_page * 7;
    let n = CPAreas.GuideCount();
    let i = first;
    while i < n && i < first + 7 {
      let g = CPAreas.Guide(i);
      this.Line(g.name, g.part, "The lift takes you there.", 100 + i);
      i += 1;
    }
    this.Line("More places ...", s"\(this.m_page + 1) of \((n + 6) / 7)", "", 11);
    this.Line("Back to Night City", "", "To the rocket at dock 1, in the Sky Port.", 12);
    this.Line("Close", "", "", 0);
  }

  public final static func Class(i: Int32) -> String {
    return i == 0 ? "Economy" : (i == 1 ? "Business" : "First Class");
  }

  private final static func Perks(i: Int32) -> String {
    return i == 0 ? "A seat aboard CP-7, the next departure." : (i == 1 ? "Priority boarding, a seat near the door." : "Board first; welcomed aboard by name.");
  }

  private final func Draw() {
    let title = "ORBITAL AIR";
    if this.m_mode == 1 { title = "THE CRYSTAL PALACE"; }
    let sub = this.m_notes[this.m_at];
    if Equals(sub, "") {
      sub = this.m_mode == 1 ? s"You are at: \(this.sys.Area() >= 0 ? CPAreas.Name(this.sys.Area()) : "the palace")" : "NCX Spaceport  -  Flights to the Crystal Palace";
    }
    if this.m_mode == 0 { sub += s"    You have \(this.sys.Money()) E$."; }
    this.sys.Screen().Menu(title, sub, this.m_lines, this.m_rights, this.m_at, "UP / DOWN or W / S   choose          F or ENTER   take          C or BACKSPACE   close");
  }

  public final func Key(k: EInputKey) {
    let n = ArraySize(this.m_lines);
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
      case EInputKey.IK_Pad_X_SQUARE: this.Do(this.m_acts[this.m_at]); break;
    }
  }

  private final func Do(act: Int32) {
    CPLog("menu", s"choice \(act)");
    if act >= 100 {
      this.Close();
      this.sys.Ride(act - 100);
      return;
    }
    switch act {
      case 0: this.Close(); break;
      case 1:
      case 2:
      case 3: this.Book(act - 1); break;
      case 4: this.Close(); this.sys.Down(true); break;
      case 5: this.Close(); this.sys.Down(false); break;
      case 6: this.Close(); this.sys.Up(false, 0); break;
      case 8:
        GameInstance.GetInkSystem().SetClipboardText(this.sys.LogText());
        this.sys.Screen().Note("The mod's log is on the clipboard.", 4.0);
        this.sys.Wake();
        this.Close();
        break;
      case 9: this.Close(); this.sys.Test(); break;
      case 11:
        this.m_page = (this.m_page + 1) * 7 < CPAreas.GuideCount() ? this.m_page + 1 : 0;
        this.m_at = 0;
        this.Fill();
        this.Draw();
        break;
      case 12: this.Close(); this.sys.ToDock(); break;
    }
  }

  /// a ticket: paid, the hand scanned, and aboard
  private final func Book(which: Int32) {
    let fare = CPConfig.Fare(which);
    if this.sys.Money() < fare {
      this.sys.Screen().Menu("ORBITAL AIR", s"Not enough eddies: \(CPMenu.Class(which)) is \(fare) E$, you have \(this.sys.Money()).", this.m_lines, this.m_rights, this.m_at,
        "UP / DOWN or W / S   choose          F or ENTER   take          C or BACKSPACE   close");
      return;
    }
    if this.sys.Player().IsInCombat() {
      this.Close();
      this.sys.Screen().Note("Orbital Air: not in the middle of a fight, please.", 5.0);
      this.sys.Wake();
      return;
    }
    if fare > 0 {
      this.sys.Pay(fare);
      GameObject.PlaySoundEvent(this.sys.Player(), n"ui_menu_item_bought");
    }
    this.Close();
    this.sys.Scan(which);
  }
}
