// Crystal Palace -- the palace's security cameras, its clothing stores and wardrobes, its DJ booth: where each is. Written by
// tools/extras.py from the multiplayer palace's own layout; change it there.
module CrystalPalace

public struct CPLens {
  public let id: String;
  public let name: String;
  public let at: Vector4;
  public let yaw: Float;
  public let pitch: Float;
  public let fov: Float;
  public let stand: Vector4;     // where V's body waits meanwhile, out of the picture
  public let facing: Float;
}

public struct CPCloset {
  public let kind: Int32;        // 0 a store, 1 a changing room, 2 the staff's lockers, 3 a penthouse's wardrobe
  public let name: String;
  public let at: Vector4;
}

public class CPExtras extends IScriptable {
  public let lenses: array<CPLens>;
  public let closets: array<CPCloset>;

  private final func C(id: String, name: String, x: Float, y: Float, z: Float, yaw: Float, pitch: Float, fov: Float, bx: Float, by: Float, bz: Float, facing: Float) {
    let c: CPLens;
    c.id = id;
    c.name = name;
    c.at = CPGeo.V(x, y, z, 1.0);
    c.yaw = yaw;
    c.pitch = pitch;
    c.fov = fov;
    c.stand = CPGeo.V(bx, by, bz, 1.0);
    c.facing = facing;
    ArrayPush(this.lenses, c);
  }

  private final func W(kind: Int32, name: String, x: Float, y: Float, z: Float) {
    let c: CPCloset;
    c.kind = kind;
    c.name = name;
    c.at = CPGeo.V(x, y, z, 1.0);
    ArrayPush(this.closets, c);
  }

  public final func Fill() {
    this.C("CAM01", "Sky Port - dock 1 checkpoint", -14993.9, 10472.58, 15419.82, -180.0, -20.0, 70.0, -14991.733, 10472.962, 15415.995, -180.0);
    this.C("CAM02", "Sky Port - dock 2 checkpoint", -14979.304, 10518.993, 15419.82, -60.0, -20.0, 70.0, -14980.254, 10520.638, 15415.995, -60.0);
    this.C("CAM03", "Sky Port - dock 3 checkpoint", -15026.796, 10508.427, 15419.82, 60.0, -20.0, 70.0, -15027.548, 10506.36, 15415.995, 60.0);
    this.C("CAM04", "Sky Deck lobby", -14973.36, 10482.7, 15419.55, 57.0, -12.0, 72.0, -14972.96, 10482.7, 15415.995, 57.0);
    this.C("CAM05", "Galleria", -14984.455, 10244.451, 15120.8, 135.0, -17.0, 72.0, -14984.785, 10242.58, 15115.995, 135.0);
    this.C("CAM06", "Palace Cinema", -14982.082, 10276.003, 14925.0, 172.0, -14.0, 72.0, -14981.682, 10276.003, 14917.995, 172.0);
    this.C("CAM07", "Sky Garden", -14988.195, 10268.817, 15254.8, 162.0, -17.0, 72.0, -14987.795, 10268.817, 15249.995, 162.0);
    this.C("CAM08", "West Casino", -15266.481, 10169.869, 15047.6, -129.0, -17.0, 70.0, -15261.581, 10169.869, 15042.015, -129.0);
    this.C("CAM09", "East Casino", -14733.833, 10169.634, 15047.6, 129.0, -17.0, 70.0, -14738.363, 10170.433, 15042.015, 129.0);
    this.C("CAM10", "Sky Lounge", -14732.67, 10170.601, 15047.6, -48.0, -17.0, 70.0, -14731.767, 10175.722, 15042.015, -48.0);
    this.C("CAM11", "Terrarium", -14632.088, 10288.114, 15047.8, -27.0, -17.0, 70.0, -14626.967, 10289.017, 15042.015, -27.0);
    this.C("CAM12", "Snow Realm", -14733.064, 10827.959, 15048.2, -128.0, -17.0, 70.0, -14734.914, 10824.755, 15042.015, -128.0);
    this.C("CAM13", "Arms Market", -14733.435, 10829.906, 15047.0, 50.0, -16.0, 70.0, -14738.556, 10829.003, 15042.015, 50.0);
    this.C("CAM14", "Food Hall", -15266.363, 10830.099, 15047.0, -50.0, -16.0, 70.0, -15266.669, 10830.356, 15042.015, -50.0);
    this.C("CAM15", "Grand Hotel lobby", -14955.645, 10928.917, 15198.35, 95.0, -15.0, 72.0, -14955.576, 10929.311, 15191.995, 95.0);
    this.C("CAM16", "Pool deck and Sky Bar", -14633.258, 10287.042, 15198.2, 152.0, -17.0, 70.0, -14637.858, 10287.042, 15191.995, 152.0);
    this.C("CAM17", "Maintenance lobby", -15003.595, 10488.914, 14912.23, -44.444, -24.0, 72.0, -15003.901, 10489.171, 14907.995, -44.444);
    this.C("CAM18", "Maintenance corridor", -14997.5, 10465.1, 14912.23, 0.0, -14.0, 72.0, -14997.894, 10465.031, 14907.995, 0.0);
    this.C("CAM19", "Maintenance security office", -15000.91, 10476.91, 14912.23, 45.0, -26.0, 72.0, -15000.51, 10476.91, 14907.995, 45.0);
    this.W(0, "Atelier Crystal", -15044.185, 10217.918, 15116.05);
    this.W(0, "Maison Orbitale", -14974.178, 10925.832, 15192.05);
    this.W(1, "Resort & Spa changing room", -15067.207, 10073.26, 15192.0);
    this.W(2, "Staff lockers", -14605.449, 10317.772, 15192.0);
    this.W(3, "PH01 wardrobe", -14922.168, 10244.855, 14924.3);
    this.W(3, "PH02 wardrobe", -14887.205, 10258.268, 14924.3);
    this.W(3, "PH04 wardrobe", -14824.593, 10299.029, 14924.3);
    this.W(3, "PH05 wardrobe", -14798.178, 10325.573, 14924.3);
    this.W(3, "PH06 wardrobe", -14775.74, 10355.554, 14924.3);
    this.W(3, "PH07 wardrobe", -14757.722, 10388.382, 14924.3);
    this.W(3, "PH08 wardrobe", -14744.479, 10423.41, 14924.3);
    this.W(3, "PH09 wardrobe", -14736.271, 10459.947, 14924.3);
    this.W(3, "PH10 wardrobe", -14733.261, 10497.274, 14924.3);
    this.W(3, "PH11 wardrobe", -14735.508, 10534.654, 14924.3);
    this.W(3, "PH13 wardrobe", -14755.491, 10606.642, 14924.3);
    this.W(3, "PH14 wardrobe", -14772.835, 10639.832, 14924.3);
    this.W(3, "PH15 wardrobe", -14794.655, 10670.265, 14924.3);
    this.W(3, "PH16 wardrobe", -14820.522, 10697.344, 14924.3);
    this.W(3, "PH17 wardrobe", -14849.926, 10720.533, 14924.3);
    this.W(3, "PH18 wardrobe", -14882.287, 10739.376, 14924.3);
    this.W(3, "PH19 wardrobe", -14916.969, 10753.501, 14924.3);
    this.W(3, "PH20 wardrobe", -14953.286, 10762.631, 14924.3);
    this.W(3, "PH22 wardrobe", -15064.598, 10758.813, 14924.3);
    this.W(3, "PH23 wardrobe", -15100.205, 10747.216, 14924.3);
    this.W(3, "PH24 wardrobe", -15133.837, 10730.748, 14924.3);
    this.W(3, "PH25 wardrobe", -15164.832, 10709.732, 14924.3);
    this.W(3, "PH26 wardrobe", -15192.578, 10684.583, 14924.3);
    this.W(3, "PH27 wardrobe", -15216.529, 10655.796, 14924.3);
    this.W(3, "PH28 wardrobe", -15236.212, 10623.938, 14924.3);
    this.W(3, "PH29 wardrobe", -15251.241, 10589.639, 14924.3);
    this.W(3, "PH31 wardrobe", -15266.245, 10516.45, 14924.3);
    this.W(3, "PH32 wardrobe", -15265.925, 10479.004, 14924.3);
    this.W(3, "PH33 wardrobe", -15260.365, 10441.971, 14924.3);
    this.W(3, "PH34 wardrobe", -15249.673, 10406.083, 14924.3);
    this.W(3, "PH35 wardrobe", -15234.061, 10372.044, 14924.3);
    this.W(3, "PH36 wardrobe", -15213.836, 10340.528, 14924.3);
    this.W(3, "PH38 wardrobe", -15161.225, 10287.483, 14924.3);
    this.W(3, "PH39 wardrobe", -15129.876, 10267.0, 14924.3);
    this.W(3, "PH40 wardrobe", -15095.968, 10251.108, 14924.3);
    this.W(3, "SR1 wardrobe", -15040.8, 10567.367, 15401.3);
    this.W(3, "SR2 wardrobe", -15074.557, 10525.381, 15401.3);
    this.W(3, "SR3 wardrobe", -15073.429, 10471.518, 15401.3);
    this.W(3, "SR4 wardrobe", -15037.942, 10430.983, 15401.3);
    this.W(3, "SR5 wardrobe", -14984.702, 10422.741, 15401.3);
    this.W(3, "SR6 wardrobe", -14938.62, 10450.65, 15401.3);
    this.W(3, "SR7 wardrobe", -14921.258, 10501.65, 15401.3);
    this.W(3, "SR8 wardrobe", -14940.741, 10551.878, 15401.3);
  }

  /// before the monitoring office's wall of screens, before the maintenance security office's screen
  public final static func Wall(i: Int32) -> Vector4 = i == 0 ? CPGeo.V(-15013.516, 10504.919, 15452.0, 1.0) : CPGeo.V(-15010.34, 10482.0, 14908.0, 1.0)
  /// behind the Sky Port's DJ booth
  public final static func Booth() -> Vector4 = CPGeo.V(-15001.0, 10520.2, 15416.07, 1.0)
}
