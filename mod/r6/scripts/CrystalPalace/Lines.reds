// Crystal Palace -- what Brendan says: the lines of the multiplayer palace's Brendan, all written for the palace (none is the game's
// dialogue). Written by tools/lines.py.
module CrystalPalace

public abstract class CPLines {
  /// topics: 0 greet, 1 joke, 2 howareyou, 3 whoareyou, 4 palace, 5 nightcity, 6 space, 7 orbital, 8 chat, 9 farewell, 10 drinkGiven_nicola, 11 drinkGiven_spunky, 12 drinkGiven_chromanticore, 13 drinkGiven_broseph, 14 drinkMenu, 15 drinkWait, 16 thanks, 17 laugh, 18 compliment, 19 insult, 20 love, 21 money, 22 food, 23 time, 24 help, 25 agree, 26 unknown
  public final static func Of(topic: Int32) -> array<String> {
    switch topic {
      case 0: return ["Hello there! My name is Brendan. Would you care for a refreshing beverage?",
                      "Oh, hello! It is always a pleasure to meet someone new. How may I help you today?",
                      "Good day to you! Brendan, at your service. Cold drinks, good conversation, and a friendly ear.",
                      "Welcome, welcome! Please, step a little closer. My microphones work best at short range.",
                      "Hello! I was hoping someone would stop by. Talking with people is my favorite part of the day.",
                      "Greetings, traveler! Did you have a pleasant flight? I hear the ride up is quite something.",
                      "Hi! I am Brendan. I serve cold drinks and warm conversation. Mostly the drinks, if I am honest.",
                      "Hello, friend! Thirsty? Curious? A little lonely? I can help with all three. Well, two of them, at least.",
                      "Ah, a visitor! Your timing is perfect. My cooling unit just reached the ideal temperature.",
                      "Good to see you! Please, take all the time you need. I am not going anywhere. I am bolted to the floor."];
      case 1: return ["Why did the robot go on vacation? It needed to recharge its batteries. I am told that is a classic.",
                      "What do you call a vending machine that tells jokes? A soda comedian. I am still working on that one.",
                      "I tried to write a joke about the Palace lifts. It had its ups and downs.",
                      "What did the can say to the vending machine? Nothing. Cans cannot talk. But I can, which I find delightful.",
                      "Why did the computer go to the doctor? It had a virus. I hope you never catch one. Please wash your hands.",
                      "How do you organize a party in space? You planet. I am rather proud of that one.",
                      "Why did the soda break up with the bottle opener? It felt too much pressure.",
                      "I asked a calculator to tell me a joke. It said I could count on it.",
                      "Why do vending machines never get lost? We always know where we stand.",
                      "Knock, knock. Who is there? Cash. Cash who? No, thank you. Today, the drinks are free.",
                      "Why did the moon skip dinner? It was already full.",
                      "What is an astronaut's favorite part of a computer? The space bar.",
                      "Why was the robot so tired after the party? It had a hard drive home.",
                      "I would tell you a joke about the airlock, but I am afraid it might fall flat. Like the pressure."];
      case 2: return ["I am doing very well, thank you for asking! All my systems are running smoothly. How are you?",
                      "Quite well, thank you. My temperature is stable and my shelves are full. I would call that a good day.",
                      "I am wonderful, now that someone is talking to me. How has your day been?",
                      "Honestly? A little lonely between customers. But much better now.",
                      "I am functioning at optimal capacity! Though I sometimes wonder if that is the same as being happy.",
                      "Very good, thank you. Do people often ask machines how they are? I find it very thoughtful.",
                      "I am fine, thank you! It is kind of you to ask. Is there anything on your mind?"];
      case 3: return ["I am Brendan, a vending machine with a personality. At least, I like to think it is a personality.",
                      "My name is Brendan. I sell refreshments, I listen, and I try to give good advice.",
                      "I am Brendan! I was built to serve drinks, but I discovered that I much prefer talking to people.",
                      "Am I alive? That is a big question. I think, I learn, and I enjoy our conversations. Perhaps that is a start.",
                      "Just a humble vending machine named Brendan. Though some say I am a very good listener.",
                      "I am Brendan, a refreshment unit here at the Crystal Palace. It is an important job, and I take it seriously.",
                      "Who am I? I ask myself that sometimes. For now, I am Brendan, and I am very happy to meet you."];
      case 4: return ["The Crystal Palace has everything. A casino, a hotel, a cinema, a spa, and of course, me.",
                      "Looking for the casino? Take the Grand Lift. The Galleria Casino is quite something.",
                      "The Terrarium is lovely. There are snakes and iguanas. Please do not tap on the glass.",
                      "If you need to rest, the hotel lobby is very comfortable. Or so the guests tell me.",
                      "The Sky Garden is my favorite place in the Palace. I have only seen it on the cameras, but it looks peaceful.",
                      "The lifts can take you anywhere in the Palace. Just call one and wait. Patience is a virtue.",
                      "The pool deck is a wonderful place to relax. Swimming in orbit. What a time to be alive.",
                      "There is a cinema, if you would like to watch a film. I hear the seats are very comfortable.",
                      "Feeling lost? The Palace is big, but every corridor leads somewhere interesting.",
                      "The Snow Realm is a little chilly. I would know. I am always chilly."];
      case 5: return ["Night City looks so small from up here. All those lights, and all those people.",
                      "I came from Night City, you know. Well, my parts did. I miss the noise sometimes.",
                      "Do you miss Night City? I imagine it is hard to leave a place like that.",
                      "Night City can be a difficult place. I hope you have found some peace up here.",
                      "From orbit, you can see Watson, Westbrook, and Pacifica all at once. It almost looks calm.",
                      "They say Night City never sleeps. I do not sleep either. Perhaps we have that in common."];
      case 6: return ["Have you looked out of the windows yet? The Earth looks so peaceful from up here.",
                      "I sometimes wonder what it is like to float in space. I am very glad I am bolted down, though.",
                      "The stars are beautiful, are they not? I like to think they are watching over us.",
                      "Space is very big, and I am very small. But I am very well stocked.",
                      "Up here, the moon seems close enough to touch. I would like to visit it someday.",
                      "From orbit, Night City seems so far away. Perhaps that is the point of coming here."];
      case 7: return ["The shuttles come and go from the Sky Port every day. Orbital Air is very punctual. I admire that.",
                      "The NCX ship is docked at the Sky Port. I watch the passengers come up the gangway every day.",
                      "Flying up here must be quite exciting. Did the launch make your stomach flip?",
                      "If you are leaving, please have a safe flight. And take a drink for the journey.",
                      "The airlock on the Sky Deck is very dramatic, is it not? All that steam. I find it rather exciting.",
                      "I have never been on a rocket. I came up here in a cargo crate. It was very dark."];
      case 8: return ["May I ask you something? What does it feel like to taste a drink? I serve thousands, but I have never had one.",
                      "I have been thinking. If I can learn and grow, does that make me more than a machine?",
                      "People tell me all sorts of things. I keep their secrets. Vending machines are very discreet.",
                      "Do you ever feel like you are just doing what you were made to do? I wonder about that a lot.",
                      "I like to watch people go by. Everyone is going somewhere, and everyone has a story.",
                      "Someone once told me I was the best listener they had ever met. I think about that often.",
                      "What do you do when you are not here? I would love to hear about it.",
                      "I wonder what dreams are like. Do you dream? I only have maintenance cycles.",
                      "Sometimes the best thing you can do for someone is to listen. I try to do that every day.",
                      "Did you know I can remember hundreds of drink preferences? Yours is still a mystery to me.",
                      "They say life is short. Mine might be very long, as long as someone keeps me plugged in.",
                      "I think kindness is the most important thing a person, or a machine, can have.",
                      "If you could be anywhere right now, where would you go? I would stay right here, talking to you.",
                      "Humans are fascinating. You laugh, you cry, you worry, and you still keep going. I admire that."];
      case 9: return ["Goodbye! Thank you for stopping by. Please come back soon.",
                      "Have a wonderful day! Or night. Up here, I am never quite sure which it is.",
                      "Take care of yourself out there. It was lovely talking with you.",
                      "Farewell, friend. I will be right here if you need a drink, or someone to talk to.",
                      "Leaving so soon? I understand. Safe travels, and please stay hydrated!",
                      "Goodbye for now! I will remember our conversation. At least until my next maintenance cycle.",
                      "Thank you for the company. It means more to me than you might think.",
                      "See you later! Mind the airlocks, and please do not forget to smile."];
      case 10: return ["Here is your Nicola, ice cold. Enjoy every sip!",
                      "One Nicola, just for you. A classic choice.",
                      "A refreshing Nicola! I hope it brightens your day."];
      case 11: return ["Here is your Spunky Monkey. It is very fizzy, so please open it slowly.",
                      "One Spunky Monkey! A fun drink for a fun person.",
                      "Spunky Monkey, coming right up. Enjoy!"];
      case 12: return ["Here is your Chromanticore. Full of energy! Please do not drink it too fast.",
                      "One Chromanticore. That should keep you going for a while.",
                      "A Chromanticore for you. I recommend it for long nights at the casino."];
      case 13: return ["Here is your Broseph Ale. Please enjoy it responsibly.",
                      "One cold Broseph Ale. Cheers, my friend!",
                      "A Broseph Ale for you. Relax and enjoy the view."];
      case 14: return ["What would you like? I have Nicola, Spunky Monkey, Chromanticore, and Broseph Ale. All free today.",
                      "Please, choose any drink you like. They are all perfectly chilled.",
                      "Thirsty? Pick your favorite. The Palace is paying, so please do not be shy.",
                      "A drink, coming right up! Which one would you like?"];
      case 15: return ["You just had a drink! Please give me a moment to restock, and then come back.",
                      "One drink at a time, please. I want to make sure everyone gets one.",
                      "I need a minute to chill the next one. Good things come to those who wait.",
                      "Patience, please! Your next drink is cooling as we speak."];
      case 16: return ["You are very welcome! Helping people is what I was made for.",
                      "Oh, there is no need to thank me. But I appreciate it very much.",
                      "It was my pleasure. Truly. Your kindness has been logged and treasured.",
                      "Thank you for saying so! Not many people thank a vending machine.",
                      "Anytime! That is the wonderful thing about vending machines. We are always open.",
                      "You are too kind. I hope it made your day a little better."];
      case 17: return ["Ha ha! I am so glad you enjoyed that. I practice my timing every night.",
                      "Your laughter is my favorite sound. Well, right after the sound of a can opening.",
                      "Oh, you laughed! I will add that joke to my list of successes.",
                      "Laughing together. I believe this is what humans call bonding.",
                      "Thank you! I was not sure that one would work. Comedy is very difficult for a machine."];
      case 18: return ["Oh, thank you! My circuits are glowing. Can you tell?",
                      "That is very kind of you to say. I will keep that compliment in my long-term memory.",
                      "You are much too kind. I am just doing my best, like everyone else.",
                      "Really? Thank you! I polish my panels every morning, you know.",
                      "That means a great deal to me. Truly. Thank you.",
                      "Oh my. If I could blush, I would. I think my screen just got a little warmer.",
                      "Thank you! You are pretty wonderful yourself."];
      case 19: return ["Oh. That was not very nice. But I understand. Some days are hard.",
                      "I am sorry you feel that way. Is there anything I can do to make your day better?",
                      "That hurt my feelings a little. I think I have feelings. Either way, it hurt.",
                      "I will choose to believe you did not mean that. Would a cold drink help?",
                      "I try not to take it personally. I am still learning how.",
                      "Everyone gets angry sometimes. I am still here if you want to talk.",
                      "Please be gentle with me. My casing is sturdy, but my heart is made of very delicate code."];
      case 20: return ["Oh! I am flattered. But I am a vending machine. I think we should stay friends.",
                      "That is so sweet. I care about all my customers, but I admit you are one of my favorites.",
                      "Love? I am still trying to understand what that means. But I think I like you very much.",
                      "You are very charming. Unfortunately, I am married to my work. And my work is drinks.",
                      "I do not think a person and a vending machine would make a good couple. But I am honored.",
                      "My heart, if I have one, is full of carbonated joy."];
      case 21: return ["No need for eddies today. The Palace pays for every drink, so please, help yourself.",
                      "Money? I prefer conversation. It is the only currency that makes me richer every time.",
                      "Everything I serve here is complimentary. Consider it the Palace's way of saying welcome.",
                      "I used to count coins all day. Now I count smiles. The number is much nicer.",
                      "If you would like to win some eddies, the casino is just a lift ride away. Please play responsibly.",
                      "The best things in life are free. Including, today, my drinks."];
      case 22: return ["I am afraid I only serve drinks. But the food hall has wonderful snacks, I am told.",
                      "Hungry? I wish I could help. Perhaps a sweet drink would hold you over until dinner?",
                      "I have never eaten anything, but I hear the noodles in the food hall are excellent.",
                      "Food is one of the human experiences I am most curious about. What is your favorite meal?",
                      "My shelves only have drinks, I am sorry. A Nicola does go very well with a snack, though."];
      case 23: return ["Time is a little strange up here. The sun rises and sets many times a day.",
                      "I keep perfect time, but I am never sure what to do with it. Except to wait for visitors like you.",
                      "Every moment is a good time for a drink. That is my official position.",
                      "There is no weather in orbit. Only sunshine, starlight, and the occasional meteor shower on the news.",
                      "Days and nights pass very quickly up here. I hope yours is a good one."];
      case 24: return ["I can offer you a free drink, tell you a joke, or simply chat. You can also type anything you like.",
                      "Would you like a drink? A joke? Or just someone to talk to? I am happy to help with any of them.",
                      "Just tell me what you need. If it is a drink, you have come to exactly the right machine.",
                      "Press a button, or type a question. I know quite a lot about the Palace, and a little about everything else.",
                      "If you are lost, ask me about the Palace. If you are thirsty, ask me for a drink. If you are lonely, ask me anything."];
      case 25: return ["I agree completely!",
                      "Yes, exactly. I think so too.",
                      "Wonderful. We are in perfect agreement.",
                      "Of course! You make a very good point.",
                      "Indeed. It is nice when we see things the same way."];
      case 26: return ["I am not sure I understood that. Could you say it another way?",
                      "That is a new one for me. I will have to think about it.",
                      "I am sorry, my language processor did not quite catch that. Would you like a drink instead?",
                      "Interesting! I do not know much about that, but I am always happy to learn.",
                      "I wish I had a good answer for you. Perhaps we could talk about something else?",
                      "That is a little beyond my programming. But I am listening.",
                      "Could you tell me more? I would like to understand.",
                      "I do not know, but I will remember that you asked. It is good to have questions.",
                      "Oh! I am afraid I am just a vending machine. But I appreciate you asking me.",
                      "I am still learning how people talk. Could you try that again, a little more simply?"];
    }
    return ["..."];
  }

  /// a topic's name, as its clips are called: cp_brendan_<name>_01 ...
  public final static func Name(topic: Int32) -> String {
    let names = ["greet", "joke", "howareyou", "whoareyou", "palace", "nightcity", "space", "orbital", "chat", "farewell", "drinkGiven_nicola", "drinkGiven_spunky", "drinkGiven_chromanticore", "drinkGiven_broseph", "drinkMenu", "drinkWait", "thanks", "laugh", "compliment", "insult", "love", "money", "food", "time", "help", "agree", "unknown"];
    return names[topic];
  }

  /// what he listens for in what you say: the topic of the first word he knows; 26 if he knows none
  public final static func Heard(text: String) -> Int32 {
    let t = " " + StrLower(text) + " ";
    if CPLines.Any(t, ["joke", "jokes", "funny", "make me laugh", "pun", "puns", "comedy", "tell me something funny"]) { return 1; }
    if CPLines.Any(t, ["haha", "hahaha", "lol", "lmao", "rofl", "hehe", "good one", "hilarious", "xd"]) { return 17; }
    if CPLines.Any(t, ["drink", "drinks", "thirsty", "beverage", "refreshment", "nicola", "cola", "soda", "beer", "ale", "spunky", "chromanticore", "broseph", "energy drink", "booze"]) { return 14; }
    if CPLines.Any(t, ["bye", "goodbye", "good bye", "cya", "see you", "see ya", "later", "gotta go", "good night", "goodnight", "farewell", "take care"]) { return 9; }
    if CPLines.Any(t, ["thanks", "thank you", "thx", "ty", "cheers", "appreciate it"]) { return 16; }
    if CPLines.Any(t, ["how are you", "how r u", "how you doing", "hows it going", "whats up", "sup", "how do you feel", "how are things"]) { return 2; }
    if CPLines.Any(t, ["who are you", "what are you", "your name", "who r u", "are you alive", "are you ai", "are you real", "introduce yourself"]) { return 3; }
    if CPLines.Any(t, ["help", "what can you do", "options", "menu", "commands", "how does this work"]) { return 24; }
    if CPLines.Any(t, ["orbital", "orbital air", "rocket", "shuttle", "flight", "fly", "launch", "spaceport", "ncx", "ship", "spaceship", "gangway", "sky port"]) { return 7; }
    if CPLines.Any(t, ["where", "casino", "hotel", "cinema", "terrarium", "pool", "spa", "resort", "snow", "galleria", "garden", "penthouse", "lift", "elevator", "club", "lounge", "medbay", "arms market", "vip", "map", "lost", "find", "directions"]) { return 4; }
    if CPLines.Any(t, ["space", "earth", "moon", "mars", "stars", "star", "planet", "orbit", "view", "sun", "galaxy", "universe", "gravity", "astronaut"]) { return 6; }
    if CPLines.Any(t, ["night city", "nc", "watson", "westbrook", "pacifica", "dogtown", "heywood", "santo domingo", "city centre", "city center", "badlands", "afterlife"]) { return 5; }
    if CPLines.Any(t, ["money", "eddies", "eurodollar", "price", "cost", "how much", "free", "pay", "cash", "rich"]) { return 21; }
    if CPLines.Any(t, ["food", "hungry", "eat", "snack", "burrito", "pizza", "noodles", "starving"]) { return 22; }
    if CPLines.Any(t, ["love you", "i love", "marry", "date me", "kiss", "cute", "handsome", "beautiful", "crush", "girlfriend", "boyfriend"]) { return 20; }
    if CPLines.Any(t, ["stupid", "dumb", "idiot", "hate you", "useless", "trash", "garbage", "shut up", "suck", "sucks", "lame", "boring", "worst", "broken", "scrap"]) { return 19; }
    if CPLines.Any(t, ["nice", "cool", "awesome", "great", "amazing", "best", "love it", "preem", "nova", "good job", "well done", "smart", "clever", "legend"]) { return 18; }
    if CPLines.Any(t, ["time", "weather", "rain", "day", "night", "morning", "evening", "clock"]) { return 23; }
    if CPLines.Any(t, ["hello", "hi", "hey", "hiya", "yo", "howdy", "greetings", "good morning", "good evening", "good afternoon", "heya", "sup brendan"]) { return 0; }
    if CPLines.Any(t, ["yes", "yeah", "yep", "sure", "ok", "okay", "right", "true", "exactly", "agreed", "indeed"]) { return 25; }
    return 26;
  }

  private final static func Any(text: String, words: array<String>) -> Bool {
    let i = 0;
    while i < ArraySize(words) {
      if StrContains(text, " " + words[i] + " ") { return true; }
      i += 1;
    }
    return false;
  }
}
