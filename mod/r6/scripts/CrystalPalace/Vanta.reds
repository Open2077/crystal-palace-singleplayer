// Crystal Palace -- VANTA//OS: the desktop on the palace's five security consoles, the multiplayer palace's own (open77_vantaos) for one player.
// F at a console: the view goes up to its middle monitor, the console starts (the first time), and the desktop opens over the whole picture,
// with a pointer of its own. Windows open, move, grow and lie over each other; a console remembers them as long as V is aboard.
//
//   PALACE    the nineteen cameras (WATCH LIVE: the real picture, C brings you back to the console), the station's levels and who is on them,
//             what the checkpoints scanned;
//   SHARDS    the console's files and their viewer; /vault stays shut until SPLICE has uploaded ROOT//KEY;
//   NOTES, CALC, TERMINAL (help tells what it knows), SYSMON, GLINT (the intranet: vanta://home), DISPLAY (wallpaper, accent);
//   SPLICE    the intrusion suite (Splice.reds): ROOT//KEY opens the vault, SIPHON.cache pays, GHOST.mask scrubs the log, OVERCLOCK does what it says.
//
// Everything is laid in the page's own units, 1600 x 900, where the multiplayer desktop has it. The monitor, the wallpapers, the signs, the cameras'
// pictures and the station's drawing are that desktop's own (tools/vanta_ui.py -> crystal_palace_ui.archive), and so are the shards and the news (VantaData.reds).
module CrystalPalace

public class CPVanta extends CPSeated {
  public let sys: wref<CPSystem>;
  private let m_phase: Int32;                 // 0 nobody is at a console, 1 the view goes to the monitor, 2 the desktop stands
  private let m_desk: Int32;                  // which console
  private let m_docs: array<ref<CPDesktop>>;  // what each of the five remembers
  private let m_d: ref<CPDesktop>;            // the one V is at
  private let m_since: Float;
  private let m_back: Bool;                   // V looks through a camera and comes back here
  private let m_scans: array<String>;         // time, where: the last first
  // the page, from the back to the front
  private let m_page: ref<inkCanvas>;
  private let m_base: ref<inkCanvas>;         // the monitor, the clock, the console's state
  private let m_area: ref<inkCanvas>;         // the windows
  private let m_front: ref<inkCanvas>;        // the dock, the bar
  private let m_over: ref<inkCanvas>;         // the start menu, what the desktop says
  private let m_cover: ref<inkCanvas>;        // while it starts, or is off
  private let m_cursor: ref<inkCanvas>;
  private let m_x: Float;                     // the pointer on the page
  private let m_y: Float;
  private let m_hots: array<CPHot>;           // what can be clicked outside the windows
  private let m_menuHots: array<CPHot>;
  private let m_menu: Bool;
  private let m_glow: ref<inkRectangle>;      // on the dock and the bar; in the menu
  private let m_menuGlow: ref<inkRectangle>;
  private let m_lit: ref<inkRectangle>;       // the one that is lit now
  private let m_grab: Int32;                  // the button is held: 1 on a title bar, 2 to 4 on an edge
  private let m_grabX: Float;
  private let m_grabY: Float;
  private let m_type: Int32;                  // the keys write: 2 in the notes, 4 in the terminal, 6 in the address
  private let m_clicked: Int32;
  private let m_clickedAt: Float;
  private let m_bootAt: Float;                // it started then; 0 it runs
  private let m_bootIs: Int32;
  private let m_bootBar: ref<inkRectangle>;
  private let m_toast: String;
  private let m_toastAt: Float;
  private let m_tickAt: Float;
  private let m_clock: ref<inkText>;
  private let m_small: ref<inkText>;
  private let m_spark: array<ref<inkRectangle>>;
  // where and how it is drawn right now
  private let m_into: ref<inkCompoundWidget>;
  private let m_w: ref<CPWin>;
  private let m_ox: Float;
  private let m_oy: Float;
  private let m_zoom: Float;
  // the desktop's colours (Display: the accent)
  private let m_red: HDRColor;
  private let m_red2: HDRColor;
  private let m_dim: HDRColor;
  private let m_cyan: HDRColor;
  private let m_cyan2: HDRColor;
  private let m_text: HDRColor;
  private let m_wide: array<Float>;           // how wide the letters are
  private let m_letters: String;

  public final func Open() -> Bool = this.m_phase > 0

  /// (for the self-test) what stands there
  public final func Tell() -> String {
    if this.m_phase != 2 { return s"NO DESKTOP (\(this.m_phase))"; }
    let w = this.Top();
    return s"the desktop stands, \(this.m_d.power && this.m_bootAt <= 0.0 ? "started" : "starting"), \(ArraySize(this.m_hots)) things on it, \(ArraySize(this.m_d.wins)) windows\(IsDefined(w) ? s", in front \(CPVanta.Title(w.id)) with \(ArraySize(w.hots))" : "")";
  }

  // ------------------------------------------------------------------ the five consoles
  /// x, y, floor, which way its person looks back from (the multiplayer palace's shared/station.lua: vantaos.stations)
  public final static func Desks() -> array<Float> = [
    -15008.073, 10482.000, 14908.002, 270.0,
    -15010.937, 10508.856, 15451.002, 231.0,
    -15012.539, 10506.389, 15451.002, 243.0,
    -15013.594, 10503.642, 15451.002, 255.0,
    -15014.054, 10500.737, 15451.002, 267.0]

  /// 1 to 5: the console within reach (one stands before it, on its person's side); 0 none
  public final func Offer(at: Vector4) -> Int32 {
    let d = CPVanta.Desks();
    let best = 0;
    let least = 1.15;
    let i = 0;
    while i < 5 {
      let a = CPGeo.Rad(d[i * 4 + 3]);
      let far = CPGeo.Dist2D(at.X, at.Y, d[i * 4] - SinF(a) * 0.75, d[i * 4 + 1] + CosF(a) * 0.75);
      if AbsF(at.Z - d[i * 4 + 2]) < 1.5 && far < least {
        least = far;
        best = i + 1;
      }
      i += 1;
    }
    return best;
  }

  public final func Show(desk: Int32) {
    if this.m_phase > 0 || desk < 0 || desk > 4 {
      return;
    }
    if this.sys.Player().IsInCombat() {
      this.sys.Screen().Note("Not now.", 3.0);
      this.sys.Wake();
      return;
    }
    while ArraySize(this.m_docs) < 5 { ArrayPush(this.m_docs, CPDesktop.New()); }
    let d = CPVanta.Desks();
    this.m_desk = desk;
    this.m_d = this.m_docs[desk];
    this.m_phase = 1;
    this.m_x = 800.3;
    this.m_y = 468.2;
    this.m_since = this.sys.Now();
    this.sys.Root(true);
    this.sys.Felt().Before(CPGeo.V(d[desk * 4], d[desk * 4 + 1], d[desk * 4 + 2], 1.0), d[desk * 4 + 3]);
    this.sys.Palm().Sit(this);
    CPLog("vanta", s"console \(desk + 1): the view goes to the monitor");
    this.sys.Wake();
  }

  /// back from a camera: the same console as one left it
  public final func Again() {
    if this.m_back {
      this.m_back = false;
      this.m_d.cam = this.sys.Cameras().At();
      this.Show(this.m_desk);
    }
  }

  public final func Close() {
    if this.m_phase == 0 {
      return;
    }
    let s = this.sys.Now() - this.m_since;
    this.Write(0);
    this.m_phase = 0;
    this.m_grab = 0;
    this.m_menu = false;
    this.m_bootAt = 0.0;
    this.Strip();
    this.sys.Screen().Page(false);
    this.sys.Palm().Rise();
    this.sys.Felt().Rise();
    this.sys.Root(false);
    CPLog("vanta", s"console \(this.m_desk + 1): left after \(CPF(s, 0)) s, \(ArraySize(this.m_d.wins)) windows open");
    this.sys.Wake();
  }

  /// nothing of the page is kept
  private final func Strip() {
    this.m_page = null;
    this.m_base = null;
    this.m_area = null;
    this.m_front = null;
    this.m_over = null;
    this.m_cover = null;
    this.m_cursor = null;
    this.m_glow = null;
    this.m_menuGlow = null;
    this.m_lit = null;
    this.m_bootBar = null;
    this.m_clock = null;
    this.m_small = null;
    this.m_into = null;
    ArrayClear(this.m_spark);
    ArrayClear(this.m_hots);
    ArrayClear(this.m_menuHots);
    let i = 0;
    while i < ArraySize(this.m_d.wins) {
      let w = this.m_d.wins[i];
      w.panel = null;
      w.glow = null;
      ArrayClear(w.texts);
      ArrayClear(w.rects);
      ArrayClear(w.hots);
      i += 1;
    }
  }

  /// somebody went through a checkpoint's gate
  public final func Scanned(gate: Int32) {
    ArrayInsert(this.m_scans, 0, s"Dock \(gate % 3 + 1) checkpoint");
    ArrayInsert(this.m_scans, 0, this.Hour());
    if ArraySize(this.m_scans) > 24 { ArrayResize(this.m_scans, 24); }
  }

  private final func Hour() -> String {
    let m = this.sys.CityTime() / 60;
    let h = (m / 60) % 24;
    m = m % 60;
    return s"\(h < 10 ? "0" : "")\(h):\(m < 10 ? "0" : "")\(m)";
  }

  private final func Day() -> String = s"DAY \(this.sys.CityTime() / 86400 + 1) - 2077"

  // ------------------------------------------------------------------ what the hand asks (CPSeated)
  public func Flat() -> Bool {
    return true;
  }

  public func Quit() -> Void {
    this.Close();
  }

  public func Back(box: Int32) -> Void {
    return;
  }

  public func Hover(x: Float, y: Float) -> Void {
    this.m_x = (x - 218.13) / 2.1266;
    this.m_y = (y - 84.23) / 2.1266;
    if this.m_phase != 2 {
      return;
    }
    if IsDefined(this.m_cursor) { this.m_cursor.SetMargin(x, y, 0.0, 0.0); }
    if this.m_grab > 0 {
      this.Drag();
      return;
    }
    this.Look();
  }

  public func Click(x: Float, y: Float) -> Void {
    if this.m_phase != 2 {
      return;
    }
    this.Hover(x, y);
    let px = this.m_x;
    let py = this.m_y;
    if px >= 1457.0 && px <= 1602.0 && py >= 911.0 && py <= 949.0 {
      this.Press();
      this.Close();
      return;
    }
    if this.m_bootAt > 0.0 {
      // (nobody has to wait)
      this.m_bootAt = this.sys.Now() - 5.3;
      return;
    }
    if !this.m_d.power {
      this.Start();
      return;
    }
    if this.m_menu {
      let m = this.Find(this.m_menuHots, px, py);
      if m < 0 && px >= 10.0 && px <= 340.0 && py >= 338.0 && py <= 850.0 {
        return;
      }
      let does = m >= 0 ? this.m_menuHots[m].id : 0;
      this.m_menu = false;
      this.DrawOver();
      if does > 0 {
        this.Press();
        this.Ask(does);
        return;
      }
      if px >= 10.0 && px <= 121.0 && py >= 862.0 && py <= 895.0 {
        this.DrawFront();
        return;
      }
    }
    let w = this.Under(px, py);
    if !IsDefined(w) {
      this.Write(0);
      let h = this.Find(this.m_hots, px, py);
      if h >= 0 {
        this.Press();
        this.Ask(this.m_hots[h].id);
      }
      return;
    }
    this.Raise(w);
    let lx = px - (w.max ? 72.0 : w.x);
    let ly = py - (w.max ? 0.0 : w.y);
    let i = this.Find(w.hots, lx, ly);
    if i >= 0 {
      this.Press();
      let id = w.hots[i].id;
      this.Act(w, id);
      return;
    }
    if !w.max {
      let edge = (lx > w.w - 9.0 ? 1 : 0) + (ly > w.h - 9.0 ? 2 : 0);
      if edge > 0 || ly < 31.0 {
        this.m_grab = edge == 0 ? 1 : edge + 1;
        this.m_grabX = edge == 0 ? lx : w.w - lx;
        this.m_grabY = edge == 0 ? ly : w.h - ly;
        return;
      }
    }
    // into what is written in
    this.Write(w.id == 2 || w.id == 4 ? w.id : 0);
  }

  /// the button comes up
  public func Grip(down: Bool, x: Float, y: Float) -> Void {
    if this.m_grab > 0 && !down {
      this.m_grab = 0;
      let w = this.Top();
      if IsDefined(w) && this.m_phase == 2 { CPLog("vanta", s"\(CPVanta.Title(w.id)) at \(RoundF(w.x)), \(RoundF(w.y)), \(RoundF(w.w)) x \(RoundF(w.h))"); }
    }
  }

  private final func Drag() {
    let w = this.Top();
    if !IsDefined(w) {
      this.m_grab = 0;
      return;
    }
    if this.m_grab == 1 {
      w.x = ClampF(this.m_x - this.m_grabX, 72.0, 1600.0 - w.w);
      w.y = ClampF(this.m_y - this.m_grabY, 0.0, 856.0 - w.h);
      if IsDefined(w.panel) { w.panel.SetMargin(218.13 + w.x * 2.1266, 84.23 + w.y * 2.1266, 0.0, 0.0); }
      return;
    }
    let least = CPVanta.Least(w.id);
    let a = w.w;
    let b = w.h;
    if this.m_grab != 3 { a = ClampF(this.m_x - w.x + this.m_grabX, least.X, 1600.0 - w.x); }
    if this.m_grab != 2 { b = ClampF(this.m_y - w.y + this.m_grabY, least.Y, 856.0 - w.y); }
    if AbsF(a - w.w) + AbsF(b - w.h) > 3.0 {
      w.w = a;
      w.h = b;
      this.DrawWin(w);
    }
  }

  public func Hot(k: EInputKey) -> Bool {
    if this.m_phase != 2 || !this.m_d.power || this.m_bootAt > 0.0 {
      if this.m_phase == 2 && !this.m_d.power && Equals(k, EInputKey.IK_F) { this.Start(); }
      return true;
    }
    let up = Equals(k, EInputKey.IK_MouseWheelUp) || Equals(k, EInputKey.IK_Up) || Equals(k, EInputKey.IK_Pad_DigitUp) || Equals(k, EInputKey.IK_Left) || Equals(k, EInputKey.IK_Pad_DigitLeft);
    let down = Equals(k, EInputKey.IK_MouseWheelDown) || Equals(k, EInputKey.IK_Down) || Equals(k, EInputKey.IK_Pad_DigitDown) || Equals(k, EInputKey.IK_Right) || Equals(k, EInputKey.IK_Pad_DigitRight);
    let w = Equals(k, EInputKey.IK_MouseWheelUp) || Equals(k, EInputKey.IK_MouseWheelDown) ? this.Under(this.m_x, this.m_y) : this.Top();
    if !IsDefined(w) {
      return true;
    }
    if up || down {
      let by = up ? -1 : 1;
      if w.id == 0 && this.m_d.part == 0 { this.Act(w, 20 + (this.m_d.cam + 19 + by) % 19); }
      if w.id == 0 && this.m_d.part == 1 { this.Act(w, 50 + Max(0, Min(8, this.m_d.level + by))); }
      if w.id == 6 && ArraySize(this.m_d.tabs) > 0 { this.Act(w, up ? 15 : 16); }
      return true;
    }
    if w.id == 0 && this.m_d.part == 0 && (Equals(k, EInputKey.IK_Enter) || Equals(k, EInputKey.IK_F)) { this.Act(w, 40); }
    if w.id == 3 {
      let n = CPVanta.CalcKey(k);
      if n >= 0 { this.Act(w, 10 + n); }
    }
    return true;
  }

  private final static func CalcKey(k: EInputKey) -> Int32 {
    let n = EnumInt(k) - EnumInt(EInputKey.IK_0);
    if n >= 0 && n <= 9 { return n; }
    n = EnumInt(k) - EnumInt(EInputKey.IK_NumPad0);
    if n >= 0 && n <= 9 { return n; }
    switch k {
      case EInputKey.IK_Enter:
      case EInputKey.IK_Equals: return 19;
      case EInputKey.IK_Backspace: return 20;
      case EInputKey.IK_Delete: return 11;
      case EInputKey.IK_Period:
      case EInputKey.IK_NumPeriod: return 18;
      case EInputKey.IK_NumPlus: return 13;
      case EInputKey.IK_Minus:
      case EInputKey.IK_NumMinus: return 14;
      case EInputKey.IK_NumStar: return 15;
      case EInputKey.IK_Slash:
      case EInputKey.IK_NumSlash: return 16;
    }
    return -1;
  }

  private final func Press() {
    this.sys.Palm().Sound(0);
  }

  // ------------------------------------------------------------------ writing
  public final func Typing() -> Bool = this.m_phase == 2 && this.m_type > 0

  /// the keys write there (0: they do what they always do)
  private final func Write(into: Int32) {
    if into == this.m_type {
      return;
    }
    let was = this.m_type;
    this.m_type = into;
    let ui = GameInstance.GetUISystem(this.sys.Game());
    if was == 0 { ui.PushGameContext(UIGameContext.ModalPopup); }
    if into == 0 { ui.PopGameContext(UIGameContext.ModalPopup); }
    if this.m_phase == 2 {
      this.Again2(was);
      this.Again2(into);
    }
  }

  private final func Again2(id: Int32) {
    let w = id > 0 ? this.Win(id) : null;
    if IsDefined(w) && IsDefined(w.panel) { this.DrawWin(w); }
  }

  /// a key that goes down while one writes; false: it does not write (the mouse)
  public final func Type(k: EInputKey, shift: Bool) -> Bool {
    if Equals(k, EInputKey.IK_LeftMouse) || Equals(k, EInputKey.IK_RightMouse) || Equals(k, EInputKey.IK_MiddleMouse) || Equals(k, EInputKey.IK_MouseWheelUp) || Equals(k, EInputKey.IK_MouseWheelDown) || Equals(k, EInputKey.IK_Pad_A_CROSS) || Equals(k, EInputKey.IK_Pad_B_CIRCLE) {
      return false;
    }
    let d = this.m_d;
    if Equals(k, EInputKey.IK_Escape) {
      d.draft = "";
      this.Write(0);
      return true;
    }
    let c = CPVanta.Letter(k, shift);
    let back = Equals(k, EInputKey.IK_Backspace);
    let go = Equals(k, EInputKey.IK_Enter);
    switch this.m_type {
      case 2:
        if go { c = "\n"; }
        if back { d.notes = StrLeft(d.notes, Max(0, StrLen(d.notes) - 1)); }
        if NotEquals(c, "") && StrLen(d.notes) < 3000 { d.notes += c; }
        break;
      case 4:
        if go {
          this.Command(d.input);
          break;
        }
        if Equals(k, EInputKey.IK_Up) || Equals(k, EInputKey.IK_Down) {
          d.pastAt = Max(0, Min(ArraySize(d.past), d.pastAt + (Equals(k, EInputKey.IK_Up) ? -1 : 1)));
          d.input = d.pastAt < ArraySize(d.past) ? d.past[d.pastAt] : "";
        }
        if back { d.input = StrLeft(d.input, Max(0, StrLen(d.input) - 1)); }
        if NotEquals(c, "") && StrLen(d.input) < 72 { d.input += c; }
        break;
      case 6:
        if go {
          let to = d.draft;
          d.draft = "";
          this.m_type = 2;
          this.Write(0);
          this.Visit(to);
          break;
        }
        if back { d.draft = StrLeft(d.draft, Max(0, StrLen(d.draft) - 1)); }
        if NotEquals(c, "") && StrLen(d.draft) < 72 { d.draft += c; }
        break;
    }
    if this.m_type > 0 { this.Again2(this.m_type); }
    return true;
  }

  /// what a key writes
  public final static func Letter(k: EInputKey, shift: Bool) -> String {
    let c = EnumInt(k);
    if c >= 65 && c <= 90 { return StrMid(shift ? "ABCDEFGHIJKLMNOPQRSTUVWXYZ" : "abcdefghijklmnopqrstuvwxyz", c - 65, 1); }
    if c >= 48 && c <= 57 { return StrMid(shift ? ")!@#$%^&*(" : "0123456789", c - 48, 1); }
    let n = c - EnumInt(EInputKey.IK_NumPad0);
    if n >= 0 && n <= 9 { return StrMid("0123456789", n, 1); }
    switch k {
      case EInputKey.IK_Space: return " ";
      case EInputKey.IK_Comma: return shift ? "<" : ",";
      case EInputKey.IK_Period: return shift ? ">" : ".";
      case EInputKey.IK_Slash: return shift ? "?" : "/";
      case EInputKey.IK_Minus: return shift ? "_" : "-";
      case EInputKey.IK_Equals: return shift ? "+" : "=";
      case EInputKey.IK_Semicolon: return shift ? ":" : ";";
      case EInputKey.IK_SingleQuote: return shift ? "\"" : "'";
      case EInputKey.IK_LeftBracket: return shift ? "{" : "[";
      case EInputKey.IK_RightBracket: return shift ? "}" : "]";
      case EInputKey.IK_NumPeriod: return ".";
      case EInputKey.IK_NumSlash: return "/";
      case EInputKey.IK_NumMinus: return "-";
      case EInputKey.IK_NumPlus: return "+";
      case EInputKey.IK_NumStar: return "*";
    }
    return "";
  }

  // ------------------------------------------------------------------ the windows
  public final static func Title(id: Int32) -> String {
    let all = ["Palace", "Shards", "Notes", "Calc", "Terminal", "Sysmon", "Glint", "SPLICE", "Display", "Shard viewer"];
    return all[id];
  }

  /// its sign, as the picture's is called
  private final static func Sign(id: Int32) -> String {
    let all = ["palace", "files", "notes", "calc", "term", "mon", "web", "splice", "set", "view"];
    return all[id];
  }

  private final static func Size(id: Int32) -> Vector2 {
    let w: array<Float> = [940.0, 640.0, 520.0, 300.0, 640.0, 600.0, 920.0, 940.0, 460.0, 520.0];
    let h: array<Float> = [640.0, 420.0, 380.0, 430.0, 380.0, 430.0, 600.0, 640.0, 360.0, 420.0];
    let v: Vector2;
    v.X = w[id];
    v.Y = h[id];
    return v;
  }

  private final static func Least(id: Int32) -> Vector2 {
    let w: array<Float> = [820.0, 420.0, 300.0, 260.0, 380.0, 420.0, 620.0, 900.0, 420.0, 320.0];
    let h: array<Float> = [558.0, 260.0, 200.0, 380.0, 220.0, 320.0, 360.0, 613.0, 320.0, 220.0];
    let v: Vector2;
    v.X = w[id];
    v.Y = h[id];
    return v;
  }

  private final func Win(id: Int32) -> ref<CPWin> {
    let i = 0;
    while i < ArraySize(this.m_d.wins) {
      if this.m_d.wins[i].id == id { return this.m_d.wins[i]; }
      i += 1;
    }
    return null;
  }

  /// the one in front
  private final func Top() -> ref<CPWin> {
    let i = ArraySize(this.m_d.wins) - 1;
    while i >= 0 {
      if !this.m_d.wins[i].min { return this.m_d.wins[i]; }
      i -= 1;
    }
    return null;
  }

  /// the one at a point of the page
  private final func Under(x: Float, y: Float) -> ref<CPWin> {
    let i = ArraySize(this.m_d.wins) - 1;
    while i >= 0 && x >= 72.0 && y <= 856.0 {
      let w = this.m_d.wins[i];
      if !w.min {
        if w.max || x >= w.x && x <= w.x + w.w && y >= w.y && y <= w.y + w.h { return w; }
      }
      i -= 1;
    }
    return null;
  }

  private final func Raise(w: ref<CPWin>) {
    if Equals(this.Top(), w) {
      return;
    }
    ArrayRemove(this.m_d.wins, w);
    ArrayPush(this.m_d.wins, w);
    if this.m_type > 0 && this.m_type != w.id { this.Write(0); }
    this.DrawWins();
  }

  public final func Launch(id: Int32) {
    if id < 0 || id > 9 {
      return;
    }
    let w = this.Win(id);
    if !IsDefined(w) {
      let n = ArraySize(this.m_d.wins);
      let size = CPVanta.Size(id);
      w = new CPWin();
      w.id = id;
      w.w = size.X;
      w.h = size.Y;
      w.x = MinF(132.0 + Cast<Float>((n * 36) % 300), 1600.0 - w.w);
      w.y = MinF(40.0 + Cast<Float>((n * 30) % 220), 856.0 - w.h);
      w.key = -1;
      ArrayPush(this.m_d.wins, w);
      if id == 6 && ArraySize(this.m_d.tabs) == 0 { this.NewTab("vanta://home"); }
      CPLog("vanta", s"\(CPVanta.Title(id)) opened");
    } else {
      w.min = false;
      ArrayRemove(this.m_d.wins, w);
      ArrayPush(this.m_d.wins, w);
    }
    this.Write(id == 2 || id == 4 ? id : 0);
    this.DrawWins();
  }

  private final func Shut(w: ref<CPWin>) {
    if this.m_type == w.id { this.Write(0); }
    ArrayRemove(this.m_d.wins, w);
    this.DrawWins();
    CPLog("vanta", s"\(CPVanta.Title(w.id)) closed");
  }

  /// what the dock, the bar and the start menu do: 1 to 10 a program, 20 off, 21 the menu, 22 away, 30 + a window on the bar
  public final func Ask(id: Int32) {
    if id >= 1 && id <= 10 { this.Launch(id - 1); }
    if id == 20 {
      this.m_d.power = false;
      this.Write(0);
      CPLog("vanta", s"console \(this.m_desk + 1) shut down");
      this.Cover();
    }
    if id == 21 {
      this.m_menu = true;
      this.DrawOver();
      this.DrawFront();
    }
    if id == 22 { this.Close(); }
    if id >= 30 && id < 40 {
      let w = this.Win(id - 30);
      if IsDefined(w) {
        if !w.min && Equals(this.Top(), w) {
          w.min = true;
          if this.m_type == w.id { this.Write(0); }
          this.DrawWins();
        } else {
          this.Launch(w.id);
        }
      }
    }
  }

  /// what is clicked in a window: 1 to 3 its own buttons, the rest its program's
  public final func Act(w: ref<CPWin>, id: Int32) {
    let d = this.m_d;
    switch id {
      case 1:
        w.min = true;
        if this.m_type == w.id { this.Write(0); }
        this.DrawWins();
        return;
      case 2:
        w.max = !w.max;
        this.DrawWin(w);
        return;
      case 3: this.Shut(w); return;
    }
    switch w.id {
      case 0:
        if id >= 10 && id < 13 { d.part = id - 10; }
        if id >= 20 && id < 39 { d.cam = id - 20; }
        if id >= 50 && id < 59 { d.level = id - 50; }
        if id == 40 {
          let cam = d.cam;
          CPLog("vanta", s"to camera \(cam + 1)");
          this.Close();
          this.m_back = true;
          this.sys.Cameras().Watch(cam);
          return;
        }
        break;
      case 1: this.Files(id); break;
      case 3:
        w.key = id - 10;
        w.keyAt = this.sys.Now();
        d.calc.Press(id - 10);
        break;
      case 5:
        if id >= 10 && id < 20 && !ArrayContains(d.dead, id - 10) {
          ArrayPush(d.dead, id - 10);
          CPLog("vanta", s"process \(id - 10) ended");
        }
        break;
      case 6: this.Browse(w, id); break;
      case 7: this.Play(id); break;
      case 8:
        if id >= 10 && id < 13 {
          d.wall = id - 10;
          this.DrawBase();
        }
        if id >= 20 && id < 24 {
          d.accent = id - 20;
          this.Paint();
          this.DrawAll();
          return;
        }
        break;
    }
    if this.m_phase == 2 && IsDefined(w.panel) { this.DrawWin(w); }
  }

  // ------------------------------------------------------------------ the page's pieces
  private final static func Dark() -> HDRColor = CPScreen.Col(0.102, 0.016, 0.031)
  private final static func Mute() -> HDRColor = CPScreen.Col(0.498, 0.647, 0.671)
  private final static func Green() -> HDRColor = CPScreen.Col(0.302, 1.0, 0.604)
  private final static func Amber() -> HDRColor = CPScreen.Col(1.0, 0.753, 0.290)
  private final static func Black() -> HDRColor = CPScreen.Col(0.0, 0.0, 0.0)
  /// SPLICE's own
  private final static func Sea(k: Int32) -> HDRColor {
    switch k {
      case 0: return CPScreen.Col(0.306, 0.545, 0.576);        // its small words
      case 1: return CPScreen.Col(0.075, 0.322, 0.353);        // its lines
      case 2: return CPScreen.Col(0.114, 0.361, 0.388);        // an empty place
      case 3: return CPScreen.Col(0.624, 0.914, 0.941);        // a pair
      case 4: return CPScreen.Col(0.094, 0.247, 0.267);        // one that is used
      case 5: return CPScreen.Col(0.914, 0.996, 1.0);          // one on the lit line, a payload's name
      case 6: return CPScreen.Col(0.012, 0.125, 0.141);        // words on the bright
    }
    return CPScreen.Col(0.024, 0.118, 0.133);
  }

  /// the accent's colours (the multiplayer desktop's os.css)
  private final func Paint() {
    this.m_red = CPScreen.Col(1.0, 0.169, 0.271);
    this.m_red2 = CPScreen.Col(0.702, 0.075, 0.165);
    this.m_dim = CPScreen.Col(0.361, 0.059, 0.106);
    this.m_cyan = CPScreen.Col(0.204, 0.945, 1.0);
    this.m_cyan2 = CPScreen.Col(0.102, 0.663, 0.722);
    this.m_text = CPScreen.Col(0.749, 0.973, 1.0);
    switch this.m_d.accent {
      case 1:
        this.m_red = CPScreen.Col(0.204, 0.945, 1.0);
        this.m_red2 = CPScreen.Col(0.078, 0.541, 0.588);
        this.m_dim = CPScreen.Col(0.047, 0.227, 0.251);
        this.m_cyan = CPScreen.Col(1.0, 0.302, 0.416);
        this.m_cyan2 = CPScreen.Col(0.761, 0.165, 0.267);
        this.m_text = CPScreen.Col(1.0, 0.851, 0.871);
        break;
      case 2:
        this.m_red = CPScreen.Col(0.753, 0.294, 1.0);
        this.m_red2 = CPScreen.Col(0.478, 0.133, 0.710);
        this.m_dim = CPScreen.Col(0.227, 0.071, 0.341);
        break;
      case 3:
        this.m_red = CPScreen.Col(1.0, 0.690, 0.169);
        this.m_red2 = CPScreen.Col(0.710, 0.427, 0.071);
        this.m_dim = CPScreen.Col(0.302, 0.176, 0.039);
        break;
    }
  }

  /// where the next pieces go: into a panel, x y w h of the page's units (or the window's) grow by `zoom` from a point
  private final func At(into: ref<inkCompoundWidget>, x: Float, y: Float, zoom: Float) {
    this.m_into = into;
    this.m_ox = x;
    this.m_oy = y;
    this.m_zoom = zoom;
  }

  private final func Set(w: ref<inkWidget>, x: Float, y: Float) {
    w.SetAnchor(inkEAnchor.TopLeft);
    w.SetMargin((this.m_ox + x * this.m_zoom) * 2.1266, (this.m_oy + y * this.m_zoom) * 2.1266, 0.0, 0.0);
  }

  /// How much of a thing one sees through is meant the way a web page means it: a tenth of white on black is a tenth of the way to white. The game mixes
  /// light instead: there a tenth of white is a third of the way, and what should be a breath of colour is a bright plate (seen in its picture,
  /// 2 January 2027). What has to be given to the game to get what the page shows, over the desktop's own dark (over a picture, if it darkens)
  public final static func Through(col: HDRColor, opacity: Float) -> Float {
    if opacity <= 0.0 || opacity >= 0.999 {
      return opacity;
    }
    let c = MaxF(col.Red, MaxF(col.Green, col.Blue));
    let under = c > 0.2 ? 0.035 : 0.5;
    let a = PowF(under, 2.2);
    let b = PowF(c, 2.2);
    return CPGeo.Clamp01((PowF(c * opacity + under * (1.0 - opacity), 2.2) - a) / (b - a));
  }

  private final func Box(x: Float, y: Float, w: Float, h: Float, col: HDRColor, opacity: Float) -> ref<inkRectangle> {
    let r = this.sys.Screen().Rect(this.m_into, n"box", col, CPVanta.Through(col, opacity));
    r.SetAnchorPoint(0.0, 0.0);
    this.Set(r, x, y);
    r.SetSize(w * this.m_zoom * 2.1266, h * this.m_zoom * 2.1266);
    return r;
  }

  private final func Frame(x: Float, y: Float, w: Float, h: Float, col: HDRColor, opacity: Float) {
    this.Box(x, y, w, 1.0, col, opacity);
    this.Box(x, y + h - 1.0, w, 1.0, col, opacity);
    this.Box(x, y + 1.0, 1.0, h - 2.0, col, opacity);
    this.Box(x + w - 1.0, y + 1.0, 1.0, h - 2.0, col, opacity);
  }

  /// a line between two points
  private final func Stroke(r: ref<inkRectangle>, x0: Float, y0: Float, x1: Float, y1: Float, thick: Float) {
    let l = SqrtF((x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0));
    r.SetAnchorPoint(0.5, 0.5);
    this.Set(r, (x0 + x1) * 0.5, (y0 + y1) * 0.5);
    r.SetSize((l + thick * 0.5) * this.m_zoom * 2.1266, thick * this.m_zoom * 2.1266);
    r.SetRotation(CPGeo.Atan2(y1 - y0, x1 - x0));
  }

  /// words; y: the middle of the line; size: the page's own (the interface's typeface is a fifth bigger for the same); how: 0 from x on, 1 round x, 2 up to x
  private final func Say(x: Float, y: Float, text: String, size: Float, style: CName, col: HDRColor, opt how: Int32) -> ref<inkText> {
    let t = this.sys.Screen().Label(this.m_into, n"say", RoundF(size * 1.2 * this.m_zoom * 2.1266), style, col);
    t.SetAnchorPoint(how == 0 ? 0.0 : (how == 1 ? 0.5 : 1.0), 0.5);
    this.Set(t, x, y);
    t.SetText(text);
    return t;
  }

  /// a picture; its sheet: 0 the monitor, 1 the signs and drawings, 2 the cameras, 3 the other wallpapers
  private final func Pic(sheet: Int32, part: String, x: Float, y: Float, w: Float, h: Float, opt tint: HDRColor, opt opacity: Float) -> ref<inkImage> {
    let i = new inkImage();
    i.SetName(n"pic");
    switch sheet {
      case 0: i.SetAtlasResource(r"crystal_palace\\ui\\vanta_room.inkatlas"); break;
      case 1: i.SetAtlasResource(r"crystal_palace\\ui\\vanta.inkatlas"); break;
      case 2: i.SetAtlasResource(r"crystal_palace\\ui\\vanta_cams.inkatlas"); break;
      default: i.SetAtlasResource(r"crystal_palace\\ui\\vanta_walls.inkatlas"); break;
    }
    i.SetTexturePart(StringToName(part));
    i.SetAnchorPoint(0.0, 0.0);
    this.Set(i, x, y);
    i.SetSize(w * this.m_zoom * 2.1266, h * this.m_zoom * 2.1266);
    let col = tint.Alpha > 0.0 ? tint : CPScreen.White();
    i.SetTintColor(col);
    i.SetOpacity(opacity > 0.0 ? CPVanta.Through(col, opacity) : 1.0);
    i.Reparent(this.m_into);
    return i;
  }

  /// a sign of the desktop's (signs without a colour of their own are white: tinted)
  private final func Icon(name: String, x: Float, y: Float, size: Float, opt tint: HDRColor, opt opacity: Float) {
    this.Pic(1, (size > 24.0 ? "b_" : "s_") + name, x, y, size, size, tint, opacity);
  }

  /// the light round a window, or its shadow (two kinds of picture: light spreads otherwise than shade)
  private final func Halo(w: Float, h: Float, col: HDRColor, opacity: Float, opt down: Float) {
    let k = MaxF(col.Red, MaxF(col.Green, col.Blue)) > 0.2 ? "g_" : "d_";
    this.Pic(1, k + "tl", -24.0, -24.0 + down, 24.0, 24.0, col, opacity);
    this.Pic(1, k + "tr", w, -24.0 + down, 24.0, 24.0, col, opacity);
    this.Pic(1, k + "bl", -24.0, h + down, 24.0, 24.0, col, opacity);
    this.Pic(1, k + "br", w, h + down, 24.0, 24.0, col, opacity);
    this.Pic(1, k + "t", 0.0, -24.0 + down, w, 24.0, col, opacity);
    this.Pic(1, k + "b", 0.0, h + down, w, 24.0, col, opacity);
    this.Pic(1, k + "l", -24.0, down, 24.0, h, col, opacity);
    this.Pic(1, k + "r", w, down, 24.0, h, col, opacity);
  }

  /// a stretch from one colour to another, from the left to the right
  private final func Blend(x: Float, y: Float, w: Float, h: Float, a: HDRColor, b: HDRColor, n: Int32) {
    let i = 0;
    while i < n {
      let u = Cast<Float>(i) / Cast<Float>(n - 1);
      let wide = w / Cast<Float>(n);
      this.Box(x + wide * Cast<Float>(i), y, wide + (i < n - 1 ? 0.5 : 0.0), h, CPScreen.Col(a.Red + (b.Red - a.Red) * u, a.Green + (b.Green - a.Green) * u, a.Blue + (b.Blue - a.Blue) * u), 1.0);
      i += 1;
    }
  }

  /// what can be clicked, in the window that is drawn
  private final func Spot(id: Int32, x: Float, y: Float, w: Float, h: Float) {
    let q: CPHot;
    q.id = id;
    q.x = this.m_ox + x * this.m_zoom;
    q.y = this.m_oy + y * this.m_zoom;
    q.w = w * this.m_zoom;
    q.h = h * this.m_zoom;
    ArrayPush(this.m_w.hots, q);
  }

  /// and outside the windows
  private final func Place(id: Int32, x: Float, y: Float, w: Float, h: Float, opt menu: Bool) {
    let q: CPHot;
    q.id = id;
    q.x = x;
    q.y = y;
    q.w = w;
    q.h = h;
    if menu { ArrayPush(this.m_menuHots, q); } else { ArrayPush(this.m_hots, q); }
  }

  private final func Find(hots: array<CPHot>, x: Float, y: Float) -> Int32 {
    let i = ArraySize(hots) - 1;
    while i >= 0 {
      let q = hots[i];
      if x >= q.x && x <= q.x + q.w && y >= q.y && y <= q.y + q.h { return i; }
      i -= 1;
    }
    return -1;
  }

  /// how long words are in the page's units
  public final func Long(text: String, size: Float) -> Float {
    if ArraySize(this.m_wide) == 0 {
      this.m_wide = CPVantaData.Wide();
      this.m_letters = CPVantaData.Letters();
    }
    let sum = 0.0;
    let i = 0;
    while i < StrLen(text) {
      let k = StrFindFirst(this.m_letters, StrMid(text, i, 1));
      if k >= 0 { sum += this.m_wide[k]; } else { sum += 0.55; }
      i += 1;
    }
    return sum * size * 1.2;
  }

  /// lines that are not longer than `wide`, broken between the words
  public final func Fold(text: String, size: Float, wide: Float) -> array<String> {
    let out: array<String>;
    let rows = StrSplit(text, "\n", true);
    let i = 0;
    while i < ArraySize(rows) {
      let row = rows[i];
      if this.Long(row, size) <= wide {
        ArrayPush(out, row);
      } else {
        let words = StrSplit(row, " ", true);
        let line = "";
        let sofar = 0.0;
        let blank = this.Long(" ", size);
        let k = 0;
        while k < ArraySize(words) {
          let word = words[k];
          let l = this.Long(word, size);
          if k > 0 && sofar + blank + l > wide && NotEquals(line, "") {
            ArrayPush(out, line);
            line = "";
            sofar = 0.0;
          } else {
            if k > 0 {
              line += " ";
              sofar += blank;
            }
          }
          while l > wide {
            // (a word longer than the line)
            let n = StrLen(word) - 1;
            while n > 1 && this.Long(StrLeft(word, n), size) > wide - sofar { n -= 1; }
            ArrayPush(out, line + StrLeft(word, n));
            word = StrRight(word, StrLen(word) - n);
            line = "";
            sofar = 0.0;
            l = this.Long(word, size);
          }
          line += word;
          sofar += l;
          k += 1;
        }
        ArrayPush(out, line);
      }
      i += 1;
    }
    return out;
  }

  /// cut to a length
  private final func Cut(text: String, size: Float, wide: Float) -> String {
    if this.Long(text, size) <= wide { return text; }
    let n = StrLen(text) - 1;
    while n > 1 && this.Long(StrLeft(text, n) + " ..", size) > wide { n -= 1; }
    return StrLeft(text, n) + " ..";
  }

  /// what the pointer is on lights up
  private final func Look() {
    let lit: ref<inkRectangle>;
    let q: CPHot;
    let inside = this.m_menu && this.m_x >= 10.0 && this.m_x <= 340.0 && this.m_y >= 338.0 && this.m_y <= 850.0;
    let w = inside || this.m_bootAt > 0.0 || !this.m_d.power ? null : this.Under(this.m_x, this.m_y);
    if inside {
      let i = this.Find(this.m_menuHots, this.m_x, this.m_y);
      if i >= 0 {
        q = this.m_menuHots[i];
        lit = this.m_menuGlow;
      }
    } else {
      if IsDefined(w) {
        let i = this.Find(w.hots, this.m_x - (w.max ? 72.0 : w.x), this.m_y - (w.max ? 0.0 : w.y));
        if i >= 0 {
          q = w.hots[i];
          lit = w.glow;
        }
      } else {
        let i = this.m_d.power && this.m_bootAt <= 0.0 ? this.Find(this.m_hots, this.m_x, this.m_y) : -1;
        if i >= 0 {
          q = this.m_hots[i];
          lit = this.m_glow;
        }
      }
    }
    if IsDefined(this.m_lit) && NotEquals(this.m_lit, lit) { this.m_lit.SetVisible(false); }
    this.m_lit = lit;
    if IsDefined(lit) {
      lit.SetMargin(q.x * 2.1266, q.y * 2.1266, 0.0, 0.0);
      lit.SetSize(q.w * 2.1266, q.h * 2.1266);
      lit.SetVisible(true);
    }
  }

  private final func Glow(into: ref<inkCompoundWidget>) -> ref<inkRectangle> {
    let g = this.sys.Screen().Rect(into, n"glow", this.m_cyan, CPVanta.Through(this.m_cyan, 0.13));
    g.SetAnchor(inkEAnchor.TopLeft);
    g.SetAnchorPoint(0.0, 0.0);
    g.SetVisible(false);
    return g;
  }

  // ------------------------------------------------------------------ the desktop
  private final func Lay() {
    let s = this.sys.Screen();
    let page = s.Page(true);
    if !IsDefined(page) {
      CPLog("vanta", "no screen to open the desktop on");
      this.Close();
      return;
    }
    this.m_page = page;
    let m = s.Margin();
    let dark = s.Rect(page, n"room", CPScreen.Col(0.012, 0.004, 0.008), 0.97);
    dark.SetAnchor(inkEAnchor.TopLeft);
    dark.SetAnchorPoint(0.0, 0.0);
    dark.SetMargin(-m.X - 4.0, -m.Y - 4.0, 0.0, 0.0);
    dark.SetSize(3848.0 + 2.0 * m.X, 2168.0 + 2.0 * m.Y);
    this.m_base = this.Sheet(n"base");
    this.m_area = this.Sheet(n"windows");
    s.Put(this.m_area, 0.0, 0.0);
    this.m_front = this.Sheet(n"front");
    this.m_over = this.Sheet(n"over");
    this.m_cover = this.Sheet(n"cover");
    this.m_cursor = s.Panel(page, n"cursor", 80.0, 80.0);
    this.m_cursor.SetAnchor(inkEAnchor.TopLeft);
    this.m_cursor.SetAnchorPoint(0.0, 0.0);
    this.m_cursor.SetMargin(218.13 + this.m_x * 2.1266, 84.23 + this.m_y * 2.1266, 0.0, 0.0);
    this.Paint();
    // (the arrow in lines, under its picture)
    this.At(this.m_cursor, 0.0, 0.0, 1.0);
    this.Stroke(this.Box(0.0, 0.0, 1.0, 1.0, this.m_cyan, 1.0), 1.5, 1.5, 15.0, 8.5, 2.4);
    this.Stroke(this.Box(0.0, 0.0, 1.0, 1.0, this.m_cyan, 1.0), 1.5, 1.5, 7.0, 17.0, 2.4);
    this.Stroke(this.Box(0.0, 0.0, 1.0, 1.0, this.m_cyan, 1.0), 2.0, 2.0, 9.5, 10.5, 3.6);
    this.Pic(1, "cursor", -3.0, -2.0, 32.0, 32.0);
    page.SetOpacity(0.0);
    this.m_phase = 2;
    this.m_tickAt = 0.0;
    this.m_type = 0;
    this.DrawAll();
    if this.m_d.power {
      let w = this.Top();
      if IsDefined(w) && (w.id == 2 || w.id == 4) { this.Write(w.id); }
    } else {
      this.Start();
    }
    CPLog("vanta", s"console \(this.m_desk + 1): the desktop is up \(CPF(this.sys.Now() - this.m_since, 1)) s after F; the view \(this.sys.Felt().Still() ? "stands at the monitor" : "has not come"); \(ArraySize(this.m_d.wins)) windows");
  }

  private final func Sheet(name: CName) -> ref<inkCanvas> {
    let p = this.sys.Screen().Panel(this.m_page, name, 3403.0, 1914.0);
    this.sys.Screen().Put(p, 218.13, 84.23);
    return p;
  }

  private final func DrawAll() {
    this.DrawBase();
    this.DrawWins();
    this.DrawOver();
    this.Cover();
  }

  private final func DrawBase() {
    if !IsDefined(this.m_base) {
      return;
    }
    this.m_base.RemoveAllChildren();
    this.At(this.m_base, 0.0, 0.0, 1.0);
    // (the monitor in plain colours, under its picture)
    this.Box(-22.0, -22.0, 1644.0, 980.0, CPScreen.Col(0.055, 0.058, 0.068), 1.0);
    this.Box(0.0, 0.0, 1600.0, 900.0, CPScreen.Col(0.075, 0.016, 0.031), 1.0);
    this.Say(1496.0, 930.0, "LEAVE     C", 16.0, n"Semi-Bold", CPVanta.Mute());
    this.Pic(0, "room", -102.57, -39.606, 1805.412, 1015.544);
    if this.m_d.wall > 0 { this.Pic(3, this.m_d.wall == 1 ? "wall_grid" : "wall_skyline", 0.0, 0.0, 1600.0, 900.0); }
    this.m_clock = this.Say(1552.0, 82.0, this.Hour(), 74.0, n"Medium", this.m_cyan, 2);
    this.Say(1552.0, 131.0, this.Day(), 15.0, n"Medium", this.m_red, 2);
    // the console's state
    let d = this.m_d;
    this.Box(1252.0, 170.0, 300.0, 157.0, CPScreen.Col(0.047, 0.008, 0.020), 0.6);
    this.Frame(1252.0, 170.0, 300.0, 157.0, this.m_dim, 1.0);
    this.Say(1267.0, 191.0, "CONSOLE STATUS", 13.0, n"Medium", this.m_red);
    this.Box(1267.0, 203.0, 270.0, 1.0, this.m_dim, 1.0);
    let names = ["OPERATOR", "WAITING", "ICE", "ACCESS LOG", "CORE CLOCK"];
    let says = ["V", "0", d.vault ? "BREACHED" : "INTACT", d.ghost ? "SCRUBBED" : "RECORDING", d.fast ? "x2" : "x1"];
    let i = 0;
    while i < 5 {
      let y = 219.5 + 21.0 * Cast<Float>(i);
      let hot = i == 2 && d.vault || i == 3 && !d.ghost || i == 4 && d.fast;
      this.Say(1267.0, y, names[i], 13.0, n"Medium", CPVanta.Mute());
      this.Say(1537.0, y, says[i], 13.0, n"Medium", hot ? this.m_red : this.m_cyan, 2);
      i += 1;
    }
  }

  private final func DrawFront() {
    if !IsDefined(this.m_front) {
      return;
    }
    this.m_front.RemoveAllChildren();
    ArrayClear(this.m_hots);
    ArrayClear(this.m_spark);
    this.At(this.m_front, 0.0, 0.0, 1.0);
    // the dock
    let top = this.Top();
    this.Pic(1, "g_r", 72.0, 0.0, 16.0, 856.0, this.m_red, 1.0);
    this.Box(0.0, 0.0, 72.0, 856.0, CPScreen.Col(0.055, 0.010, 0.020), 0.96);
    this.Box(71.0, 0.0, 1.0, 856.0, this.m_red, 1.0);
    this.Icon("logo", 13.5, 12.0, 44.0);
    let i = 0;
    while i < 9 {
      let y = 74.0 + 60.0 * Cast<Float>(i);
      let open = IsDefined(this.Win(i));
      let on = open && IsDefined(top) && top.id == i;
      this.Box(10.5, y, 50.0, 50.0, this.m_cyan, on ? 0.14 : 0.05);
      this.Frame(10.5, y, 50.0, 50.0, on ? this.m_cyan : this.m_cyan2, 1.0);
      if open { this.Box(1.5, y + 13.0, 4.0, 24.0, this.m_cyan, 1.0); }
      this.Icon(CPVanta.Sign(i), 20.5, y + 10.0, 30.0);
      this.Place(i + 1, 10.5, y, 50.0, 50.0);
      i += 1;
    }
    this.Frame(10.5, 794.0, 50.0, 50.0, this.m_red, 1.0);
    this.Icon("power", 20.5, 804.0, 30.0, this.m_red);
    this.Place(20, 10.5, 794.0, 50.0, 50.0);
    // the bar
    this.Pic(1, "g_t", 0.0, 840.0, 1600.0, 16.0, this.m_red, 1.0);
    this.Box(0.0, 856.0, 1600.0, 44.0, CPScreen.Col(0.035, 0.008, 0.016), 0.97);
    this.Box(0.0, 856.0, 1600.0, 1.0, this.m_red, 1.0);
    this.Box(10.0, 862.5, 111.2, 32.0, this.m_red, this.m_menu ? 1.0 : 0.08);
    this.Frame(10.0, 862.5, 111.2, 32.0, this.m_red, 1.0);
    this.Icon("logo", 19.0, 867.5, 22.0);
    this.Say(49.0, 878.5, "VANTA", 13.0, n"Bold", this.m_menu ? CPVanta.Dark() : this.m_red);
    this.Place(21, 10.0, 862.5, 111.2, 32.0);
    let x = 135.2;
    let wide = MinF(120.0, 1105.0 / Cast<Float>(Max(1, ArraySize(this.m_d.wins))) - 6.0);
    i = 0;
    while i < 10 {
      let w = this.Win(i);
      if IsDefined(w) {
        let on = IsDefined(top) && top.id == i;
        this.Box(x, 862.5, wide, 32.0, this.m_cyan, on ? 0.16 : 0.04);
        this.Frame(x, 862.5, wide, 32.0, on ? this.m_cyan : this.m_cyan2, w.min ? 0.45 : 1.0);
        if on { this.Box(x + 1.0, 891.5, wide - 2.0, 2.0, this.m_cyan, 1.0); }
        this.Icon(CPVanta.Sign(i), x + 11.0, 869.5, 18.0, CPScreen.White(), w.min ? 0.55 : 1.0);
        let t = this.Say(x + 37.0, 878.5, this.Cut(CPVanta.Title(i), 13.0, wide - 42.0), 13.0, n"Medium", this.m_text);
        if w.min { t.SetOpacity(0.55); }
        this.Place(30 + i, x, 862.5, wide, 32.0);
        x += wide + 6.0;
      }
      i += 1;
    }
    this.Frame(1252.8, 863.5, 159.2, 30.0, this.m_red, 1.0);
    this.Box(1265.8, 874.5, 8.0, 8.0, this.m_red, 1.0);
    this.Say(1281.0, 878.5, "OPERATOR", 12.0, n"Medium", this.m_red);
    this.Say(1351.0, 878.5, "V", 12.0, n"Semi-Bold", this.m_cyan);
    this.Say(1365.0, 878.5, "(you)", 12.0, n"Medium", this.m_red);
    i = 0;
    while i < 8 {
      ArrayPush(this.m_spark, this.Box(1424.0 + 5.0 * Cast<Float>(i), 880.0, 3.0, 9.0, this.m_cyan, 0.85));
      i += 1;
    }
    this.Icon("net", 1474.0, 867.5, 18.0, this.m_cyan);
    this.Icon("vol", 1504.0, 867.5, 18.0, this.m_cyan);
    this.m_small = this.Say(1584.0, 878.5, this.Hour(), 15.0, n"Medium", this.m_text, 2);
    this.m_glow = this.Glow(this.m_front);
    this.m_lit = null;
  }

  /// the start menu, and what the desktop says
  private final func DrawOver() {
    if !IsDefined(this.m_over) {
      return;
    }
    this.m_over.RemoveAllChildren();
    ArrayClear(this.m_menuHots);
    this.m_menuGlow = null;
    this.m_lit = null;
    if this.m_menu {
      this.At(this.m_over, 10.0, 338.0, 1.0);
      this.Halo(330.0, 512.0, this.m_red, 1.0);
      this.Box(0.0, 0.0, 330.0, 512.0, CPScreen.Col(0.086, 0.020, 0.035), 0.97);
      this.Frame(0.0, 0.0, 330.0, 512.0, this.m_red, 1.0);
      this.Icon("logo", 17.0, 19.0, 36.0);
      this.Say(63.0, 30.0, "VANTA//OS", 14.0, n"Bold", this.m_red);
      this.Say(63.0, 46.0, "security console 4.2", 12.0, n"Medium", CPVanta.Mute());
      this.Box(13.0, 67.0, 304.0, 1.0, this.m_dim, 1.0);
      let i = 0;
      while i < 9 {
        let y = 68.0 + 38.0 * Cast<Float>(i);
        this.Icon(CPVanta.Sign(i), 19.0, y + 8.0, 22.0);
        this.Say(53.0, y + 19.0, CPVanta.Title(i), 14.0, n"Medium", this.m_text);
        this.Place(i + 1, 23.0, 338.0 + y, 304.0, 38.0, true);
        i += 1;
      }
      this.Box(13.0, 416.0, 304.0, 1.0, this.m_dim, 1.0);
      this.Icon("leave", 19.0, 431.0, 22.0, this.m_text);
      this.Say(53.0, 442.0, "Leave the console", 14.0, n"Medium", this.m_text);
      this.Place(22, 23.0, 761.0, 304.0, 38.0, true);
      this.Icon("power", 19.0, 469.0, 22.0, this.m_red);
      this.Say(53.0, 480.0, "Shut down", 14.0, n"Medium", this.m_red);
      this.Place(20, 23.0, 799.0, 304.0, 38.0, true);
      this.m_menuGlow = this.Glow(this.m_over);
    }
    if NotEquals(this.m_toast, "") {
      this.At(this.m_over, 0.0, 0.0, 1.0);
      let w = this.Long(this.m_toast, 13.0) + 35.0;
      this.Box(1576.0 - w, 802.0, w, 38.0, CPScreen.Col(0.047, 0.008, 0.020), 0.95);
      this.Box(1576.0 - w, 802.0, 3.0, 38.0, this.m_cyan, 1.0);
      this.Say(1595.0 - w, 821.0, this.m_toast, 13.0, n"Medium", this.m_text);
    }
  }

  private final func Toast(text: String) {
    this.m_toast = text;
    this.m_toastAt = this.sys.Now();
    this.DrawOver();
  }

  // ------------------------------------------------------------------ it starts, it is off
  public final func Start() {
    this.m_d.power = true;
    this.m_bootAt = this.sys.Now();
    this.m_bootIs = -1;
    CPLog("vanta", s"console \(this.m_desk + 1) starts");
    this.Cover();
  }

  /// what lies over the desktop while it starts (as long as the multiplayer one: 5.6 seconds), or when it is off
  private final func Cover() {
    if !IsDefined(this.m_cover) {
      return;
    }
    let t = this.sys.Now() - this.m_bootAt;
    let is = this.m_d.power ? (this.m_bootAt <= 0.0 || t > 5.6 ? 0 : (t < 2.6 ? 1 + Min(6, FloorF(t / 0.33)) : 20)) : 30;
    if is == 20 && IsDefined(this.m_bootBar) {
      this.m_bootBar.SetSize(514.0 * CPGeo.Clamp01((t - 2.6) / 2.4) * 2.1266, 4.0 * 2.1266);
      if t > 5.0 { this.m_cover.SetOpacity(CPGeo.Clamp01(1.0 - (t - 5.0) / 0.6)); }
    }
    if is == this.m_bootIs {
      return;
    }
    this.m_bootIs = is;
    this.m_bootBar = null;
    this.m_cover.RemoveAllChildren();
    this.m_cover.SetOpacity(1.0);
    if is == 0 {
      this.m_bootAt = 0.0;
      this.Look();
      return;
    }
    this.At(this.m_cover, 0.0, 0.0, 1.0);
    this.Box(0.0, 0.0, 1600.0, 900.0, CPScreen.Col(0.008, 0.0, 0.004), 1.0);
    if is == 30 {
      this.Pic(1, "h_logo", 710.0, 338.5, 180.0, 180.0, CPScreen.White(), 0.4);
      this.Say(800.0, 549.0, "STANDBY // PRESS [F] AT THE CONSOLE", 22.0, n"Medium", CPVanta.Mute(), 1);
      return;
    }
    if is == 20 {
      this.Pic(1, "h_logo", 690.0, 271.0, 220.0, 220.0);
      let x = 800.0 - (this.Long("VANTA", 66.0) + this.Long("//", 66.0) + this.Long("OS", 66.0) + 28.0) * 0.5;
      this.Say(x, 555.0, "VANTA", 64.0, n"Bold", this.m_red);
      x += this.Long("VANTA", 66.0) + 14.0;
      this.Say(x, 555.0, "//", 64.0, n"Bold", this.m_cyan);
      x += this.Long("//", 66.0) + 14.0;
      this.Say(x, 555.0, "OS", 64.0, n"Bold", this.m_red);
      this.Frame(540.0, 619.0, 520.0, 10.0, this.m_red, 1.0);
      this.m_bootBar = this.Box(543.0, 622.0, 1.0, 4.0, this.m_cyan, 1.0);
      return;
    }
    let what = ["VANTA BIOS 7.70  (c) 2077 Vanta Systems", "CPU: NEURAL-12 @ 7.7 GHz", "MEM: 64 GB phase-ram", "ICE: passive layer", "NET: uplink handshake", "CONSOLE: crystal palace security", "loading vanta kernel 4.2.77 ..."];
    let says = ["", "OK", "OK", "ARMED", "OK", "OPERATOR LOCK", ""];
    let i = 0;
    while i < is {
      let y = 64.0 + 28.0 * Cast<Float>(i);
      this.Say(64.0, y, what[i], 18.0, n"Medium", this.m_cyan);
      if NotEquals(says[i], "") { this.Say(443.0, y, says[i], 18.0, n"Semi-Bold", i == 5 ? CPVanta.Amber() : CPVanta.Green()); }
      i += 1;
    }
  }

  // ------------------------------------------------------------------ the windows are drawn
  private final func DrawWins() {
    if !IsDefined(this.m_area) {
      return;
    }
    this.m_area.RemoveAllChildren();
    let i = 0;
    while i < ArraySize(this.m_d.wins) {
      let w = this.m_d.wins[i];
      w.panel = null;
      if !w.min {
        let p = this.sys.Screen().Panel(this.m_area, n"window", 100.0, 100.0);
        w.panel = p;
        this.DrawWin(w);
      }
      i += 1;
    }
    this.DrawFront();
    this.Look();
  }

  private final func DrawWin(w: ref<CPWin>) {
    let p = w.panel;
    if !IsDefined(p) {
      return;
    }
    let ww = w.max ? 1528.0 : w.w;
    let hh = w.max ? 856.0 : w.h;
    this.sys.Screen().Put(p, 218.13 + (w.max ? 72.0 : w.x) * 2.1266, 84.23 + (w.max ? 0.0 : w.y) * 2.1266);
    if Equals(this.m_lit, w.glow) { this.m_lit = null; }
    p.SetSize(ww * 2.1266, hh * 2.1266);
    p.RemoveAllChildren();
    ArrayClear(w.hots);
    ArrayClear(w.links);
    ArrayClear(w.texts);
    ArrayClear(w.rects);
    w.at = 0.0;
    this.m_w = w;
    let on = Equals(this.Top(), w);
    this.At(p, 0.0, 0.0, 1.0);
    if !w.max {
      this.Halo(ww, hh, CPVanta.Black(), 1.0, 8.0);
      if on { this.Halo(ww, hh, this.m_red, 1.0); }
    }
    this.Box(0.0, 0.0, ww, hh, CPScreen.Col(0.086, 0.020, 0.035), 0.95);
    this.Frame(0.0, 0.0, ww, hh, on ? this.m_red : this.m_red2, 1.0);
    if on { this.Blend(1.0, 1.0, ww - 2.0, 30.0, this.m_red, this.m_red2, 16); } else { this.Box(1.0, 1.0, ww - 2.0, 30.0, this.m_dim, 1.0); }
    let ink = on ? CPVanta.Dark() : this.m_red;
    this.Icon(CPVanta.Sign(w.id), 11.0, 8.0, 16.0);
    this.Say(35.0, 16.0, StrUpper(CPVanta.Title(w.id)), 13.0, n"Bold", ink);
    let i = 0;
    while i < 3 {
      let x = ww - 83.0 + 28.0 * Cast<Float>(i);
      this.Frame(x, 6.0, 20.0, 20.0, ink, 1.0);
      if i == 0 { this.Box(x + 6.0, 18.0, 8.0, 1.6, ink, 1.0); }
      if i == 1 { this.Frame(x + 6.0, 12.0, 8.0, 8.0, ink, 1.0); }
      if i == 2 {
        this.Stroke(this.Box(0.0, 0.0, 1.0, 1.0, ink, 1.0), x + 6.0, 12.0, x + 14.0, 20.0, 1.6);
        this.Stroke(this.Box(0.0, 0.0, 1.0, 1.0, ink, 1.0), x + 14.0, 12.0, x + 6.0, 20.0, 1.6);
      }
      this.Spot(i + 1, x - 3.0, 3.0, 26.0, 26.0);
      i += 1;
    }
    switch w.id {
      case 0: this.DrawPalace(w, ww, hh); break;
      case 1: this.DrawFiles(ww, hh); break;
      case 2: this.DrawNotes(w, ww, hh); break;
      case 3: this.DrawCalc(w, ww, hh); break;
      case 4: this.DrawTerm(w, ww, hh); break;
      case 5: this.DrawMon(w, ww, hh); break;
      case 6: this.DrawWeb(w, ww, hh); break;
      case 7: this.DrawSplice(w, ww, hh); break;
      case 8: this.DrawSet(ww); break;
      case 9: this.DrawView(ww, hh); break;
    }
    this.At(p, 0.0, 0.0, 1.0);
    if !w.max {
      this.Box(ww - 13.0, hh - 1.0, 14.0, 2.0, this.m_cyan, 1.0);
      this.Box(ww - 1.0, hh - 13.0, 2.0, 14.0, this.m_cyan, 1.0);
    }
    w.glow = this.Glow(p);
    this.Live(w, this.sys.Now());
  }

  /// what is laid out in one size grows with its window
  private final func Grow(w: ref<CPWin>, ww: Float, hh: Float) {
    let size = CPVanta.Size(w.id);
    let z = MinF((ww - 2.0) / (size.X - 2.0), (hh - 32.0) / (size.Y - 32.0));
    this.At(w.panel, (ww - size.X * z) * 0.5, 31.0 - 31.0 * z + (hh - 32.0 - (size.Y - 32.0) * z) * 0.5, z);
  }

  // ------------------------------------------------------------------ PALACE
  private final func DrawPalace(w: ref<CPWin>, ww: Float, hh: Float) {
    this.Grow(w, ww, hh);
    let d = this.m_d;
    let names = ["CAMERAS", "STATION", "CHECKPOINTS"];
    let xs: array<Float> = [13.0, 131.5, 146.5, 121.6, 270.1, 174.4];
    let i = 0;
    while i < 3 {
      let on = d.part == i;
      this.Box(xs[i * 2], 39.0, xs[i * 2 + 1], 34.0, on ? this.m_red2 : CPVanta.Black(), on ? 1.0 : 0.3);
      this.Frame(xs[i * 2], 39.0, xs[i * 2 + 1], 34.0, on ? this.m_red : this.m_dim, 1.0);
      this.Say(xs[i * 2] + xs[i * 2 + 1] * 0.5, 56.5, names[i], 15.0, n"Semi-Bold", on ? CPScreen.Col(1.0, 0.914, 0.925) : CPVanta.Mute(), 1);
      this.Spot(10 + i, xs[i * 2], 39.0, xs[i * 2 + 1], 34.0);
      i += 1;
    }
    this.Box(1.0, 73.0, 938.0, 1.0, this.m_red2, 1.0);
    let n = CPVantaData.Guests();
    let all = 1;
    i = 0;
    while i < 9 {
      all += n[i];
      i += 1;
    }
    this.Box(818.0, 52.0, 8.0, 8.0, CPVanta.Green(), 1.0);
    this.Say(926.0, 56.0, s"\(all) ABOARD", 14.0, n"Medium", CPVanta.Mute(), 2);
    switch d.part {
      case 0: this.DrawCams(w); break;
      case 1: this.DrawStation(); break;
      case 2: this.DrawScans(); break;
    }
  }

  private final static func Two(n: Int32) -> String = s"\(n < 10 ? "0" : "")\(n)"

  private final func DrawCams(w: ref<CPWin>) {
    let c = CPVantaData.Cams();
    let cam = this.m_d.cam;
    this.Box(15.0, 88.0, 751.5, 422.7, CPScreen.Col(0.039, 0.008, 0.016), 1.0);
    this.Pic(2, s"cam\(CPVanta.Two(cam + 1))", 16.0, 89.0, 749.5, 420.7);
    this.Frame(15.0, 88.0, 751.5, 422.7, this.m_red2, 1.0);
    ArrayPush(w.texts, this.Say(752.5, 106.0, "REC", 14.0, n"Semi-Bold", this.m_red, 2));
    this.Say(784.5, 97.0, s"CAM\(CPVanta.Two(cam + 1))", 15.0, n"Medium", this.m_red);
    let name = this.Fold(c[cam * 2], 24.0, 142.0);
    let y = 124.0;
    let i = 0;
    while i < ArraySize(name) {
      this.Say(784.5, y, name[i], 24.0, n"Semi-Bold", this.m_text);
      y += 29.0;
      i += 1;
    }
    this.Say(784.5, y + 6.0, c[cam * 2 + 1], 16.0, n"Medium", CPVanta.Mute());
    this.Box(784.5, y + 36.0, 8.0, 8.0, CPVanta.Green(), 1.0);
    this.Say(800.5, y + 40.0, "ONLINE", 14.0, n"Medium", CPVanta.Green());
    this.Box(784.5, 410.7, 140.5, 46.0, this.m_cyan, 0.16);
    this.Frame(784.5, 410.7, 140.5, 46.0, this.m_cyan, 1.0);
    this.Say(854.7, 433.7, "WATCH LIVE", 16.0, n"Bold", this.m_cyan, 1);
    let help = this.Fold("The camera fills your screen. C brings you back.", 12.5, 142.0);
    i = 0;
    while i < ArraySize(help) {
      this.Say(784.5, 471.0 + 16.0 * Cast<Float>(i), help[i], 12.5, n"Medium", CPVanta.Mute());
      i += 1;
    }
    this.Spot(40, 784.5, 410.7, 140.5, 46.0);
    this.Spot(40, 15.0, 88.0, 751.5, 422.7);
    i = 0;
    while i < 19 {
      let x = 15.0 + 91.6 * Cast<Float>(i % 10);
      let yy = i < 10 ? 522.7 : 576.9;
      this.Box(x, yy, 85.6, 48.1, CPScreen.Col(0.039, 0.008, 0.016), 1.0);
      this.Pic(2, s"cam\(CPVanta.Two(i + 1))", x + 1.0, yy + 1.0, 83.6, 46.1, CPScreen.White(), i == cam ? 1.0 : 0.72);
      this.Frame(x, yy, 85.6, 48.1, i == cam ? this.m_cyan : this.m_dim, 1.0);
      this.Say(x + 5.0, yy + 9.5, CPVanta.Two(i + 1), 11.0, n"Semi-Bold", CPScreen.White());
      this.Spot(20 + i, x, yy, 85.6, 48.1);
      i += 1;
    }
  }

  private final func DrawStation() {
    let names = CPVantaData.Levels();
    let n = CPVantaData.Guests();
    let lvl = this.m_d.level;
    let here = this.m_desk == 0 ? 8 : 0;
    this.Pic(1, "station", 3.0, 76.0, 396.0, 564.0);
    let r = CPVantaData.Ring(lvl);
    this.Pic(1, s"ring\(lvl)", 15.0 + r[0], 88.0 + r[1], r[2], r[3]);
    // who is on it
    this.Say(407.0, 99.0, StrUpper(names[lvl]), 14.0, n"Semi-Bold", this.m_red);
    let p = CPVantaData.Places(lvl);
    let i = 0;
    while i * 2 + 1 < ArraySize(p) && i < 14 {
      let x = i < 7 ? 407.0 : 670.0;
      let y = 124.0 + 30.0 * Cast<Float>(i % 7);
      this.Box(x, y - 13.0, 2.0, 26.0, this.m_cyan2, 1.0);
      this.Say(x + 12.0, y, this.Cut(p[i * 2], 15.0, 205.0), 15.0, n"Medium", this.m_text);
      if NotEquals(p[i * 2 + 1], "0") { this.Say(x + 248.0, y, p[i * 2 + 1], 15.0, n"Medium", CPVanta.Mute(), 2); }
      i += 1;
    }
    this.Say(407.0, 340.0, "ALL LEVELS", 14.0, n"Semi-Bold", this.m_red);
    i = 0;
    while i < 9 {
      let y = 354.0 + 30.0 * Cast<Float>(i);
      if i == lvl { this.Box(407.0, y, 511.0, 29.0, this.m_cyan, 0.16); }
      this.Box(407.0, y + 29.0, 511.0, 1.0, this.m_dim, 1.0);
      this.Say(417.0, y + 14.5, names[i], 16.0, n"Medium", i == lvl ? this.m_cyan : this.m_text);
      if i == here { this.Say(850.0, y + 14.5, "YOU ARE HERE", 12.0, n"Semi-Bold", CPVanta.Amber(), 2); }
      this.Say(908.0, y + 14.5, IntToString(n[i] + (i == here ? 1 : 0)), 16.0, n"Semi-Bold", CPVanta.Amber(), 2);
      this.Spot(50 + i, 407.0, y, 511.0, 30.0);
      // (its ring in the drawing)
      let q = CPVantaData.Ring(i);
      this.Spot(50 + i, 15.0 + q[0], 88.0 + q[1], q[2], q[3]);
      i += 1;
    }
  }

  private final func DrawScans() {
    if ArraySize(this.m_scans) == 0 {
      this.Say(19.0, 114.0, "No scan yet. The three docks' checkpoints scan whoever walks through their gates.", 16.0, n"Medium", CPVanta.Mute());
      return;
    }
    let heads = ["TIME", "NAME", "CHECKPOINT", "RESULT"];
    let xs: array<Float> = [25.0, 174.0, 393.0, 731.0];
    let i = 0;
    while i < 4 {
      this.Say(xs[i], 105.0, heads[i], 13.0, n"Semi-Bold", this.m_red);
      i += 1;
    }
    this.Box(15.0, 121.0, 910.0, 1.0, this.m_red2, 1.0);
    i = 0;
    while i * 2 + 1 < ArraySize(this.m_scans) {
      let y = 141.0 + 39.0 * Cast<Float>(i);
      this.Say(xs[0], y, this.m_scans[i * 2], 16.0, n"Medium", this.m_text);
      this.Say(xs[1], y, "V", 16.0, n"Medium", this.m_text);
      this.Say(xs[2], y, this.m_scans[i * 2 + 1], 16.0, n"Medium", this.m_text);
      this.Say(xs[3], y, "CLEAR", 16.0, n"Medium", CPVanta.Green());
      this.Box(15.0, y + 19.0, 910.0, 1.0, this.m_dim, 1.0);
      i += 1;
    }
  }

  // ------------------------------------------------------------------ SHARDS
  private final static func Up(path: String) -> String {
    let n = StrLen(path) - 1;
    while n > 0 && NotEquals(StrMid(path, n, 1), "/") { n -= 1; }
    return n <= 0 ? "/" : StrLeft(path, n);
  }

  /// where a path leads from another: .. and . and what begins with /
  public final static func Walk(from: String, to: String) -> String {
    let all = StrBeginsWith(to, "/") ? to : from + "/" + to;
    let parts = StrSplit(all, "/", false);
    let out = "/";
    let i = 0;
    while i < ArraySize(parts) {
      let p = parts[i];
      if Equals(p, "..") {
        out = CPVanta.Up(out);
      } else {
        if NotEquals(p, "") && NotEquals(p, ".") { out = (Equals(out, "/") ? "" : out) + "/" + p; }
      }
      i += 1;
    }
    return out;
  }

  private final func Locked(path: String) -> Bool = !this.m_d.vault && StrBeginsWith(path, "/vault")

  private final static func Places(i: Int32) -> String {
    let all = ["/home/op", "/home/op/jobs", "/home/op/shards", "/home/op/photos", "/sys", "/net", "/vault"];
    return all[i];
  }

  private final func DrawFiles(ww: Float, hh: Float) {
    let d = this.m_d;
    this.Box(1.0, 31.0, ww - 2.0, 40.0, CPVanta.Black(), 0.25);
    this.Box(1.0, 71.0, ww - 2.0, 1.0, this.m_dim, 1.0);
    this.Box(9.0, 37.0, 36.0, 28.0, this.m_cyan, 0.05);
    this.Frame(9.0, 37.0, 36.0, 28.0, this.m_cyan2, 1.0);
    this.Icon("up", 19.0, 43.0, 16.0, this.m_cyan);
    this.Spot(10, 9.0, 37.0, 36.0, 28.0);
    this.Say(59.0, 51.0, d.path, 13.0, n"Medium", this.m_cyan);
    this.Box(150.0, 72.0, 1.0, hh - 98.0, this.m_dim, 1.0);
    let names = ["Home", "Jobs", "Shards", "Photos", "System", "Network", "Vault"];
    let signs = ["files", "files", "shard", "image", "term", "web", "lock"];
    let i = 0;
    while i < 7 && 108.0 + 28.0 * Cast<Float>(i) < hh - 24.0 {
      let y = 80.0 + 28.0 * Cast<Float>(i);
      let on = Equals(CPVanta.Places(i), d.path);
      if on { this.Box(1.0, y, 149.0, 28.0, this.m_cyan, 0.16); }
      this.Icon(signs[i], 15.0, y + 6.5, 15.0);
      this.Say(38.0, y + 14.0, names[i], 13.0, n"Medium", on ? this.m_cyan : CPVanta.Mute());
      this.Spot(20 + i, 1.0, y, 149.0, 28.0);
      i += 1;
    }
    this.Box(1.0, hh - 26.0, ww - 2.0, 1.0, this.m_dim, 1.0);
    if this.Locked(d.path) {
      let x = (ww + 151.0) * 0.5;
      this.Icon("lock", x - 32.0, 112.0, 64.0);
      this.Say(x, 199.0, "ACCESS DENIED", 14.0, n"Semi-Bold", this.m_red, 1);
      this.Say(x, 217.0, "This shard is behind ICE.", 14.0, n"Medium", this.m_red, 1);
      this.Say(x, 235.0, "Upload ROOT//KEY with SPLICE to open it.", 14.0, n"Medium", this.m_red, 1);
      this.Say(11.0, hh - 13.0, s"\(d.path) -- locked", 12.0, n"Medium", CPVanta.Mute());
      return;
    }
    let has = CPVantaData.Dir(d.path);
    let cols = Max(1, FloorF((ww - 170.0) / 110.0));
    let dirs = 0;
    i = 0;
    while i < ArraySize(has) {
      let x = 163.0 + 110.0 * Cast<Float>(i % cols);
      let y = 84.0 + 97.0 * Cast<Float>(i / cols);
      let dir = Equals(StrLeft(has[i], 1), "/");
      let name = dir ? StrRight(has[i], StrLen(has[i]) - 1) : has[i];
      let full = CPVanta.Walk(d.path, name);
      let shut = this.Locked(full);
      if dir { dirs += 1; }
      if y + 91.0 < hh - 27.0 {
        if Equals(full, d.sel) {
          this.Box(x, y, 104.0, 91.0, this.m_cyan, 0.16);
          this.Frame(x, y, 104.0, 91.0, this.m_cyan, 1.0);
        }
        this.Icon(dir ? (shut ? "folderLocked" : "folder") : (StrEndsWith(name, ".shard") ? "shard" : (StrEndsWith(name, ".img") ? "image" : "file")), x + 26.0, y + 9.0, 52.0);
        this.Say(x + 52.0, y + 74.0, name, 12.0, n"Medium", shut ? this.m_red : this.m_text, 1);
        this.Spot(40 + i, x, y, 104.0, 91.0);
      }
      i += 1;
    }
    this.Say(11.0, hh - 13.0, s"\(dirs) folders, \(ArraySize(has) - dirs) files\(Equals(d.sel, "") ? "" : "  |  " + d.sel)", 12.0, n"Medium", CPVanta.Mute());
  }

  private final func Files(id: Int32) {
    let d = this.m_d;
    if id == 10 {
      d.path = CPVanta.Up(d.path);
      d.sel = "";
      return;
    }
    if id >= 20 && id < 27 {
      d.path = CPVanta.Places(id - 20);
      d.sel = "";
      return;
    }
    let has = CPVantaData.Dir(d.path);
    if id < 40 || id - 40 >= ArraySize(has) {
      return;
    }
    let name = has[id - 40];
    let dir = Equals(StrLeft(name, 1), "/");
    let full = CPVanta.Walk(d.path, dir ? StrRight(name, StrLen(name) - 1) : name);
    let now = this.sys.Now();
    // (a click chooses, a second one opens)
    let twice = Equals(full, d.sel) && this.m_clicked == id && now - this.m_clickedAt < 0.6;
    this.m_clicked = id;
    this.m_clickedAt = now;
    d.sel = full;
    if !twice {
      return;
    }
    this.m_clicked = -1;
    if dir {
      d.path = full;
      d.sel = "";
    } else {
      d.file = full;
      this.Launch(9);
    }
  }

  private final func DrawView(ww: Float, hh: Float) {
    let d = this.m_d;
    this.Box(1.0, 31.0, ww - 2.0, 28.0, CPVanta.Black(), 0.25);
    this.Box(1.0, 59.0, ww - 2.0, 1.0, this.m_dim, 1.0);
    this.Say(9.0, 45.0, Equals(d.file, "") ? "(no file)" : d.file, 14.0, n"Medium", this.m_cyan);
    let t = CPVantaData.File(d.file);
    if ArraySize(t) == 0 { ArrayPush(t, "Open a file from Shards."); }
    if this.Locked(d.file) {
      ArrayClear(t);
      ArrayPush(t, "ACCESS DENIED (ICE)");
    }
    let y = 84.5;
    let i = 0;
    while i < ArraySize(t) {
      let rows = this.Fold(t[i], 14.0, ww - 40.0);
      let k = 0;
      while k < ArraySize(rows) && y < hh - 12.0 {
        if NotEquals(rows[k], "") { this.Say(17.0, y, rows[k], 14.0, n"Medium", this.m_text); }
        y += 21.0;
        k += 1;
      }
      i += 1;
    }
  }

  // ------------------------------------------------------------------ NOTES
  private final func DrawNotes(w: ref<CPWin>, ww: Float, hh: Float) {
    let d = this.m_d;
    let on = this.m_type == 2;
    let rows = this.Fold(d.notes, 15.0, ww - 42.0);
    let fit = Max(1, FloorF((hh - 82.0) / 22.5));
    let i = Max(0, ArraySize(rows) - fit);
    let y = 56.3;
    let last = "";
    while i < ArraySize(rows) {
      last = rows[i];
      if NotEquals(last, "") { this.Say(17.0, y, last, 15.0, n"Medium", this.m_text); }
      y += 22.5;
      i += 1;
    }
    if Equals(d.notes, "") { this.Say(24.0, 56.3, "Write here: the console keeps it while you are aboard.", 15.0, n"Medium", CPVanta.Mute()); }
    if on { ArrayPush(w.rects, this.Box(18.0 + this.Long(last, 15.0), (ArraySize(rows) == 0 ? 56.3 : y - 22.5) - 9.0, 1.5, 18.0, this.m_cyan, 1.0)); }
    this.Box(1.0, hh - 23.0, ww - 2.0, 1.0, this.m_dim, 1.0);
    this.Say(11.0, hh - 12.0, s"\(StrLen(d.notes)) / 3000", 11.0, n"Medium", CPVanta.Mute());
    this.Say(ww - 11.0, hh - 12.0, on ? "ESC  stop writing" : "click to write", 11.0, n"Medium", CPVanta.Mute(), 2);
  }

  // ------------------------------------------------------------------ CALC
  private final func DrawCalc(w: ref<CPWin>, ww: Float, hh: Float) {
    let c = this.m_d.calc;
    this.Grow(w, ww, hh);
    this.Box(11.0, 41.0, 278.0, 81.0, CPVanta.Black(), 0.45);
    this.Frame(11.0, 41.0, 278.0, 81.0, this.m_red2, 1.0);
    let signs = ["", "+", "-", "x", "/"];
    if c.o > 0 { this.Say(276.0, 60.0, s"\(c.a) \(signs[c.o])", 13.0, n"Medium", CPVanta.Mute(), 2); }
    this.Say(276.0, 92.0, c.d, 34.0, n"Medium", this.m_cyan, 2);
    let says = ["C", "CE", "%", "/", "7", "8", "9", "x", "4", "5", "6", "-", "1", "2", "3", "+", "+/-", "0", ".", "="];
    let keys = [10, 11, 12, 16, 7, 8, 9, 15, 4, 5, 6, 14, 1, 2, 3, 13, 17, 0, 18, 19];
    let i = 0;
    while i < 20 {
      let x = 11.0 + 71.0 * Cast<Float>(i % 4);
      let y = 132.0 + 58.6 * Cast<Float>(i / 4);
      let op = i % 4 == 3;
      let eq = i == 19;
      let hit = w.key == keys[i] && this.sys.Now() - w.keyAt < 0.14;
      this.Box(x, y, 65.0, 52.6, op ? this.m_red : this.m_cyan, eq ? 1.0 : (hit ? 0.35 : 0.05));
      this.Frame(x, y, 65.0, 52.6, op ? this.m_red : this.m_cyan2, 1.0);
      this.Say(x + 32.5, y + 26.3, says[i], 19.0, n"Semi-Bold", eq ? CPVanta.Dark() : (op ? this.m_red : this.m_cyan), 1);
      this.Spot(10 + keys[i], x, y, 65.0, 52.6);
      i += 1;
    }
  }

  // ------------------------------------------------------------------ TERMINAL
  private final func DrawTerm(w: ref<CPWin>, ww: Float, hh: Float) {
    let d = this.m_d;
    this.Box(1.0, 31.0, ww - 2.0, hh - 32.0, CPScreen.Col(0.008, 0.0, 0.004), 0.75);
    // (what fits, from the last line up)
    let rows: array<String>;
    let fit = Max(1, FloorF((hh - 76.0) / 19.9));
    let i = ArraySize(d.lines) - 1;
    while i >= 0 && ArraySize(rows) < fit {
      let f = this.Fold(d.lines[i], 14.0, ww - 30.0);
      let k = ArraySize(f) - 1;
      while k >= 0 && ArraySize(rows) < fit {
        ArrayInsert(rows, 0, f[k]);
        k -= 1;
      }
      i -= 1;
    }
    i = 0;
    while i < ArraySize(rows) {
      if NotEquals(rows[i], "") { this.Say(13.0, 51.0 + 19.9 * Cast<Float>(i), rows[i], 14.0, n"Medium", StrBeginsWith(rows[i], "v@vanta:") ? this.m_red : this.m_text); }
      i += 1;
    }
    let ps = s"v@vanta:\(d.cwd)$";
    let x = 21.0 + this.Long(ps, 14.0);
    this.Say(13.0, hh - 20.0, ps, 14.0, n"Medium", this.m_red);
    let text = d.input;
    while StrLen(text) > 1 && this.Long(text, 14.0) > ww - x - 20.0 { text = StrRight(text, StrLen(text) - 1); }
    this.Say(x, hh - 20.0, text, 14.0, n"Medium", this.m_cyan);
    if this.m_type == 4 {
      ArrayPush(w.rects, this.Box(x + this.Long(text, 14.0) + 1.0, hh - 28.5, 1.5, 17.0, this.m_cyan, 1.0));
    } else {
      if Equals(text, "") { this.Say(x, hh - 20.0, "click to type", 14.0, n"Medium", CPVanta.Mute()); }
    }
  }

  private final func Out(text: String) {
    let rows = StrSplit(text, "\n", true);
    let i = 0;
    while i < ArraySize(rows) {
      ArrayPush(this.m_d.lines, StrLeft(rows[i], 110));
      i += 1;
    }
    while ArraySize(this.m_d.lines) > 48 { ArrayErase(this.m_d.lines, 0); }
  }

  private final static func Join(a: array<String>, with: String, from: Int32) -> String {
    let t = "";
    let i = from;
    while i < ArraySize(a) {
      t += (i > from ? with : "") + a[i];
      i += 1;
    }
    return t;
  }

  /// a line of the terminal's (the multiplayer desktop's web/core.js: term)
  public final func Command(line: String) {
    let d = this.m_d;
    this.Out(s"v@vanta:\(d.cwd)$ \(line)");
    d.input = "";
    let words: array<String>;
    let parts = StrSplit(line, " ", false);
    let i = 0;
    while i < ArraySize(parts) {
      if NotEquals(parts[i], "") { ArrayPush(words, parts[i]); }
      i += 1;
    }
    if ArraySize(words) == 0 {
      return;
    }
    ArrayPush(d.past, line);
    d.pastAt = ArraySize(d.past);
    let cmd = StrLower(words[0]);
    let arg = ArraySize(words) > 1 ? words[1] : "";
    let path = CPVanta.Walk(d.cwd, arg);
    CPLog("vanta", s"terminal: \(cmd)");
    switch cmd {
      case "help": this.Out("help ls cd cat pwd whoami date echo clear open <app> ping <host> neofetch splice"); break;
      case "ls": this.Out(this.Listed(path)); break;
      case "cd":
        if Equals(arg, "") { path = "/home/op"; }
        let has = CPVantaData.Dir(path);
        if ArraySize(has) == 0 {
          this.Out(s"cd: \(path): no such directory");
        } else {
          if this.Locked(path) { this.Out(s"cd: \(path): access denied (ICE)"); } else { d.cwd = path; }
        }
        break;
      case "cat":
        let t = CPVantaData.File(path);
        if ArraySize(t) == 0 {
          this.Out(s"cat: \(path): no such file");
        } else {
          this.Out(this.Locked(path) ? s"cat: \(path): access denied (ICE)" : CPVanta.Join(t, "\n", 0));
        }
        break;
      case "pwd": this.Out(d.cwd); break;
      case "whoami": this.Out("v"); break;
      case "date": this.Out(s"\(this.Day()) \(this.Hour())"); break;
      case "echo": this.Out(CPVanta.Join(words, " ", 1)); break;
      case "clear": ArrayClear(d.lines); break;
      case "open": this.OpenBy(StrLower(arg)); break;
      case "splice":
        this.Out("splice: intrusion suite loaded. Pick NEW RUN.");
        this.Launch(7);
        break;
      case "ping":
        let host = Equals(arg, "") ? "vanta://home" : arg;
        this.Out(s"PING \(host): 4 packets, 0% loss, avg \(8 + (StrLen(host) * 13) % 40) ms");
        break;
      case "neofetch":
        this.Out(s"OS: VANTA//OS 4.2\nKernel: 4.2.77\nUptime: since boot\nShell: vsh\nICE: \(d.vault ? "breached" : "intact")\nClock: x\(d.fast ? 2 : 1)");
        break;
      default: this.Out(s"\(cmd): command not found (try help)"); break;
    }
  }

  private final func Listed(path: String) -> String {
    let has = CPVantaData.Dir(path);
    if ArraySize(has) == 0 { return s"ls: \(path): no such directory"; }
    if this.Locked(path) { return s"ls: \(path): access denied (ICE)"; }
    let t = "";
    let i = 0;
    while i < ArraySize(has) {
      let dir = Equals(StrLeft(has[i], 1), "/");
      t += (i > 0 ? "  " : "") + (dir ? StrRight(has[i], StrLen(has[i]) - 1) + "/" : has[i]);
      i += 1;
    }
    return t;
  }

  private final func OpenBy(name: String) {
    let i = 0;
    let all = "";
    while i < 10 {
      if Equals(CPVanta.Sign(i), name) {
        this.Launch(i);
        return;
      }
      all += (i > 0 ? ", " : "") + CPVanta.Sign(i);
      i += 1;
    }
    this.Out(s"open: unknown app (\(all))");
  }

  // ------------------------------------------------------------------ SYSMON
  private final static func Jobs() -> array<String> = ["101", "vantad", "132", "ice.passive", "188", "uplink.svc", "214", "glint", "251", "trace.daemon", "307", "audio.mixer", "344", "adware.nc", "390", "vsh"]
  private final static func Loads() -> array<Float> = [6.0, 11.0, 4.0, 9.0, 14.0, 3.0, 22.0, 1.0]

  private final func DrawMon(w: ref<CPWin>, ww: Float, hh: Float) {
    let d = this.m_d;
    let gw = (ww - 42.0) / 3.0;
    let names = ["CPU", "MEM", "NET"];
    let i = 0;
    while i < 3 {
      let x = 11.0 + (gw + 10.0) * Cast<Float>(i);
      this.Box(x, 41.0, gw, 110.0, CPVanta.Black(), 0.3);
      this.Frame(x, 41.0, gw, 110.0, this.m_dim, 1.0);
      this.Say(x + 11.0, 57.0, names[i], 11.0, n"Medium", CPVanta.Mute());
      ArrayPush(w.texts, this.Say(x + 11.0, 78.0, "", 24.0, n"Medium", i == 0 ? this.m_red : this.m_cyan));
      let k = 0;
      while k < 29 {
        ArrayPush(w.rects, this.Box(x, 41.0, 1.0, 1.0, i == 0 ? this.m_red : this.m_cyan, 1.0));
        k += 1;
      }
      i += 1;
    }
    let y = 171.0;
    if d.fast {
      this.Say(11.0, 168.0, "OVERCLOCK x2 (SPLICE payload)", 12.0, n"Medium", CPVanta.Amber());
      y = 185.0;
    }
    this.Say(17.0, y + 11.5, "PID", 13.0, n"Medium", this.m_red);
    this.Say(101.6, y + 11.5, "PROCESS", 13.0, n"Medium", this.m_red);
    this.Say(ww * 0.59, y + 11.5, "CPU", 13.0, n"Medium", this.m_red);
    this.Box(11.0, y + 23.0, ww - 22.0, 1.0, this.m_dim, 1.0);
    y += 24.0;
    let jobs = CPVanta.Jobs();
    i = 0;
    while i < 8 {
      if !ArrayContains(d.dead, i) && y + 30.0 < hh {
        this.Say(17.0, y + 15.0, jobs[i * 2], 13.0, n"Medium", this.m_text);
        this.Say(101.6, y + 15.0, jobs[i * 2 + 1], 13.0, n"Medium", this.m_text);
        ArrayPush(w.texts, this.Say(ww * 0.59, y + 15.0, "", 13.0, n"Medium", this.m_text));
        this.Frame(ww - 124.0, y + 4.0, 38.0, 22.0, this.m_red, 1.0);
        this.Say(ww - 105.0, y + 15.0, "END", 11.0, n"Medium", this.m_red, 1);
        this.Spot(10 + i, ww - 124.0, y + 4.0, 38.0, 22.0);
        y += 30.0;
      }
      i += 1;
    }
  }

  /// a number between 0 and 1 for a second of a curve, and the curve between the seconds
  private final static func Noise(seed: Int32, n: Int32) -> Float {
    let v = SinF(Cast<Float>(n % 977) * 12.9898 + Cast<Float>(seed) * 78.233) * 437.585;
    return v - Cast<Float>(FloorF(v));
  }

  private final static func Wave(seed: Int32, t: Float, lo: Float, hi: Float) -> Float {
    let n = FloorF(t);
    let a = CPVanta.Noise(seed, n);
    return lo + (hi - lo) * (a + (CPVanta.Noise(seed, n + 1) - a) * (t - Cast<Float>(n)));
  }

  private final func Meter(kind: Int32, t: Float) -> Float {
    if kind == 1 { return CPVanta.Wave(1, t * 0.25, 38.0, 61.0); }
    if kind == 2 { return CPVanta.Wave(2, t, 2.0, 95.0); }
    let loads = CPVanta.Loads();
    let sum = 0.0;
    let i = 0;
    while i < 8 {
      if !ArrayContains(this.m_d.dead, i) { sum += loads[i]; }
      i += 1;
    }
    return ClampF(CPVanta.Wave(0, t, 0.4, 1.2) * sum * (this.m_d.fast ? 2.0 : 1.0), 1.0, 100.0);
  }

  private final func Gauges(w: ref<CPWin>, now: Float) {
    let gw = ((w.max ? 1528.0 : w.w) - 42.0) / 3.0;
    this.At(w.panel, 0.0, 0.0, 1.0);
    let i = 0;
    while i < 3 && ArraySize(w.texts) >= 3 && ArraySize(w.rects) >= 87 {
      let x = 22.0 + (gw + 10.0) * Cast<Float>(i);
      let pace = (gw - 22.0) / 30.0;
      let y = 138.0 - this.Meter(i, now - 29.0) * 0.42;
      w.texts[i].SetText(i == 2 ? s"\(RoundF(this.Meter(2, now))) Mb/s" : s"\(RoundF(this.Meter(i, now)))%");
      let k = 0;
      while k < 29 {
        let next = 138.0 - this.Meter(i, now - Cast<Float>(28 - k)) * 0.42;
        this.Stroke(w.rects[i * 29 + k], x + pace * Cast<Float>(k), y, x + pace * Cast<Float>(k + 1), next, 2.0);
        y = next;
        k += 1;
      }
      i += 1;
    }
    let loads = CPVanta.Loads();
    let at = 3;
    i = 0;
    while i < 8 && at < ArraySize(w.texts) {
      if !ArrayContains(this.m_d.dead, i) {
        w.texts[at].SetText(s"\(FloatToStringPrec(CPVanta.Wave(10 + i, now, 0.3, 1.4) * loads[i] * (this.m_d.fast ? 2.0 : 1.0), 1))%");
        at += 1;
      }
      i += 1;
    }
  }

  // ------------------------------------------------------------------ GLINT
  private final func NewTab(url: String) {
    let t = new CPTab();
    ArrayPush(t.past, CPGlint.Address(url));
    ArrayPush(this.m_d.tabs, t);
    this.m_d.tab = ArraySize(this.m_d.tabs) - 1;
  }

  private final func Tab() -> ref<CPTab> = this.m_d.tab >= 0 && this.m_d.tab < ArraySize(this.m_d.tabs) ? this.m_d.tabs[this.m_d.tab] : null

  private final func Url() -> String {
    let t = this.Tab();
    return IsDefined(t) ? t.past[t.at] : "";
  }

  /// somewhere else in the tab that is open
  private final func Visit(to: String) {
    let t = this.Tab();
    let url = CPGlint.Address(to);
    if !IsDefined(t) {
      this.NewTab(url);
    } else {
      ArrayResize(t.past, t.at + 1);
      if NotEquals(t.past[t.at], url) { ArrayPush(t.past, url); }
      while ArraySize(t.past) > 8 { ArrayErase(t.past, 0); }
      t.at = ArraySize(t.past) - 1;
      t.skip = 0;
    }
    CPLog("vanta", s"glint: \(CPGlint.Title(url))");
    let w = this.Win(6);
    if IsDefined(w) { this.DrawWin(w); }
  }

  /// 10 back, 11 on, 12 anew, 13 home, 14 the address, 15 and 16 the wheel, 17 a new tab, 20 + a tab, 30 + its cross, 100 + a link
  private final func Browse(w: ref<CPWin>, id: Int32) {
    let d = this.m_d;
    let t = this.Tab();
    if id >= 100 && id - 100 < ArraySize(w.links) {
      this.Visit(w.links[id - 100]);
      return;
    }
    if id == 17 && ArraySize(d.tabs) < 5 { this.NewTab("vanta://home"); }
    if id >= 20 && id < 25 { d.tab = id - 20; }
    if id >= 30 && id < 35 && id - 30 < ArraySize(d.tabs) {
      ArrayErase(d.tabs, id - 30);
      if d.tab > id - 30 || d.tab >= ArraySize(d.tabs) { d.tab -= 1; }
      if d.tab < 0 && ArraySize(d.tabs) > 0 { d.tab = 0; }
    }
    if id == 14 {
      d.draft = "";
      this.Write(6);
      return;
    }
    if this.m_type == 6 { this.Write(0); }
    if !IsDefined(t) {
      if id == 13 { this.Visit("vanta://home"); }
      return;
    }
    switch id {
      case 10:
        t.at = Max(0, t.at - 1);
        t.skip = 0;
        break;
      case 11:
        t.at = Min(ArraySize(t.past) - 1, t.at + 1);
        t.skip = 0;
        break;
      case 12: t.skip = 0; break;
      case 13: this.Visit("vanta://home"); break;
      case 15: t.skip = Max(0, t.skip - 1); break;
      case 16:
        // (w.key: what the page has still below)
        if w.key > 0 { t.skip += 1; }
        break;
    }
  }

  private final func DrawWeb(w: ref<CPWin>, ww: Float, hh: Float) {
    let d = this.m_d;
    this.Box(1.0, 31.0, ww - 2.0, 36.0, CPVanta.Black(), 0.35);
    let x = 9.0;
    let i = 0;
    while i < ArraySize(d.tabs) {
      let t = d.tabs[i];
      let on = i == d.tab;
      let name = this.Cut(CPGlint.Title(t.past[t.at]), 12.0, 116.0);
      let wide = ClampF(this.Long(name, 12.0) + 47.0, 110.0, 170.0);
      if on { this.Box(x, 37.0, wide, 30.0, CPScreen.Col(0.086, 0.020, 0.035), 0.94); }
      this.Box(x, 37.0, wide, 1.0, on ? this.m_red : this.m_dim, 1.0);
      this.Box(x, 37.0, 1.0, 30.0, on ? this.m_red : this.m_dim, 1.0);
      this.Box(x + wide - 1.0, 37.0, 1.0, 30.0, on ? this.m_red : this.m_dim, 1.0);
      this.Say(x + 13.0, 52.5, name, 12.0, n"Medium", on ? this.m_cyan : CPVanta.Mute());
      this.Spot(20 + i, x, 37.0, wide - 24.0, 30.0);
      let cx = x + wide - 17.0;
      this.Stroke(this.Box(0.0, 0.0, 1.0, 1.0, CPVanta.Mute(), 1.0), cx - 3.5, 48.5, cx + 3.5, 55.5, 1.4);
      this.Stroke(this.Box(0.0, 0.0, 1.0, 1.0, CPVanta.Mute(), 1.0), cx + 3.5, 48.5, cx - 3.5, 55.5, 1.4);
      this.Spot(30 + i, cx - 8.0, 44.0, 16.0, 16.0);
      x += wide + 2.0;
      i += 1;
    }
    if ArraySize(d.tabs) < 5 {
      this.Say(x + 15.0, 51.0, "+", 20.0, n"Medium", this.m_cyan, 1);
      this.Spot(17, x, 37.0, 30.0, 30.0);
    }
    this.Box(1.0, 67.0, ww - 2.0, 40.0, CPVanta.Black(), 0.25);
    this.Box(1.0, 107.0, ww - 2.0, 1.0, this.m_dim, 1.0);
    let t = this.Tab();
    let signs = ["back", "fwd", "reload", "home"];
    i = 0;
    while i < 4 {
      let bx = 9.0 + 42.0 * Cast<Float>(i);
      let can = IsDefined(t) && !(i == 0 && t.at == 0) && !(i == 1 && t.at >= ArraySize(t.past) - 1) || i == 3;
      this.Box(bx, 73.0, 36.0, 28.0, this.m_cyan, 0.05);
      this.Frame(bx, 73.0, 36.0, 28.0, this.m_cyan2, can ? 1.0 : 0.35);
      this.Icon(signs[i], bx + 10.0, 79.0, 16.0, this.m_cyan, can ? 1.0 : 0.35);
      if can { this.Spot(10 + i, bx, 73.0, 36.0, 28.0); }
      i += 1;
    }
    let url = this.Url();
    let types = this.m_type == 6;
    let bar = ww - 253.0;
    this.Box(177.0, 73.0, bar, 28.0, CPVanta.Black(), 0.5);
    this.Frame(177.0, 73.0, bar, 28.0, types ? this.m_cyan : this.m_cyan2, 1.0);
    let text = types ? d.draft : url;
    while StrLen(text) > 1 && this.Long(text, 13.0) > bar - 26.0 { text = types ? StrRight(text, StrLen(text) - 1) : StrLeft(text, StrLen(text) - 1); }
    this.Say(188.0, 87.0, text, 13.0, n"Medium", this.m_cyan);
    if types { ArrayPush(w.rects, this.Box(189.0 + this.Long(text, 13.0), 79.0, 1.5, 16.0, this.m_cyan, 1.0)); }
    if types && Equals(text, "") { this.Say(194.0, 87.0, "an address, or words to search for", 13.0, n"Medium", CPVanta.Mute()); }
    this.Spot(14, 177.0, 73.0, bar, 28.0);
    let inside = NotEquals(CPGlint.Page(url), "");
    if NotEquals(url, "") { this.Say(ww - 9.0, 87.0, inside ? "INTRANET" : "OUTSIDE", 11.0, n"Medium", CPVanta.Mute(), 2); }
    this.Box(1.0, 108.0, ww - 2.0, hh - 109.0, CPScreen.Col(0.031, 0.031, 0.043), 1.0);
    w.key = 0;
    if Equals(url, "") {
      return;
    }
    if !inside {
      this.Icon("lock", ww * 0.5 - 40.0, 190.0, 80.0);
      this.Say(ww * 0.5, 305.0, "NO WAY OUT FROM UP HERE", 22.0, n"Bold", this.m_red, 1);
      this.Say(ww * 0.5, 336.0, this.Cut(url, 14.0, ww - 80.0), 14.0, n"Medium", this.m_cyan, 1);
      this.Say(ww * 0.5, 358.0, "lies outside. The palace's consoles carry the station's own intranet and nothing else.", 14.0, n"Medium", CPVanta.Mute(), 1);
      this.Link(w, "vanta://home", "vanta://home", ww * 0.5 - this.Long("vanta://home", 14.0) * 0.5, 384.0);
      return;
    }
    this.Page(w, url, t.skip, ww, hh);
  }

  /// words that lead somewhere
  private final func Link(w: ref<CPWin>, to: String, text: String, x: Float, y: Float) {
    let l = this.Long(text, 14.0);
    this.Say(x, y, text, 14.0, n"Medium", this.m_cyan);
    this.Box(x, y + 9.5, l, 1.0, this.m_cyan2, 0.8);
    this.Target(w, to, x - 3.0, y - 11.0, l + 6.0, 24.0);
  }

  private final func Target(w: ref<CPWin>, to: String, x: Float, y: Float, wide: Float, high: Float) {
    ArrayPush(w.links, to);
    this.Spot(99 + ArraySize(w.links), x, y, wide, high);
  }

  /// the head of a page
  private final func Head(title: String, sub: String, high: Float, ww: Float) {
    this.Blend(1.0, 108.0, ww - 2.0, high - 1.0, CPScreen.Col(0.169, 0.024, 0.063), CPScreen.Col(0.043, 0.043, 0.086), 20);
    this.Box(1.0, 107.0 + high, ww - 2.0, 1.0, this.m_red, 1.0);
    this.Say(41.0, 168.0, title, 40.0, n"Bold", this.m_red);
    this.Say(41.0, 209.0, sub, 14.0, n"Medium", CPVanta.Mute());
  }

  /// a page of the intranet, its first `skip` pieces scrolled away; there is no cutting here, so a piece is there whole or not at all
  private final func Page(w: ref<CPWin>, url: String, skip: Int32, ww: Float, hh: Float) {
    let p = CPGlint.Page(url);
    let y = 108.0;
    let end = hh - 2.0;
    let n = 0;                 // the pieces so far
    let i = 0;
    let line = CPScreen.Col(0.141, 0.063, 0.094);
    switch p {
      case "home":
        if skip == 0 {
          this.Head("VANTA//NET", "The console's own intranet.", 193.0, ww);
          this.Box(41.0, 236.0, ww - 82.0, 38.0, CPVanta.Black(), 0.5);
          this.Frame(41.0, 236.0, ww - 82.0, 38.0, this.m_cyan, 1.0);
          this.Say(54.0, 255.0, "type an address or a search in the bar above", 14.0, n"Medium", this.m_cyan);
          this.Spot(14, 41.0, 236.0, ww - 82.0, 38.0);
          y += 193.0;
        }
        y += 24.0;
        let tiles = ["vanta://news", "NCN//WIRE", "City news, the long feed.", "vanta://market", "MARKET//FLOW", "Share prices, ticking from the console's clock.", "vanta://net", "DIRECTORY", "The intranet's pages, and a few outside.",
          "https://example.com", "example.com", "An outside site: no way there from up here.", "vanta://search?q=noodle", "Noodles", "What the intranet knows of them.", "vanta://search?q=splice", "Search", "Search the intranet."];
        let wide = (ww - 110.0) / 3.0;
        i = Max(0, skip - 1) * 3;
        while i < 6 && y + 117.4 < end {
          let x = 41.0 + (wide + 14.0) * Cast<Float>(i % 3);
          this.Box(x, y, wide, 117.4, this.m_red, 0.04);
          this.Frame(x, y, wide, 117.4, this.m_dim, 1.0);
          this.Say(x + 17.0, y + 27.0, tiles[i * 3 + 1], 17.0, n"Semi-Bold", this.m_cyan);
          let rows = this.Fold(tiles[i * 3 + 2], 13.0, wide - 32.0);
          let k = 0;
          while k < ArraySize(rows) && k < 2 {
            this.Say(x + 17.0, y + 52.0 + 18.0 * Cast<Float>(k), rows[k], 13.0, n"Medium", CPVanta.Mute());
            k += 1;
          }
          this.Say(x + 17.0, y + 96.0, tiles[i * 3], 11.0, n"Medium", this.m_red);
          this.Target(w, tiles[i * 3], x, y, wide, 117.4);
          i += 1;
          if i % 3 == 0 { y += 131.4; }
        }
        if i < 6 { w.key = 1; }
        return;
      case "news":
        let news = CPVantaData.News();
        if skip == 0 {
          this.Head("NCN//WIRE", "All the news that survives moderation.", 137.0, ww);
          y += 137.0;
        }
        n = Max(0, skip - 1);
        while n < 17 && y + 108.7 < end {
          if n == 16 {
            this.Say(41.0, y + 28.0, "End of feed.", 14.0, n"Medium", CPVanta.Mute());
            this.Link(w, "vanta://home", "Back to the portal", 49.0 + this.Long("End of feed.", 14.0), y + 28.0);
          } else {
            this.Say(41.0, y + 24.5, s"\(news[n * 3]) // \(CPVanta.Two(n + 1))", 11.0, n"Medium", this.m_red);
            this.Say(41.0, y + 49.5, this.Cut(news[n * 3 + 1], 20.0, ww - 82.0), 20.0, n"Semi-Bold", CPScreen.Col(0.949, 0.984, 0.988));
            this.Say(41.0, y + 79.0, this.Cut(news[n * 3 + 2], 14.0, ww - 82.0), 14.0, n"Medium", CPScreen.Col(0.624, 0.714, 0.729));
            this.Box(1.0, y + 107.7, ww - 2.0, 1.0, line, 1.0);
          }
          y += 108.7;
          n += 1;
        }
        if n < 17 { w.key = 1; }
        return;
      case "market":
        let s = CPVantaData.Shares();
        if skip == 0 {
          this.Head("MARKET//FLOW", "Prices derive from the console's clock.", 137.0, ww);
          y += 137.0;
        }
        this.Say(41.0, y + 17.0, "SYMBOL", 12.0, n"Medium", this.m_red);
        this.Say(161.0, y + 17.0, "COMPANY", 12.0, n"Medium", this.m_red);
        this.Say(ww - 131.0, y + 17.0, "PRICE", 12.0, n"Medium", this.m_red, 2);
        this.Say(ww - 41.0, y + 17.0, "CHANGE", 12.0, n"Medium", this.m_red, 2);
        this.Box(1.0, y + 34.0, ww - 2.0, 1.0, line, 1.0);
        y += 35.0;
        i = Max(0, skip - 1);
        while i < 9 && y + 38.0 < end {
          this.Say(41.0, y + 19.0, s[i * 2], 14.0, n"Bold", this.m_cyan);
          this.Say(161.0, y + 19.0, s[i * 2 + 1], 14.0, n"Medium", CPScreen.Col(0.624, 0.714, 0.729));
          ArrayPush(w.texts, this.Say(ww - 131.0, y + 19.0, "", 14.0, n"Medium", CPScreen.Col(0.847, 0.953, 0.965), 2));
          ArrayPush(w.texts, this.Say(ww - 41.0, y + 19.0, "", 14.0, n"Medium", CPVanta.Green(), 2));
          this.Box(1.0, y + 37.0, ww - 2.0, 1.0, line, 1.0);
          y += 38.0;
          i += 1;
        }
        if i < 9 { w.key = 1; }
        return;
      case "net":
      case "search":
        let q = CPGlint.Query(url);
        let rows = ["Portal", "vanta://home", "NCN//WIRE", "vanta://news", "MARKET//FLOW", "vanta://market", "example.com", "https://example.com", "open2077.net", "https://open2077.net"];
        if Equals(p, "search") { rows = CPGlint.Find(q); }
        if skip == 0 {
          if Equals(p, "net") { this.Head("DIRECTORY", "The intranet's pages. What lies outside is listed, and out of reach.", 137.0, ww); } else { this.Head("SEARCH", this.Cut(s"Results for  \(q)", 14.0, ww - 82.0), 137.0, ww); }
          y += 137.0;
        }
        if ArraySize(rows) == 0 { this.Say(41.0, y + 23.0, "Nothing on the intranet.", 14.0, n"Medium", CPScreen.Col(0.847, 0.953, 0.965)); }
        i = Max(0, skip - 1) * 2;
        while i + 1 < ArraySize(rows) && y + 60.0 < end {
          if Equals(rows[i + 1], "") {
            this.Say(41.0, y + 23.0, rows[i], 14.0, n"Medium", CPScreen.Col(0.847, 0.953, 0.965));
          } else {
            this.Link(w, rows[i + 1], this.Cut(rows[i], 14.0, ww - 82.0), 41.0, y + 22.0);
            this.Say(41.0, y + 44.0, rows[i + 1], 12.0, n"Medium", CPVanta.Green());
          }
          this.Box(1.0, y + 59.0, ww - 2.0, 1.0, line, 1.0);
          y += 60.0;
          i += 2;
        }
        if i + 1 < ArraySize(rows) { w.key = 1; }
        return;
    }
    this.Head("404", s"\(this.Cut(url, 14.0, ww - 220.0)) does not exist.", 137.0, ww);
    this.Link(w, "vanta://home", "Portal", 41.0, 268.0);
  }

  private final func Prices(w: ref<CPWin>, now: Float) {
    let t = this.Tab();
    if !IsDefined(t) || ArraySize(w.texts) < 2 {
      return;
    }
    let worth = CPVantaData.Worth();
    let first = Max(0, t.skip - 1);
    let i = 0;
    while i * 2 + 1 < ArraySize(w.texts) && first + i < 9 {
      let k = first + i;
      let price = worth[k] * CPVanta.Wave(30 + k, now / 3.0, 0.85, 1.15);
      let was = worth[k] * CPVanta.Wave(30 + k, MaxF(0.0, now / 3.0 - 1.0), 0.85, 1.15);
      let by = (price - was) / was * 100.0;
      w.texts[i * 2].SetText(FloatToStringPrec(price, 2));
      w.texts[i * 2 + 1].SetText(s"\(by >= 0.0 ? "+" : "")\(FloatToStringPrec(by, 2))%");
      w.texts[i * 2 + 1].SetTintColor(by >= 0.0 ? CPVanta.Green() : this.m_red);
      i += 1;
    }
  }

  // ------------------------------------------------------------------ DISPLAY
  private final func DrawSet(ww: Float) {
    let d = this.m_d;
    let walls = ["Circuit", "Gridline", "Skyline"];
    let wide = (ww - 54.0) / 3.0;
    this.Say(17.0, 54.5, "WALLPAPER", 12.0, n"Semi-Bold", this.m_red);
    let i = 0;
    while i < 3 {
      let x = 17.0 + (wide + 10.0) * Cast<Float>(i);
      this.Box(x, 70.0, wide, 76.0, this.m_dim, 1.0);
      this.Pic(1, s"t_\(i)", x + 1.0, 71.0, wide - 2.0, 74.0);
      if d.wall == i {
        this.Frame(x, 70.0, wide, 76.0, this.m_cyan, 1.0);
        this.Frame(x + 1.0, 71.0, wide - 2.0, 74.0, this.m_cyan, 1.0);
      }
      this.Say(x + 7.0, 134.0, walls[i], 11.0, n"Medium", this.m_text);
      this.Spot(10 + i, x, 70.0, wide, 76.0);
      i += 1;
    }
    this.Say(17.0, 169.5, "ACCENT", 12.0, n"Semi-Bold", this.m_red);
    i = 0;
    while i < 4 {
      let x = 17.0 + 56.0 * Cast<Float>(i);
      if d.accent == i { this.Frame(x - 4.0, 181.0, 54.0, 40.0, this.m_text, 1.0); }
      this.Box(x, 185.0, 46.0, 32.0, i == 0 ? CPScreen.Col(1.0, 0.169, 0.271) : (i == 1 ? CPScreen.Col(0.204, 0.945, 1.0) : (i == 2 ? CPScreen.Col(0.753, 0.294, 1.0) : CPScreen.Col(1.0, 0.690, 0.169))), 1.0);
      this.Spot(20 + i, x, 185.0, 46.0, 32.0);
      i += 1;
    }
    this.Say(17.0, 241.0, "Every console keeps its own.", 12.0, n"Medium", CPVanta.Mute());
  }

  // ------------------------------------------------------------------ SPLICE
  private final static func Payload(kind: Int32) -> String {
    let all = ["ROOT//KEY", "SIPHON.cache", "GHOST.mask", "OVERCLOCK"];
    return all[kind];
  }

  private final static func Does(kind: Int32) -> String {
    let all = ["Unlocks the /vault shard on this console.", "Drains a cache of eurodollars.", "Scrubs the console's access log.", "Boosts the console's core clock."];
    return all[kind];
  }

  private final func Button(id: Int32, x: Float, w: Float, text: String, on: Bool, col: HDRColor) {
    this.Box(x, 597.5, w, 32.0, col, on ? 1.0 : 0.08);
    this.Frame(x, 597.5, w, 32.0, col, 1.0);
    this.Say(x + w * 0.5, 613.5, text, 13.3, n"Semi-Bold", on ? CPVanta.Sea(6) : col, 1);
    this.Spot(id, x, 597.5, w, 32.0);
  }

  private final func DrawSplice(w: ref<CPWin>, ww: Float, hh: Float) {
    this.Grow(w, ww, hh);
    let d = this.m_d;
    let s = d.run;
    let live = IsDefined(s) && s.st > 0;
    this.Box(1.0, 31.0, 938.0, 608.0, CPScreen.Col(0.022, 0.040, 0.050), 1.0);
    this.Box(1.0, 134.0, 938.0, 1.0, CPVanta.Sea(1), 0.7);
    this.Box(230.0, 31.0, 1.0, 103.0, CPVanta.Sea(1), 0.7);
    this.Box(609.0, 31.0, 1.0, 103.0, CPVanta.Sea(1), 0.7);
    this.Say(21.0, 67.0, "SPLICE", 36.0, n"Bold", this.m_red);
    this.Say(21.0, 98.0, "ICE INTRUSION SUITE 2.1", 11.5, n"Medium", CPVanta.Sea(0));
    this.Say(251.0, 67.0, "UPLINK WINDOW", 12.0, n"Medium", CPVanta.Sea(0));
    ArrayPush(w.texts, this.Say(589.0, 74.0, "--.--", 26.0, n"Medium", this.m_cyan, 2));
    this.Box(251.0, 97.5, 338.0, 8.0, CPScreen.Col(0.043, 0.165, 0.180), 1.0);
    ArrayPush(w.rects, this.Box(251.0, 97.5, 1.0, 8.0, this.m_cyan, 1.0));
    this.Say(628.0, 50.0, "STACK", 11.0, n"Medium", CPVanta.Sea(0));
    // the foot
    this.Box(1.0, 587.0, 938.0, 1.0, CPVanta.Sea(1), 0.7);
    this.Say(21.0, 613.5, "DEPTH", 12.0, n"Medium", CPVanta.Sea(0));
    this.Button(11, 67.1, 43.6, "I", d.depth == 1, this.m_cyan);
    this.Button(12, 120.7, 53.2, "II", d.depth == 2, this.m_cyan);
    this.Button(13, 184.0, 62.9, "III", d.depth == 3, this.m_cyan);
    if live { this.Say(715.0, 613.5, "RUN BY V", 12.0, n"Medium", CPVanta.Sea(0), 2); }
    this.Button(14, 725.5, 101.4, "NEW RUN", false, this.m_cyan);
    this.Button(15, 836.9, 82.1, "ABORT", false, this.m_red);
    if !live {
      this.Say(470.0, 325.0, "NO ACTIVE RUN", 17.0, n"Semi-Bold", this.m_cyan, 1);
      this.Say(470.0, 358.0, "Pick a depth and start a run. Pick hex pairs along the lit row, then the lit column, then a row again.", 14.0, n"Medium", CPVanta.Sea(0), 1);
      this.Say(470.0, 380.0, "Every pick lands on the stack; a payload uploads when its sequence appears in the stack, in order.", 14.0, n"Medium", CPVanta.Sea(0), 1);
      this.Say(470.0, 402.0, "The uplink timer starts with your first pick.", 14.0, n"Medium", CPVanta.Sea(0), 1);
      return;
    }
    let over = s.st > 2;
    // the stack
    let i = 0;
    while i < s.cap {
      let x = 628.0 + 40.0 * Cast<Float>(i % 7);
      let y = i < 7 ? 64.0 : 100.0;
      let full = i < ArraySize(s.picks);
      if full { this.Box(x, y, 34.0, 32.0, this.m_cyan, 0.10); }
      this.Frame(x, y, 34.0, 32.0, full ? this.m_cyan : CPVanta.Sea(2), 1.0);
      if full { this.Say(x + 17.0, y + 16.0, CPSplice.Sign(s.grid[s.picks[i]]), 14.0, n"Semi-Bold", this.m_cyan, 1); }
      i += 1;
    }
    // the square
    let wide = 62.0 * Cast<Float>(s.n);
    let high = 52.0 * Cast<Float>(s.n);
    this.Box(25.0, 159.0, wide + 24.0, high + 24.0, CPVanta.Sea(9), 0.35);
    this.Frame(25.0, 159.0, wide + 24.0, high + 24.0, CPVanta.Sea(1), 1.0);
    this.Box(38.0, 149.0, 96.0, 15.0, CPScreen.Col(0.024, 0.063, 0.078), 1.0);
    this.Say(46.0, 156.0, "HEX MATRIX", 11.0, n"Medium", this.m_red);
    if !over {
      let bx = s.row ? 36.0 : 36.0 + 62.0 * Cast<Float>(s.line);
      let by = s.row ? 170.0 + 52.0 * Cast<Float>(s.line) : 170.0;
      this.Box(bx, by, s.row ? wide + 2.0 : 64.0, s.row ? 54.0 : high + 2.0, this.m_cyan, 0.12);
      this.Frame(bx, by, s.row ? wide + 2.0 : 64.0, s.row ? 54.0 : high + 2.0, this.m_cyan, 0.4);
    }
    // (what an open payload wants next is marked on the lit line)
    let wants: array<Int32>;
    i = 0;
    while i < ArraySize(s.pays) {
      let p = s.pays[i];
      if p.st == 0 && !over { ArrayPush(wants, p.seq[s.Begun(p)]); }
      i += 1;
    }
    i = 0;
    while i < s.n * s.n {
      let x = 40.0 + 62.0 * Cast<Float>(i % s.n);
      let y = 174.0 + 52.0 * Cast<Float>(i / s.n);
      let used = ArrayContains(s.picks, i);
      let free = s.Free(i);
      let col = used ? CPVanta.Sea(4) : (free ? (ArrayContains(wants, s.grid[i]) ? CPVanta.Amber() : CPVanta.Sea(5)) : CPVanta.Sea(3));
      if used { this.Frame(x + 14.0, y + 9.0, 28.0, 28.0, col, 1.0); }
      this.Say(x + 28.0, y + 23.0, CPSplice.Sign(s.grid[i]), 19.0, free ? n"Semi-Bold" : n"Medium", col, 1);
      if free { this.Spot(200 + i, x, y, 56.0, 46.0); }
      i += 1;
    }
    // the payloads
    this.Say(515.0, 165.5, "PAYLOADS", 11.0, n"Medium", this.m_red);
    i = 0;
    while i < ArraySize(s.pays) {
      let p = s.pays[i];
      let y = 182.0 + 99.0 * Cast<Float>(i);
      let seen = p.st == 2 ? 0.6 : 1.0;
      this.Box(515.0, y, 400.0, 89.0, p.st == 1 ? CPVanta.Green() : CPVanta.Sea(9), p.st == 1 ? 0.08 : 0.3);
      this.Frame(515.0, y, 400.0, 89.0, p.st == 1 ? CPVanta.Green() : (p.st == 2 ? this.m_dim : CPVanta.Sea(1)), 1.0);
      let begun = p.st == 1 ? ArraySize(p.seq) : (p.st == 2 ? 0 : s.Begun(p));
      let k = 0;
      while k < ArraySize(p.seq) {
        let x = 528.0 + 40.0 * Cast<Float>(k);
        if k < begun { this.Box(x, y + 11.0, 34.0, 26.0, this.m_cyan, 1.0); } else { this.Frame(x, y + 11.0, 34.0, 26.0, CPVanta.Sea(2), seen); }
        this.Say(x + 17.0, y + 24.0, CPSplice.Sign(p.seq[k]), 13.0, n"Semi-Bold", k < begun ? CPVanta.Sea(6) : this.m_cyan, 1).SetOpacity(seen);
        k += 1;
      }
      this.Say(528.0, y + 53.0, CPVanta.Payload(p.kind), 16.0, n"Bold", CPVanta.Sea(5)).SetOpacity(seen);
      if p.st > 0 { this.Say(540.0 + this.Long(CPVanta.Payload(p.kind), 16.0), y + 53.5, p.st == 1 ? "UPLOADED" : "LOST", 12.0, n"Semi-Bold", p.st == 1 ? CPVanta.Green() : this.m_red); }
      this.Say(528.0, y + 72.0, CPVanta.Does(p.kind), 11.5, n"Medium", CPVanta.Sea(0)).SetOpacity(seen);
      i += 1;
    }
    if over {
      let col = s.st == 5 ? this.m_red : CPVanta.Green();
      let up = 0;
      i = 0;
      while i < ArraySize(s.pays) {
        if s.pays[i].st == 1 { up += 1; }
        i += 1;
      }
      this.Box(1.0, 135.0, 938.0, 452.0, CPScreen.Col(0.008, 0.031, 0.039), 0.95);
      this.Say(470.0, 337.0, s.st == 5 ? "UPLINK FAILED" : (s.st == 3 ? "FULL UPLINK" : "PARTIAL UPLINK"), 42.0, n"Bold", col, 1);
      this.Say(470.0, 378.0, up > 0 ? s"UPLINK COMPLETE: \(up)/\(ArraySize(s.pays)) PAYLOADS" : "UPLINK FAILED", 14.0, n"Medium", CPVanta.Sea(3), 1);
      this.Say(470.0, 402.0, d.told, 14.0, n"Medium", CPVanta.Sea(0), 1);
    }
  }

  private final static func Why(why: String) -> String {
    switch why {
      case "timeout": return "the uplink window closed";
      case "buffer_full": return "the stack is full";
      case "jammed": return "no pick left on the lit line";
      case "aborted": return "the operator aborted";
    }
    return "every payload resolved";
  }

  /// 11 to 13 the depth, 14 a new run, 15 give up, 200 + a pair
  private final func Play(id: Int32) {
    let d = this.m_d;
    if id >= 11 && id <= 13 {
      d.depth = id - 10;
      return;
    }
    if id == 14 {
      d.run = new CPSplice();
      let ok = d.run.Start(RandRange(1, 2147483000), d.depth);
      CPLog("vanta", s"SPLICE: a new run at depth \(d.depth)\(ok ? "" : ": NOT made")");
      return;
    }
    let s = d.run;
    if !IsDefined(s) {
      return;
    }
    let before = s.st;
    if id == 15 {
      if before == 1 || before == 2 { s.Finish("aborted"); }
    } else {
      s.Pick(id - 200, this.sys.Now());
    }
    if before < 3 && s.st > 2 { this.Over(); }
  }

  /// a run has ended: what was uploaded does what it says
  private final func Over() {
    let d = this.m_d;
    let s = d.run;
    d.told = CPVanta.Why(s.why);
    if s.Uploaded(0) {
      d.vault = true;
      d.told += "  |  ROOT//KEY: /vault is open in Shards";
    }
    if s.Uploaded(2) { d.ghost = true; }
    if s.Uploaded(3) { d.fast = true; }
    let said = "";
    if s.Uploaded(1) {
      // (a cache fills again within a day of the city's)
      let t = this.sys.CityTime();
      if d.paidAt == 0 || t - d.paidAt > 86400 || t < d.paidAt {
        let e = s.level == 1 ? 400 : (s.level == 2 ? 900 : 1800);
        d.paidAt = t;
        GameInstance.GetTransactionSystem(this.sys.Game()).GiveItem(this.sys.Player(), MarketSystem.Money(), e);
        said = s"SIPHON.cache: \(e) eurodollars drained to your account";
      } else {
        said = "SIPHON.cache: this cache is empty. It fills again within a day";
      }
      this.Toast(said);
    }
    this.sys.Palm().Sound(s.st == 5 ? 1 : 2);
    this.DrawBase();
    CPLog("vanta", s"SPLICE, depth \(s.level): \(s.st == 3 ? "all of it" : (s.st == 4 ? "a part" : "nothing")) (\(s.why)) after \(ArraySize(s.picks)) picks; \(said)");
  }

  // ------------------------------------------------------------------ a frame
  /// what changes by itself in a window
  private final func Live(w: ref<CPWin>, now: Float) {
    switch w.id {
      case 0:
        if this.m_d.part == 0 && ArraySize(w.texts) > 0 { w.texts[0].SetOpacity(now - 1.6 * Cast<Float>(FloorF(now / 1.6)) < 0.9 ? 1.0 : 0.18); }
        break;
      case 2:
      case 4:
        if ArraySize(w.rects) > 0 { w.rects[0].SetVisible(now - Cast<Float>(FloorF(now)) < 0.55); }
        break;
      case 3:
        if w.key >= 0 && now - w.keyAt > 0.14 {
          w.key = -1;
          this.DrawWin(w);
        }
        break;
      case 5:
        if now - w.at > 0.25 {
          w.at = now;
          this.Gauges(w, now);
        }
        break;
      case 6:
        if ArraySize(w.rects) > 0 { w.rects[0].SetVisible(now - Cast<Float>(FloorF(now)) < 0.55); }
        if now - w.at > 0.5 {
          w.at = now;
          if Equals(CPGlint.Page(this.Url()), "market") { this.Prices(w, now); }
        }
        break;
      case 7:
        let s = this.m_d.run;
        if IsDefined(s) && s.st > 0 && ArraySize(w.texts) > 0 && ArraySize(w.rects) > 0 {
          let left = s.st > 2 ? 0.0 : s.Left(now);
          let hot = s.st == 2 && left < 8.0;
          let size = CPVanta.Size(7);
          let z = MinF(((w.max ? 1528.0 : w.w) - 2.0) / (size.X - 2.0), ((w.max ? 856.0 : w.h) - 32.0) / (size.Y - 32.0));
          w.texts[0].SetText(FloatToStringPrec(left, 2));
          w.texts[0].SetTintColor(hot ? this.m_red : this.m_cyan);
          w.rects[0].SetTintColor(hot ? this.m_red : this.m_cyan);
          w.rects[0].SetSize(338.0 * z * 2.1266 * CPGeo.Clamp01(left / MaxF(1.0, s.limit)), 8.0 * z * 2.1266);
        }
        break;
    }
  }

  public final func Step(dt: Float) {
    if this.m_phase == 0 {
      return;
    }
    let now = this.sys.Now();
    if this.m_phase == 1 {
      // the desktop opens when the view has come up to the monitor (or will not come)
      if this.sys.Felt().Still() && now - this.m_since > 1.25 || now - this.m_since > 4.0 { this.Lay(); }
      return;
    }
    if !IsDefined(this.m_page) {
      return;
    }
    let seen = this.m_page.GetOpacity();
    if seen < 1.0 { this.m_page.SetOpacity(MinF(1.0, seen + dt / 0.22)); }
    if this.m_bootAt > 0.0 {
      this.Cover();
      return;
    }
    if !this.m_d.power {
      return;
    }
    let s = this.m_d.run;
    if IsDefined(s) && s.Tick(now) {
      this.Over();
      let w = this.Win(7);
      if IsDefined(w) { this.DrawWin(w); }
    }
    let i = 0;
    while i < ArraySize(this.m_d.wins) {
      if !this.m_d.wins[i].min { this.Live(this.m_d.wins[i], now); }
      i += 1;
    }
    if now - this.m_tickAt > 0.5 {
      this.m_tickAt = now;
      let hour = this.Hour();
      if IsDefined(this.m_clock) && NotEquals(this.m_clock.GetText(), hour) {
        this.m_clock.SetText(hour);
        this.m_small.SetText(hour);
      }
      this.At(this.m_front, 0.0, 0.0, 1.0);
      i = 0;
      while i < ArraySize(this.m_spark) {
        let high = 4.0 + 17.0 * CPVanta.Noise(50 + i, FloorF(now * 2.0));
        this.Set(this.m_spark[i], 1424.0 + 5.0 * Cast<Float>(i), 889.0 - high);
        this.m_spark[i].SetSize(3.0 * 2.1266, high * 2.1266);
        i += 1;
      }
    }
    if NotEquals(this.m_toast, "") && now - this.m_toastAt > 4.5 {
      this.m_toast = "";
      this.DrawOver();
    }
  }
}
