// Crystal Palace -- how the palace sounds: every place has the murmur that belongs to it (a lobby, a club, a kitchen, a brook, a server
// room, the hum of a station), all of them beds of the game's own. One plays at a time, on V; it changes as you walk.
module CrystalPalace

public class CPAir extends IScriptable {
  public let sys: wref<CPSystem>;
  private let m_on: CName;            // what plays now
  private let m_want: CName;          // what the place you are in wants, and since when
  private let m_since: Float;

  /// what a place sounds like
  public final static func Of(name: String, part: String) -> CName {
    switch name {
      case "Nightclub": return n"amb_int_crowd_sys_club_default_01_stereo_dense";
      case "Cloud Nine":
      case "Sky Lounge": return n"amb_int_crowd_sys_club_default_01_stereo";
      case "East casino":
      case "West casino":
      case "Galleria Casino":
      case "Galleria":
      case "High Limit":
      case "Platinum Room":
      case "Private Salon": return n"amb_int_crowd_sys_social_event_default_01_stereo";
      case "Food Hall": return n"amb_int_crowd_sys_restaurant_default_01_stereo";
      case "Arms Market": return n"amb_int_crowd_sys_shop_medium_01_stereo";
      case "Sky Port and Sky Deck":
      case "Arrivals hall": return n"amb_int_crowd_sys_airport_dist_01_quad";
      case "Grand Hotel lobby":
      case "Resort lobby":
      case "Penthouse lobby":
      case "Palace Cinema":
      case "Holo Opera House": return n"amb_int_crowd_sys_lobby_big_01_stereo";
      case "Terrarium": return n"amb_bl_g_water_stream_01";
      case "Pool deck and Sky Bar":
      case "Spa": return n"amb_bl_g_water_pond";
      case "Snow Realm": return n"amb_bl_ext_wind_quiet";
      case "Server Room": return n"amb_int_server_room_01";
      case "Monitoring office": return n"amb_q201_space_station_roomtone_operation_room_01";
      case "Medbay": return n"amb_q307_hospital_roomtone";
      case "The Palace Core": return n"amb_bl_int_power_plant_core";
      case "Maintenance level": return n"amb_bl_int_power_plant";
      case "Shuttle cabin, dock 1":
      case "Shuttle cabin, dock 2":
      case "Shuttle cabin, dock 3": return n"amb_q203_space_shuttle";
    }
    if Equals(part, "PENTHOUSES") || Equals(part, "STAFF RESIDENCES") || Equals(part, "RESORT RING / GRAND HOTEL") {
      return n"amb_q201_space_station_roomtone_room_01";
    }
    return n"amb_q201_space_station_roomtone_corridor_01";
  }

  /// four times a second: the area you are in; -1 none (Night City, a journey)
  public final func Tick(area: Int32, now: Float) {
    let want = area >= 0 && CPConfig.Ambience() ? CPAir.Of(CPAreas.Name(area), CPAreas.Part(area)) : n"";
    if NotEquals(want, this.m_want) {
      this.m_want = want;
      this.m_since = now;
    }
    // (a doorway crossed and back does not change it)
    if Equals(this.m_want, this.m_on) || (IsNameValid(this.m_want) && now - this.m_since < 0.8) {
      return;
    }
    this.Stop();
    if IsNameValid(this.m_want) {
      this.m_on = this.m_want;
      GameObject.PlaySoundEvent(this.sys.Player(), this.m_on);
      CPLog("sound", NameToString(this.m_on));
    }
  }

  public final func Stop() {
    if IsNameValid(this.m_on) {
      GameObject.StopSoundEvent(this.sys.Player(), this.m_on);
      this.m_on = n"";
    }
  }
}
