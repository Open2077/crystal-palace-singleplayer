from paths import palace, script
import sys, math
from redsrun import Reds
D = script('')
E = Reds([D + 'Geo.reds', D + 'Flight.reds'], limit=10 ** 10).env
F = E['CPFlight']()
F.Build()
from lupa import lua54
L = lua54.LuaRuntime(unpack_returned_tuples=True)
R = palace('resources', 'crystal_palace', 'shared') + '/'
L.execute("CrystalPalace = {}")
L.execute(open(R + 'station.lua', encoding='utf-8').read()); L.execute(open(R + 'rocket.lua', encoding='utf-8').read())
RK = L.eval('CrystalPalace.rocket')
worst = {}; berth, stray, glimpse = 0, 0.0, 0.0
for up in (True, False):
    d = 'up' if up else 'down'
    t = -12.0
    while t < (86 if up else 73):
        a, b = F.At(up, t), RK.at(d, t); before = dict(worst)
        w = lambda q: ((q + 180) % 360) - 180
        for k, v in (('place', math.dist((a.x, a.y, a.z), (b.x, b.y, b.z))), ('yaw', abs(w(a.yaw - b.yaw))), ('pitch', abs(a.pitch - b.pitch)), ('roll', abs(a.roll - b.roll)),
                     ('v', abs(a.v - b.v)), ('shades', abs(a.shades - b.shades)), ('hatch', abs(a.hatch - b.hatch)), ('fire', abs(a.fire - b.fire)), ('shake', abs(a.shake - b.shake))):
            if v > worst.get((d, k), (0,))[0]: worst[(d, k)] = (v, round(t, 2))
        # the axes and the quaternion against the Lua's
        ax = E['CPGeo'].Axes(a.yaw, a.pitch, a.roll); q = E['CPGeo'].Quat(ax); lq = RK.quat(*RK.axes(b.yaw, b.pitch, b.roll))
        dq = 1 - abs(q.i * lq[0] + q.j * lq[1] + q.k * lq[2] + q.r * lq[3])
        if dq > worst.get((d, 'quat'), (0,))[0]: worst[(d, 'quat')] = (dq, round(t, 2))
        sf = E['CPFlight'].ShipFoot(a); ls = RK.ship(b)
        dd = math.dist((sf.X, sf.Y, sf.Z), ls[:3])
        if dd > worst.get((d, 'foot'), (0,))[0]: worst[(d, 'foot')] = (dd, round(t, 2))
        sa = E['CPGeo'].Quat(E['CPFlight'].ShipAxes(a)); la = RK.quat(*RK.axes(ls[3], ls[4], ls[5]))
        dq = 1 - abs(sa.i * la[0] + sa.j * la[1] + sa.k * la[2] + sa.r * la[3])
        if dq > worst.get((d, 'shipq'), (0,))[0]: worst[(d, 'shipq')] = (dq, round(t, 2))
        ch = E['CPFlight'].ChasePlace(up, a, t); lc = RK.chase(b)
        dd = math.dist((ch.X, ch.Y, ch.Z), lc[:3])
        if dd > worst.get((d, 'chase'), (0,))[0]: worst[(d, 'chase')] = (dd, round(t, 2))
        if b.berthed:                     # behind shut shades at the dock: there the multiplayer ship lies in its dock already, this one waits where its shades shut
            berth += 1
            for k in ('place', 'foot', 'chase'): worst[(d, k)] = before.get((d, k), (0, 0))
            c = F.Clear(up, t); e = F.At(up, 69.0 if up else 12.0)
            glimpse = max(glimpse, a.shades)
            if t > 69.0 if up else t < 12.0: stray, glimpse = max(stray, math.dist((c.x, c.y, c.z), (e.x, e.y, e.z))), max(glimpse, c.hatch)
        t += 0.013
for k in sorted(worst): print(k, '%.5f at %s' % worst[k])
bad = [k for k, v in worst.items() if v[0] > (0.02 if k[1] in ('place', 'foot', 'chase') else 0.02)]
if not berth or stray > 1e-3 or glimpse > 0.02: bad.append(('at the dock', berth, stray, glimpse))
print('FLIGHT', 'OK: the redscript flies the same way as the palace' if not bad else 'DIFFERS: %s' % bad)
sys.exit(1 if bad else 0)
