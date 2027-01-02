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
  private let m_felt: wref<CPFelt>;     // the tables' own view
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

  // the name of a place (the multiplayer palace's ui/zone.rml): wide letters, a thin gold line that grows from its middle, the
  // station's nine levels on it; a light glides along it from the level of the last name to this one's
  private let m_area: ref<inkCanvas>;
  private let m_areaName: ref<inkCanvas>;
  private let m_areaSub: ref<inkCanvas>;
  private let m_areaLetters: array<ref<inkText>>;       // the name's, then the line's under it
  private let m_areaLine: ref<inkCanvas>;
  private let m_areaDots: array<ref<inkRectangle>>;
  private let m_areaMark: ref<inkCanvas>;
  private let m_areaFrom: Float;
  private let m_areaTo: Float;
  private let m_areaLevel: Int32;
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

  private let m_hand: ref<inkCanvas>;   // the hand on a table (Palm.reds): the pointer, the numbers by the chips and the cards, the dealer's words
  private let m_pointer: ref<inkCanvas>;
  private let m_words: array<ref<inkText>>;     // each twice: its shadow, itself
  private let m_wordIs: array<String>;
  private let m_wordLook: array<Int32>;
  private let m_wordN: Int32;
  private let m_wordOn: Int32;
  private let m_said: array<ref<inkText>>;      // the dealer's words, the help under them
  private let m_page: ref<inkCanvas>;
  private let m_low: Bool;                      // they stand at the bottom of the picture, not at its top
  private let m_rooms: array<Float>;            // what has its room in the picture: the middle x y, half the width and the height
  private let m_saidIs: array<String>;
  private let m_saidNow: array<Float>;
  private let m_saidTo: array<Float>;

  public final static func Col(r: Float, g: Float, b: Float) -> HDRColor {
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

  public final func Rect(parent: ref<inkCompoundWidget>, name: CName, col: HDRColor, opacity: Float) -> ref<inkRectangle> {
    let r = new inkRectangle();
    r.SetName(name);
    r.SetTintColor(col);
    r.SetOpacity(opacity);
    r.Reparent(parent);
    return r;
  }

  public final func Label(parent: ref<inkCompoundWidget>, name: CName, size: Int32, style: CName, col: HDRColor) -> ref<inkText> {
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
  public final func Panel(parent: ref<inkCompoundWidget>, name: CName, w: Float, h: Float) -> ref<inkCanvas> {
    let c = new inkCanvas();
    c.SetName(name);
    c.SetSize(w, h);
    c.SetInteractive(false);
    c.Reparent(parent);
    return c;
  }

  public final func Put(w: ref<inkWidget>, x: Float, y: Float) {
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
    this.m_area = this.Panel(root, n"area", 2600.0, 340.0);
    this.m_area.SetAnchor(inkEAnchor.TopCenter);
    this.m_area.SetAnchorPoint(0.5, 0.0);
    this.m_area.SetMargin(0.0, 262.0, 0.0, 0.0);
    this.m_area.SetOpacity(0.0);
    let shade = new inkImage();
    shade.SetName(n"shade");
    shade.SetAtlasResource(r"base\\gameplay\\gui\\common\\shadow_blobs.inkatlas");
    shade.SetTexturePart(n"shadowBlobSquare_big");
    shade.SetTintColor(CPScreen.Col(0.0, 0.0, 0.0));
    shade.SetSize(2600.0, 600.0);
    shade.SetOpacity(0.72);
    shade.Reparent(this.m_area);
    this.Put(shade, 0.0, -170.0);
    this.m_areaName = this.Panel(this.m_area, n"name", 2600.0, 120.0);
    this.Put(this.m_areaName, 0.0, 0.0);
    this.m_areaSub = this.Panel(this.m_area, n"sub", 2600.0, 60.0);
    this.Put(this.m_areaSub, 0.0, 178.0);
    ArrayClear(this.m_areaLetters);
    k = 0;
    while k < 34 + 46 {
      let letter = this.Label(k < 34 ? this.m_areaName : this.m_areaSub, n"letter", k < 34 ? 92 : 38, n"Medium", k < 34 ? CPScreen.White() : CPScreen.Gold());
      letter.SetAnchor(inkEAnchor.TopLeft);
      letter.SetAnchorPoint(0.5, 0.0);
      letter.SetVisible(false);
      ArrayPush(this.m_areaLetters, letter);
      k += 1;
    }
    this.m_areaLine = this.Panel(this.m_area, n"line", 840.0, 4.0);
    this.Put(this.m_areaLine, 880.0, 136.0);
    // (no gradients here: five stretches, fainter towards its ends)
    let ends: array<Float> = [0.0, 70.0, 150.0, 690.0, 770.0, 840.0];
    let faint: array<Float> = [0.22, 0.6, 1.0, 0.6, 0.22];
    k = 0;
    while k < 5 {
      let piece = this.Rect(this.m_areaLine, n"piece", CPScreen.Gold(), faint[k]);
      this.Put(piece, ends[k], 1.0);
      piece.SetSize(ends[k + 1] - ends[k], 2.0);
      k += 1;
    }
    ArrayClear(this.m_areaDots);
    k = 0;
    while k < 9 {
      let dot = this.Rect(this.m_area, n"dot", CPScreen.Gold(), 0.7);
      this.Put(dot, 880.0 + 84.0 * Cast<Float>(k + 1) - 5.0, 133.0);
      dot.SetSize(10.0, 10.0);
      dot.SetRotation(45.0);
      ArrayPush(this.m_areaDots, dot);
      k += 1;
    }
    this.m_areaMark = this.Panel(this.m_area, n"mark", 60.0, 60.0);
    this.Put(this.m_areaMark, 1270.0, 108.0);
    k = 0;
    while k < 3 {
      let size2 = k == 0 ? 44.0 : (k == 1 ? 32.0 : 21.0);
      let gem = this.Rect(this.m_areaMark, n"gem", k == 2 ? CPScreen.Col(1.45, 1.22, 0.78) : CPScreen.Gold(), k == 2 ? 1.0 : 0.16);
      this.Put(gem, 30.0 - size2 * 0.5, 30.0 - size2 * 0.5);
      gem.SetSize(size2, size2);
      gem.SetRotation(45.0);
      k += 1;
    }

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
    this.SideReady(root);
    this.TalkReady(root);
    this.RouteReady(root);
    // a page over the whole picture (Vanta.reds lays it out), under the hand
    this.m_page = this.Panel(root, n"page", 3840.0, 2160.0);
    this.Put(this.m_page, 0.0, 0.0);
    this.m_page.SetVisible(false);
    this.HandReady(root);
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
      this.AreaStep();
      busy = true;
    }
    if this.m_noteLeft > 0.0 {
      this.m_noteLeft -= dt;
      this.m_note.SetOpacity(CPGeo.Clamp01(this.m_noteLeft / 0.5));
      busy = true;
    }
    if this.SaidStep(dt) { busy = true; }
    return busy;
  }

  // ------------------------------------------------------------------ words
  /// how wide a letter of the interface's typeface is (Rajdhani Medium, in its own size)
  private final static func Wide(c: String) -> Float {
    let all = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 ,.-/'&():";
    let wide: array<Float> = [0.540, 0.549, 0.541, 0.556, 0.480, 0.457, 0.541, 0.572, 0.241, 0.505, 0.538, 0.451, 0.705, 0.581, 0.553, 0.526, 0.560, 0.537, 0.555, 0.427, 0.554, 0.506, 0.797, 0.514, 0.500, 0.493, 0.520, 0.322, 0.482, 0.500, 0.526, 0.489, 0.505, 0.395, 0.526, 0.505, 0.254, 0.194, 0.194, 0.312, 0.400, 0.186, 0.603, 0.290, 0.290, 0.194];
    let i = StrFindFirst(all, c);
    return i >= 0 && i < ArraySize(wide) ? wide[i] : 0.54;
  }

  /// words letter by letter, wide apart, round the middle: the name (0) or the line under it (1)
  private final func Spell(k: Int32, text: String) {
    let first = k == 0 ? 0 : 34;
    let most = k == 0 ? 34 : 46;
    let up = StrUpper(text);
    let n = Min(StrLen(up), most);
    let size = k == 0 ? (n > 24 ? 74.0 : 92.0) : 38.0;
    let gap = k == 0 ? (n > 24 ? 20.0 : 30.0) : 16.0;
    let wide = -gap;
    let i = 0;
    while i < n {
      wide += CPScreen.Wide(StrMid(up, i, 1)) * size + gap;
      i += 1;
    }
    let x = 1300.0 - wide * 0.5;
    i = 0;
    while i < most {
      let letter = this.m_areaLetters[first + i];
      if i < n {
        let c = StrMid(up, i, 1);
        let w = CPScreen.Wide(c) * size;
        letter.SetVisible(!Equals(c, " "));
        letter.SetFontSize(Cast<Int32>(size));
        letter.SetText(c);
        letter.SetMargin(x + w * 0.5, k == 0 ? (92.0 - size) * 0.5 : 0.0, 0.0, 0.0);
        x += w + gap;
      } else {
        letter.SetVisible(false);
      }
      i += 1;
    }
  }

  /// the station's nine levels from the bottom; which one a place is on (0: not aboard)
  public final static func Level(part: String, z: Float) -> Int32 {
    if z < 14800.0 { return 0; }
    switch part {
      case "MAINTENANCE": return 1;
      case "CINEMA LEVEL": return 2;
      case "PENTHOUSES": return 2;
      case "HOLO OPERA HOUSE": return 2;
      case "CASINO RING": return 3;
      case "MEDBAY": return 3;
      case "PALACE CORE": return 3;
      case "GALLERIA LEVEL": return 4;
      case "RESORT RING": return 5;
      case "GRAND HOTEL / RESORT RING": return 5;
      case "SKY GARDEN LEVEL": return 6;
      case "STAFF RESIDENCES": return 7;
      case "SKY PORT": return 8;
      case "HEAD ADMIN DOME": return 9;
    }
    if z < 14905.5 { return 2; }             // the penthouses' NCART stations hang under their level
    let floors: array<Float> = [14908.0, 14918.0, 15042.0, 15116.0, 15192.0, 15250.0, 15394.0, 15416.0, 15451.0];
    let best = 0;
    let i = 1;
    while i < 9 {
      if AbsF(z - floors[i]) < AbsF(z - floors[best]) { best = i; }
      i += 1;
    }
    return best + 1;
  }

  /// the name of a place, what it belongs to, the level it is on (0: none)
  public final func Area(name: String, sub: String, level: Int32) {
    if !this.Ready() {
      return;
    }
    // what stands in brackets goes to the line under the name: PENTHOUSE 5, MIDNIGHT VIOLET / PENTHOUSES
    let title = name;
    let line = sub;
    let a = StrFindFirst(name, " (");
    if a > 0 && StrEndsWith(name, ")") {
      let note = StrUpper(StrMid(name, a + 2, StrLen(name) - a - 3));
      title = StrLeft(name, a);
      if StrFindFirst(sub, note) < 0 { line = note + " / " + sub; }
    } else {
      a = StrFindFirst(name, ", dock ");
      if a > 0 {
        title = StrLeft(name, a);
        line = sub + " / DOCK " + StrMid(name, a + 7, 2);
      } else {
        a = StrFindFirst(name, ", NCART");
        if a > 0 {
          title = StrLeft(name, a);
          line = StrUpper(StrMid(name, a + 2, 20));          // NCART, or NCART STATION
        }
      }
    }
    this.Spell(0, title);
    this.Spell(1, line);
    this.m_areaTo = level > 0 ? 84.0 * Cast<Float>(level - 5) : 0.0;
    this.m_areaFrom = level > 0 && this.m_areaLevel > 0 ? 84.0 * Cast<Float>(this.m_areaLevel - 5) : this.m_areaTo;
    if level > 0 { this.m_areaLevel = level; }
    let i = 0;
    while i < ArraySize(this.m_areaDots) {
      this.m_areaDots[i].SetVisible(level > 0);
      i += 1;
    }
    this.m_areaLeft = 5.2;
    this.AreaStep();
  }

  private final static func Ease(t: Float) -> Float {
    let u = 1.0 - CPGeo.Clamp01(t);
    return 1.0 - u * u * u;
  }

  /// its picture at this moment: the line first, then the name, the line under it and the light; gone after 5.2 s
  private final func AreaStep() {
    let t = 5.2 - this.m_areaLeft;
    this.m_area.SetOpacity(CPGeo.Clamp01(MinF(this.m_areaLeft / 0.6, t / 0.25)));
    let grown = CPScreen.Ease(t / 0.8) * (this.m_areaLeft < 0.6 ? 0.35 + 0.65 * CPGeo.Clamp01(this.m_areaLeft / 0.6) : 1.0);
    this.m_areaLine.SetScale(CPGeo.V2(MaxF(0.01, grown), 1.0));
    let a = CPGeo.Clamp01((t - 0.12) / 0.6);
    this.m_areaName.SetOpacity(a);
    this.m_areaName.SetMargin(0.0, 18.0 * (1.0 - CPScreen.Ease(a)), 0.0, 0.0);
    let b = CPGeo.Clamp01((t - 0.38) / 0.5);
    this.m_areaSub.SetOpacity(b);
    this.m_areaSub.SetMargin(0.0, 178.0 - 12.0 * (1.0 - CPScreen.Ease(b)), 0.0, 0.0);
    let i = 0;
    while i < ArraySize(this.m_areaDots) {
      this.m_areaDots[i].SetOpacity(0.7 * CPGeo.Clamp01((t - 0.25 - 0.03 * Cast<Float>(i)) / 0.3));
      i += 1;
    }
    this.m_areaMark.SetOpacity(CPGeo.Clamp01((t - 0.3) / 0.25));
    this.m_areaMark.SetMargin(1270.0 + this.m_areaFrom + (this.m_areaTo - this.m_areaFrom) * CPScreen.Ease((t - 0.3) / 1.1), 108.0, 0.0, 0.0);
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

  public final func MenuOff() {
    if IsDefined(this.m_root) {
      this.m_menu.SetVisible(false);
      this.m_side.SetVisible(false);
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
      let t = this.Line(c, 0.0, 46.0, 34, n"Medium", CPScreen.White());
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

  private final func Line(parent: ref<inkCompoundWidget>, x: Float, y: Float, size: Int32, style: CName, col: HDRColor) -> ref<inkText> {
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
    let name = this.Line(c, 212.0, 40.0, 66, n"Bold", CPScreen.Gold());
    name.SetText("BRENDAN");
    this.m_talkPlace = this.Line(c, 214.0, 118.0, 36, n"Medium", CPScreen.Dim());
    this.Plate(c, 52.0, 204.0, 1616.0, 186.0, CPScreen.White(), 0.05);
    this.Plate(c, 52.0, 204.0, 8.0, 186.0, CPScreen.Gold(), 1.0);
    this.m_talkLine = this.Line(c, 96.0, 222.0, 46, n"Medium", CPScreen.White());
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
      let d = this.Line(c, x + 33.0, 443.0, 38, n"Bold", dark);
      d.SetText(IntToString(i + 1));
      ArrayPush(this.m_talkDigits, d);
      ArrayPush(this.m_talkWords, this.Line(c, x + 82.0, 442.0, 38, n"Medium", CPScreen.White()));
      i += 1;
    }
    this.m_talkEdge = this.Plate(c, 52.0, 540.0, 1616.0, 92.0, CPScreen.Gold(), 0.25);
    this.Plate(c, 55.0, 543.0, 1610.0, 86.0, dark, 1.0);
    this.m_talkField = this.Line(c, 84.0, 562.0, 40, n"Medium", CPScreen.Dim());
    this.m_talkFoot = this.Line(c, 54.0, 660.0, 32, n"Medium", CPScreen.Dim());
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

  // ------------------------------------------------------------------ beside a picture (the cameras): a plate at the left
  private final func SideReady(root: ref<inkCanvas>) {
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

  /// at the tables the view is the mod's own (Felt.reds): it knows best what it sees
  public final func Through(f: ref<CPFelt>) {
    this.m_felt = f;
  }

  /// a point of the world in the picture, from -1 to 1 each way; Z: how far before the eye, 0 and less: behind it
  private final func Ndc(p: Vector4) -> Vector4 {
    if IsDefined(this.m_felt) {
      let o = this.m_felt.Sees(p);
      if o.W > 0.0 { return o; }
    }
    let v = GameInstance.GetCameraSystem(GetGameInstance()).ProjectPoint(p);
    return CPGeo.V(v.X, v.Y, v.W, 1.0);
  }

  // The game bends its interface as if it were drawn on the inside of a drum: towards the left and the right edge everything stands further from
  // the picture's middle line than it was laid. Measured point by point in the game's own pictures (2 January 2027; 320 places, half a point off at most).
  // What is to lie over a thing in the world is laid where the bend brings it there; where the pointer is seen is reckoned the same way.
  private final static func Bend(x: Float, y: Float) -> Vector2 {
    let o: Vector2;
    o.X = x * (1.0 + 0.00995 * y * y);
    o.Y = y * (1.0 + 0.08397 * x * x + 0.01035 * x * x * x * x);
    return o;
  }

  private final static func Unbend(x: Float, y: Float) -> Vector2 {
    let o: Vector2;
    o.X = x;
    o.Y = y;
    let i = 0;
    while i < 4 {
      o.Y = y / (1.0 + 0.08397 * o.X * o.X + 0.01035 * o.X * o.X * o.X * o.X);
      o.X = x / (1.0 + 0.00995 * o.Y * o.Y);
      i += 1;
    }
    return o;
  }

  /// -1 to 1 over the window as a place on the stage, and the way back
  private final func Staged(x: Float, y: Float, z: Float) -> Vector4 {
    return CPGeo.V(((x * 0.5 + 0.5) * this.m_wide - (this.m_wide - 3840.0 * this.m_scale) * 0.5) / this.m_scale,
      ((0.5 - y * 0.5) * this.m_high - (this.m_high - 2160.0 * this.m_scale) * 0.5) / this.m_scale, z, 1.0);
  }

  /// where on the stage a thing has to be laid to be seen over a point of the world; Z less than 0: behind the view
  public final func Seen(p: Vector4) -> Vector4 {
    let v = this.Ndc(p);
    let b = CPScreen.Unbend(ClampF(v.X, -3.0, 3.0), ClampF(v.Y, -3.0, 3.0));
    return this.Staged(b.X, b.Y, v.Z);
  }

  /// where a point of the world really is in the picture, in the stage's units
  public final func Picture(p: Vector4) -> Vector4 {
    let v = this.Ndc(p);
    return this.Staged(v.X, v.Y, v.Z);
  }

  /// where in the picture a place on the stage is really seen
  public final func Pointed(x: Float, y: Float) -> Vector4 {
    let b = CPScreen.Bend((x - 1920.0) * this.m_scale / (this.m_wide * 0.5), (1080.0 - y) * this.m_scale / (this.m_high * 0.5));
    return this.Staged(b.X, b.Y, 1.0);
  }

  /// how far the window goes beyond the stage at each side; how high it is in the stage's units; its width over its height
  public final func Margin() -> Vector2 {
    let m: Vector2;
    m.X = MaxF(0.0, (this.m_wide / this.m_scale - 3840.0) * 0.5);
    m.Y = MaxF(0.0, (this.m_high / this.m_scale - 2160.0) * 0.5);
    return m;
  }

  public final func High() -> Float = this.m_high / this.m_scale
  public final func Aspect() -> Float = this.m_wide / MaxF(1.0, this.m_high)

  /// the page over the whole picture, empty; off: everything on it goes
  public final func Page(on: Bool) -> ref<inkCanvas> {
    if !this.Ready() {
      return null;
    }
    this.m_page.RemoveAllChildren();
    this.m_page.SetVisible(on);
    return this.m_page;
  }

  // ------------------------------------------------------------------ the hand on a table
  private final func HandReady(root: ref<inkCanvas>) {
    this.m_hand = this.Panel(root, n"hand", 3840.0, 2160.0);
    this.Put(this.m_hand, 0.0, 0.0);
    ArrayClear(this.m_words);
    ArrayClear(this.m_wordIs);
    ArrayClear(this.m_wordLook);
    this.m_wordOn = 0;
    this.m_wordN = 0;
    let i = 0;
    while i < 40 {
      let k = 0;
      while k < 2 {
        let t = this.Label(this.m_hand, n"word", 42, n"Medium", k == 0 ? CPScreen.Col(0.0, 0.0, 0.0) : CPScreen.White());
        t.SetAnchor(inkEAnchor.TopLeft);
        t.SetAnchorPoint(0.5, 0.5);
        t.SetOpacity(k == 0 ? 0.75 : 1.0);
        t.SetVisible(false);
        ArrayPush(this.m_words, t);
        k += 1;
      }
      ArrayPush(this.m_wordIs, "");
      ArrayPush(this.m_wordLook, -1);
      i += 1;
    }
    ArrayClear(this.m_said);
    this.m_saidIs = ["", ""];
    this.m_saidNow = [0.0, 0.0];
    this.m_saidTo = [0.0, 0.0];
    i = 0;
    while i < 2 {
      let size = i == 0 ? 56 : 38;
      let y = i == 0 ? 1908.0 : 2016.0;
      let back = this.Middle(this.m_hand, n"back", size, n"Medium", CPScreen.Col(0.0, 0.0, 0.0), y + 3.0);
      let text = this.Middle(this.m_hand, n"said", size, n"Medium", i == 0 ? CPScreen.Ivory() : CPScreen.Col(0.79, 0.76, 0.70), y);
      back.SetOpacity(0.0);
      text.SetOpacity(0.0);
      ArrayPush(this.m_said, back);
      ArrayPush(this.m_said, text);
      i += 1;
    }
    // the pointer: a small gold diamond with a dark rim
    this.m_pointer = this.Panel(this.m_hand, n"pointer", 2.0, 2.0);
    this.m_pointer.SetVisible(false);
    i = 0;
    while i < 2 {
      let side = i == 0 ? 27.0 : 19.0;
      let d = this.Rect(this.m_pointer, n"diamond", i == 0 ? CPScreen.Col(0.02, 0.015, 0.01) : CPScreen.Col(1.15, 0.94, 0.58), i == 0 ? 0.85 : 1.0);
      d.SetAnchor(inkEAnchor.TopLeft);
      d.SetAnchorPoint(0.5, 0.5);
      d.SetMargin(0.0, 0.0, 0.0, 0.0);
      d.SetSize(side, side);
      d.SetRenderTransformPivot(0.5, 0.5);
      d.SetRotation(45.0);
      i += 1;
    }
  }

  private final static func Ivory() -> HDRColor = CPScreen.Col(0.965, 0.945, 0.906)

  /// 0 plain, 1 another's, 2 gold, 3 red, 4 green, 5 a machine's lamps
  private final static func Ink(style: Int32) -> HDRColor {
    switch style {
      case 1: return CPScreen.Col(0.74, 0.70, 0.64);
      case 2: return CPScreen.Col(1.08, 0.84, 0.48);
      case 3: return CPScreen.Col(1.05, 0.50, 0.46);
      case 4: return CPScreen.Col(0.58, 0.98, 0.70);
      case 5: return CPScreen.Col(1.30, 0.86, 0.36);
    }
    return CPScreen.Ivory();
  }

  public final func Pointer(on: Bool, x: Float, y: Float) {
    if this.Ready() {
      this.m_pointer.SetVisible(on);
      if on { this.Put(this.m_pointer, x, y); }
    }
  }

  /// where the dealer's words and the help stand: at the top of the picture, where the dealer is, or (low) at its bottom -- at the card tables
  /// and at craps the plates and the chips are there
  public final func Lines(low: Bool) {
    if !this.Ready() {
      return;
    }
    this.m_low = low;
    let i = 0;
    while i < 2 {
      let y = this.LineAt(i);
      this.m_said[i * 2].SetMargin(0.0, y + 3.0, 0.0, 0.0);
      this.m_said[i * 2 + 1].SetMargin(0.0, y, 0.0, 0.0);
      i += 1;
    }
  }

  private final func LineAt(i: Int32) -> Float = this.m_low ? (i == 0 ? 1908.0 : 2016.0) : (i == 0 ? 86.0 : 168.0)

  /// the numbers, all of them anew: WordsBegin, Word ..., WordsEnd
  public final func WordsBegin() {
    this.m_wordN = 0;
    ArrayClear(this.m_rooms);
    let i = 0;
    while i < ArraySize(this.m_saidTo) {
      if this.m_saidTo[i] > 0.5 {
        let high = i == 0 ? 56.0 : 38.0;
        this.Room(1920.0, this.LineAt(i) + high * 0.64, Cast<Float>(StrLen(this.m_saidIs[i])) * high * 0.22, high * 0.6);
      }
      i += 1;
    }
  }

  private final func Room(x: Float, y: Float, w: Float, h: Float) {
    ArrayPush(this.m_rooms, x);
    ArrayPush(this.m_rooms, y);
    ArrayPush(this.m_rooms, w);
    ArrayPush(this.m_rooms, h);
  }

  /// words at a point of the world; size: 0 small, 1 big, 2 huge, more: so many units high; first (before all others): the others make room for it
  public final func Word(at: Vector4, text: String, style: Int32, opt size: Int32, opt first: Bool) {
    if this.m_wordN >= 40 || !this.Ready() {
      return;
    }
    let p = this.Seen(at);
    let m = this.Margin();
    if p.Z <= 0.0 || p.X < -m.X || p.X > 3840.0 + m.X || p.Y < -m.Y || p.Y > 2160.0 + m.Y {
      return;
    }
    let high = size == 0 ? (style == 1 ? 36 : 42) : (size == 1 ? 68 : (size == 2 ? 108 : size));
    let look = high * 10 + style;
    // (a word stays whole in the picture: half a letter's width on average, and a little air)
    let hx = MinF(1700.0, Cast<Float>(StrLen(text) * high) * 0.25 + 12.0);
    let hy = Cast<Float>(high) * 0.66 + 8.0;
    p.X = MaxF(hx - m.X, MinF(3840.0 + m.X - hx, p.X));
    p.Y = MaxF(hy - m.Y, MinF(2160.0 + m.Y - hy, p.Y));
    // (a number that would lie under the dealer's words or under the name at the pointer waits)
    let w = hx * 0.9;
    let h = Cast<Float>(high) * 0.45;
    let r = 0;
    while r + 3 < ArraySize(this.m_rooms) {
      if AbsF(p.X - this.m_rooms[r]) < w + this.m_rooms[r + 2] && AbsF(p.Y - this.m_rooms[r + 1]) < h + this.m_rooms[r + 3] {
        return;
      }
      r += 4;
    }
    if first { this.Room(p.X, p.Y, w, h); }
    let i = this.m_wordN;
    this.m_wordN += 1;
    let fresh = i >= this.m_wordOn;
    let k = 0;
    while k < 2 {
      let t = this.m_words[i * 2 + k];
      if NotEquals(this.m_wordIs[i], text) { t.SetText(text); }
      if this.m_wordLook[i] != look {
        t.SetFontSize(high);
        if k == 1 { t.SetTintColor(CPScreen.Ink(style)); }
      }
      if fresh { t.SetVisible(true); }
      t.SetMargin(p.X + (k == 0 ? 3.0 : 0.0), p.Y + (k == 0 ? 3.0 : 0.0), 0.0, 0.0);
      k += 1;
    }
    this.m_wordIs[i] = text;
    this.m_wordLook[i] = look;
    if fresh { this.m_wordOn = i + 1; }
  }

  public final func WordsEnd() {
    while this.m_wordOn > this.m_wordN {
      this.m_wordOn -= 1;
      if this.m_wordOn * 2 + 1 < ArraySize(this.m_words) {
        this.m_words[this.m_wordOn * 2].SetVisible(false);
        this.m_words[this.m_wordOn * 2 + 1].SetVisible(false);
      }
    }
  }

  /// the dealer's words (nothing: they fade); style: 0 plain, 1 something won, 2 no
  public final func Say(text: String, style: Int32) {
    if this.Speak(0, text) { this.m_said[1].SetTintColor(style == 1 ? CPScreen.Ink(2) : (style == 2 ? CPScreen.Col(1.05, 0.66, 0.62) : CPScreen.Ivory())); }
  }

  /// what the mouse does here, under them
  public final func Help(text: String) {
    this.Speak(1, text);
  }

  private final func Speak(i: Int32, text: String) -> Bool {
    if !this.Ready() {
      return false;
    }
    if Equals(text, "") {
      this.m_saidTo[i] = 0.0;
      return false;
    }
    if NotEquals(this.m_saidIs[i], text) {
      this.m_saidIs[i] = text;
      this.m_said[i * 2].SetText(text);
      this.m_said[i * 2 + 1].SetText(text);
      this.m_saidNow[i] = 0.0;
    }
    this.m_saidTo[i] = 1.0;
    return true;
  }

  /// they come in a fifth of a second and go in a third
  private final func SaidStep(dt: Float) -> Bool {
    let busy = false;
    let i = 0;
    while i < ArraySize(this.m_saidNow) {
      if this.m_saidNow[i] != this.m_saidTo[i] {
        this.m_saidNow[i] = this.m_saidTo[i] > 0.5 ? MinF(1.0, this.m_saidNow[i] + dt / 0.2) : MaxF(0.0, this.m_saidNow[i] - dt / 0.33);
        this.m_said[i * 2].SetOpacity(0.7 * this.m_saidNow[i]);
        this.m_said[i * 2 + 1].SetOpacity(this.m_saidNow[i]);
        busy = true;
      }
      i += 1;
    }
    return busy;
  }

  /// words in the middle of a plate, so far under its top
  private final func Middle(parent: ref<inkCompoundWidget>, name: CName, size: Int32, style: CName, col: HDRColor, y: Float) -> ref<inkText> {
    let t = this.Label(parent, name, size, style, col);
    t.SetAnchor(inkEAnchor.TopCenter);
    t.SetAnchorPoint(0.5, 0.0);
    t.SetMargin(0.0, y, 0.0, 0.0);
    return t;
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
