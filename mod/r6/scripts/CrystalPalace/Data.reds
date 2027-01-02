// Crystal Palace -- its places: the 183 areas whose names come up as you walk in, and the stops of the guide.
// Written by tools/areas.py from the station's own plan; change it there.
module CrystalPalace

public struct CPArea {
  public let name: String;
  public let part: String;
  public let kind: Int32;      // 0 a box, 1 a turned box, 2 a cylinder, 3 a stretch of a ring
  public let a: Float;
  public let b: Float;
  public let c: Float;
  public let d: Float;
  public let e: Float;
  public let z0: Float;
  public let z1: Float;
}

public struct CPStop {
  public let name: String;
  public let part: String;
  public let x: Float;
  public let y: Float;
  public let z: Float;
  public let yaw: Float;
}

/// the plan, read once as the game starts
public class CPPlan extends IScriptable {
  public let areas: array<CPArea>;
  public let stops: array<CPStop>;

  private final func A(name: String, part: String, kind: Int32, a: Float, b: Float, c: Float, d: Float, e: Float, z0: Float, z1: Float) {
    let q: CPArea;
    q.name = name;
    q.part = part;
    q.kind = kind;
    q.a = a;
    q.b = b;
    q.c = c;
    q.d = d;
    q.e = e;
    q.z0 = z0;
    q.z1 = z1;
    ArrayPush(this.areas, q);
  }

  private final func S(name: String, part: String, x: Float, y: Float, z: Float, yaw: Float) {
    let q: CPStop;
    q.name = name;
    q.part = part;
    q.x = x;
    q.y = y;
    q.z = z;
    q.yaw = yaw;
    ArrayPush(this.stops, q);
  }

  private final func Areas0() {
    this.A("Penthouses South-West, NCART", "NCART", 1, -15158.181, 10323.506, -50.0, 2.255, 2.27, 14898.18, 14921.6);
    this.A("Penthouses West, NCART", "NCART", 1, -15232.754, 10544.687, -109.0, 2.255, 2.27, 14898.18, 14921.6);
    this.A("Penthouse Lobby, NCART", "NCART", 1, -15033.525, 10734.622, 180.0, 2.255, 2.27, 14898.18, 14921.6);
    this.A("Penthouses East, NCART", "NCART", 1, -14774.764, 10573.757, 100.0, 2.255, 2.27, 14898.18, 14921.6);
    this.A("Penthouses South-East, NCART", "NCART", 1, -14860.251, 10308.58, 28.0, 2.255, 2.27, 14898.18, 14921.6);
    this.A("NCART Grand Hotel West hall's lift", "NCART", 1, -15392.046, 10331.321, 113.28, 1.7, 5.541, 15179.18, 15183.28);
    this.A("NCART Grand Hotel West hall's lift", "NCART", 1, -15399.207, 10328.24, 113.28, 2.27, 2.255, 15179.18, 15191.0);
    this.A("NCART Grand Hotel West hall", "NCART", 3, -158.97, -154.47, 410.5, 438.5, 0.0, 15191.0, 15196.5);
    this.A("Grand Hotel Lobby, NCART", "NCART", 1, -15010.75, 10926.7, 0.0, 1.7, 5.446, 15179.18, 15183.28);
    this.A("Grand Hotel Lobby, NCART", "NCART", 1, -15010.75, 10934.401, 0.0, 2.27, 2.255, 15179.18, 15195.6);
    this.A("NCART Grand Hotel East hall's lift", "NCART", 1, -14581.407, 10416.737, -101.25, 1.7, 5.541, 15179.18, 15183.28);
    this.A("NCART Grand Hotel East hall's lift", "NCART", 1, -14573.761, 10415.216, -101.25, 2.27, 2.255, 15179.18, 15191.0);
    this.A("NCART Grand Hotel East hall", "NCART", 3, -11.97, -10.53, 410.5, 438.5, 0.0, 15191.0, 15196.5);
    this.A("Pool Deck, NCART", "NCART", 1, -14677.755, 10220.14, -130.0, 1.7, 5.492, 15179.18, 15183.28);
    this.A("Pool Deck, NCART", "NCART", 1, -14671.821, 10215.161, -130.0, 2.27, 2.255, 15179.18, 15195.6);
    this.A("Resort Lobby, NCART", "NCART", 1, -15000.0, 10073.206, 180.0, 1.7, 5.541, 15179.18, 15183.28);
    this.A("Resort Lobby, NCART", "NCART", 1, -15000.0, 10065.411, 180.0, 2.27, 2.255, 15179.18, 15195.6);
    this.A("Hotel Suites, NCART", "NCART", 1, -15291.437, 10188.205, 137.0, 1.7, 5.539, 15179.18, 15183.28);
    this.A("Hotel Suites, NCART", "NCART", 1, -15296.753, 10182.505, 137.0, 2.27, 2.255, 15179.18, 15195.6);
    this.A("Palace Core, NCART", "NCART", 1, -15392.502, 10667.638, 66.0, 1.7, 5.499, 15030.68, 15034.78);
    this.A("Palace Core, NCART", "NCART", 1, -15399.586, 10670.792, 66.0, 2.27, 2.255, 15030.68, 15045.62);
    this.A("Food Hall, NCART", "NCART", 1, -15159.88, 10895.716, 22.0, 1.7, 5.541, 15030.68, 15034.78);
    this.A("Food Hall, NCART", "NCART", 1, -15162.8, 10902.944, 22.0, 2.27, 2.255, 15030.68, 15045.62);
    this.A("Arms Market, NCART", "NCART", 1, -14830.941, 10891.879, -23.0, 1.7, 5.53, 15030.68, 15034.78);
    this.A("Arms Market, NCART", "NCART", 1, -14827.899, 10899.046, -23.0, 2.27, 2.255, 15030.68, 15045.62);
    this.A("Snow Realm, NCART", "NCART", 1, -14577.916, 10563.509, -80.0, 1.7, 5.446, 15030.68, 15034.78);
    this.A("Snow Realm, NCART", "NCART", 1, -14570.332, 10564.846, -80.0, 2.27, 2.255, 15030.68, 15045.62);
    this.A("Sky Lounge, NCART", "NCART", 1, -14658.861, 10243.122, -130.0, 1.7, 5.192, 15030.68, 15034.78);
    this.A("Sky Lounge, NCART", "NCART", 1, -14653.156, 10238.335, -130.0, 2.27, 2.255, 15030.68, 15045.62);
    this.A("Arrivals Hall, NCART", "NCART", 1, -15000.0, 10073.206, -180.0, 1.7, 5.541, 15030.68, 15034.78);
    this.A("Arrivals Hall, NCART", "NCART", 1, -15000.0, 10065.411, -180.0, 2.27, 2.255, 15030.68, 15045.62);
    this.A("Nightclub, NCART", "NCART", 1, -15335.828, 10236.482, 130.0, 1.7, 5.392, 15030.68, 15034.78);
    this.A("Nightclub, NCART", "NCART", 1, -15341.686, 10231.567, 130.0, 2.27, 2.255, 15030.68, 15045.62);
    this.A("Casino West, NCART", "NCART", 1, -15131.006, 10267.453, -30.0, 2.27, 2.255, 15098.43, 15119.6);
    this.A("Champagne Bar, NCART", "NCART", 1, -15265.229, 10530.057, -97.5, 2.27, 2.255, 15098.43, 15119.6);
    this.A("Cashier, NCART", "NCART", 1, -15032.193, 10764.974, -174.0, 2.27, 2.255, 15098.43, 15119.6);
    this.A("Starlight Lounge, NCART", "NCART", 1, -14804.892, 10682.161, 132.0, 2.27, 2.255, 15098.43, 15119.6);
    this.A("Table Games, NCART", "NCART", 1, -14738.047, 10448.736, 78.0, 2.27, 2.255, 15098.43, 15119.6);
    this.A("Casino East, NCART", "NCART", 1, -14898.15, 10253.246, 24.0, 2.27, 2.255, 15098.43, 15119.6);
    this.A("Casino back office", "CASINO RING", 3, -129.0, -123.5, 428.7, 438.5, 0.0, 15040.0, 15046.52);
  }

  private final func Areas1() {
    this.A("Server Room", "HEAD ADMIN DOME", 2, -15000.0, 10500.0, 10.8, 0.0, 0.0, 15458.01, 15465.71);
    this.A("Monitoring office", "HEAD ADMIN DOME", 3, 116.0, 204.0, 11.0, 18.6, 0.0, 15450.0, 15459.0);
    this.A("Head Admin Dome", "HEAD ADMIN DOME", 2, -15000.0, 10500.0, 18.6, 0.0, 0.0, 15450.0, 15470.0);
    this.A("Shuttle cabin, dock 1", "SKY PORT", 0, -15001.5, -14969.5, 10436.1, 10448.0, 0.0, 15415.0, 15419.5);
    this.A("Sky Port gangway, dock 1", "SKY PORT", 0, -15002.0, -14993.0, 10447.803, 10467.0, 0.0, 15415.0, 15420.5);
    this.A("Sky Port gangway, dock 2", "SKY PORT", 1, -14964.359, 10523.464, 120.0, 4.5, 9.599, 15415.0, 15420.5);
    this.A("Shuttle cabin, dock 2", "SKY PORT", 1, -14957.064, 10541.532, 120.0, 16.0, 5.95, 15415.0, 15419.5);
    this.A("Sky Port gangway, dock 3", "SKY PORT", 1, -15038.141, 10519.134, 240.0, 4.5, 9.599, 15415.0, 15420.5);
    this.A("Shuttle cabin, dock 3", "SKY PORT", 1, -15057.436, 10516.418, 240.0, 16.0, 5.95, 15415.0, 15419.5);
    this.A("The Sky Studio", "SKY PORT", 1, -15001.0, 10519.4, 180.0, 5.86, 3.66, 15415.0, 15419.95);
    this.A("Sky Port and Sky Deck", "SKY PORT", 2, -15000.0, 10500.0, 33.6, 0.0, 0.0, 15415.0, 15445.0);
    this.A("Maintenance level", "MAINTENANCE", 0, -15013.0, -14982.5, 10463.5, 10496.99, 0.0, 14906.0, 14912.6);
    this.A("Grand Lift", "GRAND LIFT", 2, -14996.18, 10500.0, 5.0, 0.0, 0.0, 14902.4, 15460.0);
    this.A("West Lift", "WEST LIFT", 0, -15007.73, -15001.5, 10490.76, 10497.78, 0.0, 14912.4, 15425.98);
    this.A("Spoke walkway (casino ring)", "CASINO RING", 0, -15002.5, -14992.5, 10079.5, 10498.15, 0.0, 15053.0, 15066.0);
    this.A("Spoke walkway (resort ring)", "RESORT RING", 0, -15002.5, -14992.5, 10087.5, 10498.15, 0.0, 15190.0, 15202.0);
    this.A("Bridge to the Palace Cinema", "CINEMA LEVEL", 0, -15002.5, -14992.5, 10275.7, 10498.15, 0.0, 14916.0, 14924.0);
    this.A("Bridge to the Galleria", "GALLERIA LEVEL", 0, -15002.5, -14992.5, 10242.0, 10498.15, 0.0, 15114.0, 15122.0);
    this.A("Bridge to the Sky Garden", "SKY GARDEN LEVEL", 0, -15002.5, -14992.5, 10268.5, 10498.15, 0.0, 15248.0, 15256.0);
    this.A("Palace Cinema", "CINEMA LEVEL", 3, -105.0, -75.0, 223.5, 271.0, 0.0, 14908.5, 14952.0);
    this.A("Galleria", "GALLERIA LEVEL", 3, -105.0, -75.0, 256.0, 290.0, 0.0, 15114.0, 15137.0);
    this.A("Platinum Room", "GALLERIA LEVEL", 3, -5.9, 11.9, 281.05, 295.0, 0.0, 15114.0, 15125.5);
    this.A("High Limit", "GALLERIA LEVEL", 3, 148.6, 166.4, 281.05, 295.0, 0.0, 15114.0, 15125.5);
    this.A("Private Salon", "GALLERIA LEVEL", 3, 196.6, 211.4, 281.05, 295.0, 0.0, 15114.0, 15125.5);
    this.A("Galleria Casino", "GALLERIA LEVEL", 3, -75.0, 255.0, 263.5, 295.0, 0.0, 15114.0, 15125.5);
    this.A("Sky Garden", "SKY GARDEN LEVEL", 3, -105.0, -75.0, 230.0, 263.0, 0.0, 15248.0, 15278.0);
    this.A("Nightclub", "CASINO RING", 3, -150.0, -129.0, 410.5, 438.5, 0.0, 15040.0, 15066.0);
    this.A("West casino", "CASINO RING", 3, -129.0, -96.0, 410.5, 438.5, 0.0, 15040.0, 15066.0);
    this.A("Arrivals hall", "CASINO RING", 3, -96.0, -84.0, 410.5, 438.5, 0.0, 15040.0, 15066.0);
    this.A("East casino", "CASINO RING", 3, -84.0, -51.0, 410.5, 438.5, 0.0, 15040.0, 15066.0);
    this.A("Sky Lounge", "CASINO RING", 3, -51.0, -30.0, 410.5, 438.5, 0.0, 15040.0, 15066.0);
    this.A("Terrarium", "CASINO RING", 3, -30.0, -3.0, 410.5, 438.5, 0.0, 15040.0, 15066.0);
    this.A("Hotel suites", "RESORT RING", 3, -150.0, -117.0, 410.5, 438.5, 0.0, 15188.5, 15214.5);
    this.A("Spa", "RESORT RING", 3, -117.0, -96.0, 410.5, 438.5, 0.0, 15188.5, 15214.5);
    this.A("Resort lobby", "RESORT RING", 3, -96.0, -84.0, 410.5, 438.5, 0.0, 15188.5, 15214.5);
    this.A("Pool deck and Sky Bar", "RESORT RING", 3, -84.0, -30.0, 410.5, 438.5, 0.0, 15188.5, 15214.5);
    this.A("Staff area", "RESORT RING", 3, -30.0, -12.0, 410.5, 438.5, 0.0, 15188.5, 15214.5);
    this.A("Staff Residences bridge", "STAFF RESIDENCES", 0, -15007.5, -14997.5, 10503.35, 10536.163, 0.0, 15393.0, 15401.0);
    this.A("Staff Residences lobby", "STAFF RESIDENCES", 3, 70.0, 110.0, 41.8, 83.0, 0.0, 15393.0, 15408.6);
    this.A("Staff Residence 1 (Gold Empire)", "STAFF RESIDENCES", 3, 110.0, 150.0, 41.8, 83.0, 0.0, 15393.0, 15408.6);
  }

  private final func Areas2() {
    this.A("Staff Residence 2 (Jade Garden)", "STAFF RESIDENCES", 3, 150.0, 190.0, 41.8, 83.0, 0.0, 15393.0, 15408.6);
    this.A("Staff Residence 3 (Midnight Violet)", "STAFF RESIDENCES", 3, -170.0, -130.0, 41.8, 83.0, 0.0, 15393.0, 15408.6);
    this.A("Staff Residence 4 (Arasaka Noir)", "STAFF RESIDENCES", 3, -130.0, -90.0, 41.8, 83.0, 0.0, 15393.0, 15408.6);
    this.A("Staff Residence 5 (Konpeki White)", "STAFF RESIDENCES", 3, -90.0, -50.0, 41.8, 83.0, 0.0, 15393.0, 15408.6);
    this.A("Staff Residence 6 (Gold Empire)", "STAFF RESIDENCES", 3, -50.0, -10.0, 41.8, 83.0, 0.0, 15393.0, 15408.6);
    this.A("Staff Residence 7 (Jade Garden)", "STAFF RESIDENCES", 3, -10.0, 30.0, 41.8, 83.0, 0.0, 15393.0, 15408.6);
    this.A("Staff Residence 8 (Midnight Violet)", "STAFF RESIDENCES", 3, 30.0, 70.0, 41.8, 83.0, 0.0, 15393.0, 15408.6);
    this.A("Staff promenade", "STAFF RESIDENCES", 3, -180.0, 180.0, 35.5, 41.8, 0.0, 15393.0, 15402.0);
    this.A("North Lift", "NORTH LIFT", 2, -15003.82, 10500.5, 4.5, 0.0, 0.0, 14944.0, 15460.0);
    this.A("Opera bridge", "HOLO OPERA HOUSE", 0, -15010.135, -14997.535, 10503.81, 10561.1, 0.0, 14948.0, 14957.0);
    this.A("Holo Opera House", "HOLO OPERA HOUSE", 0, -15049.835, -14957.835, 10561.1, 10691.0, 0.0, 14943.0, 15014.0);
    this.A("North walkway (casino ring)", "CASINO RING", 0, -15007.5, -14997.5, 10502.55, 10910.4, 0.0, 15053.0, 15066.0);
    this.A("North walkway (resort ring)", "RESORT RING", 0, -15007.5, -14990.5, 10502.55, 10910.4, 0.0, 15190.0, 15202.0);
    this.A("Arms Market", "CASINO RING", 3, 51.0, 84.0, 410.5, 438.5, 0.0, 15040.0, 15066.0);
    this.A("North Hall", "CASINO RING", 3, 84.0, 96.0, 410.5, 438.5, 0.0, 15040.0, 15066.0);
    this.A("Food Hall", "CASINO RING", 3, 96.0, 129.0, 410.5, 438.5, 0.0, 15040.0, 15066.0);
    this.A("Grand Hotel lobby", "GRAND HOTEL / RESORT RING", 3, 84.0, 96.0, 410.5, 438.5, 0.0, 15188.5, 15214.5);
    this.A("Grand Hotel east wing", "GRAND HOTEL / RESORT RING", 3, -10.5, 84.0, 410.5, 438.5, 0.0, 15188.5, 15197.2);
    this.A("Grand Hotel west wing", "GRAND HOTEL / RESORT RING", 3, 96.0, 201.0, 410.5, 438.5, 0.0, 15188.5, 15197.2);
    this.A("Snow Realm", "CASINO RING", 3, -3.0, 51.0, 410.5, 438.5, 0.0, 15040.0, 15066.0);
    this.A("Medbay", "MEDBAY", 3, 129.0, 141.0, 410.5, 438.5, 0.0, 15040.02, 15049.02);
    this.A("The Palace Core", "PALACE CORE", 3, 141.0, 171.0, 410.5, 438.5, 0.0, 15040.02, 15063.92);
    this.A("Crew quarters", "PALACE CORE", 3, 171.0, 186.0, 410.5, 438.5, 0.0, 15040.02, 15047.22);
    this.A("Cloud Nine", "CASINO RING", 3, 186.0, 210.0, 410.5, 438.5, 0.0, 15040.02, 15050.02);
    this.A("Casino East, NCART station", "NCART", 1, -14888.204, 10248.903, 24.0, 36.5, 11.6, 15095.125, 15105.13);
    this.A("Table Games, NCART station", "NCART", 1, -14731.146, 10442.853, 78.0, 36.5, 11.6, 15095.125, 15105.13);
    this.A("Starlight Lounge, NCART station", "NCART", 1, -14795.739, 10683.917, 132.0, 36.5, 11.6, 15095.125, 15105.13);
    this.A("Cashier, NCART station", "NCART", 1, -15028.731, 10773.355, -174.0, 36.5, 11.6, 15095.125, 15105.13);
    this.A("Champagne Bar, NCART station", "NCART", 1, -15272.509, 10535.876, -97.5, 36.5, 11.6, 15095.125, 15105.13);
    this.A("Casino West, NCART station", "NCART", 1, -15137.43, 10261.964, -30.0, 36.5, 11.6, 15095.125, 15105.13);
    this.A("Nightclub, NCART station", "NCART", 1, -15317.183, 10233.852, 130.0, 36.5, 11.6, 15027.375, 15037.38);
    this.A("Arrivals Hall, NCART station", "NCART", 1, -15000.0, 10085.947, -180.0, 36.5, 11.6, 15027.375, 15037.38);
    this.A("Sky Lounge, NCART station", "NCART", 1, -14682.817, 10233.852, -130.0, 36.5, 11.6, 15027.375, 15037.38);
    this.A("Snow Realm, NCART station", "NCART", 1, -14592.237, 10571.9, -80.0, 36.5, 11.6, 15027.375, 15037.38);
    this.A("Arms Market, NCART station", "NCART", 1, -14838.217, 10881.138, -23.0, 36.5, 11.6, 15027.375, 15037.38);
    this.A("Food Hall, NCART station", "NCART", 1, -15155.107, 10883.903, 22.0, 36.5, 11.6, 15027.375, 15037.38);
    this.A("Palace Core, NCART station", "NCART", 1, -15378.256, 10668.411, 66.0, 36.5, 11.6, 15027.375, 15037.38);
    this.A("Hotel Suites, NCART station", "NCART", 1, -15282.383, 10197.181, 137.0, 36.5, 11.6, 15175.875, 15185.88);
    this.A("Resort Lobby, NCART station", "NCART", 1, -15000.0, 10085.947, 180.0, 36.5, 11.6, 15175.875, 15185.88);
    this.A("Pool Deck, NCART station", "NCART", 1, -14682.817, 10233.852, -130.0, 36.5, 11.6, 15175.875, 15185.88);
  }

  private final func Areas3() {
    this.A("Grand Hotel East, NCART station", "NCART", 1, -14593.903, 10419.222, -101.25, 36.5, 11.6, 15175.875, 15185.88);
    this.A("Grand Hotel Lobby, NCART station", "NCART", 1, -15000.0, 10914.053, 0.0, 36.5, 11.6, 15175.875, 15185.88);
    this.A("Grand Hotel West, NCART station", "NCART", 1, -15380.343, 10336.356, 113.28, 36.5, 11.6, 15175.875, 15185.88);
    this.A("Penthouses South-East, NCART station", "NCART", 1, -14887.64, 10288.682, 28.0, 36.5, 11.6, 14894.875, 14904.88);
    this.A("Penthouses East, NCART station", "NCART", 1, -14764.304, 10541.56, 100.0, 36.5, 11.6, 14894.875, 14904.88);
    this.A("Penthouse Lobby, NCART station", "NCART", 1, -15000.0, 10739.332, 180.0, 36.5, 11.6, 14894.875, 14904.88);
    this.A("Penthouses West, NCART station", "NCART", 1, -15226.293, 10577.919, -109.0, 36.5, 11.6, 14894.875, 14904.88);
    this.A("Penthouses South-West, NCART station", "NCART", 1, -15183.339, 10346.16, -50.0, 36.5, 11.6, 14894.875, 14904.88);
    this.A("NCART car", "NCART", 1, -15189.151, 10689.151, -135.0, 15.5, 4.0, 15096.43, 15103.93);
    this.A("Casino ring", "CASINO RING", 3, -180.0, 180.0, 410.5, 438.5, 0.0, 15040.0, 15066.0);
    this.A("Resort ring", "RESORT RING", 3, -180.0, 180.0, 410.5, 438.5, 0.0, 15188.5, 15214.5);
    this.A("Cinema level lift deck", "CINEMA LEVEL", 0, -15012.5, -15002.5, 10490.22, 10490.76, 0.0, 14916.0, 14924.0);
    this.A("Cinema level lift deck", "CINEMA LEVEL", 0, -15012.5, -15007.73, 10490.76, 10496.2, 0.0, 14916.0, 14924.0);
    this.A("Cinema level lift deck", "CINEMA LEVEL", 0, -14992.5, -14986.5, 10490.22, 10496.2, 0.0, 14916.0, 14924.0);
    this.A("Cinema level lift deck", "CINEMA LEVEL", 0, -15012.5, -14986.5, 10502.75, 10510.5, 0.0, 14916.0, 14924.0);
    this.A("Cinema level lift deck", "CINEMA LEVEL", 0, -15012.5, -15007.73, 10496.2, 10497.78, 0.0, 14916.0, 14924.0);
    this.A("Cinema level lift deck", "CINEMA LEVEL", 0, -15012.5, -15007.0, 10497.78, 10502.75, 0.0, 14916.0, 14924.0);
    this.A("Cinema level lift deck", "CINEMA LEVEL", 0, -14993.0, -14986.5, 10496.2, 10502.75, 0.0, 14916.0, 14924.0);
    this.A("Bridge to the Penthouses", "CINEMA LEVEL", 0, -15002.5, -14992.5, 10510.5, 10724.236, 0.0, 14916.0, 14924.0);
    this.A("East bridge (cinema level)", "CINEMA LEVEL", 0, -14986.5, -14775.786, 10495.0, 10505.0, 0.0, 14916.0, 14924.0);
    this.A("West bridge (cinema level)", "CINEMA LEVEL", 0, -15224.214, -15012.5, 10495.0, 10505.0, 0.0, 14916.0, 14924.0);
    this.A("Penthouse lobby", "PENTHOUSES", 3, 86.0, 94.0, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 1 (Arasaka Noir)", "PENTHOUSES", 3, -75.0, -66.95, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 2 (Konpeki White)", "PENTHOUSES", 3, -66.95, -58.9, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("NCART hall (Penthouses South-East)", "NCART", 3, -58.9, -50.85, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 4 (Jade Garden)", "PENTHOUSES", 3, -50.85, -42.8, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 5 (Midnight Violet)", "PENTHOUSES", 3, -42.8, -34.75, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 6 (Arasaka Noir)", "PENTHOUSES", 3, -34.75, -26.7, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 7 (Konpeki White)", "PENTHOUSES", 3, -26.7, -18.65, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 8 (Gold Empire)", "PENTHOUSES", 3, -18.65, -10.6, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 9 (Jade Garden)", "PENTHOUSES", 3, -10.6, -2.55, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 10 (Midnight Violet)", "PENTHOUSES", 3, -2.55, 5.5, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 11 (Arasaka Noir)", "PENTHOUSES", 3, 5.5, 13.55, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("NCART hall (Penthouses East)", "NCART", 3, 13.55, 21.6, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 13 (Gold Empire)", "PENTHOUSES", 3, 21.6, 29.65, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 14 (Jade Garden)", "PENTHOUSES", 3, 29.65, 37.7, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 15 (Midnight Violet)", "PENTHOUSES", 3, 37.7, 45.75, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 16 (Arasaka Noir)", "PENTHOUSES", 3, 45.75, 53.8, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 17 (Konpeki White)", "PENTHOUSES", 3, 53.8, 61.85, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 18 (Gold Empire)", "PENTHOUSES", 3, 61.85, 69.9, 229.8, 271.0, 0.0, 14916.0, 14931.6);
  }

  private final func Areas4() {
    this.A("Penthouse 19 (Jade Garden)", "PENTHOUSES", 3, 69.9, 77.95, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 20 (Midnight Violet)", "PENTHOUSES", 3, 77.95, 86.0, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("NCART hall (Penthouse Lobby)", "NCART", 3, 94.0, 102.05, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 22 (Konpeki White)", "PENTHOUSES", 3, 102.05, 110.1, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 23 (Gold Empire)", "PENTHOUSES", 3, 110.1, 118.15, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 24 (Jade Garden)", "PENTHOUSES", 3, 118.15, 126.2, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 25 (Midnight Violet)", "PENTHOUSES", 3, 126.2, 134.25, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 26 (Arasaka Noir)", "PENTHOUSES", 3, 134.25, 142.3, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 27 (Konpeki White)", "PENTHOUSES", 3, 142.3, 150.35, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 28 (Gold Empire)", "PENTHOUSES", 3, 150.35, 158.4, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 29 (Jade Garden)", "PENTHOUSES", 3, 158.4, 166.45, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("NCART hall (Penthouses West)", "NCART", 3, 166.45, 174.5, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 31 (Arasaka Noir)", "PENTHOUSES", 3, 174.5, 182.55, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 32 (Konpeki White)", "PENTHOUSES", 3, 182.55, 190.6, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 33 (Gold Empire)", "PENTHOUSES", 3, 190.6, 198.65, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 34 (Jade Garden)", "PENTHOUSES", 3, 198.65, 206.7, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 35 (Midnight Violet)", "PENTHOUSES", 3, 206.7, 214.75, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 36 (Arasaka Noir)", "PENTHOUSES", 3, 214.75, 222.8, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("NCART hall (Penthouses South-West)", "NCART", 3, 222.8, 230.85, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 38 (Gold Empire)", "PENTHOUSES", 3, 230.85, 238.9, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 39 (Jade Garden)", "PENTHOUSES", 3, 238.9, 246.95, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse 40 (Midnight Violet)", "PENTHOUSES", 3, 246.95, 255.0, 229.8, 271.0, 0.0, 14916.0, 14931.6);
    this.A("Penthouse promenade", "PENTHOUSES", 3, -75.0, 255.0, 223.5, 229.8, 0.0, 14916.0, 14925.0);
  }

  public final func Fill() {
    ArrayClear(this.areas);
    ArrayClear(this.stops);
    this.Areas0();
    this.Areas1();
    this.Areas2();
    this.Areas3();
    this.Areas4();
    this.S("Sky Port", "SKY PORT / DOCK 1", -14997.5, 10484.0, 15416.05, -180.0);
    this.S("Arrivals hall", "CASINO RING", -15018.5, 10076.4, 15042.42, 0.0);
    this.S("Galleria Casino", "GALLERIA LEVEL", -14922.44, 10233.038, 15116.05, -73.8);
    this.S("Grand Hotel lobby", "GRAND HOTEL / RESORT RING", -15004.44, 10923.977, 15192.05, 0.6);
    this.S("Food Hall", "CASINO RING", -15162.258, 10891.725, 15042.07, 22.5);
    this.S("Arms Market", "CASINO RING", -14858.466, 10899.68, 15042.07, -19.5);
    this.S("Snow Realm", "CASINO RING", -14575.709, 10486.666, 15042.07, -1.8);
    this.S("Cloud Nine", "CASINO RING", -15361.554, 10296.275, 15042.07, 29.4);
    this.S("Holo Opera House", "UNDER THE CINEMA LEVEL", -15003.835, 10571.0, 14950.05, 0.0);
    this.S("Staff Residences", "SKY PORT", -15000.0, 10548.0, 15395.05, 0.0);
    this.S("Head Admin Dome", "THE TOP", -14995.493, 10491.524, 15451.05, -152.0);
    this.S("Server Room", "THE TOP", -14990.841, 10502.115, 15459.06, 103.0);
    this.S("West casino", "CASINO RING", -15046.56, 10078.055, 15042.1, 84.0);
    this.S("East casino", "CASINO RING", -14953.44, 10078.055, 15042.1, -84.0);
    this.S("Nightclub", "CASINO RING", -15268.857, 10171.487, 15042.1, 51.0);
    this.S("Sky Lounge", "CASINO RING", -14731.143, 10171.487, 15042.1, -51.0);
    this.S("Terrarium", "CASINO RING", -14631.272, 10289.655, 15042.1, -30.0);
    this.S("North Hall", "CASINO RING", -15002.518, 10914.148, 15055.08, 0.469);
    this.S("Resort lobby", "RESORT RING", -14997.482, 10085.852, 15192.08, -179.531);
    this.S("Pool deck and Sky Bar", "RESORT RING", -14633.472, 10285.845, 15192.08, 150.0);
    this.S("Spa", "RESORT RING", -15046.56, 10078.055, 15192.08, 84.0);
    this.S("Hotel suites", "RESORT RING", -15198.084, 10116.084, 15192.08, 63.0);
    this.S("Palace Cinema", "CINEMA LEVEL", -14997.477, 10273.861, 14918.08, -179.412);
    this.S("Sky Garden", "SKY GARDEN LEVEL", -14997.479, 10266.858, 15250.08, -179.446);
    this.S("Galleria", "GALLERIA LEVEL", -14997.482, 10240.352, 15116.08, -179.531);
    this.S("Platinum Room", "GALLERIA CASINO", -14717.599, 10514.8, 15116.08, -87.0);
    this.S("Penthouse 5 (Midnight Violet)", "PENTHOUSES", -14818.963, 10354.572, 14918.08, -128.775);
    this.S("Penthouse 2 (Konpeki White)", "PENTHOUSES", -14894.306, 10293.233, 14918.08, -152.925);
    this.S("Staff Residence 1 (Gold Empire)", "STAFF RESIDENCES", -15028.407, 10533.854, 15395.08, 40.0);
  }

  public final static func Get() -> ref<CPPlan> {
    return CPSystem.Get().Plan();
  }
}

public abstract class CPAreas {
  public final static func Seen() -> array<Float> {
    let out: array<Float>;
    ArrayResize(out, ArraySize(CPPlan.Get().areas));
    return out;
  }

  public final static func Name(i: Int32) -> String = CPPlan.Get().areas[i].name
  public final static func Part(i: Int32) -> String = CPPlan.Get().areas[i].part
  public final static func Guide(i: Int32) -> CPStop = CPPlan.Get().stops[i]
  public final static func GuideCount() -> Int32 = ArraySize(CPPlan.Get().stops)

  /// the area at a place (the first that matches), or -1
  public final static func At(p: Vector4) -> Int32 {
    let plan = CPPlan.Get();
    let dx = p.X + 15000.0;
    let dy = p.Y - 10500.0;
    let r = SqrtF(dx * dx + dy * dy);
    let th = CPGeo.Atan2(dy, dx);
    let i = 0;
    let n = ArraySize(plan.areas);
    while i < n {
      let q = plan.areas[i];
      if p.Z >= q.z0 && p.Z <= q.z1 {
        if CPAreas.Inside(q, p.X, p.Y, r, th) {
          return i;
        }
      }
      i += 1;
    }
    return -1;
  }

  private final static func Inside(q: CPArea, x: Float, y: Float, r: Float, angle: Float) -> Bool {
    if q.kind == 0 {
      return x >= q.a && x <= q.b && y >= q.c && y <= q.d;
    }
    if q.kind == 1 {
      let c = CosF(CPGeo.Rad(q.c));
      let s = SinF(CPGeo.Rad(q.c));
      let dx = x - q.a;
      let dy = y - q.b;
      return AbsF(dx * c + dy * s) <= q.d && AbsF(-dx * s + dy * c) <= q.e;
    }
    if q.kind == 2 {
      return (x - q.a) * (x - q.a) + (y - q.b) * (y - q.b) <= q.c * q.c;
    }
    if r < q.c || r > q.d {
      return false;
    }
    let th = angle;
    if th < q.a { th += 360.0; }
    return th >= q.a && th <= q.b;
  }
}
