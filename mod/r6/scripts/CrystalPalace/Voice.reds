// Crystal Palace -- the palace's own voices and sounds: Brendan, the airlocks' announcer, the rocket. The clips lie in
// r6/audioware/CrystalPalace and are played by Audioware; without Audioware the mod works all the same: what is said is read.
module CrystalPalace

@if(ModuleExists("Audioware"))
public func CPAudioware() -> Bool = true

@if(!ModuleExists("Audioware"))
public func CPAudioware() -> Bool = false

public abstract class CPVoice {
  /// can they be heard?
  public final static func There() -> Bool = CPAudioware()

  public final static func Play(id: CName) {
    if CPAudioware() { GameInstance.GetAudioSystem(GetGameInstance()).Play(id); }
  }

  public final static func Stop(id: CName) {
    if CPAudioware() { GameInstance.GetAudioSystem(GetGameInstance()).Stop(id); }
  }

  /// the clip of a line of Brendan's
  public final static func Brendan(topic: Int32, line: Int32) -> CName {
    return StringToName(s"cp_brendan_\(StrLower(CPLines.Name(topic)))_\(line < 9 ? "0" : "")\(line + 1)");
  }
}
