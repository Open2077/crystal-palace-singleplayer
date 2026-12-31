// Crystal Palace -- the Sky Studio's parts, each in the studio's own frame (its floor's middle, x along the DJ's counter, y towards the
// door). Written by tools/studio.py from the multiplayer palace's own layout; change it there.
module CrystalPalace

public abstract class CPStudioData {
  public final static func Place() -> Vector4 = CPGeo.V(-15001.0, 10519.4, 15416.02, 1.0)
  public final static func Yaw() -> Float = 180.0
  public final static func Drop() -> Float = 3.964
  public final static func Wide() -> Float = 12.0
  public final static func Deep() -> Float = 7.6
  /// the white pillar beside its door; the control post inside
  public final static func Pillar() -> Vector4 = CPGeo.V(-15005.35, 10514.15, 15416.0, 1.0)
  public final static func Post() -> Vector4 = CPGeo.V(-14998.95, 10520.35, 15416.02, 1.0)
  public final static func Out() -> Vector4 = CPGeo.V(-15003.7, 10514.0, 15416.05, 1.0)
  /// the door's leaf: x, y, how far it slides, how near it opens; its glass: wide, thick, high, up
  public final static func Leaf() -> array<Float> = [2.7, 3.665, 1.46, 2.4, 1.38, 0.022, 2.33, 0.06]
  /// the visualizer: its line's y, its slot's height, a bar's length, how far it stands out at least and at most
  public final static func Bar() -> array<Float> = [-3.361, 1.04, 0.52, 0.035, 0.48]

  /// Cloud Nine's clouds under its ceiling: x, y, z, turn, size, which of the five
  public final static func Clouds() -> array<Float> = [
    -4.662, 2.462, 3.72, 0.0, 1.6, 0.0, -3.7, 1.2, 3.72, 47.0, 1.3, 1.0,
    -4.6, -0.6, 3.72, 94.0, 1.1, 2.0, -2.6, 2.9, 3.72, 141.0, 1.0, 4.0,
    -2.2, 0.0, 3.72, 188.0, 1.7, 0.0, -1.0, 2.2, 3.72, 235.0, 1.4, 1.0,
    -0.8, -1.4, 3.72, 282.0, 1.2, 2.0, 0.6, 0.8, 3.72, 329.0, 1.8, 0.0,
    0.4, 3.0, 3.72, 16.0, 1.0, 3.0, 1.8, 2.1, 3.72, 63.0, 1.3, 1.0,
    2.2, -0.7, 3.72, 110.0, 1.5, 0.0, 3.3, 1.0, 3.72, 157.0, 1.2, 2.0,
    3.0, 3.0, 3.72, 204.0, 1.1, 4.0, 4.4, 2.4, 3.72, 251.0, 1.6, 0.0,
    4.8, -0.4, 3.72, 298.0, 1.2, 1.0, -3.4, -1.9, 3.72, 345.0, 1.0, 3.0,
    -4.29, -2.27, 3.72, 32.0, 0.91, 0.0, -3.52, -1.7, 3.72, 79.0, 1.21, 3.0,
    -1.48, -1.64, 3.72, 126.0, 1.56, 1.0, -0.38, -2.2, 3.72, 173.0, 1.6, 4.0,
    1.82, -2.0, 3.72, 220.0, 1.46, 2.0, 3.16, -2.199, 3.72, 267.0, 1.31, 0.0,
    4.96, -1.77, 3.72, 314.0, 0.91, 3.0, -4.29, -0.97, 3.72, 1.0, 1.01, 1.0,
    -3.52, -0.4, 3.72, 48.0, 1.31, 4.0, -1.48, -0.34, 3.72, 95.0, 1.36, 2.0,
    -0.38, -0.9, 3.72, 142.0, 1.7, 0.0, 1.82, -0.7, 3.72, 189.0, 1.56, 3.0,
    3.16, -1.08, 3.72, 236.0, 1.11, 1.0, 4.96, -0.47, 3.72, 283.0, 1.01, 4.0,
    -4.29, 0.33, 3.72, 330.0, 1.11, 2.0, -3.52, 0.9, 3.72, 17.0, 1.11, 0.0,
    -1.48, 0.96, 3.72, 64.0, 1.46, 3.0, -0.38, 0.4, 3.72, 111.0, 1.8, 1.0,
    1.82, 0.6, 3.72, 158.0, 1.36, 4.0, 3.16, 0.22, 3.72, 205.0, 1.21, 2.0,
    4.96, 0.83, 3.72, 252.0, 1.11, 0.0, -4.29, 1.63, 3.72, 299.0, 0.91, 3.0,
    -3.52, 2.2, 3.72, 346.0, 1.21, 1.0, -1.48, 2.26, 3.72, 33.0, 1.56, 4.0,
    -0.38, 1.7, 3.72, 80.0, 1.6, 2.0, 1.82, 1.9, 3.72, 127.0, 1.46, 0.0,
    3.16, 1.52, 3.72, 174.0, 1.31, 3.0, 4.96, 2.13, 3.72, 221.0, 0.91, 1.0]

  /// the glass: x, y, z, wide, thick, high, turn
  public final static func Panes() -> array<Float> = [
    -4.47, 3.74, 0.1, 2.82, 0.024, 3.42, 0.0,
    -1.5, 3.74, 0.1, 2.88, 0.024, 3.42, 0.0,
    0.97, 3.74, 0.1, 1.82, 0.024, 3.42, 0.0,
    2.7, 3.74, 2.57, 1.4, 0.024, 0.95, 0.0,
    4.7, 3.74, 0.1, 2.36, 0.024, 3.42, 0.0,
    -4.47, -3.74, 0.1, 2.82, 0.024, 3.42, 0.0,
    -1.5, -3.74, 0.1, 2.88, 0.024, 3.42, 0.0,
    1.5, -3.74, 0.1, 2.88, 0.024, 3.42, 0.0,
    4.47, -3.74, 0.1, 2.82, 0.024, 3.42, 0.0,
    5.94, -2.505, 0.1, 2.35, 0.024, 3.42, 90.0,
    -5.94, -2.505, 0.1, 2.35, 0.024, 3.42, 90.0,
    5.94, 0.0, 0.1, 2.42, 0.024, 3.42, 90.0,
    -5.94, 0.0, 0.1, 2.42, 0.024, 3.42, 90.0,
    5.94, 2.505, 0.1, 2.35, 0.024, 3.42, 90.0,
    -5.94, 2.505, 0.1, 2.35, 0.024, 3.42, 90.0]

  /// the lamps: x, y, z, how bright, how far, red, green, blue
  public final static func Lights() -> array<Float> = [
    -3.0, 0.6, 3.55, 750.0, 8.5, 1.0, 0.8935, 0.818,
    3.0, 0.6, 3.55, 750.0, 8.5, 1.0, 0.8935, 0.818,
    0.0, -2.2, 3.55, 450.0, 6.0, 1.0, 0.9105, 0.854,
    0.0, -2.78, 0.25, 260.0, 4.0, 0.25, 0.85, 1.0,
    -2.6, 1.2, 3.15, 320.0, 5.5, 1.0, 0.45, 0.85,
    2.6, 1.2, 3.15, 320.0, 5.5, 0.45, 0.7, 1.0]

  /// what is solid in it: x, y, z, wide, deep, high, turn
  public final static func Solids() -> array<Float> = [
    0.0, -0.07, 0.12, 3.0, 0.74, 0.84, 0.0,
    -4.6, 2.4, 0.05, 0.56, 0.64, 0.54, -10.0,
    -4.6, 2.4, 1.43, 0.38, 0.36, 0.64, -10.0,
    4.6, 2.4, 0.05, 0.56, 0.64, 0.54, 10.0,
    4.6, 2.4, 1.43, 0.38, 0.36, 0.64, 10.0,
    -2.05, -0.95, 0.06, 0.13, 0.13, 0.89, 0.0,
    0.0, -3.44, 0.94, 9.96, 0.08, 2.46, 0.0,
    -5.22, -2.45, 0.05, 0.4, 0.45, 0.31, 90.0,
    -5.22, -1.45, 0.05, 0.4, 0.45, 0.31, 90.0,
    -5.22, -0.45, 0.05, 0.4, 0.45, 0.31, 90.0,
    5.22, -2.45, 0.05, 0.4, 0.45, 0.31, 270.0,
    5.22, -1.45, 0.05, 0.4, 0.45, 0.31, 270.0,
    5.22, -0.45, 0.05, 0.4, 0.45, 0.31, 270.0]

  /// the club chairs: x, y, the way one looks from it
  public final static func Chairs() -> array<Float> = [
    -5.22, -2.45, -90.0, -5.22, -1.45, -90.0, -5.22, -0.45, -90.0, 5.22, -2.45, 90.0,
    5.22, -1.45, 90.0, 5.22, -0.45, 90.0]

  /// the visualizer's bars: x, which of the three colours
  public final static func Bars() -> array<Float> = [
    -4.29, 0.0, -4.07, 0.0, -3.85, 0.0, -3.63, 0.0, -3.41, 0.0, -3.19, 0.0,
    -2.97, 0.0, -2.75, 2.0, -2.53, 2.0, -2.31, 2.0, -2.09, 2.0, -1.87, 2.0,
    -1.65, 2.0, -1.43, 1.0, -1.21, 1.0, -0.99, 1.0, -0.77, 1.0, -0.55, 1.0,
    -0.33, 1.0, -0.11, 1.0, 0.11, 1.0, 0.33, 1.0, 0.55, 1.0, 0.77, 1.0,
    0.99, 1.0, 1.21, 1.0, 1.43, 1.0, 1.65, 2.0, 1.87, 2.0, 2.09, 2.0,
    2.31, 2.0, 2.53, 2.0, 2.75, 2.0, 2.97, 0.0, 3.19, 0.0, 3.41, 0.0,
    3.63, 0.0, 3.85, 0.0, 4.07, 0.0, 4.29, 0.0]

  public final static func Cloud(i: Int32) -> ResRef {
    switch i {
      case 0: return r"base\\environment\\decoration\\unique\\quest\\q105\\q105_clouds_roof\\clouds_roof_ballons_a.mesh";
      case 1: return r"base\\environment\\decoration\\unique\\quest\\q105\\q105_clouds_roof\\clouds_roof_ballons_b.mesh";
      case 2: return r"base\\environment\\decoration\\unique\\quest\\q105\\q105_clouds_roof\\clouds_roof_ballons_c.mesh";
      case 3: return r"base\\environment\\decoration\\unique\\quest\\q105\\q105_clouds_roof\\clouds_roof_ballons_d.mesh";
    }
    return r"base\\environment\\decoration\\unique\\quest\\q105\\q105_clouds_roof\\clouds_roof_ballons_e.mesh";
  }

  public final static func BarMesh(i: Int32) -> ResRef {
    if i == 0 { return r"ncwe\\custom\\cp_studio_bar_c_effb27\\cp_studio_bar_c_effb27.mesh"; }
    if i == 1 { return r"ncwe\\custom\\cp_studio_bar_m_8332d1\\cp_studio_bar_m_8332d1.mesh"; }
    return r"ncwe\\custom\\cp_studio_bar_v_0c96ce\\cp_studio_bar_v_0c96ce.mesh";
  }
  public final static func Body() -> ResRef = r"ncwe\\custom\\cp_studio_body_048062\\cp_studio_body_048062.mesh"
  public final static func Glass() -> ResRef = r"base\\environment\\architecture\\common\\windows\\window_generic\\window_glass_1x1x1m_a.mesh"
  public final static func Frame() -> ResRef = r"ncwe\\custom\\cp_studio_door_88e88b\\cp_studio_door_88e88b.mesh"
  public final static func Chair() -> ResRef = r"base\\environment\\decoration\\furniture\\restaurant\\bar_lounge_chair\\bar_lounge_chair_a.mesh"
}
