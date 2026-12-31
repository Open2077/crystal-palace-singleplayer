// Crystal Palace -- Brendan: sixteen of him, by the vending rows, as he is on the multiplayer palace: his face and his line on the
// screen, a joke, a drink on the house, a chat, a goodbye -- and whatever you type to him (T): he answers what he has understood
// (Lines.reds has his words and what he listens for). With Audioware installed he speaks every line.
module CrystalPalace

public class CPBrendan extends IScriptable {
  public let sys: wref<CPSystem>;
  private let m_open: Bool;
  private let m_at: Int32;
  private let m_drinks: Bool;
  private let m_said: array<Int32>;    // the last line said of each topic
  private let m_word: String;
  private let m_clip: CName;           // what he is saying
  private let m_place: String;
  private let m_talkUntil: Float;      // his mouth moves until then
  private let m_beat: Int32;
  private let m_typing: Bool;          // the keys write; the game's own keys are out of the way
  private let m_text: String;

  public final func Open() -> Bool = this.m_open
  public final func Typing() -> Bool = this.m_typing

  private final func Say(topic: Int32) {
    let lines = CPLines.Of(topic);
    let n = ArraySize(lines);
    while ArraySize(this.m_said) < 32 { ArrayPush(this.m_said, -1); }
    let k = RandRange(0, n);
    if k == this.m_said[topic] { k = (k + 1) % n; }
    this.m_said[topic] = k;
    this.m_word = lines[k];
    if NotEquals(this.m_clip, n"None") { CPVoice.Stop(this.m_clip); }
    this.m_clip = CPVoice.Brendan(topic, k);
    CPVoice.Play(this.m_clip);
    this.m_talkUntil = this.sys.Now() + 0.6 + Cast<Float>(StrLen(this.m_word)) / 15.0;
    CPLog("brendan", s"\(CPLines.Name(topic)) \(k + 1): \(this.m_word)");
  }

  public final func Show() {
    this.m_open = true;
    this.m_at = 0;
    this.m_drinks = false;
    this.m_text = "";
    let a = this.sys.Area();
    this.m_place = a >= 0 ? s"Refreshment unit  -  \(CPAreas.Name(a))" : "Refreshment unit";
    this.sys.Root(true);
    this.Say(0);
    this.Draw();
  }

  public final func Close() {
    if !this.m_open {
      return;
    }
    this.Write(false);
    this.m_open = false;
    this.sys.Screen().TalkOff();
    this.sys.Root(false);
  }

  /// the keys write, or do what they always do
  private final func Write(on: Bool) {
    if Equals(on, this.m_typing) {
      return;
    }
    this.m_typing = on;
    let ui = GameInstance.GetUISystem(this.sys.Game());
    if on {
      ui.PushGameContext(UIGameContext.ModalPopup);
    } else {
      ui.PopGameContext(UIGameContext.ModalPopup);
    }
  }

  private final func Draw() {
    if !this.m_open {
      return;
    }
    let words = this.m_drinks ? ["Nicola", "Spunky Monkey", "Chromanticore", "Broseph Ale"] : ["Tell me a joke", "A drink, please", "Let's chat", "Bye"];
    let field = this.m_typing ? this.m_text + (this.m_beat % 4 < 2 ? "_" : "") : "T    Say something to Brendan ...";
    this.sys.Screen().Talk(this.m_place, this.m_word, words, this.m_drinks, this.m_typing ? -1 : this.m_at, field, this.m_typing,
      this.m_typing ? "ENTER  say it      ESC or an empty line  stop typing" : (this.m_drinks ? "1 - 4,  or A / D and F   your drink      C   something else" : "1 - 4,  or A / D and F   choose      T   type to him      C   leave"));
  }

  /// four times a second: his face
  public final func Tick(now: Float) {
    if !this.m_open {
      return;
    }
    this.m_beat += 1;
    this.sys.Screen().Face(this.m_beat % 18 == 0, now < this.m_talkUntil && this.m_beat % 2 == 0);
    if this.m_typing { this.Draw(); }
  }

  public final func Key(k: EInputKey, shift: Bool) {
    if this.m_typing {
      this.Type(k, shift);
      return;
    }
    switch k {
      case EInputKey.IK_Right:
      case EInputKey.IK_D:
      case EInputKey.IK_MouseWheelDown:
      case EInputKey.IK_Pad_DigitRight: this.m_at = (this.m_at + 1) % 4; this.Draw(); break;
      case EInputKey.IK_Left:
      case EInputKey.IK_A:
      case EInputKey.IK_MouseWheelUp:
      case EInputKey.IK_Pad_DigitLeft: this.m_at = (this.m_at + 3) % 4; this.Draw(); break;
      case EInputKey.IK_1: this.Take(0); break;
      case EInputKey.IK_2: this.Take(1); break;
      case EInputKey.IK_3: this.Take(2); break;
      case EInputKey.IK_4: this.Take(3); break;
      case EInputKey.IK_T:
        this.m_text = "";
        this.Write(true);
        this.Draw();
        break;
      case EInputKey.IK_C:
      case EInputKey.IK_Backspace:
      case EInputKey.IK_Pad_B_CIRCLE:
        if this.m_drinks {
          this.m_drinks = false;
          this.m_at = 0;
          this.Draw();
        } else {
          this.Leave();
        }
        break;
      case EInputKey.IK_F:
      case EInputKey.IK_Enter:
      case EInputKey.IK_Pad_A_CROSS:
      case EInputKey.IK_Pad_X_SQUARE: this.Take(this.m_at); break;
    }
  }

  private final func Type(k: EInputKey, shift: Bool) {
    let c = EnumInt(k);
    let letter = "";
    if c >= 65 && c <= 90 { letter = StrMid("abcdefghijklmnopqrstuvwxyz", c - 65, 1); }
    if c >= 48 && c <= 57 { letter = StrMid("0123456789", c - 48, 1); }
    if shift { letter = c == 49 ? "!" : StrUpper(letter); }
    switch k {
      case EInputKey.IK_Space: letter = " "; break;
      case EInputKey.IK_Comma: letter = ","; break;
      case EInputKey.IK_Period: letter = "."; break;
      case EInputKey.IK_Minus: letter = "-"; break;
      case EInputKey.IK_Slash: letter = "?"; break;
      case EInputKey.IK_SingleQuote: letter = "'"; break;
      case EInputKey.IK_Backspace: this.m_text = StrLeft(this.m_text, Max(0, StrLen(this.m_text) - 1)); break;
      case EInputKey.IK_Escape: this.Write(false); break;
      case EInputKey.IK_Enter: this.Told(); return;
    }
    if NotEquals(letter, "") && StrLen(this.m_text) < 70 { this.m_text += letter; }
    this.Draw();
  }

  /// what you typed, said
  private final func Told() {
    let text = this.m_text;
    this.m_text = "";
    this.Write(false);
    if StrLen(text) == 0 {
      this.Draw();
      return;
    }
    // (marks are not words)
    let plain = StrReplaceAll(StrReplaceAll(StrReplaceAll(StrReplaceAll(StrReplaceAll(text, "'", ""), ",", " "), ".", " "), "?", " "), "!", " ");
    let topic = CPLines.Heard(plain);
    CPLog("brendan", s"heard \"\(text)\": \(CPLines.Name(topic))");
    if topic == 9 {
      this.Leave();
      return;
    }
    this.Say(topic);
    this.m_drinks = topic == 14;
    this.m_at = 0;
    this.Draw();
  }

  private final func Leave() {
    this.Say(9);
    let word = this.m_word;
    this.Close();
    this.sys.Screen().Note("BRENDAN:  " + word, 5.0);
    this.sys.Wake();
  }

  private final func Take(i: Int32) {
    this.m_at = i;
    if this.m_drinks {
      this.Say(10 + i);
      let id = i == 3 ? ItemID.FromTDBID(t"Items.MediumQualityAlcohol1") : ItemID.FromTDBID(t"Items.MediumQualityDrink1");
      GameObject.PlaySoundEvent(this.sys.Player(), n"dev_vending_machine_can_falls");
      GameInstance.GetTransactionSystem(this.sys.Game()).GiveItem(this.sys.Player(), id, 1);
      ItemActionsHelper.PerformItemAction(this.sys.Player(), id);
      this.m_drinks = false;
      this.m_at = 0;
      this.Draw();
      return;
    }
    switch i {
      case 0: this.Say(1); break;
      case 1:
        this.m_drinks = true;
        this.m_at = 0;
        this.Say(14);
        break;
      case 2:
        // (his chat goes round: himself, the palace, Night City, space, the rocket, or just so)
        let about = [8, 8, 4, 5, 6, 7, 2, 3];
        this.Say(about[RandRange(0, 8)]);
        break;
      case 3: this.Leave(); return;
    }
    this.Draw();
  }
}
