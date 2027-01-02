// Crystal Palace -- turns and places.
//
// Angles as the palace's own tools take them (degrees): Qz(yaw) Qx(pitch) Qy(roll); yaw 0 faces +y, pitch lifts the nose, roll
// takes the right side down. A frame is its three axes: right, forward, up.
module CrystalPalace

public struct CPAxes {
  public let r: Vector4;
  public let f: Vector4;
  public let u: Vector4;
}

/// where the ship is at a moment and what its cabin does
public struct CPPose {
  public let x: Float;
  public let y: Float;
  public let z: Float;
  public let yaw: Float;
  public let pitch: Float;
  public let roll: Float;
  public let v: Float;
  public let togo: Float;
  public let alt: Float;
  public let shades: Float;
  public let hatch: Float;
  public let fire: Float;
  public let shake: Float;
  public let space: Bool;
}

public abstract class CPGeo {
  public final static func V(x: Float, y: Float, z: Float, w: Float) -> Vector4 {
    let v: Vector4;
    v.X = x;
    v.Y = y;
    v.Z = z;
    v.W = w;
    return v;
  }

  public final static func Q(i: Float, j: Float, k: Float, r: Float) -> Quaternion {
    let q: Quaternion;
    q.i = i;
    q.j = j;
    q.k = k;
    q.r = r;
    return q;
  }

  public final static func V2(x: Float, y: Float) -> Vector2 {
    let q: Vector2;
    q.X = x;
    q.Y = y;
    return q;
  }

  public final static func Clamp01(x: Float) -> Float {
    return MaxF(0.0, MinF(1.0, x));
  }

  /// still at both ends
  public final static func SS(a: Float) -> Float {
    let x = CPGeo.Clamp01(a);
    return x * x * (3.0 - 2.0 * x);
  }

  /// ... and its pace too
  public final static func Ease(a: Float) -> Float {
    let x = CPGeo.Clamp01(a);
    return x * x * x * (x * (x * 6.0 - 15.0) + 10.0);
  }

  public final static func Wrap(a: Float) -> Float {
    let b = a;
    while b > 180.0 { b -= 360.0; }
    while b <= -180.0 { b += 360.0; }
    return b;
  }

  /// the angle of (dx, dy) from +x (degrees)
  public final static func Atan2(dy: Float, dx: Float) -> Float {
    let a = 0.0;
    if dx > 0.0 {
      a = AtanF(dy / dx, 1.0);
    } else {
      if dx < 0.0 {
        if dy >= 0.0 {
          a = AtanF(dy / dx, 1.0) + 3.14159265;
        } else {
          a = AtanF(dy / dx, 1.0) - 3.14159265;
        }
      } else {
        if dy > 0.0 { a = 1.57079633; }
        if dy < 0.0 { a = -1.57079633; }
      }
    }
    return a * 57.2957795;
  }

  public final static func Rad(a: Float) -> Float {
    return a * 0.0174532925;
  }

  public final static func Axes(yaw: Float, pitch: Float, roll: Float) -> CPAxes {
    let a = CPGeo.Rad(yaw);
    let b = CPGeo.Rad(pitch);
    let c = CPGeo.Rad(roll);
    let cy = CosF(a);
    let sy = SinF(a);
    let cp = CosF(b);
    let sp = SinF(b);
    let cr = CosF(c);
    let sr = SinF(c);
    let o: CPAxes;
    o.r = CPGeo.V(cy * cr - sy * sp * sr, sy * cr + cy * sp * sr, -cp * sr, 0.0);
    o.f = CPGeo.V(-sy * cp, cy * cp, sp, 0.0);
    o.u = CPGeo.V(cy * sr + sy * sp * cr, sy * sr - cy * sp * cr, cp * cr, 0.0);
    return o;
  }

  /// x, y, z of a frame's own in the world (a direction)
  public final static func Dir(a: CPAxes, x: Float, y: Float, z: Float) -> Vector4 {
    return CPGeo.V(
      a.r.X * x + a.f.X * y + a.u.X * z,
      a.r.Y * x + a.f.Y * y + a.u.Y * z,
      a.r.Z * x + a.f.Z * y + a.u.Z * z,
      0.0
    );
  }

  /// a frame inside another
  public final static func Mul(a: CPAxes, b: CPAxes) -> CPAxes {
    let o: CPAxes;
    o.r = CPGeo.Dir(a, b.r.X, b.r.Y, b.r.Z);
    o.f = CPGeo.Dir(a, b.f.X, b.f.Y, b.f.Z);
    o.u = CPGeo.Dir(a, b.u.X, b.u.Y, b.u.Z);
    return o;
  }

  /// the turn as the game's quaternion (x, y, z, w)
  public final static func Quat(a: CPAxes) -> Quaternion {
    let m00 = a.r.X;
    let m10 = a.r.Y;
    let m20 = a.r.Z;
    let m01 = a.f.X;
    let m11 = a.f.Y;
    let m21 = a.f.Z;
    let m02 = a.u.X;
    let m12 = a.u.Y;
    let m22 = a.u.Z;
    let tr = m00 + m11 + m22;
    let s = 0.0;
    if tr > 0.0 {
      s = SqrtF(tr + 1.0) * 2.0;
      return CPGeo.Q((m21 - m12) / s, (m02 - m20) / s, (m10 - m01) / s, 0.25 * s);
    }
    if m00 > m11 && m00 > m22 {
      s = SqrtF(1.0 + m00 - m11 - m22) * 2.0;
      return CPGeo.Q(0.25 * s, (m01 + m10) / s, (m02 + m20) / s, (m21 - m12) / s);
    }
    if m11 > m22 {
      s = SqrtF(1.0 + m11 - m00 - m22) * 2.0;
      return CPGeo.Q((m01 + m10) / s, 0.25 * s, (m12 + m21) / s, (m02 - m20) / s);
    }
    s = SqrtF(1.0 + m22 - m00 - m11) * 2.0;
    return CPGeo.Q((m02 + m20) / s, (m12 + m21) / s, 0.25 * s, (m10 - m01) / s);
  }

  public final static func Turn(yaw: Float, pitch: Float, roll: Float) -> Quaternion {
    return CPGeo.Quat(CPGeo.Axes(yaw, pitch, roll));
  }

  /// between two sums of a way, f (0..1) from one to the next: through both, at the pace each has there
  public final static func Between(a: Float, p: Float, b: Float, q: Float, f: Float) -> Float {
    let f2 = f * f;
    let f3 = f2 * f;
    return (2.0 * f3 - 3.0 * f2 + 1.0) * a + (f3 - 2.0 * f2 + f) * p + (3.0 * f2 - 2.0 * f3) * b + (f3 - f2) * q;
  }

  public final static func Dist2D(ax: Float, ay: Float, bx: Float, by: Float) -> Float {
    return SqrtF((ax - bx) * (ax - bx) + (ay - by) * (ay - by));
  }

  /// the euler angles the game's teleport takes, facing yaw
  public final static func Facing(yaw: Float) -> EulerAngles {
    let e: EulerAngles;
    e.Yaw = CPGeo.Wrap(yaw);
    return e;
  }
}
