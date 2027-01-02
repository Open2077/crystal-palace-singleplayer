// Crystal Palace -- the pieces of VANTA//OS, the desktop on the security consoles (Vanta.reds): a window, what a console remembers, the
// calculator and the browser's addresses. Both reckon as the multiplayer palace's own desktop does (open77_vantaos/web/core.js).
module CrystalPalace

/// what can be clicked: in the window's own units, or the desktop's
public struct CPHot {
  public let id: Int32;
  public let x: Float;
  public let y: Float;
  public let w: Float;
  public let h: Float;
}

/// a window. Its program: 0 Palace, 1 Shards, 2 Notes, 3 Calc, 4 Terminal, 5 Sysmon, 6 Glint, 7 SPLICE, 8 Display, 9 the shard viewer
public class CPWin extends IScriptable {
  public let id: Int32;
  public let x: Float;
  public let y: Float;
  public let w: Float;
  public let h: Float;
  public let min: Bool;
  public let max: Bool;
  public let panel: ref<inkCanvas>;
  public let glow: ref<inkRectangle>;           // what the pointer is on lights up
  public let hots: array<CPHot>;
  public let links: array<String>;              // where the links of a page lead
  public let texts: array<ref<inkText>>;        // what is written again and again
  public let rects: array<ref<inkRectangle>>;
  public let at: Float;                         // when that was done last
  public let key: Int32;                        // the key that was pressed, and when
  public let keyAt: Float;
}

/// a page that is open in the browser, and the ones before it
public class CPTab extends IScriptable {
  public let past: array<String>;
  public let at: Int32;
  public let skip: Int32;                       // so many of its pieces are scrolled away
}

/// what a console remembers as long as V is aboard
public class CPDesktop extends IScriptable {
  public let power: Bool;
  public let vault: Bool;                       // ROOT//KEY is in
  public let ghost: Bool;                       // the log is scrubbed
  public let fast: Bool;
  public let wall: Int32;                       // 0 circuit, 1 gridline, 2 skyline
  public let accent: Int32;                     // 0 red, 1 cyan, 2 violet, 3 amber
  public let wins: array<ref<CPWin>>;           // from the back to the front
  public let notes: String;
  public let lines: array<String>;              // the terminal's
  public let cwd: String;
  public let input: String;
  public let past: array<String>;
  public let pastAt: Int32;
  public let calc: ref<CPCalc>;
  public let path: String;
  public let sel: String;
  public let file: String;
  public let tabs: array<ref<CPTab>>;
  public let tab: Int32;
  public let draft: String;
  public let dead: array<Int32>;                // the processes that were ended
  public let part: Int32;                       // the palace's program: 0 cameras, 1 the station, 2 the checkpoints
  public let cam: Int32;
  public let level: Int32;
  public let run: ref<CPSplice>;
  public let depth: Int32;
  public let paidAt: Int32;                     // the city's time when SIPHON paid last
  public let told: String;

  public final static func New() -> ref<CPDesktop> {
    let d = new CPDesktop();
    d.cwd = "/home/op";
    d.path = "/home/op";
    d.calc = new CPCalc();
    d.calc.Clear();
    d.depth = 2;
    d.level = 5;
    return d;
  }
}

/// the calculator: what stands there, what is reckoned with, what is to be done with it
public class CPCalc extends IScriptable {
  public let d: String;
  public let a: String;
  public let o: Int32;                          // 0 nothing, 1 plus, 2 minus, 3 times, 4 by
  public let f: Bool;                           // the next digit begins a new number

  public final func Clear() {
    this.d = "0";
    this.a = "";
    this.o = 0;
    this.f = true;
  }

  /// 0 to 9 the digits, 10 C, 11 CE, 12 percent, 13 plus, 14 minus, 15 times, 16 by, 17 the sign, 18 the point, 19 equals, 20 one back
  public final func Press(k: Int32) {
    if Equals(this.d, "ERR") && k != 10 {
      return;
    }
    if k <= 9 {
      if this.f || Equals(this.d, "0") {
        this.d = IntToString(k);
        this.f = false;
        return;
      }
      if StrLen(StrReplaceAll(StrReplaceAll(this.d, "-", ""), ".", "")) < 12 { this.d += IntToString(k); }
      return;
    }
    switch k {
      case 10: this.Clear(); return;
      case 11:
        this.d = "0";
        this.f = true;
        return;
      case 12:
        this.d = CPCalc.Write(CPCalc.Read(this.d) / Cast<Double>(100));
        this.f = true;
        return;
      case 17:
        if NotEquals(this.d, "0") { this.d = Equals(StrLeft(this.d, 1), "-") ? StrRight(this.d, StrLen(this.d) - 1) : "-" + this.d; }
        return;
      case 18:
        if this.f {
          this.d = "0.";
          this.f = false;
          return;
        }
        if StrFindFirst(this.d, ".") < 0 { this.d += "."; }
        return;
      case 19:
        if this.o > 0 {
          this.d = CPCalc.Work(this.a, this.o, this.d);
          this.a = "";
          this.o = 0;
        }
        this.f = true;
        return;
      case 20:
        if !this.f { this.d = StrLen(this.d) > 1 && !(StrLen(this.d) == 2 && Equals(StrLeft(this.d, 1), "-")) ? StrLeft(this.d, StrLen(this.d) - 1) : "0"; }
        return;
    }
    if this.o > 0 && !this.f {
      this.a = CPCalc.Work(this.a, this.o, this.d);
    } else {
      if this.o == 0 { this.a = this.d; }
    }
    this.o = k - 12;
    this.d = this.a;
    this.f = true;
  }

  private final static func Work(a: String, o: Int32, b: String) -> String {
    let x = CPCalc.Read(a);
    let y = CPCalc.Read(b);
    switch o {
      case 1: return CPCalc.Write(x + y);
      case 2: return CPCalc.Write(x - y);
      case 3: return CPCalc.Write(x * y);
      case 4:
        if y == Cast<Double>(0) { return "ERR"; }
        return CPCalc.Write(x / y);
    }
    return b;
  }

  private final static func Ten(n: Int32) -> Double {
    let v = Cast<Double>(1);
    let i = 0;
    while i < n {
      v = v * Cast<Double>(10);
      i += 1;
    }
    return v;
  }

  /// the number a text stands for
  public final static func Read(t: String) -> Double {
    let v = Cast<Double>(0);
    let minus = false;
    let after = -1;
    let e = 0;
    let i = 0;
    while i < StrLen(t) {
      let c = StrMid(t, i, 1);
      let n = StrFindFirst("0123456789", c);
      if Equals(c, "-") && i == 0 { minus = true; }
      if Equals(c, ".") { after = 0; }
      if Equals(c, "e") {
        e = StringToInt(StrReplaceAll(StrRight(t, StrLen(t) - i - 1), "+", ""));
        break;
      }
      if n >= 0 {
        v = v * Cast<Double>(10) + Cast<Double>(n);
        if after >= 0 { after += 1; }
      }
      i += 1;
    }
    e -= Max(0, after);
    v = e >= 0 ? v * CPCalc.Ten(e) : v / CPCalc.Ten(-e);
    return minus ? Cast<Double>(0) - v : v;
  }

  /// n figures of it, and where the point is (behind so many of them)
  private final static func Figures(v: Double, n: Int32, out e: Int32) -> String {
    // (how big it is)
    let one = Cast<Double>(1);
    let ten = Cast<Double>(10);
    e = 0;
    let p = one;
    if v >= one {
      while v >= p * ten {
        p = p * ten;
        e += 1;
      }
    } else {
      while v * p < one {
        p = p * ten;
        e -= 1;
      }
    }
    let up = n - 1 - e;
    let whole = Cast<Int64>((up >= 0 ? v * CPCalc.Ten(up) : v / CPCalc.Ten(-up)) + Cast<Double>(0.5));
    let all = Cast<Double>(whole);
    if all >= CPCalc.Ten(n) {
      all = CPCalc.Ten(n - 1);
      e += 1;
    }
    let cut = CPCalc.Ten(6);
    let high = Cast<Int32>(all / cut);
    let low = IntToString(Cast<Int32>(all - Cast<Double>(high) * cut));
    while StrLen(low) < 6 { low = "0" + low; }
    let t = high > 0 ? IntToString(high) + low : low;
    while StrLen(t) > n && Equals(StrLeft(t, 1), "0") { t = StrRight(t, StrLen(t) - 1); }
    return t;
  }

  /// as the display writes a number: twelve figures at most, longer ones with their power of ten
  public final static func Write(v: Double) -> String {
    let none = Cast<Double>(0);
    if v == none { return "0"; }
    let minus = v < none;
    let a = minus ? none - v : v;
    let e = 0;
    let t = CPCalc.Figures(a, 12, e);
    while StrLen(t) > 1 && Equals(StrRight(t, 1), "0") { t = StrLeft(t, StrLen(t) - 1); }
    let s = "";
    if e < -6 || e >= 21 {
      s = StrLeft(t, 1) + (StrLen(t) > 1 ? "." + StrRight(t, StrLen(t) - 1) : "") + (e < 0 ? "e-" : "e+") + IntToString(Abs(e));
    } else {
      if e < 0 {
        s = "0.";
        let i = 1;
        while i < -e {
          s += "0";
          i += 1;
        }
        s += t;
      } else {
        while StrLen(t) < e + 1 { t += "0"; }
        s = StrLen(t) > e + 1 ? StrLeft(t, e + 1) + "." + StrRight(t, StrLen(t) - e - 1) : t;
      }
    }
    if StrLen(s) + (minus ? 1 : 0) > 14 {
      t = CPCalc.Figures(a, 7, e);
      s = StrLeft(t, 1) + "." + StrRight(t, 6) + (e < 0 ? "e-" : "e+") + IntToString(Abs(e));
    }
    return minus ? "-" + s : s;
  }
}

/// the browser's addresses
public abstract class CPGlint {
  public final static func Trim(text: String) -> String {
    let t = text;
    while Equals(StrLeft(t, 1), " ") { t = StrRight(t, StrLen(t) - 1); }
    while Equals(StrRight(t, 1), " ") { t = StrLeft(t, StrLen(t) - 1); }
    return t;
  }

  private final static func After(t: String, n: Int32) -> String = StrLen(t) > n ? StrRight(t, StrLen(t) - n) : ""

  /// what the address bar means: a page of the intranet, a place outside, or a search
  public final static func Address(text: String) -> String {
    let t = CPGlint.Trim(text);
    if Equals(t, "") { return "vanta://home"; }
    let low = StrLower(t);
    if StrBeginsWith(low, "vanta://") {
      t = CPGlint.After(t, 8);
      while Equals(StrLeft(t, 1), "/") { t = CPGlint.After(t, 1); }
      return "vanta://" + t;
    }
    if StrBeginsWith(low, "http://") { return "https://" + CPGlint.After(t, 7); }
    if StrBeginsWith(low, "https://") { return t; }
    if CPGlint.Host(low) { return "https://" + t; }
    return "vanta://search?q=" + t;
  }

  /// letters, digits and lines with points between them, then perhaps a / and more
  private final static func Host(t: String) -> Bool {
    let points = 0;
    let n = 0;
    let i = 0;
    while i < StrLen(t) {
      let c = StrMid(t, i, 1);
      if Equals(c, " ") { return false; }
      if Equals(c, "/") && points > 0 && n > 0 {
        return StrFindFirst(t, " ") < 0;
      }
      if Equals(c, ".") {
        if n == 0 { return false; }
        points += 1;
        n = 0;
      } else {
        if StrFindFirst("abcdefghijklmnopqrstuvwxyz0123456789-", c) < 0 { return false; }
        n += 1;
      }
      i += 1;
    }
    return points > 0 && n > 0;
  }

  /// the intranet's page (home, news, market, net, search, or what was asked for); nothing: it lies outside
  public final static func Page(url: String) -> String {
    if !StrBeginsWith(url, "vanta://") { return ""; }
    let t = CPGlint.After(url, 8);
    let q = StrFindFirst(t, "?");
    if q >= 0 { t = StrLeft(t, q); }
    return Equals(t, "") ? "home" : t;
  }

  /// what is searched for
  public final static func Query(url: String) -> String {
    let q = StrFindFirst(url, "q=");
    return q >= 0 ? CPGlint.After(url, q + 2) : "";
  }

  public final static func Title(url: String) -> String {
    let p = CPGlint.Page(url);
    switch p {
      case "": break;
      case "home": return "VANTA//NET";
      case "news": return "NCN//WIRE";
      case "market": return "MARKET//FLOW";
      case "net": return "Directory";
      case "search": return "Search";
      default: return p;
    }
    let t = CPGlint.After(url, 8);
    let i = StrFindFirst(t, "/");
    return i > 0 ? StrLeft(t, i) : t;
  }

  /// what the intranet has: the page, what it is
  public final static func Pages() -> array<String> = ["home", "VANTA//NET portal: search, news, markets, directory", "news", "NCN//WIRE: city news feed", "market", "MARKET//FLOW: live share prices", "net", "DIRECTORY: intranet and outside links"]

  /// what a search finds: what it says, where it leads
  public final static func Find(query: String) -> array<String> {
    let out: array<String>;
    let t = StrLower(query);
    let p = CPGlint.Pages();
    let i = 0;
    while i + 1 < ArraySize(p) {
      if Equals(t, "") || StrFindFirst(p[i], t) >= 0 || StrFindFirst(StrLower(p[i + 1]), t) >= 0 {
        ArrayPush(out, p[i + 1]);
        ArrayPush(out, "vanta://" + p[i]);
      }
      i += 2;
    }
    let n = CPVantaData.News();
    i = 0;
    while i + 2 < ArraySize(n) {
      if NotEquals(t, "") && StrFindFirst(StrLower(n[i + 1] + " " + n[i + 2]), t) >= 0 {
        ArrayPush(out, n[i + 1]);
        ArrayPush(out, "vanta://news");
      }
      i += 3;
    }
    if StrFindFirst(t, "splice") >= 0 {
      ArrayPush(out, "SPLICE is on the dock: open it, pick NEW RUN, and keep an eye on the uplink timer.");
      ArrayPush(out, "");
    }
    return out;
  }
}
