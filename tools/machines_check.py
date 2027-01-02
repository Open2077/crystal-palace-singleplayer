"""The mod's slot machines (Machines.reds) against the multiplayer palace's engine (shared/slots.lua): the same pays for the same stops;
and what each game gives back."""
from paths import palace, script
import random, sys
from lupa import lua54
from redsrun import Reds
P = palace('resources', 'crystal_palace_games', 'shared') + '/'
RUN = Reds([script('Machines.reds')], limit=10 ** 12); E = RUN.env
M = [E['CPMachine'].Make(i) for i in range(4)]
L = lua54.LuaRuntime(unpack_returned_tuples=True); L.execute(open(P + 'slots.lua', encoding='utf-8').read())
S = L.eval('CasinoSlots'); random.seed(5); bad = 0
for i, id in enumerate(('neon', 'crystal', 'combat', 'jackpot')):
    m, G = M[i], S.THEMES[id]; back = free = 0; N = 30000 if len(sys.argv) < 2 else int(sys.argv[1])
    for t in range(N):
        stops = [random.randrange(n) for n in m.long]
        view = [m.At(r, stops[r] + k) for r in range(m.reels) for k in range(3)]
        s, sc, jp = m.Reckon(view); jp = jp if m.jackpot else 0
        if t < 6000:
            q = S.evaluate(G, L.table_from([x + 1 for x in stops]))
            a = (q.lineMult, q.scatter.n if q.scatter else 0, 1 if q.jackpot else 0)
            if a != (s, sc if G.scatter else 0, jp): bad += 1; print('DIFFERENT', id, stops, a, (s, sc, jp))
            if bad > 5: raise SystemExit(1)
            # the places that are framed in gold are the palace's too (its client/reels.lua: winCells)
            won = {(r, G.lines[w.line][r + 1] - 1) for w in q.wins.values() for r in range(min(w.n, m.reels))}
            if q.scatter and q.scatter.n >= 3: won |= {(p[1] - 1, p[2] - 1) for p in q.scatter.at.values()}
            if q.jackpot and m.jackpot: won |= {(r, k) for r in range(m.reels) for k in range(3) if m.kinds[view[r * 3 + k]] == 3}
            mine = {(c // 3, c % 3) for c in m.Won(view)}
            if mine != won: bad += 1; print('OTHER PLACES', id, stops, sorted(won), sorted(mine))
        back += s / m.lines + m.scatterPays[sc]; free += m.scatterFree[sc]
    # a free spin pays `times` as much and may win more of them
    f = free / N; per = back / N; rtp = per + f * per * m.times / (1 - f)
    print('%-20s %d lines, gives back about %.3f of the stake over %d spins (the palace\'s own reckoning: %s)' % (m.name, m.lines, rtp, N, G.rtp))
assert not bad
print('MACHINES OK: the same pays as the palace\'s engine')
