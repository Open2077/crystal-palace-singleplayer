"""NCART's departure boards for the mod (BoardData.reds): where the multiplayer palace's 53 boards hang, whose stop each is, and the
measures of the strips that roll behind their windows."""
from paths import palace, script
import os, math
from lupa import lua54
R = palace() + '/resources/crystal_palace/shared/'
OUT = script('')
L = lua54.LuaRuntime(unpack_returned_tuples=True); L.execute("CrystalPalace = {}"); L.execute(open(R + 'station.lua', encoding='utf-8').read())
NC = L.eval('CrystalPalace.layout.ncart'); B = NC.board
def f(v):
    s = ('%.3f' % v).rstrip('0'); s = s + '0' if s.endswith('.') else s
    return '0.0' if s == '-0.0' else s
import re
src = open(OUT + '/Rails.reds', encoding='utf-8').read()
st = [(float(m.group(1)), float(m.group(2)), float(m.group(3))) for m in re.finditer(r'\bS\(\d+, [-\d., ]*?\)', src)] if False else None
rows = []
for sid, s in NC.stations.items():
    for b in (s.boards.values() if s.boards else []): rows.append((sid, s, b))
rows.sort(key=lambda r: (r[0], r[2].x))
o = ["// Crystal Palace -- NCART's departure boards: where each hangs (its middle, the way it faces), and by which platform. Written by", "// tools/boards.py from the multiplayer palace's own data; change it there.", "module CrystalPalace", "",
     "public struct CPBoardPlace {", "  public let x: Float;", "  public let y: Float;", "  public let z: Float;", "  public let yaw: Float;", "  public let ox: Float;         // the middle of its platform's edge: whose board it is", "  public let oy: Float;", "  public let oz: Float;", "}", "",
     "public class CPBoardPlaces extends IScriptable {", "  public let boards: array<CPBoardPlace>;", "", "  private final func B(x: Float, y: Float, z: Float, yaw: Float, ox: Float, oy: Float, oz: Float) {", "    let b: CPBoardPlace;", "    b.x = x;", "    b.y = y;", "    b.z = z;", "    b.yaw = yaw;", "    b.ox = ox;", "    b.oy = oy;", "    b.oz = oz;", "    ArrayPush(this.boards, b);", "  }", "", "  public final func Fill() {"]
for sid, s, b in rows: o.append("    this.B(%s, %s, %s, %s, %s, %s, %s);" % (f(b.x), f(b.y), f(b.z), f(b.yaw), f(s.frame.o[1]), f(s.frame.o[2]), f(s.psd.z)))
o += ["  }", "", "  /// a track's half, off the board's middle", "  public final static func Half(k: Int32) -> Float = k == 0 ? %s : %s" % (f(B.trackU[1]), f(B.trackU[2])),
      "  /// minutes, tens of seconds, seconds: off the half's middle", "  public final static func Digit(k: Int32) -> Float = k == 0 ? %s : (k == 1 ? %s : %s)" % (f(B.digitU.m), f(B.digitU.s10), f(B.digitU.s1)),
      "  public final static func DigitY() -> Float = %s" % f(B.yDigit), "  public final static func DigitZ() -> Float = %s" % f(B.digitZ), "  public final static func DigitPitch() -> Float = %s" % f(B.pitch),
      "  public final static func StateY() -> Float = %s" % f(B.yState), "  public final static func StateZ() -> Float = %s" % f(B.stateZ), "  public final static func StatePitch() -> Float = %s" % f(B.spitch),
      "  public final static func Strip(state: Bool, second: Bool) -> ResRef {", "    if state {", '      if second { return r"%s"; }' % B.states.b.replace('\\', '\\\\'), '      return r"%s";' % B.states.a.replace('\\', '\\\\'), "    }",
      '    if second { return r"%s"; }' % B.strips.b.replace('\\', '\\\\'), '    return r"%s";' % B.strips.a.replace('\\', '\\\\'), "  }", "}", ""]
open(OUT + '/BoardData.reds', 'w').write('\n'.join(o))
print(len(rows), 'boards of', len(set(r[0] for r in rows)), 'stops')
