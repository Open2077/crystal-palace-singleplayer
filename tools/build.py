"""Puts the release together: dist/CrystalPalace-<version>.zip, the mod's two folders as the game wants them (archive, r6), and a
text beside them. Checks first that everything is there and that the test build's switch is off.

    python tools/build.py [--test]        --test: with the self-test in the menu
"""
import argparse, hashlib, os, re, sys, zipfile
from paths import ROOT, SCRIPTS, ARCHIVES, script
VOICES = '1.0.1'          # the voice pack's own version
WORLD = ['1cc0ba47edc34cdc90f43eb3bb254c31', 'c2a51e0d4b7e4f0e9a3c7c1a5e8d2f60', '5b1c0f6e24a14c7d9e3b1d2f3a4b5c24', '7d2e5c1a28a04b8e9c315a3f0b2d6e28',
         '29d5b2e16f4c4a9d8e323a7c0d1f2b29', '30a7e5c241d94f6b8c3e7b2d9a1f0e30', '29c4a1d05e7a4b8e9d212f6b0c9e1a29']


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--test', action='store_true')
    a = ap.parse_args()
    log = open(script('Log.reds'), encoding='utf-8').read()
    version = re.search(r'CPVersion\(\) -> String = "(?:Crystal Palace )?([\d.]+)', log)
    if not version: sys.exit('no version in Log.reds')
    version = version[1]
    files = []
    for w in WORLD:
        for ext in ('.archive', '.archive.xl'):
            p = os.path.join(ARCHIVES, 'ncwe_' + w + ext)
            if not os.path.isfile(p): sys.exit('missing: ' + p)
            files.append((p, 'archive/pc/mod/ncwe_' + w + ext))
    # the rocket's own files and the people's walking map (the multiplayer station's generator/entities and generator/walkmap), the security consoles' pictures (vanta_ui.py)
    for own in ('crystal_palace_parts.archive', 'crystal_palace_walk.archive', 'crystal_palace_walk.archive.xl', 'crystal_palace_ui.archive'):
        p = os.path.join(ARCHIVES, own)
        if not os.path.isfile(p): sys.exit('missing: ' + p)
        files.append((p, 'archive/pc/mod/' + own))
    for f in sorted(os.listdir(SCRIPTS)): files.append((os.path.join(SCRIPTS, f), 'r6/scripts/CrystalPalace/' + f))
    files.append((os.path.join(ROOT, 'LICENSE'), 'r6/scripts/CrystalPalace/LICENSE.txt'))
    files.append((os.path.join(ROOT, 'NOTICE.md'), 'r6/scripts/CrystalPalace/NOTICE.txt'))
    dist = os.path.join(ROOT, 'dist'); os.makedirs(dist, exist_ok=True)
    pack(files, os.path.join(dist, 'CrystalPalace-%s%s.zip' % (version, '-test' if a.test else '')), a.test)
    # the voice pack is a file of its own (its clips are not in the repository)
    voices, clips = os.path.join(ROOT, 'voices'), []
    for d, _, names in sorted(os.walk(voices)):
        clips += [(os.path.join(d, f), os.path.relpath(os.path.join(d, f), voices).replace(os.sep, '/')) for f in sorted(names)]
    if clips: pack(clips, os.path.join(dist, 'CrystalPalace-Voices-%s.zip' % VOICES), False)
    else: print('no voices/ here: the voice pack is left out')


def pack(files, out, test):
    with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for p, n in files:
            b = open(p, 'rb').read()
            if n.endswith('/Config.reds'):
                t = b.decode('utf-8')
                m = re.search(r'(func TestBuild\(\) -> Bool = )(true|false)', t)
                if not m: sys.exit('no TestBuild in Config.reds')
                b = (t[:m.start(2)] + ('true' if test else 'false') + t[m.end(2):]).encode('utf-8')
            i = zipfile.ZipInfo(n, (2026, 12, 30, 12, 0, 0)); i.compress_type = zipfile.ZIP_DEFLATED; i.external_attr = 0o644 << 16
            z.writestr(i, b)
    h = hashlib.sha256(open(out, 'rb').read()).hexdigest()
    open(out + '.sha256', 'w').write('%s  %s\n' % (h, os.path.basename(out)))
    print('%s: %d files, %.1f MB, SHA-256 %s' % (os.path.relpath(out, ROOT), len(files), os.path.getsize(out) / 1e6, h[:16]))


if __name__ == '__main__':
    main()
