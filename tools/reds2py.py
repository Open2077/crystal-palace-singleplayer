"""A small transpiler for the mod's pure-reckoning files (Geo.reds, Flight.reds, ...): the redscript itself is run, in Python with
32-bit floats where the game has them, and held against the Lua the palace's servers run."""
import math, re, sys
def convert(src):
    src = re.sub(r'//[^\n]*', '', src)
    # join lines inside open parentheses
    out, depth, buf = [], 0, ''
    for ln in src.split('\n'):
        s = ln.strip()
        if not s: continue
        buf = (buf + ' ' + s) if buf else s
        depth = buf.count('(') - buf.count(')')
        if depth > 0: continue
        out.append(buf); buf = ''
    py, ind, cls, statics = [], 0, None, set()
    def expr(e):
        e = re.sub(r'Cast<Float>\(', 'float(', e)
        e = e.replace('&&', ' and ').replace('||', ' or ')
        e = re.sub(r'!(?!=)', ' not ', e)
        e = re.sub(r'\bnew ', '', e)
        e = e.replace('true', 'True').replace('false', 'False')
        return e
    queue = list(out); i = 0
    while i < len(queue):
        s = queue[i]; i += 1
        if s.startswith('module') or s.startswith('import'): continue
        # several statements on a line in braces: split
        m = re.match(r'^(while|if)\b(.*)\{\s*(.+?)\s*\}$', s)
        if m:
            queue[i:i] = [m.group(1) + m.group(2) + '{'] + [x.strip() + ';' for x in m.group(3).split(';') if x.strip()] + ['}']; continue
        if s == '}': ind -= 1; continue
        if s.startswith('} else {'): ind -= 1; py.append('    ' * ind + 'else:'); ind += 1; continue
        m = re.match(r'^public (?:abstract )?(class|struct) (\w+).*\{$', s)
        if m:
            cls = m.group(2); py.append('    ' * ind + 'class %s:' % cls); ind += 1
            py.append('    ' * ind + 'pass'); continue
        m = re.match(r'^(?:public|private)? ?(?:persistent )?let (\w+): ([\w<>]+);$', s)
        if m and cls and ind == 1:
            t = m.group(2); d = '[]' if t.startswith('array') else ('False' if t == 'Bool' else ('0' if t == 'Int32' else '0.0'))
            py.append('    ' * ind + '%s = %s' % (m.group(1), d if not t.startswith('array') else 'None')); continue
        m = re.match(r'^(?:public|private) final (static )?func (\w+)\((.*?)\)(?: -> [\w<>]+)?\s*(=|\{)\s*(.*)$', s)
        if m:
            args = [a.split(':')[0].replace('opt ', '').strip() for a in m.group(3).split(',') if a.strip()]
            if m.group(1): py.append('    ' * ind + '@staticmethod')
            else: args = ['this'] + args
            py.append('    ' * ind + 'def %s(%s):' % (m.group(2), ', '.join(args))); ind += 1
            if m.group(4) == '=': py.append('    ' * ind + 'return ' + expr(m.group(5))); ind -= 1
            continue
        s = s.rstrip(';')
        m = re.match(r'^let (\w+): (\w+)$', s)
        if m: py.append('    ' * ind + '%s = %s()' % (m.group(1), m.group(2))); continue
        m = re.match(r'^let (\w+)(?:: \w+)? = (.*)$', s)
        if m: py.append('    ' * ind + '%s = %s' % (m.group(1), expr(m.group(2)))); continue
        m = re.match(r'^(if|while) (.*)\{$', s)
        if m: py.append('    ' * ind + '%s %s:' % (m.group(1), expr(m.group(2)).strip())); ind += 1; continue
        m = re.match(r'^ArrayPush\((this\.\w+), (.*)\)$', s)
        if m: py.append('    ' * ind + '%s.append(F32(%s))' % (m.group(1), expr(m.group(2)))); continue
        py.append('    ' * ind + expr(s))
    return '\n'.join(py)
import struct
def F32(x): return struct.unpack('f', struct.pack('f', x))[0]
class Vector4:
    def __init__(s): s.X = s.Y = s.Z = s.W = 0.0
class Quaternion:
    def __init__(s): s.i = s.j = s.k = s.r = 0.0
class EulerAngles:
    def __init__(s): s.Roll = s.Pitch = s.Yaw = 0.0
ENV = dict(F32=F32, Vector4=Vector4, Quaternion=Quaternion, EulerAngles=EulerAngles, SinF=math.sin, CosF=math.cos, SqrtF=math.sqrt, PowF=math.pow,
           ExpF=math.exp, AsinF=math.asin, AbsF=abs, MaxF=max, MinF=min, Min=min, Max=max, FloorF=lambda a: math.floor(a), AtanF=lambda a, b: math.atan2(a, b), RandRangeF=lambda a, b: (a + b) / 2)
def load(*files):
    env = dict(ENV)
    for f in files:
        code = convert(open(f).read())
        try: exec(compile(code, f, 'exec'), env)
        except SyntaxError as e:
            ls = code.split('\n'); print('\n'.join('%d %s' % (k + 1, ls[k]) for k in range(max(0, e.lineno - 6), min(len(ls), e.lineno + 3)))); raise
    return env
