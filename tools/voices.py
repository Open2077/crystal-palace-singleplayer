"""The list of the mod's own sounds for Audioware (r6/audioware/CrystalPalace/crystal_palace.yml), and a check that every line of
Brendan's has its clip."""
from paths import script
import os, re, sys
A = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'voices', 'r6', 'audioware', 'CrystalPalace')
D = script('')
VOL = {'airlock_vent': 0.75, 'airlock_release': 0.9, 'airlock_seal': 0.85, 'rocket_count': 0.45, 'rocket_launch': 0.6, 'rocket_cabin': 0.35, 'rocket_thrusters': 0.5,
       'rocket_shades': 0.5, 'rocket_dock': 0.9, 'rocket_burn': 0.5, 'rocket_landing': 0.6, 'checkpoint_scan': 0.9}
# the announcer's sounds keep the names the scripts of 1.0.0 call them by
EVENT = {'airlock_pressure': 'airlock_pressure_zira', 'airlock_welcome': 'airlock_welcome_zira', 'airlock_departure': 'airlock_departure_zira'}
o = ['# Crystal Palace -- the mod\'s own sounds: Brendan\'s voice, the airlocks\' announcer, the rocket. Played by Audioware', '# (https://www.nexusmods.com/cyberpunk2077/mods/12001); without it the mod works all the same, only without these.', '# The voices are computer voices made with Kokoro-82M (Apache License 2.0, https://huggingface.co/hexgrad/Kokoro-82M); they imitate no one.', 'version: 1.0.0', 'sfx:']
n = 0
for sub in ('', 'brendan'):
    for f in sorted(os.listdir(os.path.join(A, sub))):
        if not f.endswith('.mp3'): continue
        k = f[:-4]; name = 'cp_' + (sub + '_' if sub else '') + EVENT.get(k, k); n += 1
        o += ['  %s:' % name, '    file: %s' % ((sub + '/' if sub else '') + f), '    usage: on-demand']
        if k in VOL: o += ['    settings:', '      volume: %s' % VOL[k]]
open(os.path.join(A, 'crystal_palace.yml'), 'w', newline='\n').write('\n'.join(o) + '\n')
t = open(os.path.join(D, 'Lines.reds')).read()
names = re.search(r'let names = \[(.*?)\]', t).group(1).replace('"', '').split(', ')
cases = re.split(r'\n      case (\d+): return \[', t)[1:]
bad = 0; lines = 0
for i in range(0, len(cases), 2):
    k = int(cases[i]); body = cases[i + 1].split('];')[0]; c = len(re.findall(r'"(?:[^"\\]|\\.)*"', body))
    for j in range(c):
        lines += 1
        if not os.path.exists(os.path.join(A, 'brendan', '%s_%02d.mp3' % (names[k].lower(), j + 1))): bad += 1; print('no clip', names[k], j + 1)
ids = set(re.findall(r'n"(cp_(?:airlock|rocket|checkpoint)[a-z_]*)"', ''.join(open(os.path.join(D, f)).read() for f in os.listdir(D) if f.endswith('.reds'))))
have = set(re.findall(r'^  (cp_\w+):', open(os.path.join(A, 'crystal_palace.yml')).read(), re.M))
for x in sorted(ids - have): bad += 1; print('asked for but not there:', x)
print(n, 'sounds,', lines, "lines of Brendan's,", len(ids), 'others asked for,', bad, 'missing'); print('VOICES', 'OK' if not bad else 'FAILED'); sys.exit(bad > 0)
