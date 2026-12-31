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
  /// dozens, 9..11 the columns, 100 and on: that number
  public final static func Wheel(spot: Int32, n: Int32) -> Int32 {
    if spot >= 100 {
      if spot - 100 == n {
        return 35;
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
