import '../theme.dart';
import 'photos.dart';

/// One letter: what is written on the envelope, the note inside, the stamp.
class Letter {
  const Letter(this.subject, this.body, this.stamp, {this.mine = false});

  final String subject;
  final String body;
  final Photo stamp;

  /// Written by the user, to the contact.
  final bool mine;
}

class Contact {
  const Contact(this.name, {required this.letters, required this.photos, required this.reply, this.shade = 0});

  final String name;

  /// Front envelope first.
  final List<Letter> letters;

  /// Two polaroids and what is written on them, the front one first.
  final List<(Photo, String)> photos;

  /// Suggested when the user writes back.
  final String reply;

  /// Place within its letter of the alphabet: the first folder is the deepest.
  final int shade;

  String get section => name[0];
  bool get isFirst => shade == 0;
  SectionColors get colors => ContactFilesColors.sections[section]!;
}

const contacts = <Contact>[
  // A
  Contact(
    'Alex m.',
    letters: [
      Letter('found your scarf', "it was behind the piano the whole time. i've been wearing it. come and get it before i decide it's mine.", Photo.haze),
      Letter('the plan', 'train at nine, pancakes at ten, swimming if it stops raining. bring the big towel.', Photo.balloon),
      Letter('hello from the coast', 'the wind took my hat on day one. best trip in years.', Photo.sands),
    ],
    photos: [(Photo.hut, 'the hut!'), (Photo.sands, 'low tide')],
    reply: 'keep the scarf. i want the pancakes.',
  ),
  Contact(
    'Aeden p.',
    shade: 1,
    letters: [
      Letter('balcony lemons', 'four of them this year! i cut them all at once for a cake. saved you the last slice.', Photo.lemons),
      Letter('moving day', "third floor, no lift. there will be pizza. please say you're free on the 14th.", Photo.facades),
      Letter('thank you', 'for the lamp, the advice and the very long walk home.', Photo.dusk),
    ],
    photos: [(Photo.lemons, 'harvest'), (Photo.facades, 'new street')],
    reply: 'free on the 14th. i choose the pizza.',
  ),
  Contact(
    'Alex r.',
    shade: 2,
    letters: [
      Letter('about the boat', "she floats. mostly. come and paint the hull with me, i've got two brushes and a radio.", Photo.redBoat),
      Letter('harbour gossip', 'the ferry captain got a parrot. it already knows my name.', Photo.parrot),
      Letter('postcard, sort of', 'they were out of postcards, so here is a whole letter to say: hi.', Photo.harbour),
    ],
    photos: [(Photo.redBoat, 'she floats'), (Photo.harbour, 'morning ferry')],
    reply: 'i can paint. i cannot swim. see you saturday.',
  ),
  Contact(
    'Aeden m.',
    shade: 3,
    letters: [
      Letter('tulips, as promised', 'you said you would never travel for flowers. look at these and say it again.', Photo.tulips),
      Letter('your turn', 'my rook takes your knight. sorry. not that sorry.', Photo.neon),
      Letter('one more thing', 'i forgot to say it at the station, so: proud of you.', Photo.valley),
    ],
    photos: [(Photo.tulips, 'told you'), (Photo.valley, 'row 40')],
    reply: 'fine. when do we go? also, queen to e7.',
  ),

  // B
  Contact(
    'Ben',
    letters: [
      Letter('coffee on sunday?', "the place on the corner is open again. same table, same terrible chairs. i'll be there at ten. bring the photos!", Photo.parrot),
      Letter('from the top', 'four hours up, and then this. i sat there until it was gone. next time you are coming with me.', Photo.gold),
      Letter('sorry i missed it', "heard the cake was orange. heard there's none left. i deserve that.", Photo.orange),
    ],
    photos: [(Photo.sunset, 'our view'), (Photo.parasols, 'day one')],
    reply: "sunday works! i'll bring the photos and a cushion.",
  ),
  Contact(
    'Boo p.',
    shade: 1,
    letters: [
      Letter('boo', "that's it. that's the letter. (also, dinner on friday?)", Photo.neon),
      Letter('playlist, vol. 9', 'side a for the drive, side b for the drive back. no skipping track four.', Photo.haze),
      Letter('it bloomed', 'the plant you called dead. look at it now.', Photo.bloom),
    ],
    photos: [(Photo.bloom, 'not dead'), (Photo.neon, '2 am')],
    reply: "you got me. friday it is, i'll cook.",
  ),

  // C
  Contact(
    'Cara m.',
    letters: [
      Letter('up, up, up', 'we left before sunrise. nobody spoke for ten minutes. then everybody did.', Photo.balloon),
      Letter('the recipe', 'flour, butter, two eggs, no measuring. you will know when it looks right.', Photo.latte),
      Letter('small news', "i got the job! i'm telling you before my mum. act surprised.", Photo.daisies),
    ],
    photos: [(Photo.balloon, '5.42 am'), (Photo.latte, 'before work')],
    reply: "you got it!! i'll act very surprised.",
  ),
  Contact(
    'Cayla p.',
    shade: 1,
    letters: [
      Letter('window seat', 'i drew the whole street from here. the blue shutters are the hardest part.', Photo.shutters),
      Letter('lost: one umbrella', 'yellow, a bit broken, very loved. was it at yours?', Photo.lemons),
      Letter('come over', 'the kettle is on. it is always on.', Photo.drinks),
    ],
    photos: [(Photo.shutters, 'my street'), (Photo.drinks, 'our usual')],
    reply: 'umbrella is safe. on my way.',
  ),
  Contact(
    'Chris m.',
    shade: 2,
    letters: [
      Letter('sea report', 'cold. green. perfect. i was in for six minutes and i am a new person.', Photo.greenSea),
      Letter('about that bet', 'you were right about the ending. dinner is on me.', Photo.orange),
      Letter('knock knock', "you're supposed to write back 'who's there'. i'll wait.", Photo.haze),
    ],
    photos: [(Photo.greenSea, 'six minutes'), (Photo.arch, 'the arch')],
    reply: "who's there?",
  ),
  Contact(
    'Cole p.',
    shade: 3,
    letters: [
      Letter('the long way', 'took the wrong bus and found the best view in town. going to do it again.', Photo.dusk),
      Letter('borrowed', 'i have three of your books. i have read none. i need more time.', Photo.facades),
      Letter('hey neighbour', 'you left your lights on again. it looked nice, though.', Photo.sunset),
    ],
    photos: [(Photo.dusk, 'wrong bus'), (Photo.sunset, 'your roof')],
    reply: "keep the books. what's the bus number?",
  ),

  // D
  Contact(
    'Diana l.',
    letters: [
      Letter('garden update', 'the daisies took over. i have stopped fighting. we are friends now.', Photo.daisies),
      Letter('saturday market', 'meet me at the flowers. i need someone to stop me.', Photo.tulips),
      Letter('for the fridge', 'a photo, so you remember that summer is real.', Photo.parasols),
    ],
    photos: [(Photo.daisies, 'they won'), (Photo.parasols, 'summer')],
    reply: "i won't stop you. i'll bring a bigger bag.",
  ),
  Contact(
    'Dino p.',
    shade: 1,
    letters: [
      Letter('she flew!', 'eleven tries, one balloon, no trees harmed. i cried a bit. do not tell anyone.', Photo.liftOff),
      Letter('volunteer needed', 'job: hold a rope. pay: soup. danger: low to medium.', Photo.balloon),
      Letter('ideas, part 2', 'what if the basket had a coffee machine?', Photo.latte),
    ],
    photos: [(Photo.liftOff, 'try no. 11'), (Photo.valley, 'landed here')],
    reply: "i'll hold the rope. what kind of soup?",
  ),
  Contact(
    'Dillon s.',
    shade: 2,
    letters: [
      Letter('new colors', 'i mixed this one for you. it has no name yet. any ideas?', Photo.haze),
      Letter('studio hours', "i'm there until late all week. the door sticks, push hard.", Photo.neon),
      Letter('paint on your coat', "it doesn't come out. i checked. i'm so sorry.", Photo.orange),
    ],
    photos: [(Photo.haze, 'no. 27'), (Photo.neon, 'no. 28')],
    reply: "call it 'coat'. i'm coming by on thursday.",
  ),
  Contact(
    'Daisy n.',
    shade: 3,
    letters: [
      Letter('two tickets', 'back row, on the left. you know why. bring snacks that do not crunch.', Photo.drinks),
      Letter('from the train', 'the valley is all stripes from here. like someone combed it.', Photo.valley),
      Letter('quick question', 'do you still have the tent? do you still like me? tent first.', Photo.greenSea),
    ],
    photos: [(Photo.valley, 'combed'), (Photo.tulips, 'for mum')],
    reply: 'yes and yes. soft snacks only, i promise.',
  ),

  // E
  Contact(
    'Elio m.',
    letters: [
      Letter('orange season', "i ate nine. i'm not proud. okay, i'm a little proud.", Photo.orange),
      Letter('the old radio', 'it works if you hold it and stand by the window on one leg.', Photo.shutters),
      Letter('see you in june', "sun cream, cards, the good speaker. that's the list.", Photo.parasols),
    ],
    photos: [(Photo.orange, 'no. ten'), (Photo.arch, 'june')],
    reply: 'nine?! save me one. just one.',
  ),
  Contact(
    'Elena h.',
    shade: 1,
    letters: [
      Letter('above the clouds', 'my phone died, so i just looked at it. you would have been proud.', Photo.gold),
      Letter('sunday call?', 'five my time, whatever yours is. i want all the news.', Photo.latte),
      Letter('little parcel', "it's on its way. do not shake it. really. do not.", Photo.bloom),
    ],
    photos: [(Photo.gold, 'above it all'), (Photo.latte, 'sunday call')],
    reply: 'i shook it. what was it?',
  ),
  Contact(
    'Eric m.',
    shade: 2,
    letters: [
      Letter('canal swim', 'everyone said no. then everyone jumped in. the water is seven degrees.', Photo.harbour),
      Letter('found a flat', 'yellow house, crooked floor. if you drop a ball it finds the door.', Photo.redBoat),
      Letter('old photo', "who let us wear those hats? let's do it again.", Photo.hut),
    ],
    photos: [(Photo.harbour, 'seven degrees'), (Photo.redBoat, 'hello, red')],
    reply: 'bringing the hat. and a ball for the floor.',
  ),
  Contact(
    'Ell k.',
    shade: 3,
    letters: [
      Letter('meet kiwi', 'he bites, he sings, he hates mondays. i love him. come and say hello.', Photo.parrot),
      Letter('sitter wanted', 'one bird, one week. he goes to bed at eight.', Photo.sands),
      Letter('ps', 'he said your name today. it was mostly a scream.', Photo.lemons),
    ],
    photos: [(Photo.parrot, 'kiwi, 3'), (Photo.greenSea, 'week off')],
    reply: "tell kiwi i'll be there on monday.",
  ),

  // F
  Contact(
    'Fey m.',
    letters: [
      Letter('flat calm', 'not a wave all day. we read, we swam, we did it twice.', Photo.arch),
      Letter('the blue one', "i bought the bike. it's too big. i don't care.", Photo.shutters),
      Letter('wish you were here', "everyone writes that. i mean it, though. there's a spare towel.", Photo.parasols),
    ],
    photos: [(Photo.arch, 'flat calm'), (Photo.parasols, 'spare towel')],
    reply: "keep the towel dry. i'm looking at trains.",
  ),
  Contact(
    'Felix',
    shade: 1,
    letters: [
      Letter('hut for sale', 'no water, no power, one chair. should we? i think we should.', Photo.hut),
      Letter('list of repairs', 'roof. door. other door. floor. chair.', Photo.sunset),
      Letter('we did it', 'keys are in the blue pot. it is ours. bring a second chair!', Photo.dusk),
    ],
    photos: [(Photo.hut, 'one chair'), (Photo.dusk, 'first night')],
    reply: "we should! i've already bought a chair.",
  ),

  // G
  Contact(
    'Gal m.',
    letters: [
      Letter('light show', 'we left the shutter open and danced in front of it. this is what came out.', Photo.neon),
      Letter('rehearsal', 'seven sharp. or seven-ish. fine, eight.', Photo.haze),
      Letter('encore?', 'they want us back on the 30th! say yes, say yes, say yes.', Photo.liftOff),
    ],
    photos: [(Photo.neon, 'take 12'), (Photo.haze, 'take 13')],
    reply: 'yes, yes, yes. eight it is.',
  ),
  Contact(
    'Gigi a.',
    shade: 1,
    letters: [
      Letter('for your desk', 'all the colors in one flower. i thought of you right away.', Photo.bloom),
      Letter('grandma says hi', 'and that you are too thin, and when are you visiting, and hi.', Photo.facades),
      Letter('the last roll', 'found it in a coat. eleven years old. we look so young!', Photo.hut),
    ],
    photos: [(Photo.bloom, 'for you'), (Photo.facades, "grandma's")],
    reply: 'tell her next weekend. and that i eat a lot.',
  ),
];
