// Crystal Palace -- the table games' rules, those of the multiplayer palace's tables (its shared/rules.lua): pure reckoning, checked
// against it by tools/rules_check.py. A card is 0..51: its rank card % 13 (0 the ace .. 12 the king), its suit card / 13.
module CrystalPalace

public class CPRules extends IScriptable {
  public final static func Value(card: Int32) -> Int32 {
    return Min(card % 13 + 1, 10);
  }

  /// a blackjack hand's best total; 100 more when an ace counts eleven in it
  public final static func Total(cards: array<Int32>) -> Int32 {
    let t = 0;
    let aces = 0;
    let i = 0;
    while i < ArraySize(cards) {
      t += CPRules.Value(cards[i]);
      if cards[i] % 13 == 0 {
        aces += 1;
      }
      i += 1;
    }
    if aces > 0 && t + 10 <= 21 {
      return t + 110;
    }
    return t;
  }

  /// baccarat: a hand's points
  public final static func Points(cards: array<Int32>) -> Int32 {
    let t = 0;
    let i = 0;
    while i < ArraySize(cards) {
      t += CPRules.Value(cards[i]);
      i += 1;
    }
    return t % 10;
  }

  /// does the bank draw on b, the player's third card's points being p3 (-1: the player stood)?
  public final static func BankDraws(b: Int32, p3: Int32) -> Bool {
    if p3 < 0 {
      return b <= 5;
    }
    if b <= 2 {
      return true;
    }
    if b == 3 {
      return p3 != 8;
    }
    if b == 4 {
      return p3 >= 2 && p3 <= 7;
    }
    if b == 5 {
      return p3 >= 4 && p3 <= 7;
    }
    if b == 6 {
      return p3 == 6 || p3 == 7;
    }
    return false;
  }

  public final static func Red(n: Int32) -> Bool {
    if n == 0 {
      return false;
    }
    if n <= 10 || n >= 19 && n <= 28 {
      return n % 2 == 1;
    }
    return n % 2 == 0;
  }

  /// roulette: what a bet pays on number n, times its stake (0: lost). Spots: 0 red, 1 black, 2 odd, 3 even, 4 1-18, 5 19-36, 6..8 the
  /// dozens, 9..11 the columns; 100 + n that number; 1000 + 40 a + b the line between a and b (a the lower); 3000 + a the street that begins
  /// with a, 3100 + a the six numbers that begin with it, 3200 + a the corner whose lowest it is; 3300, 3301 the trios 0 1 2 and 0 2 3; 3302 the
  /// first four
  public final static func Wheel(spot: Int32, n: Int32) -> Int32 {
    if spot >= 100 {
      let all = CPRules.Covers(spot);
      if ArrayContains(all, n) {
        return 36 / ArraySize(all) - 1;
      }
      return 0;
    }
    if n == 0 {
      return 0;
    }
    if spot == 0 && CPRules.Red(n) {
      return 1;
    }
    if spot == 1 && !CPRules.Red(n) {
      return 1;
    }
    if spot == 2 && n % 2 == 1 {
      return 1;
    }
    if spot == 3 && n % 2 == 0 {
      return 1;
    }
    if spot == 4 && n <= 18 {
      return 1;
    }
    if spot == 5 && n >= 19 {
      return 1;
    }
    if spot >= 6 && spot <= 8 && (n - 1) / 12 == spot - 6 {
      return 2;
    }
    if spot >= 9 && spot <= 11 && (n - 1) % 3 == spot - 9 {
      return 2;
    }
    return 0;
  }

  /// the numbers a bet inside roulette's layout lies on
  public final static func Covers(spot: Int32) -> array<Int32> {
    let out: array<Int32>;
    if spot < 1000 {
      ArrayPush(out, spot - 100);
      return out;
    }
    if spot < 3000 {
      ArrayPush(out, (spot - 1000) / 40);
      ArrayPush(out, (spot - 1000) % 40);
      return out;
    }
    if spot >= 3300 {
      ArrayPush(out, 0);
      if spot != 3301 { ArrayPush(out, 1); }
      ArrayPush(out, 2);
      if spot != 3300 { ArrayPush(out, 3); }
      return out;
    }
    let a = spot % 100;
    ArrayPush(out, a);
    ArrayPush(out, a + 1);
    if spot >= 3200 {
      ArrayPush(out, a + 3);
      ArrayPush(out, a + 4);
      return out;
    }
    ArrayPush(out, a + 2);
    if spot >= 3100 {
      ArrayPush(out, a + 3);
      ArrayPush(out, a + 4);
      ArrayPush(out, a + 5);
    }
    return out;
  }

  /// what a bet of roulette's is called, and what it pays
  public final static func WheelName(spot: Int32) -> String {
    if spot < 100 {
      let names = ["Red, 1 to 1", "Black, 1 to 1", "Odd, 1 to 1", "Even, 1 to 1", "1-18, 1 to 1", "19-36, 1 to 1", "1st 12, 2 to 1", "2nd 12, 2 to 1", "3rd 12, 2 to 1", "Column 1, 2 to 1", "Column 2, 2 to 1",
                   "Column 3, 2 to 1"];
      return names[spot];
    }
    let c = CPRules.Covers(spot);
    let n = ArraySize(c);
    if spot < 1000 { return s"\(c[0]), 35 to 1"; }
    if spot < 3000 { return s"Split \(c[0])/\(c[1]), 17 to 1"; }
    if spot < 3100 { return s"Street \(c[0])-\(c[2]), 11 to 1"; }
    if spot < 3200 { return s"Line \(c[0])-\(c[5]), 5 to 1"; }
    if spot < 3300 { return s"Corner \(c[0])-\(c[3]), 8 to 1"; }
    if spot == 3302 { return "First four, 8 to 1"; }
    return s"Trio \(c[0])-\(c[1])-\(c[n - 1]), 11 to 1";
  }

  /// craps: one roll. bets: 0 pass, 1 don't pass, 2 the odds behind the pass, 3 field, 4 any seven, 5 any craps, 6..11 the places of 4 5 6
  /// 8 9 10, 12..15 the hard 4 6 8 10. Given back: the bets that stay (the first sixteen), what comes back (16), the point after it (17)
  public final static func Craps(bets: array<Int32>, point: Int32, d1: Int32, d2: Int32) -> array<Int32> {
    let sum = d1 + d2;
    let keep = bets;
    let back = 0;
    let next = point;
    if sum == 2 {
      back += bets[3] * 3;
    }
    if sum == 12 {
      back += bets[3] * 4;
    }
    if sum == 3 || sum == 4 || sum == 9 || sum == 10 || sum == 11 {
      back += bets[3] * 2;
    }
    if sum == 7 {
      back += bets[4] * 5;
    }
    if sum == 2 || sum == 3 || sum == 12 {
      back += bets[5] * 8;
    }
    keep[3] = 0;
    keep[4] = 0;
    keep[5] = 0;
    if point == 0 {
      if sum == 7 || sum == 11 {
        back += bets[0] * 2;
        keep[0] = 0;
        keep[1] = 0;
      }
      if sum == 2 || sum == 3 {
        back += bets[1] * 2;
        keep[0] = 0;
        keep[1] = 0;
      }
      if sum == 12 {
        back += bets[1];
        keep[0] = 0;
        keep[1] = 0;
      }
      if sum >= 4 && sum <= 10 && sum != 7 {
        next = sum;
      }
    } else {
      if sum == point {
        back += bets[0] * 2;
        back += bets[2] + CPRules.Odds(point, bets[2]);
        keep[0] = 0;
        keep[1] = 0;
        keep[2] = 0;
        next = 0;
      }
      if sum == 7 {
        back += bets[1] * 2;
        let i = 0;
        while i < 16 {
          keep[i] = 0;
          i += 1;
        }
        next = 0;
      }
      if sum != 7 {
        let k = CPRules.Place(sum);
        if k >= 0 {
          back += CPRules.PlacePays(sum, bets[k]);
        }
        let h = CPRules.Hard(sum);
        if h >= 0 {
          if d1 == d2 {
            back += bets[h] * CPRules.HardPays(sum);
          } else {
            keep[h] = 0;
          }
        }
      }
    }
    ArrayPush(keep, back);
    ArrayPush(keep, next);
    return keep;
  }

  public final static func Place(sum: Int32) -> Int32 {
    if sum >= 4 && sum <= 6 {
      return sum + 2;
    }
    if sum >= 8 && sum <= 10 {
      return sum + 1;
    }
    return -1;
  }

  public final static func Hard(sum: Int32) -> Int32 {
    if sum == 4 || sum == 6 || sum == 8 || sum == 10 {
      return 10 + sum / 2;
    }
    return -1;
  }

  public final static func HardPays(sum: Int32) -> Int32 {
    if sum == 4 || sum == 10 {
      return 7;
    }
    return 9;
  }

  public final static func Odds(point: Int32, amount: Int32) -> Int32 {
    if point == 4 || point == 10 {
      return amount * 2;
    }
    if point == 5 || point == 9 {
      return amount * 3 / 2;
    }
    return amount * 6 / 5;
  }

  public final static func PlacePays(sum: Int32, amount: Int32) -> Int32 {
    if sum == 4 || sum == 10 {
      return amount * 9 / 5;
    }
    if sum == 5 || sum == 9 {
      return amount * 7 / 5;
    }
    return amount * 7 / 6;
  }
}
