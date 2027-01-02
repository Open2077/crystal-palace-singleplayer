// Crystal Palace -- the Sky Port's airlocks and checkpoints. The round deck's three gates are airlocks, as on the multiplayer station:
// F vents them, the announcer says the pressure is stabilizing, then the door opens -- and seals again behind you. Walk through a
// checkpoint's gate and it scans you.
module CrystalPalace

public class CPGates extends IScriptable {
  public let sys: wref<CPSystem>;
  private let m_step: Int32;          // 0 no cycle, 1 venting, 2 open, 3 the welcome said, 4 waiting for a clear doorway
  private let m_since: Float;
  private let m_at: Vector4;          // the gate that cycles
  private let m_out: Bool;            // on the way in from the ship
  private let m_was: Vector4;
  private let m_scanned: Float;
  private let m_locks: array<Vector4>;   // the three airlocks
  private let m_sealAt: Float;

  public final func Busy() -> Bool = this.m_step > 0

  private final func Go(step: Int32, now: Float) {
    this.m_step = step;
    this.m_since = now;
  }

  public final func Cycle(gate: Vector4, now: Float) {
    if this.m_step > 0 {
      this.sys.Screen().Note("The airlock is cycling.", 2.5);
      this.sys.Wake();
      return;
    }
    this.m_at = gate;
    let v = this.sys.Player().GetWorldPosition();
    // the ship lies outside the round deck
    this.m_out = CPGeo.Dist2D(v.X, v.Y, -15000.0, 10500.0) > CPGeo.Dist2D(gate.X, gate.Y, -15000.0, 10500.0);
    this.Go(1, now);
    if CPVoice.There() {
      CPVoice.Play(n"cp_airlock_vent");
      CPVoice.Play(n"cp_airlock_pressure_zira");
    } else {
      GameObject.PlaySoundEvent(this.sys.Player(), n"q203_sc_06_decompression_steam");
    }
    this.sys.Screen().Note("AIRLOCK  -  Pressure differential detected. Pressure stabilizing. Please wait.", 5.4);
    this.sys.Wake();
    CPLog("gates", s"the airlock at \(CPV(gate)) cycles, \(this.m_out ? "from the ship" : "from the deck")");
  }

  public final func Tick(at: Vector4, now: Float) {
    this.Checkpoints(at, now);
    if this.m_step == 0 {
      if now - this.m_sealAt > 2.0 {
        this.m_sealAt = now;
        this.Seal();
      }
      return;
    }
    let since = now - this.m_since;
    if this.m_step == 1 && since > 5.6 {
      let ok = this.sys.Doors().OpenAt(this.m_at);
      if CPVoice.There() { CPVoice.Play(n"cp_airlock_release"); } else { GameObject.PlaySoundEvent(this.sys.Player(), n"dev_doors_space_shuttle_open"); }
      CPLog("gates", s"open: \(ok ? "the door told" : "NO DOOR there")");
      this.Go(2, now);
      return;
    }
    if this.m_step == 2 && since > 0.8 {
      CPVoice.Play(this.m_out ? n"cp_airlock_welcome_zira" : n"cp_airlock_departure_zira");
      this.sys.Screen().Note(this.m_out ? "Operation completed. Operation completed. Welcome to the Crystal Palace." : "Operation completed. Operation completed. Orbital Air wishes you a pleasant flight.", 6.0);
      this.sys.Wake();
      this.Go(3, now);
      return;
    }
    if this.m_step == 3 && since > 13.0 && CPGeo.Dist2D(at.X, at.Y, this.m_at.X, this.m_at.Y) > 3.0 {
      this.sys.Doors().ShutAt(this.m_at);
      if CPVoice.There() { CPVoice.Play(n"cp_airlock_seal"); } else { GameObject.PlaySoundEvent(this.sys.Player(), n"dev_doors_space_shuttle_close"); }
      this.Go(0, now);
    }
  }

  private final func Seal() {
    let i = 0;
    if ArraySize(this.m_locks) == 0 {
      let all = CPSpots.Get();
      while i < ArraySize(all.places) {
        let p = all.places[i];
        if p.kind == 17 { ArrayPush(this.m_locks, CPGeo.V(p.x, p.y, p.z, 1.0)); }
        i += 1;
      }
    }
    i = 0;
    while i < ArraySize(this.m_locks) {
      this.sys.Doors().SealAt(this.m_locks[i]);
      i += 1;
    }
  }

  /// through a checkpoint's gate: cleared
  private final func Checkpoints(at: Vector4, now: Float) {
    let was = this.m_was;
    this.m_was = at;
    if now - this.m_scanned < 20.0 || CPGeo.Dist2D(was.X, was.Y, at.X, at.Y) > 4.0 || CPGeo.Dist2D(at.X, at.Y, -15000.0, 10500.0) > 60.0 {
      return;
    }
    let gates = CPSpots.Get().gates;
    let i = 0;
    while i < ArraySize(gates) {
      let g = gates[i];
      if AbsF(at.Z - g.Z) < 1.5 {
        // (the way through is the gate's own y; crossed between two looks, inside its posts)
        let c = CosF(CPGeo.Rad(g.W));
        let s = SinF(CPGeo.Rad(g.W));
        let y0 = -(was.X - g.X) * s + (was.Y - g.Y) * c;
        let y1 = -(at.X - g.X) * s + (at.Y - g.Y) * c;
        let x = (at.X - g.X) * c + (at.Y - g.Y) * s;
        if AbsF(x) < 0.75 && y0 * y1 <= 0.0 && AbsF(y0 - y1) > 0.01 {
          this.m_scanned = now;
          if CPVoice.There() { CPVoice.Play(n"cp_checkpoint_scan"); } else { GameObject.PlaySoundEvent(this.sys.Player(), n"q303_sc_07_scan_scanner_ready_stop"); }
          this.sys.Screen().Note("SCAN COMPLETE   -   Cleared   -   Welcome to the Crystal Palace", 4.5);
          this.sys.Wake();
          this.sys.Vanta().Scanned(i);
          CPLog("gates", s"scanned at checkpoint gate \(i + 1)");
          return;
        }
      }
      i += 1;
    }
  }
}
