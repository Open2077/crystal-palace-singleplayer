"""The palace's four slot machine games (crystal_palace_games/shared/slots.lua), and how the mod numbers their symbols."""
from paths import palace
from lupa import lua54
L = lua54.LuaRuntime(unpack_returned_tuples=True)
L.execute(open(palace('resources', 'crystal_palace_games', 'shared') + '/slots.lua', encoding='utf-8').read())
S = L.eval('CasinoSlots')
LOOKS = ('neon', 'crystal', 'combat', 'jackpot')
def reel_order(id):
    """a game's symbols in the mod's order: the best paid first (the same whoever asks)"""
    G = S.THEMES[id]; return sorted(G.symbols.keys(), key=lambda s: (-max((G.pays[s] or {0: 0}).values(), default=0) if s in list(G.pays.keys()) else 0, s))
def icons(id):
    """their pieces of the drum among the mod's models: all four games' one after the other, in this order (felts.py)"""
    at = sum(len(reel_order(t)) for t in LOOKS[:LOOKS.index(id)])
    return [at + k for k in range(len(reel_order(id)))]
