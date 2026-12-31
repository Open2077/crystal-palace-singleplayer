"""Brendan's lines (Lines.reds), the palace's own (server/brendan_lines.lua), and the places of the 16 Brendans, the airlocks and the
checkpoints' gates (into places.pkl)."""
from paths import palace, script
import pickle
from lupa import lua54
R = palace('resources', 'crystal_palace') + '/'
L = lua54.LuaRuntime(unpack_returned_tuples=True)
L.execute("CrystalPalace={}"); L.execute(open(R + 'server/brendan_lines.lua', encoding='utf-8').read())
B = L.eval('CrystalPalace').brendanLines
TOPICS = ['greet', 'joke', 'howareyou', 'whoareyou', 'palace', 'nightcity', 'space', 'orbital', 'chat', 'farewell', 'drinkGiven_nicola', 'drinkGiven_spunky', 'drinkGiven_chromanticore', 'drinkGiven_broseph',
          'drinkMenu', 'drinkWait', 'thanks', 'laugh', 'compliment', 'insult', 'love', 'money', 'food', 'time', 'help', 'agree', 'unknown']
W = ['''// Crystal Palace -- what Brendan says: the lines of the multiplayer palace's Brendan, all written for the palace (none is the game's
// dialogue). Written by tools/lines.py.
module CrystalPalace

public abstract class CPLines {
  /// topics: %s
  public final static func Of(topic: Int32) -> array<String> {
    switch topic {''' % ', '.join('%d %s' % (i, t) for i, t in enumerate(TOPICS))]
HEAR = []
BT = L.eval('CrystalPalace').brendanTopics
for k in range(1, len(list(BT.keys())) + 1):
    q = BT[k]; ws = [q.words[j] for j in range(1, len(list(q.words.keys())) + 1)]
    ws = [w for w in ws if w.isascii() and '"' not in w and "'" not in w]
    top = {'drink': 'drinkMenu'}.get(q.topic, q.topic)
    HEAR.append('    if CPLines.Any(t, [%s]) { return %d; }' % (', '.join('"%s"' % w for w in ws), TOPICS.index(top)))
n = 0
for i, t in enumerate(TOPICS):
    ls = [B[t][k] for k in range(1, len(list(B[t].keys())) + 1)]; n += len(ls)
    for x in ls: assert '"' not in x and '\\' not in x and x.isascii(), x
    W.append('      case %d: return [%s];' % (i, ',\n                      '.join('"%s"' % x for x in ls)))
W.append('''    }
    return ["..."];
  }

  /// a topic's name, as its clips are called: cp_brendan_<name>_01 ...
  public final static func Name(topic: Int32) -> String {
    let names = [%s];
    return names[topic];
  }

  /// what he listens for in what you say: the topic of the first word he knows; %d if he knows none
  public final static func Heard(text: String) -> Int32 {
    let t = " " + StrLower(text) + " ";
%s
    return %d;
  }

  private final static func Any(text: String, words: array<String>) -> Bool {
    let i = 0;
    while i < ArraySize(words) {
      if StrContains(text, " " + words[i] + " ") { return true; }
      i += 1;
    }
    return false;
  }
}''' % (', '.join('"%s"' % t for t in TOPICS), TOPICS.index('unknown'), '\n'.join(HEAR), TOPICS.index('unknown')))
open(script('Lines.reds'), 'w').write('\n'.join(W) + '\n')
print(n, 'lines')
