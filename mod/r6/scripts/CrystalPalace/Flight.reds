// Crystal Palace -- the rocket's way between NCX Spaceport and the Sky Port.
//
// Pure reckoning: where the ship is, how it is turned and what its cabin does (shades, hatch, fire, shaking) t seconds from the
// lift-off (up) or the undocking (down), negative during the countdown. The ship is Orbital Air's own rocket (176 m). Its
// cabin's frame: the origin on the floor under its middle, x to the right, y to the nose, z up. On the mount the ship stands on
// its tail, so its riders lie on their backs; docked it lies in its dock, and its cabin is the docked cabin of the station.
//   up:    0 lift-off .. 32 s into the clouds (from over the city to orbit) .. 83 s docked
//   down:  0 undocked .. 39 s the entry (from orbit to over the city) .. 70 s down on the mount
module CrystalPalace

public class CPFlight extends IScriptable {
  // over the city, every 0.05 s: from the ship's place on the mount
  private let m_cx: array<Float>;
  private let m_cy: array<Float>;
  private let m_cz: array<Float>;
  private let m_cn: Int32;
  // in to the dock, every 2 m still to go: from the dock
  private let m_ix: array<Float>;
  private let m_iy: array<Float>;
  private let m_ih: array<Float>;
  private let m_in: Int32;
  // out from the dock, every 0.05 s: from the dock
  private let m_ox: array<Float>;
  private let m_oy: array<Float>;
  private let m_oz: array<Float>;
  private let m_ov: array<Float>;
  private let m_ou: array<Float>;
  private let m_ow: array<Float>;
  private let m_oq: array<Float>;
  private let m_on: Int32;

  public final static func PadX() -> Float = -3831.6
  public final static func PadY() -> Float = 381.2
  public final static func PadZ() -> Float = 40.99
  public final static func PadHeading() -> Float = 60.0
  public final static func Along() -> Float = 116.0
  public final static func Below() -> Float = 7.5
  public final static func DockX() -> Float = -14985.5
  public final static func DockY() -> Float = 10439.7
  public final static func DockZ() -> Float = 15416.0
  public final static func DockYaw() -> Float = 90.0
  public final static func JumpUp() -> Float = 32.0
  public final static func JumpDown() -> Float = 39.0
  public final static func EndUp() -> Float = 83.0
  public final static func EndDown() -> Float = 70.0
  public final static func LandFrom() -> Float = 31.0

  // ---------------------------------------------------------------- the climb (and the fall back, backwards)
  private final static func ClimbPitch(t: Float) -> Float {
    return 90.0 - (90.0 - 42.0) * CPGeo.Ease((t - 7.0) / 26.0);
  }

  private final static func ClimbRoll(t: Float) -> Float {
    return 22.0 * CPGeo.Ease((t - 9.0) / 15.0);
  }

  private final static func ClimbPace(t: Float) -> Float {
    if t <= 0.0 {
      return 0.0;
    }
    return 220.0 * PowF(t / 31.0, 1.4);
  }

  /// the metres to go tau seconds before the dock
  private final static func ToGo(tau: Float) -> Float {
    if tau <= 0.0 {
      return 0.0;
    }
    return 0.7245 * PowF(tau, 2.15);
  }

  /// how much the way in bends at s metres to go (1/m)
  private final static func Bend(s: Float) -> Float {
    let total = 1.57079633 * 520.0 + 260.0;
    let a = s - 800.0;
    if a <= 0.0 || a >= total {
      return 0.0;
    }
    let k = 1.0;
    if a < 260.0 {
      k = CPGeo.SS(a / 260.0);
    } else {
      if total - a < 260.0 {
        k = CPGeo.SS((total - a) / 260.0);
      }
    }
    return k / 520.0;
  }

  private final static func OutYaw(t: Float) -> Float {
    return 90.0 + 180.0 * CPGeo.Ease((t - 13.0) / 18.0) + 28.0 * CPGeo.Ease((t - 30.0) / 14.0);
  }

  private final static func OutPitch(t: Float) -> Float {
    return -17.0 * CPGeo.Ease((t - 27.0) / 13.0);
  }

  private final static func OutRoll(t: Float) -> Float {
    return 11.0 * CPGeo.Ease((t - 13.0) / 6.0) * (1.0 - CPGeo.Ease((t - 26.0) / 6.0)) - 14.0 * CPGeo.Ease((t - 30.0) / 9.0);
  }

  /// the ways summed up once
  public final func Build() {
    let i = 1;
    let t = 0.0;
    let v = 0.0;
    let a = 0.0;
    let x = 0.0;
    let y = 0.0;
    let z = 0.0;
    let ch = CosF(CPGeo.Rad(60.0));
    let sh = SinF(CPGeo.Rad(60.0));
    ArrayPush(this.m_cx, 0.0);
    ArrayPush(this.m_cy, 0.0);
    ArrayPush(this.m_cz, 0.0);
    this.m_cn = 680;
    while i <= this.m_cn {
      t = (Cast<Float>(i) - 0.5) * 0.05;
      v = CPFlight.ClimbPace(t) * 0.05;
      a = CPGeo.Rad(CPFlight.ClimbPitch(t));
      x += v * CosF(a) * ch;
      y += v * CosF(a) * sh;
      z += v * SinF(a);
      ArrayPush(this.m_cx, x);
      ArrayPush(this.m_cy, y);
      ArrayPush(this.m_cz, z);
      i += 1;
    }
    // backwards from the dock: straight in along its own line, before that a wide right-hand turn round the palace
    let h = 180.0;
    let k = 0.0;
    let m = 0.0;
    x = 0.0;
    y = 0.0;
    ArrayPush(this.m_ix, 0.0);
    ArrayPush(this.m_iy, 0.0);
    ArrayPush(this.m_ih, h);
    this.m_in = FloorF(CPFlight.ToGo(52.0) / 2.0) + 2;
    i = 1;
    while i <= this.m_in {
      k = CPFlight.Bend((Cast<Float>(i) - 0.5) * 2.0) * 2.0 * 57.2957795;
      m = CPGeo.Rad(h + k / 2.0);
      x -= CosF(m) * 2.0;
      y -= SinF(m) * 2.0;
      h += k;
      ArrayPush(this.m_ix, x);
      ArrayPush(this.m_iy, y);
      ArrayPush(this.m_ih, h);
      i += 1;
    }
    // out: backwards along the dock's line, turned about to the left as it drifts on, then the burn
    let vx = 0.0;
    let vy = 0.0;
    let vz = 0.0;
    let wx = 0.0;
    let wy = 0.0;
    let wz = 0.0;
    let g = 0.0;
    let ax: CPAxes;
    x = 0.0;
    y = 0.0;
    z = 0.0;
    this.m_on = 800;
    i = 0;
    while i <= this.m_on {
      t = Cast<Float>(i) * 0.05;
      wx = vx;
      wy = vy;
      wz = vz;
      if t < 16.0 {
        vx = 45.0 * CPGeo.SS(t / 16.0);
        vy = 0.0;
        vz = 0.0;
      } else {
        if t > 27.0 {
          ax = CPGeo.Axes(CPFlight.OutYaw(t - 0.025), CPFlight.OutPitch(t - 0.025), CPFlight.OutRoll(t - 0.025));
          g = 14.0 * CPGeo.SS((t - 0.025 - 27.0) / 3.0) * 0.05;
          vx += ax.f.X * g;
          vy += ax.f.Y * g;
          vz += ax.f.Z * g;
        }
      }
      if i > 0 {
        x += (vx + wx) / 2.0 * 0.05;
        y += (vy + wy) / 2.0 * 0.05;
        z += (vz + wz) / 2.0 * 0.05;
      }
      ArrayPush(this.m_ox, x);
      ArrayPush(this.m_oy, y);
      ArrayPush(this.m_oz, z);
      ArrayPush(this.m_ov, SqrtF(vx * vx + vy * vy + vz * vz));
      ArrayPush(this.m_ou, vx * 0.05);
      ArrayPush(this.m_ow, vy * 0.05);
      ArrayPush(this.m_oq, vz * 0.05);
      i += 1;
    }
  }

  private final func Climb(tt: Float) -> CPPose {
    let p: CPPose;
    let t = MaxF(0.0, MinF(Cast<Float>(this.m_cn) * 0.05, tt));
    let i = Min(this.m_cn - 1, FloorF(t / 0.05));
    let f = t / 0.05 - Cast<Float>(i);
    let ch = CosF(CPGeo.Rad(60.0));
    let sh = SinF(CPGeo.Rad(60.0));
    let t0 = Cast<Float>(i) * 0.05;
    let t1 = t0 + 0.05;
    let v0 = CPFlight.ClimbPace(t0) * 0.05;
    let v1 = CPFlight.ClimbPace(t1) * 0.05;
    let a0 = CPGeo.Rad(CPFlight.ClimbPitch(t0));
    let a1 = CPGeo.Rad(CPFlight.ClimbPitch(t1));
    p.x = -3831.6 + 7.5 * ch + CPGeo.Between(this.m_cx[i], v0 * CosF(a0) * ch, this.m_cx[i + 1], v1 * CosF(a1) * ch, f);
    p.y = 381.2 + 7.5 * sh + CPGeo.Between(this.m_cy[i], v0 * CosF(a0) * sh, this.m_cy[i + 1], v1 * CosF(a1) * sh, f);
    p.z = 40.99 + 116.0 + CPGeo.Between(this.m_cz[i], v0 * SinF(a0), this.m_cz[i + 1], v1 * SinF(a1), f);
    p.yaw = -30.0;
    p.pitch = CPFlight.ClimbPitch(t);
    p.roll = CPFlight.ClimbRoll(t);
    p.v = CPFlight.ClimbPace(t);
    p.alt = p.z - 41.0 - 116.0;
    p.space = false;
    return p;
  }

  private final func WayIn(tau: Float) -> CPPose {
    let p: CPPose;
    let s = CPFlight.ToGo(tau);
    let v = 0.0;
    if tau > 0.0 {
      v = 0.7245 * 2.15 * PowF(tau, 1.15);
    }
    let i = Min(this.m_in - 1, FloorF(s / 2.0));
    let f = MinF(1.0, s / 2.0 - Cast<Float>(i));
    let ha = CPGeo.Rad(this.m_ih[i]);
    let hb = CPGeo.Rad(this.m_ih[i + 1]);
    p.x = -14985.5 + CPGeo.Between(this.m_ix[i], -CosF(ha) * 2.0, this.m_ix[i + 1], -CosF(hb) * 2.0, f);
    p.y = 10439.7 + CPGeo.Between(this.m_iy[i], -SinF(ha) * 2.0, this.m_iy[i + 1], -SinF(hb) * 2.0, f);
    let h = this.m_ih[i] + (this.m_ih[i + 1] - this.m_ih[i]) * f;
    let q = (s - 600.0) / 2500.0;
    p.z = 15416.0 + 420.0 * CPGeo.Ease(q);
    let slope = 0.0;
    if q > 0.0 && q < 1.0 {
      slope = 420.0 * 30.0 * q * q * (q - 1.0) * (q - 1.0) / 2500.0;
    }
    p.yaw = CPGeo.Wrap(h - 90.0);
    p.pitch = -57.2957795 * AtanF(slope, 1.0);
    p.roll = 12.0 * CPGeo.Ease((s - 420.0) / 700.0) + 5.0 * CPFlight.Bend(s) * 520.0;
    p.v = v * SqrtF(1.0 + slope * slope);
    p.togo = s;
    p.space = true;
    return p;
  }

  private final func WayOut(tt: Float) -> CPPose {
    let p: CPPose;
    let t = MaxF(0.0, MinF(Cast<Float>(this.m_on) * 0.05, tt));
    let i = Min(this.m_on - 1, FloorF(t / 0.05));
    let f = t / 0.05 - Cast<Float>(i);
    p.x = -14985.5 + CPGeo.Between(this.m_ox[i], this.m_ou[i], this.m_ox[i + 1], this.m_ou[i + 1], f);
    p.y = 10439.7 + CPGeo.Between(this.m_oy[i], this.m_ow[i], this.m_oy[i + 1], this.m_ow[i + 1], f);
    p.z = 15416.0 + CPGeo.Between(this.m_oz[i], this.m_oq[i], this.m_oz[i + 1], this.m_oq[i + 1], f);
    p.yaw = CPGeo.Wrap(CPFlight.OutYaw(t));
    p.pitch = CPFlight.OutPitch(t);
    p.roll = CPFlight.OutRoll(t);
    p.v = this.m_ov[i] + (this.m_ov[i + 1] - this.m_ov[i]) * f;
    p.space = true;
    p.togo = SqrtF((p.x + 14985.5) * (p.x + 14985.5) + (p.y - 10439.7) * (p.y - 10439.7) + (p.z - 15416.0) * (p.z - 15416.0));
    return p;
  }

  /// the ship t seconds from its departure
  /// at the dock another ship lies in this one's place, seats and all: as long as the shades are shut (nothing outside can be seen)
  /// the cabin stands where they shut, or will open, and its hatch stays shut
  public final func Clear(up: Bool, t: Float) -> CPPose {
    let p = this.At(up, t);
    let edge = up ? 69.0 : 12.0;
    let near = up ? t > edge : t < edge;
    if near {
      let q = this.At(up, edge);
      p.x = q.x;
      p.y = q.y;
      p.z = q.z;
      p.yaw = q.yaw;
      p.pitch = q.pitch;
      p.roll = q.roll;
      p.hatch = 0.0;
    }
    return p;
  }

  public final func At(up: Bool, t: Float) -> CPPose {
    let p: CPPose;
    let tau = 0.0;
    let tc = 0.0;
    if up {
      if t < 32.0 {
        p = this.Climb(t);
        p.shades = 1.0;
        p.fire = CPGeo.SS((t + 3.0) / 2.6);
        p.shake = CPGeo.SS((t + 3.0) / 3.0) * (1.0 - 0.72 * CPGeo.SS((t - 9.0) / 17.0));
      } else {
        tau = 83.0 - t;
        p = this.WayIn(tau);
        p.shades = CPGeo.SS((tau - 14.5) / 3.5);
        p.hatch = CPGeo.SS((-tau - 1.0) / 1.4);
        p.shake = 0.28 * (1.0 - CPGeo.SS((t - 32.0) / 3.0));
        if tau <= 0.0 {
          p.shake += 0.5 * ExpF(3.0 * tau);
        } else {
          p.shake += 0.05 * CPGeo.SS((14.0 - tau) / 3.0);
        }
      }
    } else {
      if t < 39.0 {
        p = this.WayOut(t);
        p.shades = CPGeo.SS((t - 12.3) / 3.0);
        p.hatch = 1.0 - CPGeo.SS((t + 8.0) / 1.4);
        p.fire = CPGeo.SS((t - 27.0) / 2.0);
        p.shake = 0.3 * p.fire + 0.7 * CPGeo.SS((t - 35.5) / 3.0);
        if t >= 0.0 {
          p.shake += 0.45 * ExpF(-3.0 * t);
        }
      } else {
        tc = 31.0 - (t - 39.0);
        p = this.Climb(tc);
        p.shades = 1.0;
        if tc > 0.0 {
          p.fire = CPGeo.SS((19.0 - tc) / 1.5);
          p.shake = 0.7 - 0.45 * CPGeo.SS((31.0 - tc) / 4.0) + 0.55 * p.fire;
        } else {
          p.fire = 1.0 - CPGeo.SS(-tc / 0.7);
          p.shake = 0.8 * ExpF(4.0 * tc);
        }
      }
    }
    return p;
  }

  /// the whole ship: its foot's place (the cabin is 116 m up its axis, 7.5 m to its down side)
  public final static func ShipFoot(p: CPPose) -> Vector4 {
    let a = CPGeo.Axes(p.yaw, p.pitch, p.roll);
    return CPGeo.V(
      p.x - 116.0 * a.f.X + 7.5 * a.u.X,
      p.y - 116.0 * a.f.Y + 7.5 * a.u.Y,
      p.z - 116.0 * a.f.Z + 7.5 * a.u.Z,
      1.0
    );
  }

  /// ... and its turn: its model stands along z from its foot, x the cabin's up, y the cabin's right
  public final static func ShipAxes(p: CPPose) -> CPAxes {
    let a = CPGeo.Axes(p.yaw, p.pitch, p.roll);
    let o: CPAxes;
    o.r = a.u;
    o.f = a.r;
    o.u = a.f;
    return o;
  }

  /// the shaking: a small turn of the view (degrees: X yaw, Y pitch, Z roll), k of it (0..1); slow (2 to 4 a second)
  public final static func ShakeTurn(t: Float, k: Float) -> Vector4 {
    let a = t * 6.2831853;
    return CPGeo.V(
      k * (0.045 * SinF(a * 2.3) + 0.025 * SinF(a * 3.7 + 1.3)),
      k * (0.060 * SinF(a * 2.7 + 0.7) + 0.030 * SinF(a * 3.5 + 2.1)),
      k * (0.090 * SinF(a * 1.7 + 2.9) + 0.030 * SinF(a * 3.1)),
      0.0
    );
  }

  /// the view from outside: off the ship's side, the city (in orbit: the palace) behind it. X, Y, Z its place
  public final static func ChasePlace(up: Bool, p: CPPose, t: Float) -> Vector4 {
    let a = CPGeo.Axes(p.yaw, p.pitch, p.roll);
    let foot = CPFlight.ShipFoot(p);
    let mx = foot.X + 88.0 * a.f.X;
    let my = foot.Y + 88.0 * a.f.Y;
    let mz = foot.Z + 88.0 * a.f.Z;
    let az = 0.0;
    let el = 13.0;
    let d = 200.0;
    let k = 0.0;
    if !p.space {
      k = CPGeo.Ease(p.alt / 1500.0);
      az = 196.0 - 20.0 * k;
      el = -16.0 + 44.0 * k;
      d = 185.0 + 15.0 * k;
    } else {
      az = CPGeo.Atan2(my - 10500.0, mx + 15000.0);
      if !up {
        az -= 25.0 * CPGeo.Ease((t - 22.0) / 14.0);
      }
    }
    let ca = CosF(CPGeo.Rad(az));
    let sa = SinF(CPGeo.Rad(az));
    let ce = CosF(CPGeo.Rad(el));
    let se = SinF(CPGeo.Rad(el));
    return CPGeo.V(mx + ca * ce * d, my + sa * ce * d, mz + se * d, 1.0);
  }

  /// the ship's middle: what that view looks at
  public final static func ShipMiddle(p: CPPose) -> Vector4 {
    let a = CPGeo.Axes(p.yaw, p.pitch, p.roll);
    let foot = CPFlight.ShipFoot(p);
    return CPGeo.V(foot.X + 88.0 * a.f.X, foot.Y + 88.0 * a.f.Y, foot.Z + 88.0 * a.f.Z, 1.0);
  }
}
