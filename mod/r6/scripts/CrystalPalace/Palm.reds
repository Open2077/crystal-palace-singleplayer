// Crystal Palace -- the hand on the table (the multiplayer palace's client/felt.lua, for one player). There is no panel and no list any
// more: seated, the mouse is your hand on the table itself.
//
//   * your chips lie on the felt before you, a little stack of each kind you can bet; the next one hangs from your hand over the box you
//     point at and goes down with a click (the right button takes back; the wheel, 1 to 7 or a click on a stack changes the chip);
//   * the moves are brass plates on the table's rim -- DEAL, HIT, STAND, SPIN, FOLD ... -- only those you can play right now lie there;
//     they rise under the pointer and are pressed down by a click (Rims.reds says where everything lies);
//   * at the pool table the cue follows the pointer, and a slot machine turns real reels (Pool.reds, Slots.reds).
//
// Drawn over the picture are only the small numbers by the chips and the cards, the dealer's words, and a line that says what the mouse
// does. On a pad: the right stick is the hand, A the click, X the table's first plate, the shoulders the wheel, B stands up.
module CrystalPalace

/// a game played with the hand on the table: what the hand asks it, and what it tells it
public abstract class CPSeated extends IScriptable {
  /// what lies on the rim from the sitter's left: 100 * what it does + its word (CPModels.Plate); -1 nothing. The last place is LEAVE's
  public func Moves() -> array<Int32> {
    let none: array<Int32>;
    return none;
  }

  public func Press(act: Int32) -> Void {
    return;
  }

  /// may chips be put down now? the table's least and most
  public func Betting() -> Bool {
    return false;
  }

  public func Least() -> Int32 {
    return 0;
  }

  public func Most() -> Int32 {
    return 0;
  }

  /// the box at a point of the felt (-1 none), where its chips lie, what it is, how much lies there and how high
  public func Box(x: Float, y: Float) -> Int32 {
    return -1;
  }

  public func BoxAt(box: Int32) -> Vector4 {
    return CPGeo.V(0.0, 0.0, 0.0, 1.0);
  }

  public func BoxName(box: Int32) -> String {
    return "";
  }

  public func BoxLies(box: Int32) -> Int32 {
    return 0;
  }

  /// a box that is no bet but a question (insurance): a click answers it
  public func Asks(box: Int32) -> Bool {
    return false;
  }

  public func Bet(box: Int32) -> Void {
    return;
  }

  public func Back(box: Int32) -> Void {
    return;
  }

  /// the wheel (1 up, -1 down): true: the game took it, it does not change the chip
  public func Wheel(up: Int32) -> Bool {
    return false;
  }

  /// a key of the game's own: true: it took it
  public func Hot(k: EInputKey) -> Bool {
    return false;
  }

  /// pool: the hand over the cloth, and the button held and let go there
  public func Over(x: Float, y: Float) -> Void {
    return;
  }

  public func Grip(down: Bool, x: Float, y: Float) -> Void {
    return;
  }

  /// the numbers by the chips and the cards (CPPalm.Word). (No class of the mod may stand in this one's own lines: a compiler that comes here
  /// by way of one of the games would write that game's class twice, the first time without its code)
  public func Words() -> Void {
    return;
  }

  public func Help() -> String {
    return "";
  }

  /// a page over the whole picture instead of a table (the security consoles): it has a pointer of its own, nothing lies before V
  public func Flat() -> Bool {
    return false;
  }

  /// the pointer on that page, and the button going down on it
  public func Hover(x: Float, y: Float) -> Void {
    return;
  }

  public func Click(x: Float, y: Float) -> Void {
    return;
  }

  /// V wants to stand up
  public func Quit() -> Void {
    return;
  }
}

/// one place for a plate on the rim
public class CPPlate extends IScriptable {
  public let x: Float;
  public let y: Float;
  public let z: Float;
  public let yaw: Float;
  public let pitch: Float;
  public let wants: Int32;             // 100 * what it does + its word; -1 nothing
  public let has: Int32;               // the word of the plate that lies there; -1 none
  public let it: ref<CPItem>;
  public let up: Float;
  public let pressed: Float;           // when it was pressed
  public let edge: array<Float>;       // its corners on the screen's stage: x y each; empty: not in the picture
}

/// one of the seven chips before the seat
public class CPStack extends IScriptable {
  public let x: Float;
  public let y: Float;
  public let z: Float;
  public let many: Int32;
  public let it: ref<CPItem>;
  public let sx: Float;                // on the screen's stage, and how big
  public let sy: Float;
  public let sr: Float;
}

public class CPPalm extends IScriptable {
  public let sys: wref<CPSystem>;
  private let m_game: ref<CPSeated>;   // none: nobody sits
  private let m_kind: Int32;
  private let m_plates: array<ref<CPPlate>>;
  private let m_chips: array<ref<CPStack>>;
  private let m_chip: Int32;           // which of the seven is bet
  private let m_x: Float;              // the pointer on the screen's stage (3840 x 2160)
  private let m_y: Float;
  private let m_dirty: Bool;
  private let m_moving: Float;         // the view still swings so long
  private let m_on: Int32;             // what the pointer is on: 0 nothing, 1 a plate, 2 a chip, 3 the felt
  private let m_which: Int32;
  private let m_fx: Float;             // where on the felt
  private let m_fy: Float;
  private let m_box: Int32;
  private let m_held: Bool;            // the button is down on the cloth
  private let m_map: array<Float>;     // from the screen's stage to the felt; empty: not known
  private let m_mapX: Float;
  private let m_mapY: Float;
  private let m_hand: ref<CPItem>;     // the next chip
  private let m_handIs: Int32;
  private let m_ring: ref<CPItem>;
  private let m_mark: ref<CPItem>;     // the ring round the stack one bets with
  private let m_say: Float;            // the dealer's words and the help stand until then
  private let m_help: Float;
  private let m_sure: Int32;
  private let m_sureAt: Float;
  private let m_since: Float;
  private let m_bets: Int32;           // (for the log)
  private let m_presses: Int32;
  private let m_flat: Bool;            // a page, no table

  public final static func Values() -> array<Int32> = [1, 5, 25, 100, 500, 1000, 5000]
  public final static func Wide() -> Float = 0.124
  public final static func Deep() -> Float = 0.052

  public final func On() -> Bool = IsDefined(this.m_game)
  public final func Chip() -> Int32 {
    let v = CPPalm.Values();
    return v[this.m_chip];
  }

  // ------------------------------------------------------------------ V sits down, stands up
  /// (the felt's view has been taken already: CPFelt.Sit)
  public final func Sit(game: ref<CPSeated>) {
    this.Rise();
    let f = this.sys.Felt();
    this.m_game = game;
    this.m_kind = f.Kind();
    this.m_flat = game.Flat();
    this.m_since = this.sys.Now();
    this.m_bets = 0;
    this.m_presses = 0;
    if this.m_flat {
      this.m_x = 1920.0;
      this.m_y = 1080.0;
      this.m_moving = 0.0;
      CPLog("hand", "on a console");
      return;
    }
    let a = CPRims.Of(this.m_kind);
    let np = RoundF(a[0]);
    let nc = RoundF(a[1]);
    let at = 2 + f.Seat() * (np * 5 + nc * 3 + 6);
    let i = 0;
    while i < np {
      let p = new CPPlate();
      p.x = a[at];
      p.y = a[at + 1];
      p.z = a[at + 2];
      p.yaw = a[at + 3];
      p.pitch = a[at + 4];
      p.wants = -1;
      p.has = -1;
      p.pressed = -9.0;
      ArrayPush(this.m_plates, p);
      at += 5;
      i += 1;
    }
    i = 0;
    while i < nc {
      let c = new CPStack();
      c.x = a[at];
      c.y = a[at + 1];
      c.z = a[at + 2];
      ArrayPush(this.m_chips, c);
      at += 3;
      i += 1;
    }
    this.m_x = 1920.0;
    this.m_y = 1340.0;
    this.m_on = 0;
    this.m_box = -1;
    this.m_dirty = true;
    this.m_moving = 1.6;
    this.m_handIs = -1;
    // the chip a sitting starts with: the smallest that is at least the table's least, if V has it
    let v = CPPalm.Values();
    this.m_chip = 0;
    while this.m_chip < 6 && v[this.m_chip] < game.Least() { this.m_chip += 1; }
    while this.m_chip > 0 && v[this.m_chip] > this.sys.Money() { this.m_chip -= 1; }
    this.sys.Screen().Pointer(true, this.m_x, this.m_y);
    this.sys.Screen().Lines(this.m_kind == 2 || this.m_kind >= 6);
    this.m_help = this.sys.Now() + 11.0;
    this.sys.Screen().Help(s"\(game.Help())     C: stand up");
    CPLog("hand", s"on table kind \(this.m_kind), seat \(f.Seat() + 1): \(np) plates, \(nc) chips, the chip \(this.Chip())");
  }

  public final func Rise() {
    if !IsDefined(this.m_game) {
      return;
    }
    this.m_game = null;
    let f = this.sys.Felt();
    let i = 0;
    while i < ArraySize(this.m_plates) {
      if IsDefined(this.m_plates[i].it) { f.Away(this.m_plates[i].it); }
      i += 1;
    }
    i = 0;
    while i < ArraySize(this.m_chips) {
      if IsDefined(this.m_chips[i].it) { f.Away(this.m_chips[i].it); }
      i += 1;
    }
    if IsDefined(this.m_hand) { f.Away(this.m_hand); }
    if IsDefined(this.m_ring) { f.Away(this.m_ring); }
    if IsDefined(this.m_mark) { f.Away(this.m_mark); }
    this.m_hand = null;
    this.m_ring = null;
    this.m_mark = null;
    ArrayClear(this.m_plates);
    ArrayClear(this.m_chips);
    ArrayClear(this.m_map);
    this.m_held = false;
    this.m_say = 0.0;
    this.m_help = 0.0;
    let s = this.sys.Screen();
    s.Pointer(false, 0.0, 0.0);
    s.Say("", 0);
    s.Help("");
    s.WordsBegin();
    s.WordsEnd();
    CPLog("hand", s"off the table after \(CPF(this.sys.Now() - this.m_since, 0)) s: \(this.m_presses) plates pressed, \(this.m_bets) chips put down");
  }

  /// the game has changed: what lies there to press, the numbers
  public final func Dirty() {
    this.m_dirty = true;
  }

  /// the view goes somewhere else for so long
  public final func Swings(seconds: Float) {
    this.m_moving = MaxF(this.m_moving, seconds + 0.25);
  }

  // ------------------------------------------------------------------ words
  /// the dealer's words, for so many seconds; style: 0 plain, 1 something won, 2 no
  public final func Say(text: String, opt style: Int32, opt seconds: Float) {
    if !IsDefined(this.m_game) {
      return;
    }
    this.sys.Screen().Say(text, style);
    this.m_dirty = true;
    this.m_say = Equals(text, "") ? 0.0 : this.sys.Now() + (seconds > 0.0 ? seconds : 7.0);
  }

  /// a number that lies at x, y, z of the table's frame; style: 0 plain, 1 another's, 2 gold, 3 red, 4 green, 5 a machine's lamps;
  /// size: 0 small, 1 big, 2 huge, more: so many units of the screen's stage
  /// first: laid before all others, which make room for it
  public final func Word(x: Float, y: Float, z: Float, text: String, style: Int32, opt size: Int32, opt first: Bool) {
    if NotEquals(text, "") { this.sys.Screen().Word(CPFelt.Out(this.sys.Felt().Place(), x, y, z), text, style, size, first); }
  }

  /// the pointer is on this box and its name stands over it (its number is in that name)
  public final func Named(box: Int32) -> Bool {
    return this.m_on == 3 && this.m_box == box && box >= 0 && (this.m_game.Betting() || this.m_game.Asks(box)) && NotEquals(this.m_game.BoxName(box), "");
  }

  /// the same over the i-th plate
  public final func Over(i: Int32, text: String, style: Int32) {
    if i < ArraySize(this.m_plates) && this.m_plates[i].wants >= 0 {
      let p = this.m_plates[i];
      this.Word(p.x + CPFelt.RotX(0.0, 0.053, p.yaw), p.y + CPFelt.RotY(0.0, 0.053, p.yaw), p.z + 0.01, text, style);
    }
  }

  /// what would give something up wants a second press within three seconds
  public final func Sure(what: Int32, words: String) -> Bool {
    let now = this.sys.Now();
    if this.m_sure == what && now - this.m_sureAt < 3.0 {
      this.m_sure = 0;
      return true;
    }
    this.m_sure = what;
    this.m_sureAt = now;
    this.Say(words, 2, 3.0);
    return false;
  }

  // ------------------------------------------------------------------ chips
  /// what a click puts on a box with so much on it: a first chip is at least the table's least (free: a box without one)
  public final func Stake(lies: Int32, opt free: Bool) -> Int32 {
    if !free && lies <= 0 { return Max(this.Chip(), this.m_game.Least()); }
    return this.Chip();
  }

  private final func Choose(i: Int32, opt quiet: Bool) {
    let v = CPPalm.Values();
    if i < 0 || i > 6 || ArraySize(this.m_chips) == 0 || v[i] > this.m_game.Most() || v[i] > Max(1, this.sys.Money()) || i == this.m_chip {
      return;
    }
    this.m_chip = i;
    this.m_dirty = true;
    if !quiet { this.Sound(1); }
  }

  /// the next bigger chip V has, or the next smaller
  private final func StepChip(by: Int32) {
    let v = CPPalm.Values();
    let i = this.m_chip + by;
    while i >= 0 && i <= 6 {
      if v[i] <= this.m_game.Most() && v[i] <= this.sys.Money() {
        this.Choose(i);
        return;
      }
      i += by;
    }
  }

  /// 0 a press, 1 a tick, 2 a win
  public final func Sound(which: Int32) {
    GameObject.PlaySoundEvent(this.sys.Player(), which == 0 ? n"ui_menu_onpress" : (which == 1 ? n"ui_menu_hover" : n"ui_menu_item_bought"));
  }

  // ------------------------------------------------------------------ where the pointer is on the table
  /// the felt as the eye sees it: a square metre of it is laid on the screen's stage, and the way back reckoned
  private final func Chart() {
    ArrayClear(this.m_map);
    let f = this.sys.Felt();
    let t = f.Place();
    let m = CPFelt.Middle(this.m_kind);
    let q = CPFelts.Seats(this.m_kind);
    let z = this.m_kind == 6 ? m.Z + 0.0285 : m.Z;
    // (its middle between the seat and the table's: always before the eye)
    this.m_mapX = (m.X + q[f.Seat() * 2]) * 0.5 - 0.5;
    this.m_mapY = (m.Y + q[f.Seat() * 2 + 1]) * 0.5 - 0.5;
    if this.m_kind == 6 {
      this.m_mapX = -0.5;
      this.m_mapY = -0.5;
    }
    let s = this.sys.Screen();
    let a = s.Picture(CPFelt.Out(t, this.m_mapX, this.m_mapY, z));
    let b = s.Picture(CPFelt.Out(t, this.m_mapX + 1.0, this.m_mapY, z));
    let c = s.Picture(CPFelt.Out(t, this.m_mapX + 1.0, this.m_mapY + 1.0, z));
    let d = s.Picture(CPFelt.Out(t, this.m_mapX, this.m_mapY + 1.0, z));
    if a.Z <= 0.0 || b.Z <= 0.0 || c.Z <= 0.0 || d.Z <= 0.0 {
      return;
    }
    // (in thousands from the stage's middle: the sums keep their digits)
    let x0 = (a.X - 1920.0) * 0.001;
    let y0 = (a.Y - 1080.0) * 0.001;
    let x1 = (b.X - 1920.0) * 0.001;
    let y1 = (b.Y - 1080.0) * 0.001;
    let x2 = (c.X - 1920.0) * 0.001;
    let y2 = (c.Y - 1080.0) * 0.001;
    let x3 = (d.X - 1920.0) * 0.001;
    let y3 = (d.Y - 1080.0) * 0.001;
    let sx = x0 - x1 + x2 - x3;
    let sy = y0 - y1 + y2 - y3;
    let den = (x1 - x2) * (y3 - y2) - (x3 - x2) * (y1 - y2);
    if AbsF(den) < 0.0000001 {
      return;
    }
    let g = (sx * (y3 - y2) - (x3 - x2) * sy) / den;
    let h = ((x1 - x2) * sy - sx * (y1 - y2)) / den;
    let p = x1 - x0 + g * x1;
    let r = x3 - x0 + h * x3;
    let u = y1 - y0 + g * y1;
    let v = y3 - y0 + h * y3;
    // the way back (the 3 x 3's cofactors), its last three positive where the table is
    let k = [v - y0 * h, x0 * h - r, r * y0 - x0 * v, y0 * g - u, p - x0 * g, x0 * u - p * y0, u * h - v * g, r * g - p * h, p * v - r * u];
    let mx = x0 + x1 + x2 + x3;
    let my = y0 + y1 + y2 + y3;
    let w = k[6] * mx * 0.25 + k[7] * my * 0.25 + k[8];
    if AbsF(w) < 0.0000001 {
      return;
    }
    let i = 0;
    while i < 9 {
      ArrayPush(this.m_map, k[i] / w);
      i += 1;
    }
  }

  /// where the pointer's way meets the felt; false: nowhere
  private final func Meets() -> Bool {
    if ArraySize(this.m_map) < 9 {
      return false;
    }
    let q = this.sys.Screen().Pointed(this.m_x, this.m_y);
    let x = (q.X - 1920.0) * 0.001;
    let y = (q.Y - 1080.0) * 0.001;
    let m = this.m_map;
    let w = m[6] * x + m[7] * y + m[8];
    if w < 0.02 {
      return false;
    }
    this.m_fx = this.m_mapX + (m[0] * x + m[1] * y + m[2]) / w;
    this.m_fy = this.m_mapY + (m[3] * x + m[4] * y + m[5]) / w;
    return AbsF(this.m_fx) < 6.0 && AbsF(this.m_fy) < 6.0;
  }

  /// where the plates' corners and the chips are in the picture
  private final func Outline() {
    let t = this.sys.Felt().Place();
    let s = this.sys.Screen();
    let i = 0;
    while i < ArraySize(this.m_plates) {
      let p = this.m_plates[i];
      ArrayClear(p.edge);
      let a = CPGeo.Axes(t.yaw + p.yaw, p.pitch, 0.0);
      let o = CPFelt.Out(t, p.x, p.y, p.z);
      let k = 0;
      let seen = true;
      while k < 4 {
        let u = (k == 1 || k == 2 ? 0.5 : -0.5) * (CPPalm.Wide() + 0.012);
        let v = (k >= 2 ? 0.5 : -0.5) * (CPPalm.Deep() + 0.012);
        let c = s.Seen(CPGeo.V(o.X + a.r.X * u + a.f.X * v, o.Y + a.r.Y * u + a.f.Y * v, o.Z + a.r.Z * u + a.f.Z * v, 1.0));
        if c.Z <= 0.0 { seen = false; }
        ArrayPush(p.edge, c.X);
        ArrayPush(p.edge, c.Y);
        k += 1;
      }
      if !seen { ArrayClear(p.edge); }
      i += 1;
    }
    i = 0;
    while i < ArraySize(this.m_chips) {
      let c = this.m_chips[i];
      let m = s.Seen(CPFelt.Out(t, c.x, c.y, c.z + 0.010));
      let n = s.Seen(CPFelt.Out(t, c.x + 0.0175, c.y + 0.0175, c.z + 0.010));
      let w = s.Seen(CPFelt.Out(t, c.x + 0.0175, c.y - 0.0175, c.z + 0.010));
      c.sx = m.X;
      c.sy = m.Y;
      c.sr = m.Z <= 0.0 ? 0.0 : 0.5 * (SqrtF((n.X - m.X) * (n.X - m.X) + (n.Y - m.Y) * (n.Y - m.Y)) + SqrtF((w.X - m.X) * (w.X - m.X) + (w.Y - m.Y) * (w.Y - m.Y)));
      i += 1;
    }
  }

  /// is a point of the stage inside four corners?
  public final static func Inside(e: array<Float>, x: Float, y: Float) -> Bool {
    if ArraySize(e) < 8 {
      return false;
    }
    let more = 0;
    let less = 0;
    let k = 0;
    while k < 4 {
      let j = (k + 1) % 4;
      let c = (e[j * 2] - e[k * 2]) * (y - e[k * 2 + 1]) - (e[j * 2 + 1] - e[k * 2 + 1]) * (x - e[k * 2]);
      if c > 0.0 { more += 1; } else { less += 1; }
      k += 1;
    }
    return more == 4 || less == 4;
  }

  private final func Look() {
    let was = this.m_on * 100000 + (this.m_on == 3 ? this.m_box + 1 : this.m_which);
    this.m_on = 0;
    this.m_which = 0;
    this.m_box = -1;
    let i = 0;
    while i < ArraySize(this.m_plates) && this.m_on == 0 {
      if this.m_plates[i].wants >= 0 && CPPalm.Inside(this.m_plates[i].edge, this.m_x, this.m_y) {
        this.m_on = 1;
        this.m_which = i;
      }
      i += 1;
    }
    i = 0;
    while i < ArraySize(this.m_chips) && this.m_on == 0 {
      let c = this.m_chips[i];
      if c.many > 0 && (this.m_x - c.sx) * (this.m_x - c.sx) + (this.m_y - c.sy) * (this.m_y - c.sy) < c.sr * c.sr {
        this.m_on = 2;
        this.m_which = i;
      }
      i += 1;
    }
    let felt = this.m_kind != 7 && this.Meets();
    if felt && this.m_on == 0 {
      this.m_on = 3;
      this.m_box = this.m_game.Box(this.m_fx, this.m_fy);
    }
    if was != this.m_on * 100000 + (this.m_on == 3 ? this.m_box + 1 : this.m_which) {
      this.m_dirty = true;
      if this.m_on == 1 { this.Sound(1); }
    }
    if felt && (this.m_on == 3 || this.m_held) { this.m_game.Over(this.m_fx, this.m_fy); }
  }

  // ------------------------------------------------------------------ what lies there
  private final func LayPlates(now: Float) {
    let f = this.sys.Felt();
    let w = this.m_game.Moves();
    let n = ArraySize(this.m_plates);
    let i = 0;
    while i < n {
      let p = this.m_plates[i];
      p.wants = i == n - 1 ? 21 : (i < ArraySize(w) ? w[i] : -1);
      let word = p.wants < 0 ? -1 : p.wants % 100;
      if word != p.has {
        if IsDefined(p.it) { f.Away(p.it); }
        p.it = null;
        p.has = word;
        p.up = 0.0;
        if word >= 0 { p.it = f.Own(CPModels.Plate(word), p.x, p.y, p.z, p.yaw, p.pitch); }
      }
      if IsDefined(p.it) {
        // risen under the pointer, down for a moment when it is pressed -- along its own upright
        let up = this.m_on == 1 && this.m_which == i ? 0.0045 : 0.0;
        if now - p.pressed < 0.15 { up = -0.0035; }
        if up != p.up {
          p.up = up;
          let a = CPGeo.Axes(p.yaw, p.pitch, 0.0);
          f.Put(p.it, p.x + a.u.X * up, p.y + a.u.Y * up, p.z + a.u.Z * up, p.yaw, p.pitch);
        }
      }
      i += 1;
    }
  }

  private final func LayChips() {
    if ArraySize(this.m_chips) == 0 {
      return;
    }
    let f = this.sys.Felt();
    let v = CPPalm.Values();
    let have = this.sys.Money();
    let i = 0;
    while i < 7 {
      let c = this.m_chips[i];
      let n = v[i] <= this.m_game.Most() ? Min(5, have / v[i]) : 0;
      if n != c.many {
        if IsDefined(c.it) { f.Away(c.it); }
        c.it = null;
        c.many = n;
        if n > 0 { c.it = f.Own(CPModels.Chips(i, n), c.x, c.y, c.z, Cast<Float>(((i + 1) * 53) % 360), 0.0); }
      }
      i += 1;
    }
    let c = this.m_chips[this.m_chip];
    if !IsDefined(this.m_mark) { this.m_mark = f.Own(CPModels.HandRing(), c.x, c.y, c.z - 4.0, 0.0, 0.0); }
    f.Put(this.m_mark, c.x, c.y, c.z + (c.many > 0 ? 0.0008 : -4.0), 0.0, 0.0);
  }

  /// the next chip: over the box pointed at, or under the pointer while it is over the felt
  private final func LayHand() {
    if ArraySize(this.m_chips) == 0 {
      return;
    }
    let f = this.sys.Felt();
    let c = this.m_chips[0];
    if this.m_handIs != this.m_chip {
      if IsDefined(this.m_hand) { f.Away(this.m_hand); }
      this.m_handIs = this.m_chip;
      this.m_hand = f.Own(CPModels.Chips(this.m_chip, 1), c.x, c.y, c.z - 4.0, 0.0, 0.0);
    }
    if !IsDefined(this.m_ring) { this.m_ring = f.Own(CPModels.HandRing(), c.x, c.y, c.z - 4.0, 0.0, 0.0); }
    let bets = this.m_on == 3 && this.m_game.Betting() && this.Chip() <= this.sys.Money();
    if bets && this.m_box >= 0 && !this.m_game.Asks(this.m_box) {
      let b = this.m_game.BoxAt(this.m_box);
      f.Put(this.m_hand, b.X, b.Y, b.Z + CPPalm.High(this.m_game.BoxLies(this.m_box)) + 0.028, 0.0, 0.0);
      f.Put(this.m_ring, b.X, b.Y, b.Z + 0.0010, 0.0, 0.0);
      return;
    }
    f.Put(this.m_ring, c.x, c.y, c.z - 4.0, 0.0, 0.0);
    let r = CPPalm.Reach(this.m_kind);
    if bets && this.m_fx > r[0] && this.m_fx < r[1] && this.m_fy > r[2] && this.m_fy < r[3] {
      f.Put(this.m_hand, this.m_fx, this.m_fy, c.z + 0.040, 0.0, 0.0);
    } else {
      f.Put(this.m_hand, c.x, c.y, c.z - 4.0, 0.0, 0.0);
    }
  }

  /// how far a kind of felt goes: x from, to, y from, to
  private final static func Reach(kind: Int32) -> array<Float> {
    switch kind {
      case 0: return [-0.90, 0.90, 0.02, 1.75];
      case 2: return [-1.33, 0.45, -0.34, 0.60];
      case 4: return [-0.77, 0.77, -1.58, 1.58];
    }
    return [-1.33, 1.33, 0.02, 1.08];
  }

  /// how high so much lies (Felt.reds: Chips)
  public final static func High(amount: Int32) -> Float {
    let values = CPPalm.Values();
    let left = amount;
    let pieces = 0;
    let n = 0;
    let v = 6;
    while v >= 0 && n < 8 {
      let k = left / values[v];
      left -= k * values[v];
      while k > 0 && n < 8 {
        pieces += Min(5, k);
        k -= Min(5, k);
        n += 1;
      }
      v -= 1;
    }
    return Cast<Float>(pieces) * 0.0036;
  }

  private final func Paint() {
    let s = this.sys.Screen();
    s.WordsBegin();
    if this.m_on == 3 && this.m_box >= 0 && (this.m_game.Betting() || this.m_game.Asks(this.m_box)) {
      // the name of the box pointed at, over the chip that hangs there
      let b = this.m_game.BoxAt(this.m_box);
      let lies = this.m_game.BoxLies(this.m_box);
      let name = this.m_game.BoxName(this.m_box);
      this.Word(b.X, b.Y, b.Z + 0.085, Equals(name, "") ? CPPalm.E(this.Stake(lies)) : s"\(name)\(lies > 0 ? "   " + CPPalm.E(lies) : "")", 2, 0, true);
    }
    this.m_game.Words();
    if ArraySize(this.m_chips) == 7 {
      // V's eddies, at the end of the chips
      let a = this.m_chips[6];
      let b = this.m_chips[5];
      this.Word(a.x + (a.x - b.x) * 1.75, a.y + (a.y - b.y) * 1.75, a.z + 0.01, CPPalm.E(this.sys.Money()), 2);
    }
    s.WordsEnd();
  }

  /// 12345 as 12,345
  public final static func E(v: Int32) -> String {
    let t = IntToString(Abs(v));
    let out = "";
    while StrLen(t) > 3 {
      out = "," + StrRight(t, 3) + out;
      t = StrLeft(t, StrLen(t) - 3);
    }
    return (v < 0 ? "-" : "") + t + out;
  }

  // ------------------------------------------------------------------ the mouse, the pad, the keys
  public final func Move(dx: Float, dy: Float) {
    if !IsDefined(this.m_game) {
      return;
    }
    let m = this.sys.Screen().Margin();
    let pace = 1.5 + MinF(1.1, 0.018 * (AbsF(dx) + AbsF(dy)));
    this.m_x = ClampF(this.m_x + dx * pace, -m.X, 3840.0 + m.X);
    this.m_y = ClampF(this.m_y - dy * pace, -m.Y, 2160.0 + m.Y);
    if this.m_flat {
      this.m_game.Hover(this.m_x, this.m_y);
      return;
    }
    this.sys.Screen().Pointer(true, this.m_x, this.m_y);
    this.Look();
  }

  /// a button goes down: 0 the left, 1 the right
  public final func Down(button: Int32) {
    if this.m_flat {
      this.m_presses += 1;
      if button == 0 { this.m_game.Click(this.m_x, this.m_y); } else { this.m_game.Back(-1); }
      return;
    }
    this.Look();
    this.m_dirty = true;
    if button == 1 {
      if this.m_game.Betting() {
        this.m_game.Back(this.m_on == 3 ? this.m_box : -1);
        this.Sound(1);
      } else {
        this.m_game.Back(-1);
      }
      return;
    }
    if this.m_on == 1 {
      this.Press(this.m_which);
      return;
    }
    if this.m_on == 2 {
      this.Choose(this.m_which);
      return;
    }
    if this.m_on != 3 {
      return;
    }
    if this.m_kind == 6 {
      this.m_held = true;
      this.m_game.Grip(true, this.m_fx, this.m_fy);
      return;
    }
    if this.m_box >= 0 && (this.m_game.Betting() || this.m_game.Asks(this.m_box)) {
      if !this.m_game.Asks(this.m_box) && this.Chip() > this.sys.Money() {
        this.Say("You have no such chip left.", 2, 2.5);
        return;
      }
      this.m_bets += 1;
      this.m_game.Bet(this.m_box);
    }
  }

  /// the left button comes up
  public final func Up() {
    if this.m_flat {
      this.m_game.Grip(false, this.m_x, this.m_y);
      return;
    }
    if this.m_held {
      this.m_held = false;
      this.m_dirty = true;
      this.m_game.Grip(false, this.m_fx, this.m_fy);
    }
  }

  private final func Press(i: Int32) -> Bool {
    if i < 0 || i >= ArraySize(this.m_plates) || this.m_plates[i].wants < 0 {
      return false;
    }
    this.m_plates[i].pressed = this.sys.Now();
    this.m_presses += 1;
    this.m_dirty = true;
    this.Sound(0);
    if i == ArraySize(this.m_plates) - 1 {
      this.m_game.Quit();
    } else {
      this.m_game.Press(this.m_plates[i].wants / 100);
    }
    return true;
  }

  /// a key that plays what a plate would: only when that plate lies there
  public final func PressAct(act: Int32) -> Bool {
    let i = 0;
    while i < ArraySize(this.m_plates) - 1 {
      if this.m_plates[i].wants >= 0 && this.m_plates[i].wants / 100 == act { return this.Press(i); }
      i += 1;
    }
    return false;
  }

  private final func Turn(up: Int32) {
    this.m_dirty = true;
    if !this.m_game.Wheel(up) { this.StepChip(up); }
  }

  /// a key or a button goes down; true: it was the hand's
  public final func Key(k: EInputKey) -> Bool {
    if !IsDefined(this.m_game) {
      return false;
    }
    if this.m_flat && !(Equals(k, EInputKey.IK_LeftMouse) || Equals(k, EInputKey.IK_RightMouse) || Equals(k, EInputKey.IK_Pad_A_CROSS) || Equals(k, EInputKey.IK_C) || Equals(k, EInputKey.IK_Pad_B_CIRCLE)) {
      // (a page's keys are its own)
      return this.m_game.Hot(k);
    }
    switch k {
      case EInputKey.IK_LeftMouse:
      case EInputKey.IK_F:
      case EInputKey.IK_Pad_A_CROSS: this.Down(0); return true;
      case EInputKey.IK_RightMouse:
      case EInputKey.IK_Pad_LeftTrigger: this.Down(1); return true;
      case EInputKey.IK_MouseWheelUp:
      case EInputKey.IK_Pad_RightShoulder: this.Turn(1); return true;
      case EInputKey.IK_MouseWheelDown:
      case EInputKey.IK_Pad_LeftShoulder: this.Turn(-1); return true;
      case EInputKey.IK_MiddleMouse:
      case EInputKey.IK_V:
      case EInputKey.IK_Pad_Y_TRIANGLE: this.sys.Felt().NextView(); return true;
      case EInputKey.IK_C:
      case EInputKey.IK_Backspace:
      case EInputKey.IK_Pad_B_CIRCLE: this.m_game.Quit(); return true;
      case EInputKey.IK_1: this.Choose(0); return true;
      case EInputKey.IK_2: this.Choose(1); return true;
      case EInputKey.IK_3: this.Choose(2); return true;
      case EInputKey.IK_4: this.Choose(3); return true;
      case EInputKey.IK_5: this.Choose(4); return true;
      case EInputKey.IK_6: this.Choose(5); return true;
      case EInputKey.IK_7: this.Choose(6); return true;
      case EInputKey.IK_Space:
      case EInputKey.IK_Enter:
        this.m_game.Hot(EInputKey.IK_Space);
        this.m_dirty = true;
        return true;
      case EInputKey.IK_Pad_X_SQUARE:
        // (on a pad: the table's first plate, whatever it is right now)
        if !this.m_game.Hot(EInputKey.IK_Space) { this.Press(0); }
        this.m_dirty = true;
        return true;
    }
    if this.m_game.Hot(k) {
      this.m_dirty = true;
      return true;
    }
    return false;
  }

  // ------------------------------------------------------------------ the self-test's hand: the pointer goes where the picture shows a thing
  private final func To(x: Float, y: Float, z: Float) -> Bool {
    let s = this.sys.Screen();
    let q = s.Seen(CPFelt.Out(this.sys.Felt().Place(), x, y, z));
    let m = s.Margin();
    if q.Z <= 0.0 || q.X < -m.X || q.X > 3840.0 + m.X || q.Y < -m.Y || q.Y > 2160.0 + m.Y {
      return false;
    }
    this.m_x = q.X;
    this.m_y = q.Y;
    s.Pointer(true, this.m_x, this.m_y);
    this.Look();
    return true;
  }

  /// a chip on a box, with the pointer alone; false: the pointer does not meet the box there
  public final func TryBox(box: Int32) -> Bool {
    let b = this.m_game.BoxAt(box);
    if !this.To(b.X, b.Y, b.Z) || this.m_on != 3 || this.m_box != box { return false; }
    this.Down(0);
    this.Up();
    return true;
  }

  /// a chip on the first box that takes one; its name, "" none does
  public final func TryBoxes() -> String {
    let i = 0;
    while i < 160 {
      let was = this.m_bets;
      if this.TryBox(i) && this.m_bets > was { return s"\(this.m_game.BoxName(i)) (\(i))"; }
      i += 1;
    }
    return "";
  }

  /// a plate, likewise
  public final func TryPlate(act: Int32) -> Bool {
    let i = 0;
    while i < ArraySize(this.m_plates) {
      let p = this.m_plates[i];
      if p.wants >= 0 && p.wants / 100 == act && i < ArraySize(this.m_plates) - 1 {
        if !this.To(p.x, p.y, p.z) || this.m_on != 1 || this.m_which != i { return false; }
        this.Down(0);
        this.Up();
        return true;
      }
      i += 1;
    }
    return false;
  }

  /// pool: the cue ball put down if it is in the hand, the cue on the rack, drawn back 40 cm and let go
  public final func TryStroke() -> Bool {
    let m = CPFelt.Middle(6);
    let z = m.Z + 0.0285;
    if !this.To(-0.72, 0.0, z) { return false; }
    this.Down(0);
    this.Up();
    if !this.To(0.9, 0.03, z) || this.m_on != 3 { return false; }
    this.Down(0);
    let back = this.To(0.5, 0.03, z);
    this.Up();
    return back;
  }

  /// what lies before V, and whether the picture shows all of it
  public final func Tell() -> String {
    let m = this.sys.Screen().Margin();
    let lie = 0;
    let seen = 0;
    let i = 0;
    while i < ArraySize(this.m_plates) {
      let p = this.m_plates[i];
      if p.wants >= 0 {
        lie += 1;
        if ArraySize(p.edge) >= 8 && p.edge[0] > -m.X && p.edge[0] < 3840.0 + m.X && p.edge[1] > -m.Y && p.edge[1] < 2160.0 + m.Y && IsDefined(p.it) { seen += 1; }
      }
      i += 1;
    }
    let chips = 0;
    let shown = 0;
    i = 0;
    while i < ArraySize(this.m_chips) {
      let c = this.m_chips[i];
      if c.many > 0 {
        chips += 1;
        if c.sr > 1.0 && c.sx > -m.X && c.sx < 3840.0 + m.X && c.sy > -m.Y && c.sy < 2160.0 + m.Y && IsDefined(c.it) { shown += 1; }
      }
      i += 1;
    }
    return s"\(lie) plates, \(seen == lie ? "all" : s"ONLY \(seen)") in the picture; \(chips) stacks of chips, \(shown == chips ? "all" : s"ONLY \(shown)") in the picture; the pointer \(ArraySize(this.m_map) == 9 ? "meets the felt" : "DOES NOT MEET the felt")";
  }

  /// the keys that are held: only the click has a coming up
  public final func Let(k: EInputKey) {
    if IsDefined(this.m_game) && (Equals(k, EInputKey.IK_LeftMouse) || Equals(k, EInputKey.IK_F) || Equals(k, EInputKey.IK_Pad_A_CROSS)) { this.Up(); }
  }

  // ------------------------------------------------------------------ a frame
  public final func Step(dt: Float) {
    if !IsDefined(this.m_game) {
      return;
    }
    if this.m_flat {
      return;
    }
    let now = this.sys.Now();
    let s = this.sys.Screen();
    if this.m_say > 0.0 && now > this.m_say {
      this.m_say = 0.0;
      s.Say("", 0);
    }
    if this.m_help > 0.0 && now > this.m_help {
      this.m_help = 0.0;
      s.Help("");
    }
    let moving = this.m_moving > 0.0;
    if moving {
      this.m_moving -= dt;
      this.Chart();
      this.Outline();
      this.Look();
    }
    let i = 0;
    while i < ArraySize(this.m_plates) {
      // (a plate that was pressed comes up again)
      if this.m_plates[i].up < 0.0 && now - this.m_plates[i].pressed >= 0.15 { this.m_dirty = true; }
      i += 1;
    }
    if this.m_dirty || moving {
      let n = 0;
      while this.m_dirty && n < 3 {
        // (what lies there changes what the pointer is on, and the other way round)
        this.m_dirty = false;
        this.LayPlates(now);
        this.LayChips();
        this.Look();
        n += 1;
      }
      this.LayHand();
      this.Paint();
    } else {
      if this.m_on == 3 && ArraySize(this.m_chips) > 0 { this.LayHand(); }
    }
  }
}
