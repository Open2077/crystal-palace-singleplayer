from paths import script, work
import pickle
S = pickle.load(open(work('spots.pkl'), 'rb'))
def fl(v): s = ('%.2f' % v).rstrip('0').rstrip('.'); return (s if '.' in s else s + '.0')
W = []
W.append('''// Crystal Palace -- where the guests and the staff are: %d places, taken by tools/crowd.py from the station's own seats, bars, desks
// and floors (every standing place tested against the station's collision). Written by the tool; change it there.
module CrystalPalace

public struct CPSpot {
  public let kind: Int32;       // what they do there (People.reds: Poses)
  public let cast: Int32;       // who they are (People.reds: Cast)
  public let x: Float;
  public let y: Float;
  public let z: Float;
  public let yaw: Float;
}

public class CPCrowd extends IScriptable {
  public let spots: array<CPSpot>;

  public final static func Get() -> ref<CPCrowd> {
    return CPSystem.Get().CrowdData();
  }

  private final func P(kind: Int32, cast: Int32, x: Float, y: Float, z: Float, yaw: Float) {
    let s: CPSpot;
    s.kind = kind;
    s.cast = cast;
    s.x = x - 15000.0;
    s.y = y + 10500.0;
    s.z = z + 15000.0;
    s.yaw = yaw;
    ArrayPush(this.spots, s);
  }
''' % len(S))
N = 100
for i in range(0, len(S), N):
    W.append('  private final func Fill%d() {' % (i // N))
    for k, c, x, y, z, yaw, why in S[i:i + N]: W.append('    this.P(%d, %d, %s, %s, %s, %s);' % (k, c, fl(x + 15000), fl(y - 10500), fl(z - 15000), fl(yaw)))
    W.append('  }\n')
W.append('  public final func Fill() {\n    ArrayClear(this.spots);')
for i in range(0, len(S), N): W.append('    this.Fill%d();' % (i // N))
W.append('  }\n}')
open(script('Crowd.reds'), 'w').write('\n'.join(W) + '\n')
print(len(S))
