// Crystal Palace -- what you may change. Edit a value, save, start the game.
module CrystalPalace

public abstract class CPConfig {
  // the tickets at Orbital Air's desk, in eurodollars (the way back is included): Economy, Business, First Class; 0: free
  public final static func Fare(which: Int32) -> Int32 {
    return which == 0 ? 250 : (which == 1 ? 750 : 2000);
  }

  // guests and staff aboard: how many at once around you at most (0: an empty palace; each one costs a little frame rate)
  public final static func People() -> Int32 = 34

  // ... and how near they are brought in (metres)
  public final static func PeopleRange() -> Float = 45.0

  // NCART between two stops of a line: a ride in the train (false: a short cut)
  public final static func Trains() -> Bool = true

  // the murmur of the places aboard (false: only your own steps)
  public final static func Ambience() -> Bool = true

  // the music of the clubs, the casinos, the bars and the Sky Port's DJ booth (false: none; your own radio always goes first)
  public final static func Music() -> Bool = true

  // the test build: the self-test at the desk, F6 to get there
  public final static func TestBuild() -> Bool = true

  // the makers' test kit: a while after a save is loaded the self-test starts by itself, and the game quits when it is done
  public final static func AutoTest() -> Bool = false

  // ... the short way round: the machines, the tables, a console, the train, the rocket down and up
  public final static func ShortTest() -> Bool = false
}
