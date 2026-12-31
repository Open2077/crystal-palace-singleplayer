// Crystal Palace -- the sphagnum moss in the Sky Port: its beds along the windows (MossData.reds), each one entity with all its pieces;
// there while you are in the Sky Port or see into it.
module CrystalPalace

public class CPMoss extends IScriptable {
  public let sys: wref<CPSystem>;
  private let m_pieces: ref<CPMossPieces>;
  private let m_on: Bool;
  private let m_ids: array<EntityID>;
  private let m_askedAt: Float;
  private let m_checked: Bool;

  private final static func Middle(bed: ref<CPMossPieces>, k: Int32) -> Vector4 {
    let i = 0;
    while i < ArraySize(bed.all) {
      if bed.all[i].bed == k { return CPGeo.V(bed.all[i].x, bed.all[i].y, 15416.0, 1.0); }
      i += 1;
    }
    return CPGeo.V(-15000.0, 10500.0, 15416.0, 1.0);
  }

  public final func Tick(at: Vector4, now: Float) {
    let d = CPGeo.Dist2D(at.X, at.Y, -15000.0, 10500.0);
    let near = AbsF(at.Z - 15416.0) < 14.0 && d < (this.m_on ? 95.0 : 80.0);
    if NotEquals(near, this.m_on) {
      if near { this.Out(now); } else { this.Clear(); }
      return;
    }
    if this.m_on && !this.m_checked && now - this.m_askedAt > 2.0 { this.Check(now); }
  }

  private final func Out(now: Float) {
    if !IsDefined(this.m_pieces) {
      this.m_pieces = new CPMossPieces();
      this.m_pieces.Fill();
    }
    this.m_on = true;
    this.m_checked = false;
    this.m_askedAt = now;
    ArrayClear(this.m_ids);
    let k = 0;
    while k < CPMossPieces.Beds() {
      ArrayPush(this.m_ids, this.Bed(k));
      k += 1;
    }
  }

  private final func Bed(k: Int32) -> EntityID {
    let spec = new StaticEntitySpec();
    spec.templatePath = CPStage.Host();
    spec.position = CPMoss.Middle(this.m_pieces, k);
    spec.orientation = CPGeo.Turn(0.0, 0.0, 0.0);
    spec.attached = true;
    spec.tags = [n"CrystalPalace", n"CrystalPalace.Moss", StringToName(s"cpg.\(k)")];
    return GameInstance.GetStaticEntitySystem().SpawnEntity(spec);
  }

  /// the game puts a bed together
  public final func OnBed(e: ref<Entity>) {
    if !IsDefined(this.m_pieces) {
      return;
    }
    let tags = GameInstance.GetStaticEntitySystem().GetTags(e.GetEntityID());
    let bed = -1;
    let i = 0;
    while i < ArraySize(tags) {
      let w = NameToString(tags[i]);
      if StrBeginsWith(w, "cpg.") { bed = StringToInt(StrMid(w, 4)); }
      i += 1;
    }
    if bed < 0 {
      return;
    }
    let mid = CPMoss.Middle(this.m_pieces, bed);
    let n = 0;
    i = 0;
    while i < ArraySize(this.m_pieces.all) {
      let p = this.m_pieces.all[i];
      if p.bed == bed {
        let m = CPStage.NewMesh(1100 + n, StringToName(s"cp_moss_\(n)"), CPMossPieces.Model(p.model), n"default");
        let size: Vector3;
        size.X = p.sx;
        size.Y = p.sy;
        size.Z = p.sz;
        m.visualScale = size;
        m.autoHideDistance = 110.0;
        m.SetLocalPosition(CPGeo.V(p.x - mid.X, p.y - mid.Y, p.z - mid.Z, 1.0));
        m.SetLocalOrientation(CPGeo.Turn(p.yaw, p.flat ? 90.0 : 0.0, 0.0));
        e.AddComponent(m);
        n += 1;
      }
      i += 1;
    }
  }

  private final func Check(now: Float) {
    this.m_checked = true;
    let sys = GameInstance.GetStaticEntitySystem();
    let there = 0;
    let k = 0;
    while k < ArraySize(this.m_ids) {
      let e = sys.GetEntity(this.m_ids[k]);
      if IsDefined(e) && IsDefined(e.FindComponentByName(n"cp_moss_0")) {
        there += 1;
      } else {
        sys.DespawnEntity(this.m_ids[k]);
        this.m_ids[k] = this.Bed(k);
      }
      k += 1;
    }
    CPLog("moss", s"the Sky Port's moss: \(there) of \(ArraySize(this.m_ids)) beds there\(there < ArraySize(this.m_ids) ? ", the others asked for again" : "")");
  }

  public final func Clear() {
    if this.m_on {
      this.m_on = false;
      GameInstance.GetStaticEntitySystem().DespawnTagged(n"CrystalPalace.Moss");
      ArrayClear(this.m_ids);
    }
  }
}
