// Crystal Palace -- the moving walkways: 10 of them, 5344 m of belt, where the multiplayer palace has them. Written by tools/walkways.py.
module CrystalPalace

/// a pair of belts: from (x, y) along (dx, dy); the one at the right hand runs that way, the other one back
public struct CPWalkway {
  public let id: String;
  public let to: String;
  public let back: String;
  public let x: Float;
  public let y: Float;
  public let z: Float;
  public let dx: Float;
  public let dy: Float;
  public let long: Float;
}

public abstract class CPBelts {
  /// the belts begin this far inside a walkway's ends; a belt's edges from the walkway's middle
  public final static func Comb() -> Float = 2.2
  public final static func Inner() -> Float = 0.17
  public final static func Outer() -> Float = 1.47
  /// metres a second: at the ends, on the way up, in between
  public final static func Slow() -> Float = 1.5
  public final static func Mid() -> Float = 3.0
  public final static func Fast() -> Float = 5.0

  private final static func One(id: String, to: String, back: String, x: Float, y: Float, z: Float, dx: Float, dy: Float, long: Float) -> CPWalkway {
    let w: CPWalkway;
    w.id = id;
    w.to = to;
    w.back = back;
    w.x = x;
    w.y = y;
    w.z = z;
    w.dx = dx;
    w.dy = dy;
    w.long = long;
    return w;
  }

  public final static func All() -> array<CPWalkway> {
    let a: array<CPWalkway>;
    ArrayPush(a, CPBelts.One("C1", "CASINO RING", "LIFTS", -14997.5, 10478.0, 15055.0, 0.0, -1.0, 378.0));
    ArrayPush(a, CPBelts.One("C2", "RESORT RING", "LIFTS", -14997.5, 10478.0, 15192.0, 0.0, -1.0, 378.0));
    ArrayPush(a, CPBelts.One("C3", "CINEMA", "LIFTS", -14997.5, 10444.0, 14918.0, 0.0, -1.0, 156.0));
    ArrayPush(a, CPBelts.One("C4", "GALLERIA", "LIFTS", -14997.5, 10478.0, 15116.0, 0.0, -1.0, 224.0));
    ArrayPush(a, CPBelts.One("C5", "SKY GARDEN", "LIFTS", -14997.5, 10478.0, 15250.0, 0.0, -1.0, 198.0));
    ArrayPush(a, CPBelts.One("C7", "NORTH HALL", "LIFTS", -15002.5, 10514.0, 15055.0, 0.0, 1.0, 384.0));
    ArrayPush(a, CPBelts.One("C8", "GRAND HOTEL", "LIFTS", -14995.5, 10520.0, 15192.0, 0.0, 1.0, 378.0));
    ArrayPush(a, CPBelts.One("C9", "PENTHOUSES", "LIFTS", -14997.5, 10520.0, 14918.0, 0.0, 1.0, 193.0));
    ArrayPush(a, CPBelts.One("CE", "PENTHOUSES", "LIFTS", -14977.0, 10500.0, 14918.0, 1.0, 0.0, 191.0));
    ArrayPush(a, CPBelts.One("CW", "PENTHOUSES", "LIFTS", -15022.0, 10500.0, 14918.0, -1.0, 0.0, 192.0));
    return a;
  }
}
