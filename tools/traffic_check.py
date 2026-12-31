"""The palace's trains in the mod (Traffic.reds) against the multiplayer palace's timetable (shared/ncart.lua): the same stops, the same
places at the same moments."""
from paths import palace, script
import re, math, sys
from lupa import lua54
R = palace('resources', 'crystal_palace', 'shared') + '/'
D = script('')
from reds2py import load
import tempfile, os
part = os.path.join(tempfile.mkdtemp(), 'Track.reds')                 # the timetable's class alone (the rest draws)
open(part, 'w').write(open(D + 'Traffic.reds').read().split('public class CPTraffic ')[0])
E = load(D + 'Geo.reds', part)
class Rails: pass
rails = Rails(); src = open(D + 'Rails.reds').read()
rails.length = [float(m[1]) for m in re.finditer(r'this\.Line\(\d+, ([\d.]+), [\d.]+\);', src)]
class St: pass
rails.stations = []
for m in re.finditer(r'this\.S\((\d), ([\d.]+), ([\d.]+),', src):
    s = St(); s.line, s.s, s.sB = int(m[1]), float(m[2]), float(m[3]); rails.stations.append(s)
class CPRails:
    @staticmethod
    def Get(): return rails
E['CPRails'] = CPRails
def ArrayInsert(a, k, x): a.insert(k, x)
E['ArrayInsert'] = ArrayInsert
E['ArraySize'] = len
T = []
for i in range(8):
    t = E['CPTrack']()
    for k in ('stops', 'at', 'run', 'time', 'ids'): setattr(t, k, [])
    t.Build(i, T[i - 4].cycle if i >= 4 else 0.0); T.append(t)
L = lua54.LuaRuntime(unpack_returned_tuples=True)
L.execute("CrystalPalace = {}"); L.execute(open(R + 'station.lua', encoding='utf-8').read()); L.execute(open(R + 'ncart.lua', encoding='utf-8').read())
NC = L.eval('CrystalPalace').ncart
worst = 0; stand = 0
for i, t in enumerate(T):
    id = ['PL', 'RL', 'RS', 'PH'][i % 4]; x = 0.0
    assert abs(t.cycle - NC.lines[id].cycle) < 0.01, (t.cycle, NC.lines[id].cycle)
    while x < 900:
        s = t.Where(x); q = NC.trainAt(id, 1 + i // 4, x); whole = rails.length[i]
        d = abs((s - q.s + whole / 2) % whole - whole / 2); worst = max(worst, d)
        if (t.stand >= 0) != (q.state == 'dwell'): stand += 1
        x += 0.37
print('cycles', [round(t.cycle, 1) for t in T[:4]], 'TRAFFIC OK: a train at most %.1f mm from its place, %d looks of %d differ on standing' % (worst * 1000, stand, 8 * 2432))
assert worst < 0.03 and stand < 12
