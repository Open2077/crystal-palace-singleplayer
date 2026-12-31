// Crystal Palace -- the sky over the station: space. The game's clock stands at one in the morning under a clear sky (no sun, no
// cloud: a black sky, the stars, the Earth and the Moon the station's own), and Night City gets its own time and weather back
// when you leave: the hour it was, and the time you spent aboard.
module CrystalPalace

public class CPSky extends IScriptable {
  public let game: GameInstance;
  private let m_held: Bool;
  private let m_checkedAt: Float;
  private let m_fixes: Int32;

  public final func Held() -> Bool {
    return this.m_held;
  }

  /// the clock's own pause (the scripts' declaration lacks its two words: whether, and who asks)
  private final func Pause(on: Bool) -> Bool {
    let ts = GameInstance.GetTimeSystem(this.game);
    let f = Reflection.GetClass(n"gameTimeSystem").GetFunction(n"SetPausedState");
    if !IsDefined(f) {
      return false;
    }
    let ok = false;
    f.Call(ts, [ToVariant(on), ToVariant(n"CrystalPalace")], ok);
    return ok;
  }

  public final func Hold(sys: ref<CPSystem>, now: Float, why: String) {
    if this.m_held {
      return;
    }
    let ts = GameInstance.GetTimeSystem(this.game);
    let t = ts.GetGameTime();
    if sys.m_skySaved <= 0 {
      // (a game loaded aboard: the city's time was kept with the save)
      sys.m_skySaved = GameTime.GetSeconds(t);
      sys.m_skySince = GameTime.GetSeconds(t);
    }
    this.m_held = true;
    this.m_checkedAt = now;
    this.m_fixes = 0;
    let set = this.Set();
    CPLog("sky", s"space (\(why)): Night City's clock was day \(GameTime.Days(t)) \(GameTime.Hours(t)):\(GameTime.Minutes(t)); \(set)");
  }

  private final func Set() -> String {
    let ts = GameInstance.GetTimeSystem(this.game);
    ts.SetGameTimeByHMS(1, 0, 0, n"CrystalPalace");
    let paused = this.Pause(true);
    let w = GameInstance.GetWeatherSystem(this.game).SetWeather(n"24h_weather_sunny", 0.0, 5u);
    return s"one in the morning, the clock \(paused ? "stopped" : "NOT stopped"), a clear sky \(w ? "set" : "asked for")";
  }

  /// once a second while aboard: the clock still at one, else put back (a time skip, a quest)
  public final func Check(sys: ref<CPSystem>, now: Float) {
    if !this.m_held || now - this.m_checkedAt < 1.0 {
      return;
    }
    this.m_checkedAt = now;
    let t = GameInstance.GetTimeSystem(this.game).GetGameTime();
    let h = GameTime.Hours(t);
    if h != 1 || GameTime.Minutes(t) > 20 {
      let skipped = GameTime.Hours(t) * 3600 + GameTime.Minutes(t) * 60 - 3600;
      if skipped > 0 {
        sys.m_skySaved += skipped;        // the hours slept or waited aboard pass in Night City too
      }
      this.m_fixes += 1;
      let set = this.Set();
      CPLog("sky", s"the clock stood at \(h):\(GameTime.Minutes(t)): \(set) (\(this.m_fixes))");
    }
  }

  public final func Release(sys: ref<CPSystem>, aboard: Float, why: String) {
    if !this.m_held {
      return;
    }
    this.m_held = false;
    this.Pause(false);
    GameInstance.GetWeatherSystem(this.game).ResetWeather(true, 0.0);
    // the game's clock runs eight times as fast as ours: that much has passed in the city
    let back = sys.m_skySaved + Cast<Int32>(MaxF(0.0, aboard) * 8.0);
    sys.m_skySaved = 0;
    if back > 0 {
      GameInstance.GetTimeSystem(this.game).SetGameTimeBySeconds(back);
    }
    let t = GameInstance.GetTimeSystem(this.game).GetGameTime();
    CPLog("sky", s"Night City's own again (\(why)): day \(GameTime.Days(t)) \(GameTime.Hours(t)):\(GameTime.Minutes(t))");
  }
}
