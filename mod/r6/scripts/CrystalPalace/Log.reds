// Crystal Palace -- the mod's log.
//
// Every step the mod takes, every refusal and every measure is one line here. Three places keep them:
//   * red4ext/plugins/Codeware/Persistent/ScriptableServiceContainer.dat -- the last 1,200 lines as plain text, written by
//     Codeware at every save, at the end of a session and as the game closes (open it in any text editor);
//   * the Cyber Engine Tweaks console and its log, for those who have it (channel "CrystalPalace");
//   * the clipboard: the palace's menu has "Copy the log".
module CrystalPalace

public class CPLogService extends ScriptableService {
  private persistent let m_lines: array<CName>;
  private persistent let m_runs: Int32;
  private let m_begun: Bool;

  public final func Add(text: String) {
    if !this.m_begun {
      // (not as the service is loaded: what it kept from the last time is only read back after that)
      this.m_begun = true;
      this.m_runs += 1;
      this.Add(s"---- run \(this.m_runs): Crystal Palace \(CPVersion())\(CPConfig.TestBuild() ? " (test build)" : ""), Codeware \(Codeware.Version())");
    }
    ModLog(n"CrystalPalace", text);
    ArrayPush(this.m_lines, StringToName(text));
    if ArraySize(this.m_lines) > 1400 {
      let kept: array<CName>;
      let i = ArraySize(this.m_lines) - 1200;
      while i < ArraySize(this.m_lines) {
        ArrayPush(kept, this.m_lines[i]);
        i += 1;
      }
      this.m_lines = kept;
    }
  }

  /// so many of the last lines as one text, without the very last few (those of this session)
  public final func Text(count: Int32, opt without: Int32) -> String {
    let out = "";
    let i = Max(0, ArraySize(this.m_lines) - count);
    while i < ArraySize(this.m_lines) - without {
      out += NameToString(this.m_lines[i]) + "\r\n";
      i += 1;
    }
    return out;
  }

  public final func Count() -> Int32 {
    return ArraySize(this.m_lines);
  }

  /// does the service take lines? (said at the start of every session)
  public final static func State() -> String {
    let s = CPLogService.Get();
    if !IsDefined(s) { return "Codeware's service of the log is MISSING"; }
    let before = s.Count();
    s.Add("----");
    return s"the log holds \(before) lines and \(s.Count() > before ? "takes new ones" : "TAKES NO NEW ONES")";
  }

  public final static func Get() -> ref<CPLogService> {
    return GameInstance.GetScriptableServiceContainer().GetService(n"CrystalPalace.CPLogService") as CPLogService;
  }
}

public func CPVersion() -> String = "1.2.0"

/// one line in the log: when (seconds of the engine's clock), which part of the mod, what
public func CPLog(part: String, text: String) {
  let at = EngineTime.ToFloat(GameInstance.GetEngineTime(GetGameInstance()));
  let line = s"[\(FloatToStringPrec(at, 2))] \(part): \(text)";
  let log = CPLogService.Get();
  if IsDefined(log) {
    log.Add(line);
  }
  let sys = CPSystem.Get();
  if IsDefined(sys) {
    sys.Keep(line);
  }
}

/// numbers in words
public func CPF(v: Float, opt digits: Int32) -> String = FloatToStringPrec(v, digits)

public func CPV(v: Vector4) -> String = s"\(FloatToStringPrec(v.X, 1)) \(FloatToStringPrec(v.Y, 1)) \(FloatToStringPrec(v.Z, 1))"
