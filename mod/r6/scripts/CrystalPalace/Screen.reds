// Crystal Palace -- what the mod draws on the screen: the veils (black, white, the entry's glow), the flight's words, the name of
// the place you walk into, a key's prompt, a menu, a short note. All of it widgets of the game's own HUD layer.
//
// Everything is laid out on a stage of 3840 x 2160 (the grid the game's own interface is drawn on), and the stage is fitted to the
// window: how big that is, and in what units, is measured on the window itself -- so it is right at every resolution and shape.
module CrystalPalace

public class CPScreen extends IScriptable {
  private let m_root: ref<inkCanvas>;   // everything of the mod's, as big as the window
  private let m_stage: ref<inkCanvas>;  // 3840 x 2160, fitted into it
  private let m_probes: array<ref<inkCanvas>>;
  private let m_wide: Float;            // the window in its own units; the stage's scale in it
  private let m_high: Float;
  private let m_scale: Float;
  private let m_tries: Int32;
  private let m_black: ref<inkRectangle>;
  private let m_white: ref<inkRectangle>;
  private let m_glow: ref<inkRectangle>;
  private let m_now: array<Float>;      // the veils' opacities now, where they go, how fast (per second): black, white, glow
  private let m_to: array<Float>;
  private let m_pace: array<Float>;

  private let m_area: ref<inkCanvas>;
  private let m_areaBar: ref<inkRectangle>;
  private let m_areaName: ref<inkText>;
  private let m_areaSub: ref<inkText>;
  private let m_areaLeft: Float;        // seconds the name still stands

  private let m_prompt: ref<inkCanvas>;
  private let m_promptKey: ref<inkText>;
  private let m_promptText: ref<inkText>;
  private let m_promptOn: String;
  private let m_promptBack: ref<inkRectangle>;
  private let m_promptWide: Float;

  private let m_note: ref<inkText>;
  private let m_noteLeft: Float;

  private let m_flight: ref<inkCanvas>;
  private let m_big: ref<inkText>;
  private let m_word: ref<inkText>;
  private let m_sub: ref<inkText>;
  private let m_left: ref<inkText>;
  private let m_right: ref<inkText>;
  private let m_keys: ref<inkText>;

  private let m_menu: ref<inkCanvas>;
  private let m_menuTitle: ref<inkText>;
  private let m_menuSub: ref<inkText>;
  private let m_menuLines: array<ref<inkText>>;
  private let m_menuBars: array<ref<inkRectangle>>;
  private let m_menuRights: array<ref<inkText>>;
  private let m_menuKeys: ref<inkText>;

  private let m_side: ref<inkCanvas>;   // beside a table: what is played, what can be done
  private let m_sidePlate: ref<inkRectangle>;
  private let m_sideTitle: ref<inkText>;
  private let m_sideWord: ref<inkText>;
  private let m_sideLines: array<ref<inkText>>;
  private let m_sideRights: array<ref<inkText>>;
  private let m_sideBars: array<ref<inkRectangle>>;
  private let m_sideKeys: ref<inkText>;
  private let m_aim: ref<inkRectangle>; // pool: the way of the cue ball, and of the ball it meets
  private let m_aimOn: ref<inkRectangle>;

  private let m_route: ref<inkCanvas>;  // NCART: the way with its stops
  private let m_routeBar: ref<inkRectangle>;
  private let m_routeStops: array<ref<inkRectangle>>;
  private let m_routeNames: array<ref<inkText>>;

  private let m_talk: ref<inkCanvas>;   // Brendan
  private let m_talkPlace: ref<inkText>;
  private let m_talkLine: ref<inkText>;
  private let m_talkEyes: array<ref<inkRectangle>>;
  private let m_talkMouth: ref<inkRectangle>;
  private let m_talkBoxes: array<ref<inkRectangle>>;
  private let m_talkKeys: array<ref<inkRectangle>>;
  private let m_talkDigits: array<ref<inkText>>;
  private let m_talkWords: array<ref<inkText>>;
  private let m_talkEdge: ref<inkRectangle>;
  private let m_talkField: ref<inkText>;
  private let m_talkFoot: ref<inkText>;

  private let m_slots: ref<inkCanvas>;
  private let m_slotsTitle: ref<inkText>;
  private let m_slotsWord: ref<inkText>;
  private let m_slotsStake: ref<inkText>;
  private let m_slotsKeys: ref<inkText>;
  private let m_slotsEdge: ref<inkRectangle>;
  private let m_reels: array<ref<inkText>>;
  private let m_columns: array<ref<inkCanvas>>;
  private let m_backs: array<ref<inkRectangle>>;

  private final static func Col(r: Float, g: Float, b: Float) -> HDRColor {
    let c: HDRColor;
    c.Red = r;
    c.Green = g;
    c.Blue = b;
    c.Alpha = 1.0;
    return c;
  }

  public final static func Gold() -> HDRColor = CPScreen.Col(1.1761, 0.8800, 0.4400)
  public final static func Ice() -> HDRColor = CPScreen.Col(0.3686, 0.9647, 1.0000)
  public final static func White() -> HDRColor = CPScreen.Col(1.0, 1.0, 1.0)
  public final static func Dim() -> HDRColor = CPScreen.Col(0.62, 0.68, 0.74)

  private final func Rect(parent: ref<inkCompoundWidget>, name: CName, col: HDRColor, opacity: Float) -> ref<inkRectangle> {
    let r = new inkRectangle();
    r.SetName(name);
    r.SetTintColor(col);
    r.SetOpacity(opacity);
    r.Reparent(parent);
    return r;
  }

  private final func Label(parent: ref<inkCompoundWidget>, name: CName, size: Int32, style: CName, col: HDRColor) -> ref<inkText> {
    let t = new inkText();
    t.SetName(name);
    t.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    t.SetFontStyle(style);
    t.SetFontSize(size);
    t.SetTintColor(col);
    t.SetFitToContent(true);
    t.Reparent(parent);
    return t;
  }

  private final func Box(parent: ref<inkCompoundWidget>, name: CName) -> ref<inkCanvas> {
    let c = new inkCanvas();
    c.SetName(name);
    c.SetAnchor(inkEAnchor.Fill);
    c.SetInteractive(false);
    c.Reparent(parent);
    return c;
  }

  /// a plate of a fixed size, for things placed from its top left corner
  private final func Panel(parent: ref<inkCompoundWidget>, name: CName, w: Float, h: Float) -> ref<inkCanvas> {
    let c = new inkCanvas();
    c.SetName(name);
    c.SetSize(w, h);
    c.SetInteractive(false);
    c.Reparent(parent);
    return c;
  }

  private final func Put(w: ref<inkWidget>, x: Float, y: Float) {
    w.SetAnchor(inkEAnchor.TopLeft);
    w.SetAnchorPoint(0.0, 0.0);
    w.SetMargin(x, y, 0.0, 0.0);
  }

  /// the widgets, made once a session (and again if the game has thrown its HUD away)
  public final func Ready() -> Bool {
    if IsDefined(this.m_root) && IsDefined(this.m_root.GetParentWidget()) {
      return true;
    }
    let layer = GameInstance.GetInkSystem().GetLayer(n"inkHUDLayer");
    if !IsDefined(layer) {
      return false;
    }
    let window = layer.GetVirtualWindow();
    if !IsDefined(window) {
      return false;
    }
    this.m_promptOn = "";
    this.m_now = [0.0, 0.0, 0.0];
    this.m_to = [0.0, 0.0, 0.0];
    this.m_pace = [1.0, 1.0, 1.0];
    let back = this.Panel(window, n"CrystalPalace", 3840.0, 2160.0);
    this.Put(back, 0.0, 0.0);
    this.m_root = back;
    this.m_glow = this.Rect(back, n"glow", CPScreen.Col(1.25, 0.42, 0.10), 0.0);
    this.m_white = this.Rect(back, n"white", CPScreen.Col(0.93, 0.95, 1.0), 0.0);
    this.m_black = this.Rect(back, n"black", CPScreen.Col(0.0, 0.0, 0.0), 0.0);
    // three points of the window to measure it by: its corner, its far corner, a place 1000 units into it
    ArrayClear(this.m_probes);
    let k = 0;
    while k < 3 {
      let p = this.Panel(window, n"CrystalPalaceProbe", 1.0, 1.0);
      this.Put(p, k == 2 ? 1000.0 : 0.0, k == 2 ? 1000.0 : 0.0);
      if k == 1 { p.SetAnchor(inkEAnchor.BottomRight); }
      ArrayPush(this.m_probes, p);
      k += 1;
    }
    let root = this.Panel(back, n"stage", 3840.0, 2160.0);
    this.Put(root, 0.0, 0.0);
    root.SetRenderTransformPivot(0.0, 0.0);
    this.m_stage = root;
    // (until it has been measured: the resolution of the settings)
    let size = this.Display();
    this.m_tries = 0;
    this.Lay(size.X, size.Y);

    // the name of a place
    this.m_area = this.Panel(root, n"area", 1600.0, 170.0);
    this.m_area.SetAnchor(inkEAnchor.BottomLeft);
    this.m_area.SetAnchorPoint(0.0, 1.0);
    this.m_area.SetMargin(140.0, 0.0, 0.0, 480.0);
    this.m_area.SetOpacity(0.0);
    this.m_areaBar = this.Rect(this.m_area, n"bar", CPScreen.Gold(), 1.0);
    this.Put(this.m_areaBar, 0.0, 10.0);
    this.m_areaBar.SetSize(8.0, 150.0);
    this.m_areaName = this.Label(this.m_area, n"name", 78, n"Semi-Bold", CPScreen.White());
    this.m_areaName.SetLetterCase(textLetterCase.UpperCase);
    this.Put(this.m_areaName, 40.0, 4.0);
    this.m_areaSub = this.Label(this.m_area, n"sub", 40, n"Medium", CPScreen.Gold());
    this.Put(this.m_areaSub, 42.0, 104.0);

    // a key's prompt
    this.m_prompt = this.Panel(root, n"prompt", 1240.0, 88.0);
    this.m_prompt.SetAnchor(inkEAnchor.BottomCenter);
    this.m_prompt.SetAnchorPoint(0.5, 1.0);
    this.m_prompt.SetMargin(0.0, 0.0, 0.0, 420.0);
    this.m_prompt.SetVisible(false);
    this.m_promptBack = this.Rect(this.m_prompt, n"back", CPScreen.Col(0.02, 0.03, 0.05), 0.80);
    this.Put(this.m_promptBack, 0.0, 0.0);
    this.m_promptBack.SetSize(1240.0, 88.0);
    let key = this.Rect(this.m_prompt, n"keyback", CPScreen.Gold(), 1.0);
    this.Put(key, 12.0, 12.0);
    key.SetSize(64.0, 64.0);
    this.m_promptKey = this.Label(this.m_prompt, n"key", 46, n"Bold", CPScreen.Col(0.02, 0.03, 0.05));
    this.Put(this.m_promptKey, 32.0, 14.0);
    this.m_promptText = this.Label(this.m_prompt, n"text", 42, n"Medium", CPScreen.White());
    this.Put(this.m_promptText, 104.0, 18.0);

    this.m_note = this.Label(root, n"note", 44, n"Medium", CPScreen.White());
    this.m_note.SetAnchor(inkEAnchor.TopCenter);
    this.m_note.SetAnchorPoint(0.5, 0.0);
    this.m_note.SetMargin(0.0, 260.0, 0.0, 0.0);
    this.m_note.SetOpacity(0.0);

    // the flight's words
    this.m_flight = this.Box(root, n"flight");
    this.m_flight.SetVisible(false);
    this.m_big = this.Label(this.m_flight, n"big", 320, n"Bold", CPScreen.White());
    this.m_big.SetAnchor(inkEAnchor.TopCenter);
    this.m_big.SetAnchorPoint(0.5, 0.0);
    this.m_big.SetMargin(0.0, 520.0, 0.0, 0.0);
    this.m_word = this.Label(this.m_flight, n"word", 86, n"Semi-Bold", CPScreen.Gold());
    this.m_word.SetAnchor(inkEAnchor.BottomCenter);
    this.m_word.SetAnchorPoint(0.5, 1.0);
    this.m_word.SetMargin(0.0, 0.0, 0.0, 330.0);
    this.m_sub = this.Label(this.m_flight, n"sub", 44, n"Medium", CPScreen.White());
    this.m_sub.SetAnchor(inkEAnchor.BottomCenter);
    this.m_sub.SetAnchorPoint(0.5, 1.0);
    this.m_sub.SetMargin(0.0, 0.0, 0.0, 268.0);
    this.m_left = this.Label(this.m_flight, n"left", 58, n"Bold", CPScreen.Ice());
    this.m_left.SetAnchor(inkEAnchor.BottomLeft);
    this.m_left.SetAnchorPoint(0.0, 1.0);
    this.m_left.SetMargin(180.0, 0.0, 0.0, 180.0);
    this.m_right = this.Label(this.m_flight, n"right", 58, n"Bold", CPScreen.Ice());
    this.m_right.SetAnchor(inkEAnchor.BottomRight);
    this.m_right.SetAnchorPoint(1.0, 1.0);
    this.m_right.SetMargin(0.0, 0.0, 180.0, 180.0);
    this.m_keys = this.Label(this.m_flight, n"keys", 36, n"Medium", CPScreen.Dim());
    this.m_keys.SetAnchor(inkEAnchor.BottomCenter);
    this.m_keys.SetAnchorPoint(0.5, 1.0);
    this.m_keys.SetMargin(0.0, 0.0, 0.0, 180.0);

    // a menu: a plate of its own size in the middle, everything on it placed from its top left corner
    this.m_menu = this.Panel(root, n"menu", 1900.0, 1240.0);
    this.m_menu.SetAnchor(inkEAnchor.Centered);
    this.m_menu.SetAnchorPoint(0.5, 0.5);
    this.m_menu.SetVisible(false);
    let plate = this.Rect(this.m_menu, n"plate", CPScreen.Col(0.02, 0.03, 0.05), 0.94);
    this.Put(plate, 0.0, 0.0);
    plate.SetSize(1900.0, 1240.0);
    let edge = this.Rect(this.m_menu, n"edge", CPScreen.Gold(), 1.0);
    this.Put(edge, 0.0, 0.0);
    edge.SetSize(1900.0, 8.0);
    this.m_menuTitle = this.Label(this.m_menu, n"title", 84, n"Semi-Bold", CPScreen.Gold());
    this.Put(this.m_menuTitle, 80.0, 48.0);
    this.m_menuSub = this.Label(this.m_menu, n"sub", 38, n"Medium", CPScreen.Dim());
    this.Put(this.m_menuSub, 82.0, 152.0);
    this.m_menuSub.SetWrapping(true, 1730.0, textWrappingPolicy.Default);
    ArrayClear(this.m_menuLines);
    ArrayClear(this.m_menuBars);
    ArrayClear(this.m_menuRights);
    let i = 0;
    while i < 10 {
      let y = 262.0 + 86.0 * Cast<Float>(i);
      let bar = this.Rect(this.m_menu, n"bar", CPScreen.Gold(), 0.0);
      this.Put(bar, 50.0, y);
      bar.SetSize(1800.0, 78.0);
      ArrayPush(this.m_menuBars, bar);
      let line = this.Label(this.m_menu, n"line", 48, n"Medium", CPScreen.White());
      this.Put(line, 82.0, y + 9.0);
      ArrayPush(this.m_menuLines, line);
      let right = this.Label(this.m_menu, n"right", 48, n"Medium", CPScreen.White());
      right.SetAnchor(inkEAnchor.TopRight);
      right.SetAnchorPoint(1.0, 0.0);
      right.SetMargin(0.0, y + 9.0, 82.0, 0.0);
      ArrayPush(this.m_menuRights, right);
      i += 1;
    }
    this.m_menuKeys = this.Label(this.m_menu, n"keys", 36, n"Medium", CPScreen.Dim());
    this.Put(this.m_menuKeys, 82.0, 1156.0);
    this.SlotsReady(root);
    this.SideReady(root);
    this.TalkReady(root);
    this.RouteReady(root);
    CPLog("screen", "made");
    return true;
  }

  // ------------------------------------------------------------------ fitted to the window
  /// the resolution in the game's settings
  private final func Display() -> Vector2 {
    let out: Vector2;
    out.X = 3840.0;
    out.Y = 2160.0;
    let v = GameInstance.GetSettingsSystem(GetGameInstance()).GetVar(n"/video/display", n"Resolution") as ConfigVarListString;
    if IsDefined(v) {
      let parts = StrSplit(v.GetValue(), "x");
      if ArraySize(parts) == 2 && StringToFloat(parts[0]) > 600.0 && StringToFloat(parts[1]) > 400.0 {
        out.X = StringToFloat(parts[0]);
        out.Y = StringToFloat(parts[1]);
      }
    }
    return out;
  }

  /// the stage in a window of w x h units: as big as it goes, in the middle; the veils over all of it
  private final func Lay(w: Float, h: Float) {
    this.m_wide = w;
    this.m_high = h;
    this.m_scale = MinF(w / 3840.0, h / 2160.0);
    this.m_root.SetSize(w, h);
    let s: Vector2;
    s.X = this.m_scale;
    s.Y = this.m_scale;
    this.m_stage.SetScale(s);
    this.Put(this.m_stage, (w - 3840.0 * this.m_scale) * 0.5, (h - 2160.0 * this.m_scale) * 0.5);
    this.Cover(this.m_glow);
    this.Cover(this.m_white);
    this.Cover(this.m_black);
  }

  private final func Cover(veil: ref<inkRectangle>) {
    this.Put(veil, -0.1 * this.m_wide, -0.1 * this.m_high);
    veil.SetSize(1.2 * this.m_wide, 1.2 * this.m_high);
  }

  /// four times a second: is the window still as big as it was?
  public final func Fit() {
    if !IsDefined(this.m_root) || !IsDefined(this.m_root.GetParentWidget()) || ArraySize(this.m_probes) < 3 {
      return;
    }
    let a = WidgetUtils.LocalToGlobal(this.m_probes[0]);
    let b = WidgetUtils.LocalToGlobal(this.m_probes[1]);
    let c = WidgetUtils.LocalToGlobal(this.m_probes[2]);
    let ux = (c.X - a.X) / 1000.0;
    let uy = (c.Y - a.Y) / 1000.0;
    this.m_tries += 1;
    if ux < 0.01 || uy < 0.01 {
      if this.m_tries == 12 { CPLog("screen", s"the window cannot be measured (\(CPF(a.X)) \(CPF(a.Y)), \(CPF(b.X)) \(CPF(b.Y)), \(CPF(c.X)) \(CPF(c.Y))): laid out for \(CPF(this.m_wide)) x \(CPF(this.m_high))"); }
      return;
    }
    let w = (b.X - a.X) / ux;
    let h = (b.Y - a.Y) / uy;
    if w < 400.0 || h < 300.0 || w > 20000.0 || h > 20000.0 {
      if this.m_tries == 12 { CPLog("screen", s"the window measures \(CPF(w)) x \(CPF(h)): not believed"); }
      return;
    }
    if AbsF(w - this.m_wide) > 1.0 || AbsF(h - this.m_high) > 1.0 || this.m_tries == 1 {
      this.Lay(w, h);
      let d = this.Display();
      CPLog("screen", s"the window is \(CPF(w)) x \(CPF(h)) units, one of them \(CPF(ux, 3)) on the screen; the settings say \(CPF(d.X)) x \(CPF(d.Y)); the stage at \(CPF(this.m_scale, 3))");
    }
    this.FitPrompt();
  }

  /// the prompt's plate as wide as its words
  private final func FitPrompt() {
    if Equals(this.m_promptOn, "") {
      return;
    }
    let w = this.m_promptText.GetDesiredWidth();
    if w < 10.0 { w = 19.5 * Cast<Float>(StrLen(this.m_promptText.GetText())); }
    w += 104.0 + 40.0;
    if AbsF(w - this.m_promptWide) > 2.0 {
      this.m_promptWide = w;
      this.m_prompt.SetSize(w, 88.0);
      this.m_promptBack.SetSize(w, 88.0);
    }
  }

  // ------------------------------------------------------------------ veils: 0 black, 1 white, 2 glow
  public final func Veil(which: Int32, to: Float, seconds: Float) {
    if !this.Ready() {
      return;
    }
    this.m_to[which] = to;
    this.m_pace[which] = AbsF(to - this.m_now[which]) / MaxF(0.01, seconds);
    if seconds <= 0.01 {
      this.m_now[which] = to;
      this.Paint(which);
    }
  }

  private final func Paint(which: Int32) {
    if which == 0 { this.m_black.SetOpacity(this.m_now[0]); }
    if which == 1 { this.m_white.SetOpacity(this.m_now[1]); }
    if which == 2 { this.m_glow.SetOpacity(this.m_now[2]); }
  }

  public final func VeilsOff(seconds: Float) {
    this.Veil(0, 0.0, seconds);
    this.Veil(1, 0.0, seconds);
    this.Veil(2, 0.0, seconds);
  }

  public final func Black() -> Float {
    return ArraySize(this.m_now) > 0 ? this.m_now[0] : 0.0;
  }

  /// a frame's work: true while something still moves
  public final func Step(dt: Float) -> Bool {
    if !IsDefined(this.m_root) {
      return false;
    }
    let busy = false;
    let i = 0;
    while i < 3 {
      if this.m_now[i] != this.m_to[i] {
        let d = this.m_pace[i] * dt;
        if this.m_now[i] < this.m_to[i] {
          this.m_now[i] = MinF(this.m_to[i], this.m_now[i] + d);
        } else {
          this.m_now[i] = MaxF(this.m_to[i], this.m_now[i] - d);
        }
        this.Paint(i);
        busy = true;
      }
      i += 1;
    }
    if this.m_areaLeft > 0.0 {
      this.m_areaLeft -= dt;
      this.m_area.SetOpacity(CPGeo.Clamp01(MinF(this.m_areaLeft / 0.8, (5.0 - this.m_areaLeft) / 0.5)));
      busy = true;
    }
    if this.m_noteLeft > 0.0 {
      this.m_noteLeft -= dt;
      this.m_note.SetOpacity(CPGeo.Clamp01(this.m_noteLeft / 0.5));
      busy = true;
    }
    return busy;
  }

  // ------------------------------------------------------------------ words
  public final func Area(name: String, sub: String) {
    if !this.Ready() {
      return;
    }
    this.m_areaName.SetText(name);
    this.m_areaSub.SetText(sub);
    this.m_areaLeft = 5.0;
  }

  public final func Note(text: String, seconds: Float) {
    if !this.Ready() {
      return;
    }
    this.m_note.SetText(text);
    this.m_noteLeft = seconds;
    this.m_note.SetOpacity(1.0);
  }

  public final func Prompt(key: String, text: String) {
    if !this.Ready() {
      return;
    }
    let both = key + "|" + text;
    if Equals(both, this.m_promptOn) {
      return;
    }
    this.m_promptOn = both;
    this.m_promptKey.SetText(key);
    this.m_promptText.SetText(text);
    this.FitPrompt();
    this.m_prompt.SetVisible(true);
  }

  public final func PromptOff() {
    if IsDefined(this.m_root) && NotEquals(this.m_promptOn, "") {
      this.m_promptOn = "";
      this.m_prompt.SetVisible(false);
    }
  }

  // ------------------------------------------------------------------ the flight
  public final func Flight(on: Bool) {
    if !this.Ready() {
      return;
    }
    this.m_flight.SetVisible(on);
    if on {
      this.FlightWords("", "", "", "", "", "");
    }
  }

  public final func FlightWords(big: String, word: String, sub: String, left: String, right: String, keys: String) {
    if !IsDefined(this.m_root) {
      return;
    }
    if NotEquals(this.m_big.GetText(), big) { this.m_big.SetText(big); }
    if NotEquals(this.m_word.GetText(), word) { this.m_word.SetText(word); }
    if NotEquals(this.m_sub.GetText(), sub) { this.m_sub.SetText(sub); }
    if NotEquals(this.m_left.GetText(), left) { this.m_left.SetText(left); }
    if NotEquals(this.m_right.GetText(), right) { this.m_right.SetText(right); }
    if NotEquals(this.m_keys.GetText(), keys) { this.m_keys.SetText(keys); }
  }

  // ------------------------------------------------------------------ the menu
  public final func Menu(title: String, sub: String, lines: array<String>, rights: array<String>, at: Int32, keys: String) {
    if !this.Ready() {
      return;
    }
    this.m_menuTitle.SetText(title);
    this.m_menuSub.SetText(sub);
    this.m_menuKeys.SetText(keys);
    let i = 0;
    while i < ArraySize(this.m_menuLines) {
      let on = i == at && i < ArraySize(lines);
      let c = on ? CPScreen.Col(0.02, 0.03, 0.05) : CPScreen.White();
      this.m_menuLines[i].SetText(i < ArraySize(lines) ? lines[i] : "");
      this.m_menuLines[i].SetTintColor(c);
      this.m_menuRights[i].SetText(i < ArraySize(rights) ? rights[i] : "");
      this.m_menuRights[i].SetTintColor(c);
      this.m_menuBars[i].SetOpacity(on ? 1.0 : 0.0);
      i += 1;
    }
    this.m_menu.SetVisible(true);
  }

  /// a menu with words over it that cannot be chosen (a table's cards)
  public final func Table(title: String, sub: String, infos: array<String>, lines: array<String>, rights: array<String>, at: Int32, keys: String) {
    let all: array<String>;
    let right: array<String>;
    let n = Min(ArraySize(infos), 6);
    let i = 0;
    while i < n {
      ArrayPush(all, infos[i]);
      ArrayPush(right, "");
      i += 1;
    }
    i = 0;
    while i < ArraySize(lines) {
      ArrayPush(all, lines[i]);
      ArrayPush(right, i < ArraySize(rights) ? rights[i] : "");
      i += 1;
    }
    this.Menu(title, sub, all, right, ArraySize(lines) > 0 ? n + at : -1, keys);
    i = 0;
    while i < n && IsDefined(this.m_root) {
      this.m_menuLines[i].SetTintColor(CPScreen.Ice());
      i += 1;
    }
  }

  public final func MenuOff() {
    if IsDefined(this.m_root) {
      this.m_menu.SetVisible(false);
      this.m_side.SetVisible(false);
      this.Aim(false, false);
    }
  }

  // ------------------------------------------------------------------ NCART's way: the stops in a row, a bar that goes along them
  private final func RouteReady(root: ref<inkCanvas>) {
    let c = this.Panel(root, n"route", 2560.0, 120.0);
    c.SetAnchor(inkEAnchor.TopCenter);
    c.SetAnchorPoint(0.5, 0.0);
    c.SetMargin(0.0, 110.0, 0.0, 0.0);
    c.SetVisible(false);
    this.m_route = c;
    this.Plate(c, 0.0, 14.0, 2560.0, 6.0, CPScreen.White(), 0.30);
    this.m_routeBar = this.Plate(c, 0.0, 12.0, 0.0, 10.0, CPScreen.Gold(), 1.0);
    ArrayClear(this.m_routeStops);
    ArrayClear(this.m_routeNames);
    let i = 0;
    while i < 9 {
      ArrayPush(this.m_routeStops, this.Plate(c, 0.0, 4.0, 26.0, 26.0, CPScreen.White(), 0.0));
      let t = this.Word(c, 0.0, 46.0, 34, n"Medium", CPScreen.White());
      t.SetAnchorPoint(0.5, 0.0);
      ArrayPush(this.m_routeNames, t);
      i += 1;
    }
  }

  /// part: how much of the way is behind you, every stretch between two stops as long as the next
  public final func Route(names: array<String>, part: Float) {
    if !this.Ready() {
      return;
    }
    let n = ArraySize(names);
    if n < 2 {
      return;
    }
    let i = 0;
    while i < 9 {
      let on = i < n;
      let x = on ? 2560.0 * Cast<Float>(i) / Cast<Float>(n - 1) : 0.0;
      let past = on && Cast<Float>(i) / Cast<Float>(n - 1) <= part + 0.001;
      this.m_routeStops[i].SetOpacity(on ? 1.0 : 0.0);
      this.m_routeStops[i].SetTintColor(past ? CPScreen.Gold() : CPScreen.White());
      this.m_routeStops[i].SetMargin(x - 13.0, 4.0, 0.0, 0.0);
      this.m_routeNames[i].SetText(on ? names[i] : "");
      this.m_routeNames[i].SetTintColor(past ? CPScreen.Gold() : CPScreen.White());
      this.m_routeNames[i].SetMargin(x, 46.0, 0.0, 0.0);
      i += 1;
    }
    this.m_routeBar.SetSize(2560.0 * CPGeo.Clamp01(part), 10.0);
    this.m_route.SetVisible(true);
  }

  public final func RouteOff() {
    if IsDefined(this.m_root) { this.m_route.SetVisible(false); }
  }

  // ------------------------------------------------------------------ Brendan: his face, his line, what you can say
  private final func Plate(parent: ref<inkCompoundWidget>, x: Float, y: Float, w: Float, h: Float, col: HDRColor, opacity: Float) -> ref<inkRectangle> {
    let r = this.Rect(parent, n"plate", col, opacity);
    this.Put(r, x, y);
    r.SetSize(w, h);
    return r;
  }

  private final func Word(parent: ref<inkCompoundWidget>, x: Float, y: Float, size: Int32, style: CName, col: HDRColor) -> ref<inkText> {
    let t = this.Label(parent, n"word", size, style, col);
    this.Put(t, x, y);
    return t;
  }

  private final func TalkReady(root: ref<inkCanvas>) {
    let dark = CPScreen.Col(0.02, 0.035, 0.06);
    let c = this.Panel(root, n"talk", 1720.0, 740.0);
    c.SetAnchor(inkEAnchor.BottomCenter);
    c.SetAnchorPoint(0.5, 1.0);
    c.SetMargin(0.0, 0.0, 0.0, 240.0);
    c.SetVisible(false);
    this.m_talk = c;
    this.Plate(c, 0.0, 0.0, 1720.0, 740.0, dark, 0.92);
    this.Plate(c, 0.0, 0.0, 1720.0, 5.0, CPScreen.Gold(), 0.9);
    this.Plate(c, 0.0, 735.0, 1720.0, 5.0, CPScreen.Gold(), 0.45);
    this.Plate(c, 52.0, 44.0, 128.0, 128.0, CPScreen.Gold(), 1.0);
    this.Plate(c, 57.0, 49.0, 118.0, 118.0, CPScreen.Col(0.03, 0.06, 0.11), 1.0);
    ArrayClear(this.m_talkEyes);
    ArrayPush(this.m_talkEyes, this.Plate(c, 84.0, 84.0, 20.0, 28.0, CPScreen.Gold(), 1.0));
    ArrayPush(this.m_talkEyes, this.Plate(c, 128.0, 84.0, 20.0, 28.0, CPScreen.Gold(), 1.0));
    this.m_talkMouth = this.Plate(c, 88.0, 134.0, 56.0, 6.0, CPScreen.Gold(), 1.0);
    let name = this.Word(c, 212.0, 40.0, 66, n"Bold", CPScreen.Gold());
    name.SetText("BRENDAN");
    this.m_talkPlace = this.Word(c, 214.0, 118.0, 36, n"Medium", CPScreen.Dim());
    this.Plate(c, 52.0, 204.0, 1616.0, 186.0, CPScreen.White(), 0.05);
    this.Plate(c, 52.0, 204.0, 8.0, 186.0, CPScreen.Gold(), 1.0);
    this.m_talkLine = this.Word(c, 96.0, 222.0, 46, n"Medium", CPScreen.White());
    this.m_talkLine.SetWrapping(true, 1540.0, textWrappingPolicy.Default);
    ArrayClear(this.m_talkBoxes);
    ArrayClear(this.m_talkKeys);
    ArrayClear(this.m_talkDigits);
    ArrayClear(this.m_talkWords);
    let i = 0;
    while i < 4 {
      let x = 52.0 + 410.0 * Cast<Float>(i);
      ArrayPush(this.m_talkBoxes, this.Plate(c, x, 418.0, 386.0, 96.0, CPScreen.Gold(), 0.12));
      ArrayPush(this.m_talkKeys, this.Plate(c, x + 18.0, 442.0, 48.0, 48.0, CPScreen.Gold(), 1.0));
      let d = this.Word(c, x + 33.0, 443.0, 38, n"Bold", dark);
      d.SetText(IntToString(i + 1));
      ArrayPush(this.m_talkDigits, d);
      ArrayPush(this.m_talkWords, this.Word(c, x + 82.0, 442.0, 38, n"Medium", CPScreen.White()));
      i += 1;
    }
    this.m_talkEdge = this.Plate(c, 52.0, 540.0, 1616.0, 92.0, CPScreen.Gold(), 0.25);
    this.Plate(c, 55.0, 543.0, 1610.0, 86.0, dark, 1.0);
    this.m_talkField = this.Word(c, 84.0, 562.0, 40, n"Medium", CPScreen.Dim());
    this.m_talkFoot = this.Word(c, 54.0, 660.0, 32, n"Medium", CPScreen.Dim());
  }

  public final func Talk(place: String, line: String, words: array<String>, drinks: Bool, at: Int32, field: String, typing: Bool, foot: String) {
    if !this.Ready() {
      return;
    }
    this.m_talkPlace.SetText(place);
    this.m_talkLine.SetText(line);
    let col = drinks ? CPScreen.Ice() : CPScreen.Gold();
    let i = 0;
    while i < 4 {
      let on = i == at;
      this.m_talkBoxes[i].SetTintColor(col);
      this.m_talkBoxes[i].SetOpacity(on ? 0.95 : 0.14);
      this.m_talkKeys[i].SetTintColor(on ? CPScreen.Col(0.02, 0.035, 0.06) : col);
      this.m_talkDigits[i].SetTintColor(on ? col : CPScreen.Col(0.02, 0.035, 0.06));
      this.m_talkWords[i].SetText(words[i]);
      this.m_talkWords[i].SetTintColor(on ? CPScreen.Col(0.02, 0.035, 0.06) : CPScreen.White());
      i += 1;
    }
    this.m_talkEdge.SetOpacity(typing ? 1.0 : 0.25);
    this.m_talkField.SetText(field);
    this.m_talkField.SetTintColor(typing ? CPScreen.White() : CPScreen.Dim());
    this.m_talkFoot.SetText(foot);
    this.m_talk.SetVisible(true);
  }

  public final func Face(blink: Bool, mouth: Bool) {
    if !IsDefined(this.m_root) || !IsDefined(this.m_talkMouth) {
      return;
    }
    let i = 0;
    while i < 2 {
      this.m_talkEyes[i].SetSize(20.0, blink ? 4.0 : 28.0);
      this.Put(this.m_talkEyes[i], i == 0 ? 84.0 : 128.0, blink ? 96.0 : 84.0);
      i += 1;
    }
    this.m_talkMouth.SetSize(56.0, mouth ? 20.0 : 6.0);
    this.Put(this.m_talkMouth, 88.0, mouth ? 126.0 : 134.0);
  }

  public final func TalkOff() {
    if IsDefined(this.m_root) { this.m_talk.SetVisible(false); }
  }

  // ------------------------------------------------------------------ beside a table: a plate at the left, the table stays in view
  private final func SideReady(root: ref<inkCanvas>) {
    this.m_aim = this.Rect(root, n"aim", CPScreen.White(), 0.75);
    this.m_aimOn = this.Rect(root, n"aimOn", CPScreen.Gold(), 0.85);
    this.m_aim.SetVisible(false);
    this.m_aimOn.SetVisible(false);
    this.m_side = this.Panel(root, n"side", 1130.0, 900.0);
    this.m_side.SetAnchor(inkEAnchor.BottomLeft);
    this.m_side.SetAnchorPoint(0.0, 1.0);
    this.m_side.SetMargin(110.0, 0.0, 0.0, 150.0);
    this.m_side.SetVisible(false);
    this.m_sidePlate = this.Rect(this.m_side, n"plate", CPScreen.Col(0.02, 0.03, 0.05), 0.88);
    this.Put(this.m_sidePlate, 0.0, 0.0);
    this.m_sidePlate.SetSize(1130.0, 900.0);
    let edge = this.Rect(this.m_side, n"edge", CPScreen.Gold(), 1.0);
    this.Put(edge, 0.0, 0.0);
    edge.SetSize(1130.0, 7.0);
    this.m_sideTitle = this.Label(this.m_side, n"title", 62, n"Semi-Bold", CPScreen.Gold());
    this.Put(this.m_sideTitle, 46.0, 28.0);
    this.m_sideWord = this.Label(this.m_side, n"word", 40, n"Medium", CPScreen.White());
    this.Put(this.m_sideWord, 48.0, 112.0);
    this.m_sideWord.SetWrapping(true, 1034.0, textWrappingPolicy.Default);
    ArrayClear(this.m_sideLines);
    ArrayClear(this.m_sideRights);
    ArrayClear(this.m_sideBars);
    let i = 0;
    while i < 14 {
      let y = 250.0 + 64.0 * Cast<Float>(i);
      let bar = this.Rect(this.m_side, n"bar", CPScreen.Gold(), 0.0);
      this.Put(bar, 28.0, y);
      bar.SetSize(1074.0, 58.0);
      ArrayPush(this.m_sideBars, bar);
      let line = this.Label(this.m_side, n"line", 40, n"Medium", CPScreen.White());
      this.Put(line, 48.0, y + 5.0);
      ArrayPush(this.m_sideLines, line);
      let right = this.Label(this.m_side, n"right", 40, n"Medium", CPScreen.White());
      right.SetAnchor(inkEAnchor.TopRight);
      right.SetAnchorPoint(1.0, 0.0);
      right.SetMargin(0.0, y + 5.0, 48.0, 0.0);
      ArrayPush(this.m_sideRights, right);
      i += 1;
    }
    this.m_sideKeys = this.Label(this.m_side, n"keys", 32, n"Medium", CPScreen.Dim());
    this.m_sideKeys.SetWrapping(true, 1034.0, textWrappingPolicy.Default);
  }

  /// infos: words that cannot be chosen; then the lines, the one at "at" lit (-1: none)
  public final func Side(title: String, word: String, infos: array<String>, lines: array<String>, rights: array<String>, at: Int32, keys: String) {
    if !this.Ready() {
      return;
    }
    let n = Min(ArraySize(infos), 6);
    let all = Min(n + ArraySize(lines), 14);
    this.m_sideTitle.SetText(title);
    this.m_sideWord.SetText(word);
    this.m_sideKeys.SetText(keys);
    let i = 0;
    while i < 14 {
      let k = i - n;
      let on = at >= 0 && k == at;
      let c = on ? CPScreen.Col(0.02, 0.03, 0.05) : (i < n ? CPScreen.Ice() : CPScreen.White());
      let left = "";
      let right = "";
      if i < all {
        if i < n {
          left = infos[i];
        } else {
          left = lines[k];
          if k < ArraySize(rights) { right = rights[k]; }
        }
      }
      this.m_sideLines[i].SetText(left);
      this.m_sideLines[i].SetTintColor(c);
      this.m_sideRights[i].SetText(right);
      this.m_sideRights[i].SetTintColor(c);
      this.m_sideBars[i].SetOpacity(on && i < all ? 1.0 : 0.0);
      i += 1;
    }
    let h = 250.0 + 64.0 * Cast<Float>(all) + 122.0;
    this.m_side.SetSize(1130.0, h);
    this.m_sidePlate.SetSize(1130.0, h);
    this.Put(this.m_sideKeys, 48.0, h - 100.0);
    this.m_side.SetVisible(true);
  }

  /// a point of the world on the stage; Z less than 0: behind the view
  private final func Seen(p: Vector4) -> Vector4 {
    let v = GameInstance.GetCameraSystem(GetGameInstance()).ProjectPoint(p);
    let o: Vector4;
    o.X = ((v.X * 0.5 + 0.5) * this.m_wide - (this.m_wide - 3840.0 * this.m_scale) * 0.5) / this.m_scale;
    o.Y = ((0.5 - v.Y * 0.5) * this.m_high - (this.m_high - 2160.0 * this.m_scale) * 0.5) / this.m_scale;
    o.Z = v.W;
    return o;
  }

  private final func Between(w: ref<inkRectangle>, a: Vector4, b: Vector4, thick: Float) {
    let p = this.Seen(a);
    let q = this.Seen(b);
    let dx = q.X - p.X;
    let dy = q.Y - p.Y;
    w.SetRenderTransformPivot(0.0, 0.5);
    this.Put(w, p.X, p.Y - thick * 0.5);
    w.SetSize(MinF(6000.0, SqrtF(dx * dx + dy * dy)), thick);
    w.SetRotation(CPGeo.Atan2(dy, dx));
  }

  public final func Aim(on: Bool, second: Bool) {
    if IsDefined(this.m_root) && IsDefined(this.m_aim) {
      this.m_aim.SetVisible(on);
      this.m_aimOn.SetVisible(on && second);
    }
  }

  public final func AimLine(a: Vector4, b: Vector4) {
    if this.Ready() { this.Between(this.m_aim, a, b, 5.0); }
  }

  public final func AimOn(a: Vector4, b: Vector4) {
    if this.Ready() { this.Between(this.m_aimOn, a, b, 5.0); }
  }

  // ------------------------------------------------------------------ the slot machine
  private final func SlotsReady(root: ref<inkCanvas>) {
    this.m_slots = this.Panel(root, n"slots", 1850.0, 1060.0);
    this.m_slots.SetAnchor(inkEAnchor.Centered);
    this.m_slots.SetAnchorPoint(0.5, 0.5);
    this.m_slots.SetVisible(false);
    let plate = this.Rect(this.m_slots, n"plate", CPScreen.Col(0.02, 0.03, 0.05), 0.95);
    this.Put(plate, 0.0, 0.0);
    plate.SetSize(1850.0, 1060.0);
    this.m_slotsEdge = this.Rect(this.m_slots, n"edge", CPScreen.Gold(), 1.0);
    this.Put(this.m_slotsEdge, 0.0, 0.0);
    this.m_slotsEdge.SetSize(1850.0, 8.0);
    this.m_slotsTitle = this.Middle(this.m_slots, n"title", 84, n"Semi-Bold", CPScreen.Gold(), 44.0);
    ArrayClear(this.m_reels);
    ArrayClear(this.m_columns);
    ArrayClear(this.m_backs);
    let r = 0;
    while r < 5 {
      let col = this.Panel(this.m_slots, n"reel", 330.0, 510.0);
      this.Put(col, 60.0 + 350.0 * Cast<Float>(r), 180.0);
      let back = this.Rect(col, n"back", CPScreen.Col(0.08, 0.10, 0.14), 1.0);
      this.Put(back, 0.0, 0.0);
      back.SetSize(330.0, 510.0);
      ArrayPush(this.m_columns, col);
      ArrayPush(this.m_backs, back);
      let row = 0;
      while row < 3 {
        ArrayPush(this.m_reels, this.Middle(col, n"symbol", 58, n"Bold", CPScreen.White(), 52.0 + 165.0 * Cast<Float>(row)));
        row += 1;
      }
      r += 1;
    }
    this.m_slotsWord = this.Middle(this.m_slots, n"word", 50, n"Semi-Bold", CPScreen.White(), 730.0);
    this.m_slotsStake = this.Middle(this.m_slots, n"stake", 46, n"Medium", CPScreen.Ice(), 820.0);
    this.m_slotsKeys = this.Middle(this.m_slots, n"keys", 36, n"Medium", CPScreen.Dim(), 970.0);
  }

  /// words in the middle of a plate, so far under its top
  private final func Middle(parent: ref<inkCompoundWidget>, name: CName, size: Int32, style: CName, col: HDRColor, y: Float) -> ref<inkText> {
    let t = this.Label(parent, name, size, style, col);
    t.SetAnchor(inkEAnchor.TopCenter);
    t.SetAnchorPoint(0.5, 0.0);
    t.SetMargin(0.0, y, 0.0, 0.0);
    return t;
  }

  public final func Slots(on: Bool, title: String, look: Int32, reels: Int32) {
    if !this.Ready() {
      return;
    }
    this.m_slots.SetVisible(on);
    if on {
      let c = CPScreen.Col(1.20, 0.24, 0.43);
      if look == 1 { c = CPScreen.Ice(); }
      if look == 2 { c = CPScreen.Col(1.15, 0.36, 0.12); }
      if look == 3 { c = CPScreen.Gold(); }
      // three wide reels or five narrower ones
      let r = 0;
      while r < 5 {
        let wide = reels == 3;
        this.m_columns[r].SetVisible(r < reels);
        this.m_columns[r].SetSize(wide ? 540.0 : 330.0, 510.0);
        this.m_backs[r].SetSize(wide ? 540.0 : 330.0, 510.0);
        this.Put(this.m_columns[r], wide ? 75.0 + 580.0 * Cast<Float>(r) : 60.0 + 350.0 * Cast<Float>(r), 180.0);
        r += 1;
      }
      this.m_slotsTitle.SetText(title);
      this.m_slotsTitle.SetTintColor(c);
      this.m_slotsEdge.SetTintColor(c);
    }
  }

  /// a symbol in a reel's window (row 0 the top one); kind: 1 stands for all, 2 scatter, 3 jackpot, 4 blank; rank: the better, the lower
  public final func Reel(reel: Int32, row: Int32, word: String, kind: Int32, rank: Int32) {
    if !IsDefined(this.m_root) {
      return;
    }
    let t = this.m_reels[reel * 3 + row];
    t.SetText(word);
    let c = CPScreen.White();
    switch kind {
      case 0:
        if rank < 3 { c = CPScreen.Gold(); }
        if rank >= 5 { c = CPScreen.Dim(); }
        break;
      case 1: c = CPScreen.Ice(); break;
      case 2: c = CPScreen.Col(1.10, 0.25, 0.75); break;
      case 3: c = CPScreen.Col(1.20, 0.60, 0.05); break;
      case 4: c = CPScreen.Col(0.25, 0.28, 0.32); break;
    }
    t.SetTintColor(c);
  }

  public final func SlotWords(word: String, stake: String, keys: String) {
    if !IsDefined(this.m_root) {
      return;
    }
    this.m_slotsWord.SetText(word);
    this.m_slotsStake.SetText(stake);
    this.m_slotsKeys.SetText(keys);
  }

  /// everything that would fade away with the frames is put away at once
  public final func Still() {
    if !IsDefined(this.m_root) {
      return;
    }
    let i = 0;
    while i < 3 {
      this.m_now[i] = 0.0;
      this.m_to[i] = 0.0;
      this.Paint(i);
      i += 1;
    }
    this.m_noteLeft = 0.0;
    this.m_note.SetOpacity(0.0);
    this.m_areaLeft = 0.0;
    this.m_area.SetOpacity(0.0);
    this.m_flight.SetVisible(false);
  }

  public final func Gone() {
    this.m_root = null;
    this.m_promptOn = "";
    this.m_areaLeft = 0.0;
    this.m_noteLeft = 0.0;
  }
}
