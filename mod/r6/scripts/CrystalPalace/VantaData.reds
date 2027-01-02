// Crystal Palace -- what stands on the security consoles: the station's drawing, the cameras, the shards, the news, the shares, who is on which level.
// Written by tools/vanta_ui.py from the multiplayer palace's own desktop (open77_vantaos/web) and the mod's own crowd; change it there.
module CrystalPalace

public abstract class CPVantaData {
  /// the level lit in the station's drawing: x, y, width, height from the drawing's corner
  public final static func Ring(level: Int32) -> array<Float> {
    let all: array<Float> = [
      135.222, 35.222, 102.778, 25.0,
      71.333, 60.222, 230.556, 44.444,
      82.444, 143.556, 208.333, 41.667,
      15.778, 179.667, 341.667, 61.111,
      79.667, 238.0, 216.667, 41.667,
      4.667, 274.111, 363.889, 61.111,
      93.556, 351.889, 186.111, 36.111,
      40.778, 379.667, 291.667, 52.778,
      126.889, 443.556, 119.444, 27.778];
    return [all[level * 4], all[level * 4 + 1], all[level * 4 + 2], all[level * 4 + 3]];
  }

  /// how wide the letters of the interface's typeface are (Rajdhani Medium, of its size), from the blank on
  public final static func Letters() -> String = " !\"#$%&'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~"
  public final static func Wide() -> array<Float> = [0.254, 0.237, 0.337, 0.675, 0.511, 0.724, 0.603, 0.186, 0.29, 0.29, 0.404, 0.535, 0.194, 0.312, 0.194, 0.4, 0.52, 0.322, 0.482, 0.5, 0.526, 0.489, 0.505, 0.395, 0.526, 0.505, 0.194, 0.194, 0.528, 0.542, 0.542, 0.471, 0.751, 0.54, 0.549, 0.541, 0.556, 0.48, 0.457, 0.541, 0.572, 0.241, 0.505, 0.538, 0.451, 0.705, 0.581, 0.553, 0.526, 0.56, 0.537, 0.555, 0.427, 0.554, 0.506, 0.797, 0.514, 0.5, 0.493, 0.297, 0.4, 0.297, 0.479, 0.372, 0.277, 0.507, 0.51, 0.399, 0.51, 0.492, 0.318, 0.51, 0.512, 0.221, 0.221, 0.443, 0.221, 0.777, 0.512, 0.5, 0.51, 0.507, 0.323, 0.433, 0.349, 0.512, 0.431, 0.686, 0.427, 0.463, 0.418, 0.303, 0.214, 0.303, 0.535]

  /// the shards: what is in a folder, a name each (a folder's begins with /); nothing: there is no such folder
  public final static func Dir(path: String) -> array<String> {
    let none: array<String>;
    switch path {
      case "/": return ["/home", "/net", "/sys", "/vault"];
      case "/home": return ["/op"];
      case "/home/op": return ["readme.txt", "/jobs", "/shards", "/photos", "todo.txt"];
      case "/home/op/jobs": return ["job_041.txt", "job_042.txt"];
      case "/home/op/shards": return ["kabuki_map.shard", "ripper_list.shard"];
      case "/home/op/photos": return ["skyline.img", "crew.img"];
      case "/net": return ["hosts.txt"];
      case "/sys": return ["kernel.log", "version"];
      case "/vault": return ["ledger.dat", "manifest.txt"];
    }
    return none;
  }

  /// a file, line by line; nothing: there is none
  public final static func File(path: String) -> array<String> {
    let none: array<String>;
    switch path {
      case "/home/op/readme.txt": return ["VANTA//OS 4.2 -- security console, Crystal Palace", "", "This console belongs to the palace's security.", "One operator at a time. Right now that is you.", "", "Try: Terminal -> 'help', Glint -> vanta://news, SPLICE -> NEW RUN."];
      case "/home/op/todo.txt": return ["- fence the optics before Friday", "- call the fixer back", "- buy noodles (the good ones)", "- DO NOT open /vault without a key"];
      case "/home/op/jobs/job_041.txt": return ["CLIENT: anonymous", "TARGET: data cache, Little China", "PAY: 4 500 eb", "STATUS: done"];
      case "/home/op/jobs/job_042.txt": return ["CLIENT: a voice with no face", "TARGET: the console you are reading this on", "PAY: whatever /vault holds", "STATUS: open"];
      case "/home/op/shards/kabuki_map.shard": return ["KABUKI MARKET -- night layout", "", "[N] noodle stall .... [E] fence", "[S] garage ......... [W] alley exit", "", "Patrol passes every 14 minutes."];
      case "/home/op/shards/ripper_list.shard": return ["Rippers who do not ask questions:", "", "* the one above the laundromat", "* the clinic with the blue door", "* the van (moves every night)"];
      case "/home/op/photos/skyline.img": return ["[image: city skyline at 03:00, rain, too many ads]"];
      case "/home/op/photos/crew.img": return ["[image: four people, one face blurred on purpose]"];
      case "/net/hosts.txt": return ["vanta://home", "vanta://news", "vanta://market", "vanta://net"];
      case "/sys/kernel.log": return ["[0.000] vanta kernel 4.2.77 booting", "[0.114] neural bus: 4 lanes", "[0.302] ice: passive layer up", "[0.551] net: uplink ok", "[0.802] console: operator lock armed"];
      case "/sys/version": return ["VANTA//OS 4.2 (Crystal Palace security build)"];
      case "/vault/ledger.dat": return ["LEDGER -- 12 accounts, 3 of them still breathing.", "Total: 88 000 eb in cold storage."];
      case "/vault/manifest.txt": return ["If you can read this, the ROOT//KEY worked.", "The payload was never the money. It was the list."];
    }
    return none;
  }

  /// the city's news: where, what, more of it
  public final static func News() -> array<String> = [
    "CITY", "Monorail line 3 back online after a week of 'routine' outages", "Commuters report the trains now announce every stop twice, once in a voice nobody recognises.",
    "NET", "Ad-mesh outage leaves Watson billboards showing their own source code", "Residents described the six hours of silence as 'unsettling' and 'honestly beautiful'.",
    "CORP", "Three megacorps announce merger talks; all three deny it", "Shares of each rose on the denial, then again on the denial of the denial.",
    "STREET", "Noodle vendor installs a turret; queue discipline improves", "The vendor says the turret is decorative. Nobody has tested the claim.",
    "TECH", "New optics firmware lets users mute advertising, then charges for it", "The 'quiet mode' subscription costs more than the optics.",
    "WEATHER", "Acid drizzle through Friday, toxic fog advisory lifted", "Umbrella rentals up 40%. Rain-proof paint up 12%.",
    "CITY", "Council votes to rename a street; nobody can agree on which", "The motion passed 7-6 with 3 abstentions and one councillor asleep.",
    "NET", "Rogue chatbot keeps booking dentist appointments for strangers", "Dentists across the Glen report a 300% rise in confused patients.",
    "SPORT", "Cyber-boxing final ends in a draw after both fighters' arms reboot", "Promoters promise a rematch 'once the patches land'.",
    "STREET", "Scavenger crews moving north, says anonymous fixer", "Keep your chrome covered and your doors locked, the fixer added.",
    "CORP", "Vending machines unionise", "Management calls it 'a firmware issue'; the machines call it solidarity.",
    "TECH", "Shared consoles make a comeback in Kabuki market", "One screen, one operator, everybody watching: 'like the old arcades', says a regular.",
    "CITY", "Lost cat found living inside a parking garage elevator for a month", "The cat has been elected honorary building manager.",
    "NET", "Security researchers find a game of chess hidden in a traffic light", "The light has not lost a game yet.",
    "WEATHER", "Clear skies expected tomorrow, meteorologists 'not sure why'", "Residents are advised to enjoy it responsibly.",
    "STREET", "Night market adds a holo-karaoke booth; complaints tripled", "Most-requested song is still the one about the rain."]

  /// the shares: the sign, the company; what one is about
  public final static func Shares() -> array<String> = ["KSHI", "Kitsune Optics", "MLTC", "Meltcore Industrial", "NOVA", "Novabank Holdings", "ORBT", "Orbital Freight", "RAMN", "Ramen Dynamics", "SYNT", "Synthflesh Labs", "TRCK", "Trackline Transit", "VLTA", "Volta Grid", "ZERO", "ZeroDay Security"]
  public final static func Worth() -> array<Float> = [200.0, 185.0, 295.0, 202.0, 47.0, 179.0, 361.0, 376.0, 203.0]

  /// the cameras: the name, the level
  public final static func Cams() -> array<String> = [
    "Dock 1 checkpoint", "Sky Port",
    "Dock 2 checkpoint", "Sky Port",
    "Dock 3 checkpoint", "Sky Port",
    "Sky Deck lobby", "Sky Port",
    "Galleria", "Galleria level",
    "Palace Cinema", "Cinema level",
    "Sky Garden", "Garden level",
    "West casino", "Casino ring",
    "East casino", "Casino ring",
    "Sky Lounge", "Casino ring",
    "Terrarium", "Casino ring",
    "Snow Realm", "Casino ring",
    "Arms Market", "Casino ring",
    "Food Hall", "Casino ring",
    "Grand Hotel lobby", "Resort ring",
    "Pool deck and Sky Bar", "Resort ring",
    "Maintenance lobby", "Maintenance",
    "Maintenance corridor", "Maintenance",
    "Security office", "Maintenance"]

  /// the levels from the top
  public final static func Levels() -> array<String> = ["Head Admin Dome", "Sky Port", "Garden level", "Resort ring", "Galleria level", "Casino ring", "Cinema level", "Penthouses", "Maintenance"]

  /// what is on a level, the most visited first: the name, how many guests and staff
  public final static func Places(level: Int32) -> array<String> {
    switch level {
      case 0: return ["Monitoring office", "4", "Head Admin Dome", "2", "Server Room", "2"];
      case 1: return ["Sky Port and Sky Deck", "22", "Shuttle cabin, dock 1", "0", "Shuttle cabin, dock 2", "0", "Shuttle cabin, dock 3", "0", "Sky Port gangway, dock 1", "0", "Sky Port gangway, dock 2", "0", "Sky Port gangway, dock 3", "0", "The Sky Studio", "0"];
      case 2: return ["Sky Garden", "28", "Bridge to the Sky Garden", "4"];
      case 3: return ["Pool deck and Sky Bar", "66", "Grand Hotel lobby", "27", "Resort lobby", "13", "Staff area", "7", "Grand Hotel Lobby, NCART station", "4", "North walkway", "4", "Resort Lobby, NCART station", "4", "Spoke walkway", "2", "Grand Hotel East, NCART station", "1", "Hotel Suites, NCART station", "1", "NCART Grand Hotel West hall", "1", "Grand Hotel Lobby", "0", "Grand Hotel West, NCART station", "0", "Grand Hotel east wing", "0"];
      case 4: return ["Galleria Casino", "450", "Galleria", "34", "Platinum Room", "14", "High Limit", "9", "Private Salon", "8", "Bridge to the Galleria", "2", "Cashier, NCART station", "2", "Starlight Lounge, NCART station", "2", "Casino East, NCART station", "1", "Casino West, NCART station", "1", "Cashier", "0", "Casino East", "0", "Casino West", "0", "Champagne Bar", "0"];
      case 5: return ["West casino", "79", "East casino", "75", "Food Hall", "74", "Cloud Nine", "57", "Nightclub", "35", "Snow Realm", "26", "Arrivals hall", "19", "Arms Market", "17", "Sky Lounge", "7", "Casino back office", "4", "North Hall", "4", "Spoke walkway", "4", "Food Hall, NCART station", "3", "Palace Core, NCART station", "2"];
      case 6: return ["Palace Cinema", "80", "Holo Opera House", "24", "Bridge to the Palace Cinema", "0", "Bridge to the Penthouses", "0", "Cinema level lift deck", "0", "East bridge", "0", "Opera bridge", "0", "West bridge", "0"];
      case 7: return ["Penthouse promenade", "66", "NCART hall", "22", "Penthouse lobby", "14", "Penthouse Lobby, NCART station", "1", "Penthouses South-East, NCART station", "1", "Penthouses West, NCART station", "1", "Grand Lift", "0", "North Lift", "0", "Penthouse 1", "0", "Penthouse 10", "0", "Penthouse 11", "0", "Penthouse 13", "0", "Penthouse 14", "0", "Penthouse 15", "0"];
      case 8: return ["Staff promenade", "23", "Staff Residences lobby", "3", "Maintenance level", "2", "Staff Residence 1", "0", "Staff Residence 2", "0", "Staff Residence 3", "0", "Staff Residence 4", "0", "Staff Residence 5", "0", "Staff Residence 6", "0", "Staff Residence 7", "0", "Staff Residence 8", "0", "Staff Residences bridge", "0"];
    }
    return ["", ""];
  }

  /// guests and staff on each level
  public final static func Guests() -> array<Int32> = [8, 22, 32, 130, 523, 415, 104, 105, 28]
}
