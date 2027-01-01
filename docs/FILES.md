# The mod's files

To take the mod out: fly back to Night City, save there, then delete these. Nothing else is touched. (The voice pack is one
folder more: `r6/audioware/CrystalPalace`.)

## `archive/pc/mod`

Fourteen files. The names are the station's project ids; they stay the same in every version, so a new version replaces the old one.

| File | What | Size |
|---|---|---|
| `ncwe_1cc0ba47edc34cdc90f43eb3bb254c31.archive`, `.archive.xl` | the station: rings, hub, hotel, resort, Snow Realm, Terrarium, mansions | 21.0 MB |
| `ncwe_c2a51e0d4b7e4f0e9a3c7c1a5e8d2f60.archive`, `.archive.xl` | the casinos and the Galleria | 6.5 MB |
| `ncwe_5b1c0f6e24a14c7d9e3b1d2f3a4b5c24.archive`, `.archive.xl` | the lights | 0.8 MB |
| `ncwe_7d2e5c1a28a04b8e9c315a3f0b2d6e28.archive`, `.archive.xl` | the Sky Port, the station from outside, the walls, the moving walkways, the Terrarium's moss | 16.8 MB |
| `ncwe_29d5b2e16f4c4a9d8e323a7c0d1f2b29.archive`, `.archive.xl` | NCART: tracks, stations, platform doors | 2.1 MB |
| `ncwe_30a7e5c241d94f6b8c3e7b2d9a1f0e30.archive`, `.archive.xl` | the cinema and the Holo Opera House | 6.9 MB |
| `ncwe_29c4a1d05e7a4b8e9d212f6b0c9e1a29.archive`, `.archive.xl` | Christmas | 7.9 MB |

These are the very files the multiplayer station uses. If you also play on a server that sends them, one copy is enough.

## `r6/scripts/CrystalPalace`

| File | What |
|---|---|
| `Air.reds` | how the palace sounds |
| `Belts.reds` | where their belts are and how fast they run |
| `BoardData.reds` | where the boards hang |
| `Boards.reds` | NCART's departure boards |
| `Brendan.reds` | Brendan |
| `Config.reds` | what you may change |
| `Couches.reds` | every sofa, armchair and cinema seat to sit on |
| `Crowd.reds` | where the guests and the staff are |
| `Data.reds` | the names of its places, the map boards' list |
| `Doors.reds` | the station's doors |
| `Extras.reds` | the security cameras, the clothing stores and wardrobes, the music |
| `ExtrasData.reds` | where they are |
| `Felt.reds` | what lies on the tables, and the view of it |
| `Felts.reds` | where the 260 game tables stand and where on each felt everything goes |
| `Flight.reds` | the rocket's way between NCX Spaceport and the Sky Port |
| `Gates.reds` | the Sky Port's airlocks and checkpoints |
| `Geo.reds` | reckoning with turns and places |
| `Holdem.reds` | hold'em |
| `Life.reds` | what moves by itself: the Christmas train, the animals |
| `Lines.reds` | what Brendan says and what he understands |
| `Log.reds` | the mod's log |
| `Machines.reds` | the slot machines' games |
| `Menu.reds` | Orbital Air's desk, the map boards aboard, the rocket at its dock |
| `Models.reds` | the models of the cards, the chips, the dice, the wheel, the balls |
| `Moss.reds` | the moss in the Sky Port |
| `MossData.reds` | its beds, piece by piece |
| `People.reds` | guests and staff |
| `Places.reds` | the things to do and their prompts |
| `Pool.reds` | pool: 8-ball |
| `Rails.reds` | NCART's four loops |
| `Rules.reds` | the table games' rules |
| `Screen.reds` | what the mod draws on the screen |
| `Seats.reds` | the Holo Opera House's seats |
| `SelfTest.reds` | the self-test |
| `Shop.reds` | bars, kitchens, the Arms Market, NCART's stop lists |
| `Sit.reds` | sitting down |
| `Sky.reds` | the sky over the station |
| `Slots.reds` | the casino's slot machines |
| `Spots.reds` | the places with something to do |
| `Stage.reds` | the rocket's cabin and hull, the cameras |
| `Studio.reds` | the Sky Studio |
| `StudioData.reds` | its parts |
| `System.reds` | the mod's heart: watches where you are, hands you on to the parts |
| `Tables.reds` | the casino's tables |
| `Traffic.reds` | NCART's trains and platform doors, by the timetable |
| `Train.reds` | riding NCART |
| `Travel.reds` | the journey: Orbital Air's rocket, and the short cuts |
| `Voice.reds` | the voice pack, when it is there |
| `Walkways.reds` | the moving walkways carry you |
| `Wild.reds` | the ways of the Terrarium's animals and of the Christmas train |
| `LICENSE.txt` | the licence (`LICENSE` in the repository) |

## What the mod keeps

- In your save: Night City's clock while you are aboard, how often you have been there, the jackpot's pool. A few numbers; the
  save works without the mod (land in Night City before you save for the last time).
- `red4ext/plugins/Codeware/Persistent/ScriptableServiceContainer.dat`: Codeware's own file, where the mod's log is kept (the last
  1,200 lines).
