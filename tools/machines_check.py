"""The mod's slot machines (Machines.reds) against the multiplayer palace's engine (shared/slots.lua): the same pays for the same stops;
and what each game gives back."""
from paths import palace, script
import re, random, os, tempfile, sys
from lupa import lua54
from reds2py import load
D = script('')
P = palace('resources', 'crystal_palace_games', 'shared') + '/'
src = open(D + 'Machines.reds').read()
head, tail = src.split('  public final static func Make(look: Int32)')
rest = tail[tail.index('  public final func At('):]
part = os.path.join(tempfile.mkdtemp(), 'M.reds'); open(part, 'w').write(head + rest)
E = load(part); E['ArraySize'] = len
M = []
for b in re.split(r'  private final static func Make\d\(m: ref<CPMachine>\) \{\n', tail)[1:]:
    m = E['CPMachine']()
    for k, v in re.findall(r'm\.(\w+) = (.*);', b.split('\n  }\n')[0]): setattr(m, k, eval(v.replace('true', 'True').replace('false', 'False')))
    M.append(m)
L = lua54.LuaRuntime(unpack_returned_tuples=True); L.execute(open(P + 'slots.lua', encoding='utf-8').read())
S = L.eval('CasinoSlots'); random.seed(5); bad = 0
for i, id in enumerate(('neon', 'crystal', 'combat', 'jackpot')):
    m, G = M[i], S.THEMES[id]; back = free = 0; N = 60000 if len(sys.argv) < 2 else int(sys.argv[1])
    for t in range(N):
        stops = [random.randrange(n) for n in m.long]
        view = [m.At(r, stops[r] + k) for r in range(m.reels) for k in range(3)]
        s, sc, jp = m.Reckon(view); jp = jp if m.jackpot else 0
        if t < 6000:
            q = S.evaluate(G, L.table_from([x + 1 for x in stops]))
            a = (q.lineMult, q.scatter.n if q.scatter else 0, 1 if q.jackpot else 0)
            if a != (s, sc if G.scatter else 0, jp): bad += 1; print('DIFFERENT', id, stops, a, (s, sc, jp))
            if bad > 5: raise SystemExit(1)
        back += s / m.lines + m.scatterPays[sc]; free += m.scatterFree[sc]
    # a free spin pays `times` as much and may win more of them
    f = free / N; per = back / N; rtp = per + f * per * m.times / (1 - f)
    print('%-20s %d lines, gives back about %.3f of the stake over %d spins (the palace\'s own reckoning: %s)' % (m.name, m.lines, rtp, N, G.rtp))
assert not bad
print('MACHINES OK: the same pays as the palace\'s engine')
