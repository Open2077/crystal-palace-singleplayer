// Crystal Palace -- the walking map (archive crystal_palace_walk): the game's people find their way by one everywhere in Night City, and it has none
// this high up. With it the companions and the others that other mods bring along can walk about the palace. The mod's own guests keep their places.
// It is the multiplayer palace's (its generator/walkmap), by glitchbunny0's guide. Nothing here makes anybody walk but the self-test.
module CrystalPalace

public abstract class CPWays {
  private final static func Nav() -> ref<NavigationSystem> = GameInstance.GetNavigationSystem(CPSystem.Get().Game())

  /// does the game have the map at this place?
  public final static func Here(at: Vector4) -> Bool = CPWays.Nav().IsNavmeshStreamedInLocation(at, 1.0)

  /// the way from here to there as the game finds it: its metres, 0: none
  public final static func Way(from: Vector4, to: Vector4) -> Float {
    let way = CPWays.Nav().CalculatePathOnlyHumanNavmesh(from, to, NavGenAgentSize.Human, 1.0);
    if !IsDefined(way) || ArraySize(way.path) < 2 { return 0.0; }
    return way.CalculateLength();
  }

  /// so many metres on from here
  public final static func On(at: Vector4, yaw: Float, far: Float) -> Vector4 {
    let a = Deg2Rad(yaw);
    return CPGeo.V(at.X - SinF(a) * far, at.Y + CosF(a) * far, at.Z, 1.0);
  }

  // ------------------------------------------------------------------ somebody who walks: the self-test's
  public final static func Bring(who: TweakDBID, at: Vector4, yaw: Float) -> EntityID {
    let s = new DynamicEntitySpec();
    s.recordID = who;
    s.appearanceName = n"random";
    s.position = at;
    s.orientation = CPGeo.Turn(yaw, 0.0, 0.0);
    s.persistState = false;
    s.persistSpawn = false;
    s.alwaysSpawned = false;
    s.spawnInView = true;
    s.active = true;
    s.tags = [n"CrystalPalace", n"CrystalPalace.Walker"];
    return GameInstance.GetDynamicEntitySystem().CreateEntity(s);
  }

  public final static func At(who: EntityID) -> Vector4 {
    let npc = GameInstance.GetDynamicEntitySystem().GetEntity(who);
    return IsDefined(npc) ? npc.GetWorldPosition() : CPGeo.V(0.0, 0.0, 0.0, 0.0);
  }

  /// walk there, by the map
  public final static func Send(who: EntityID, to: Vector4) -> Bool {
    let npc = GameInstance.GetDynamicEntitySystem().GetEntity(who) as ScriptedPuppet;
    if !IsDefined(npc) { return false; }
    let there: WorldPosition;
    WorldPosition.SetVector4(there, to);
    let target: AIPositionSpec;
    AIPositionSpec.SetWorldPosition(target, there);
    let go = new AIMoveToCommand();
    go.movementTarget = target;
    go.movementType = moveMovementType.Walk;
    go.ignoreNavigation = false;
    go.useStart = true;
    go.useStop = true;
    go.desiredDistanceFromTarget = 0.5;
    go.finishWhenDestinationReached = true;
    AIComponent.SendCommand(npc, go);
    return true;
  }

  public final static func Dismiss(who: EntityID) {
    GameInstance.GetDynamicEntitySystem().DeleteEntity(who);
  }
}
