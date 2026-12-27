"""Pack the journal's encounters into a 54-sector CHGame SD data file.

One sector holds one decision, including the short arrival text and both
outcomes. Choice labels in the source omit the cost. The packer appends
exact costs from the effects, so a price always agrees with the game.
"""
from functools import lru_cache
from struct import Struct
from string import ascii_letters, digits

# Original arrival text. Only three entries needed different line breaks
# or punctuation to fit the 28-column story panel.
TALES = (
    "Pa left the clock behind.\nWith the sun and six oxen,\nwe'll keep our own time.",  # INDEPENDENCE
    "Watch those sticks race!\nThe ferry takes a day.\nA grave takes longer.",  # KANSAS RIVER
    "Feel the mud pull your feet?\nA wheel sinks even faster.\nWait if the river runs high.",  # BIG BLUE RIVER
    "The Platte runs thin as tea.\nFill the flour sacks here.\nNext store in 336 miles.",  # FORT KEARNEY
    "Walked toward that spire\nthree days straight. Still\nno sign of the house.",  # CHIMNEY ROCK
    "Trade for a spare axle.\nThe rocks ahead are just\nwaiting to try it.",  # FORT LARAMIE
    "My brother cut his name here\nin '46. I crossed out the\nlast S. He never could spell",  # INDEPENDENCE ROCK
    "The Green is fast and deep.\nBridger adds 86 miles, but\nyou can buy food there.",  # SOUTH PASS
    "Hear those boulders rolling?\nWater twenty feet deep can\nturn a wagon like a leaf.",  # GREEN RIVER
    "Fresh horses? None left.\nFresh bread and new socks?\nNow you're talking.",  # FORT BRIDGER
    "A spring full of bubbles!\nWe baked biscuits in the\nsteam. They taste of iron.",  # SODA SPRINGS
    "Save coats for the Snake.\nOur Shoshone guide asks more\nif you've hunted heavily.",  # FORT HALL
    "The water sounds like a loom\nworking all night. Pay for\na guide if you can.",  # SNAKE RIVER
    "If the geese fly south\nbefore you cross the Blues,\nbuy extra coats.",  # FORT BOISE
    "My boot prints filled with\nsnow before the next step.\nWalla Walla adds 50 miles.",  # BLUE MOUNTAINS
    "Ninety miles of dust later\nand I still dream about the\nblackberries by the road.",  # FORT WALLA WALLA
    "Barlow costs ten dollars.\nIf you raft, lean right when\nthe dock comes into view.",  # THE DALLES
    "Nobody spoke for a mile.\nThen a little voice asked,\ncan we keep the wagon?",  # OREGON CITY
)

OX, FOOD, SHOTS, COAT, MEDS, WHEEL, AXLE, TONGUE, CASH, HP = range(10)
FINISH = 17

# Each entry gives a heading, the situation and two alternatives.
# Each alternative is a label, a consequence and up to two inventory changes.
STORIES = (
    # 00 Independence
    (
        ("THE CLOCK KEY",
         "Ma finds the key to the clock we left behind. 'One more thing to carry,' she says, holding it tight.",
         ("Buy her a chain", "She wears it next to her heart. For a mile I can hear the tick.",
          (CASH, -3), (HP, 5)),
         ("Sell the brass", "The smith weighs it. So that's what twelve years weigh.",
          (CASH, 2))),

        ("STARTER FOR TWO",
         "Ned wants his crock back. His wife's bread starter has lived in it longer than his marriage.",
         ("Buy the crock", "He tucks it in a quilt. By noon the lid is waving goodbye.",
          (CASH, -6), (FOOD, 45)),
         ("Split the dough", "We fill two hats. By supper we've got four hats' worth.",
          (FOOD, 12))),

        ("LAST DAY OF SCHOOL",
         "Miss Pike's pupils are drawing us in charcoal on the school wall. The ox won't fit.",
         ("Draw his nose", "Two little hands add steam. Miss Pike sends us her lunch.",
          (FOOD, 8)),
         ("Pose in the yard", "The ox eats half a primer. Miss Pike says he's getting ahead.",
          (HP, 4))),
    ),

    # 01 Kansas River
    (
        ("A WEDDING IN HALVES",
         "A bride stands on our bank. Her groom is on the other. The ferryman is taking bets on who'll cross first.",
         ("Pay her fare", "She rows across to fetch his hat. We win the whole pot of stew.",
          (CASH, -5), (FOOD, 30)),
         ("Shout the vows", "She says yes. He says yes. So do six men just downriver.",
          (HP, 3))),

        ("THE FERRY BELL",
         "The bell rope is gone. Eli has to swim out and hit the bell with his boot each time the ferry is due.",
         ("Cut a new rope", "Our coat makes a fine rope. Eli brings a tin of salve.",
          (COAT, -1), (MEDS, 1)),
         ("Take his watch", "We earn a wet dollar apiece. All our boots ring for hours.",
          (CASH, 5))),

        ("THE NIGHT MAIL",
         "A girl launches a bark boat with a letter to her father. The ink runs. She says he knows her hand.",
         ("Make a wax seal", "The boat slips round a bend. We wave until she stops waving.",
          (HP, 4)),
         ("Buy a real stamp", "The clerk adds his own note. His boy is out there too.",
          (CASH, -1), (HP, 7))),
    ),

    # 02 Big Blue River
    (
        ("MINUET IN MUD",
         "A piano sinks in mud. The owner plays on. 'Foot on the soft pedal, please. It keeps us level.'",
         ("Haul on three", "On three we all fall in. He pays us in flour and plays a jig.",
          (HP, -3), (FOOD, 48)),
         ("Take the pedal", "He teaches us a waltz. We dance it in six inches of mud.",
          (HP, 3))),

        ("TWO LEFT FEET",
         "The mud takes Cal's right boot. He digs up a left. Across the ford, a woman walks in a small circle.",
         ("Find its mate", "We swap a left for a right. She throws in dry socks.",
          (COAT, 1)),
         ("Stake a boot claim", "We sell digging rights. Cal insists on a share of the mine.",
          (CASH, 6))),

        ("THE BLUE RIBBON",
         "A ribbon tied to a willow marks the deep hole. A little boy wants it for his sister's grave.",
         ("Tie up a sleeve", "His mother puts up a cross. By it she leaves us fresh bread.",
          (COAT, -1), (FOOD, 32)),
         ("Carve a warning", "We cut DEEP. He asks for the knife and cuts her name below.",
          (HP, 3))),
    ),

    # 03 Fort Kearney
    (
        ("FIRST CALL",
         "The new bugler knows just three notes. A sleepy cook offers a reward if we can make him forget one.",
         ("Teach him a fourth", "The cook groans. The captain slips us a box of cartridges.",
          (SHOTS, 20)),
         ("Hide the mouthpiece", "We sleep till ten. Breakfast comes with a wink and extra ham.",
          (HP, 4), (FOOD, 10))),

        ("THE DEAD LETTERS",
         "The clerk has nine letters for a man buried beside the Platte. He asks if any of us have a good hand.",
         ("Write to his kin", "The clerk pays us. All we can think to write is where to look.",
          (CASH, 7)),
         ("Find a rider", "An eastbound rider takes them. He shares one last apple pie.",
          (FOOD, 10), (HP, 2))),

        ("BUTTER BY THE MILE",
         "A dairyman ties cream under our seat. 'The ruts do all the work.' His little boy would like a ride.",
         ("Buy the churn", "Five ruts to butter. Three more and we lose the lid.",
          (CASH, -7), (FOOD, 55)),
         ("Give the boy a turn", "He aims for every hole. His father pays us in fresh cream.",
          (FOOD, 18))),
    ),

    # 04 Chimney Rock
    (
        ("ROOMS WITH A VIEW",
         "A man in an apron stands under the spire. His sign says HOTEL. The stars, he says, are included.",
         ("Book the best room", "He sets down a feather bed. We wake with frost on our smiles.",
          (CASH, -4), (HP, 9)),
         ("Apply for work", "Our job is to turn down the sky at dusk. Easy money.",
          (CASH, 4))),

        ("THE LONG SHADOW",
         "A boy bets his supper he can outrun the shadow of the rock. His little brother has a head start of a mile.",
         ("Race the pair", "We take second. The winner splits a sack of corn with us.",
          (FOOD, 15)),
         ("Feed the winner", "The little one waits for the big one. They finish together.",
          (FOOD, -10), (HP, 6))),

        ("THE SKETCH",
         "A painter asks us to hold still against the spire. His canvas already shows our wagon with a broken wheel.",
         ("Pose as we are", "He paints out the crack. We get the sitting fee.",
          (CASH, 8)),
         ("Buy his spare", "He pulls a real wheel out from behind the canvas. Nice trick.",
          (CASH, -9), (WHEEL, 1))),
    ),

    # 05 Fort Laramie
    (
        ("THE STRONGEST THREAD",
         "A tailor has turned a coat inside out to mend it. On the lining, a list of heights stops at age nine.",
         ("Pay for the patches", "He stitches around each mark. The owner sends a jar of balm.",
          (CASH, -4), (MEDS, 1)),
         ("Hold the lamp", "We listen to stories about a very tall girl, now grown.",
          (HP, 4))),

        ("TOLL OF THE ANVIL",
         "The smith works by ear. His apprentice strikes our axle, cocks her head and says, 'That one's in B flat.'",
         ("Order a new axle", "She finds a sweet piece of ash. It hums under our feet.",
          (CASH, -10), (AXLE, 1)),
         ("Play a duet", "A hat goes round. The smith asks us to take it far away.",
          (CASH, 5))),

        ("THE MULE'S TRIAL",
         "A mule stands accused of eating a bill of sale. The judge needs a lawyer. The mule needs a better alibi.",
         ("Defend the mule", "No paper, no case. The grateful owner gives us a wool coat.",
          (COAT, 1)),
         ("Settle out of court", "The mule spits up the deed to a hay barn. We get a reward.",
          (FOOD, -15), (CASH, 14))),
    ),


    # 06 Independence Rock
    (
        ("A NAME TOO HIGH",
         "Kit's father carved his name high on the rock. Kit has stood on two stools and still can't reach the K.",
         ("Lift him up", "He traces the K with one finger. The rest is a little too wet.",
          (HP, 5)),
         ("Make a rubbing", "His aunt trades a loaf for the paper. He sleeps holding it.",
          (FOOD, 12))),

        ("THE FOURTH OF JULY",
         "A dozen wagons celebrate the Fourth. Each has a different date in its log. All agree the pie is getting cold.",
         ("Fire a salute", "Six shots. Six echoes. We get the first slice of every pie.",
          (SHOTS, -6), (FOOD, 29)),
         ("Pass the tin plates", "We ask the cook what day it is. She says it's cherry.",
          (FOOD, 9), (HP, 2))),

        ("ONE LETTER SHORT",
         "Ruth has scratched WILL YOU MARRY M into the stone. Her chisel snapped. Here comes the man in question.",
         ("Lend a knife", "He adds an E. She adds a question mark. He adds YES YES YES.",
          (HP, 5)),
         ("Distract him", "He hires us to help carve a question of his own.",
          (CASH, 4))),
    ),

    # 07 South Pass
    (
        ("A DROP OF WATER",
         "At the divide, a girl pours out half a cup east and half west. 'Which drop gets to the sea first?'",
         ("Bet on the west", "Her brother takes our stake. Their mother feeds us stew.",
          (CASH, -2), (FOOD, 18)),
         ("Follow a drop", "We find a spring. Every cup in our wagon goes back for more.",
          (HP, 4))),

        ("GRANDMOTHER'S CHAIR",
         "An empty rocker sits in the pass. A note says MOTHER GOT OUT TO WALK. BEEN TRYING TO CATCH HER SINCE.",
         ("Carry it after her", "She comes back for it at dusk. She's carrying a brace of hens.",
          (FOOD, 19)),
         ("Rest in her chair", "The wind rocks us to sleep. At dawn a woman asks for her seat.",
          (HP, 5))),

        ("THE WIND'S SHARE",
         "The pass is full of hats. A milliner offers us two bits for every one we bring back with the feathers on.",
         ("Chase the hats", "We catch forty, lose two of our own and swallow half the pass.",
          (HP, -2), (CASH, 10)),
         ("Set a net", "We catch one hat, a shawl and the man who was chasing both.",
          (COAT, 1))),
    ),

    # 08 Green River
    (
        ("FIVE MINUTES LATE",
         "The ferryman held the boat for his brother. That was yesterday. He still grips the rope.",
         ("Stand watch with him", "At dawn a thin whistle. His hand opens. We ride back singing.",
          (HP, 4)),
         ("Send a search party", "His brother limps in on a new crutch. He pays for his rescue.",
          (FOOD, -22), (CASH, 12))),

        ("THE BRASS BATH",
         "A tinker plans to cross in a tub. His wife bets her best blanket he sinks within ten feet.",
         ("Bet on the tub", "He paddles eleven feet. She hands over the blanket, laughing.",
          (COAT, 1)),
         ("Fix our soup kettle", "He plugs the hole in our kettle. First hot meal in three days.",
          (CASH, -3), (FOOD, 24))),

        ("THE TINY OAR",
         "A doll's oar washes ashore. Upstream a red-faced girl is scolding her father for letting the crew fall in.",
         ("Launch a rescue", "Three dolls and a turnip come home. We are paid in cake.",
          (FOOD, 14)),
         ("Carve a new crew", "Her father trades a stout wagon tongue for our fleet of spoons.",
          (TONGUE, 1))),
    ),

    # 09 Fort Bridger
    (
        ("THE PRIVATE ROAD",
         "An ox has learned to open the fort gate. At night he goes straight to the turnip patch. Nobody can prove it.",
         ("Buy the culprit", "He waits for the receipt. Then he opens the gate for us.",
          (CASH, -34), (OX, 1)),
         ("Guard the gate", "We catch him in the act. He has a key. We get our wages.",
          (CASH, 6))),

        ("A PAIR OF SOCKS",
         "A woman knits by the gate. On her lap is a sock the size of a grain sack. 'My boy's still growing.'",
         ("Buy wool for its mate", "Her son turns up in a size twelve. He fills one sock with corn.",
          (CASH, -4), (FOOD, 26)),
         ("Sit and knit", "She shows us a heel stitch that keeps out the cold.",
          (COAT, 1))),

        ("NOBODY'S CABIN",
         "A cabin stands empty by the fort. On the table are two bowls and a note. LEAVE IT WARM FOR THE NEXT PAIR.",
         ("Leave a hot meal", "The next pair turn out to be doctors. They dress our sores.",
          (FOOD, -20), (HP, 9)),
         ("Stack firewood", "A log rolls free. Behind it is a jar of honey marked THANKS.",
          (FOOD, 11))),
    ),

    # 10 Soda Springs
    (
        ("THE CORK WAR",
         "Ada bottles spring water. The corks keep shooting out. Her brother sets up a row of tin soldiers.",
         ("Buy a volley", "A cork takes the general's hat clean off. Ada pays a prize.",
          (CASH, -3), (SHOTS, 22)),
         ("Set up the targets", "The general surrenders. His sword is a very fine toothpick.",
          (HP, 3))),

        ("LISTEN WITH YOUR HANDS",
         "Old Mo lost his hearing in a blast. He lies with a palm on the warm rock. 'There's a band down there.'",
         ("Lie beside him", "The rock drums against our ribs. Mo smiles with his eyes shut.",
          (HP, 5)),
         ("Bring him supper", "He tastes the broth and hands us a packet of mountain herbs.",
          (FOOD, -12), (MEDS, 1))),

        ("THE EGG TIMER",
         "A cook lowers eggs into the hot spring on a string. The string comes up with a silver spoon tied to it.",
         ("Send down a biscuit", "Another spoon. Across the pool a diver waves. We sell the pair.",
          (FOOD, -2), (CASH, 7)),
         ("Keep the eggs warm", "We find the other end of the string. Breakfast for everybody.",
          (FOOD, 15))),
    ),

    # 11 Fort Hall
    (
        ("THE SHORTEST MAP",
         "A Shoshone trader draws the Snake in dust. A cart erases a bend. 'That,' she says, 'is the hard part.'",
         ("Buy her map on cloth", "It marks a wild onion patch. Tonight the whole camp knows.",
          (CASH, -5), (FOOD, 32)),
         ("Learn the bends", "She teaches us a song for the turns. We whistle it all night.",
          (HP, 4))),

        ("FAIR WEIGHT",
         "A merchant weighs flour with bullets. He sneezes. His son catches the scales. Nobody catches the bullets.",
         ("Add our bullets", "A scoop for every bullet. He measures the last one twice.",
          (SHOTS, -10), (FOOD, 40)),
         ("Sweep the floor", "He lets us keep what rolls under the counter.",
          (SHOTS, 7))),

        ("THE OLD TEAM",
         "Two old oxen meet at the rail. They worked one yoke for years. One is ours. The other is up for sale.",
         ("Reunite the pair", "They pull in step before we even fasten the yoke.",
          (CASH, -27), (OX, 1)),
         ("Let them graze", "All evening they stand nose to tail, brushing off flies.",
          (HP, 3))),
    ),

    # 12 Snake River
    (
        ("THE LOOSE THREAD",
         "A weaver catches her sleeve on a snag in the Snake. By the time she gets out, the river has half a sweater.",
         ("Pull the thread", "A trout comes in knitted up to the gills. We share the catch.",
          (FOOD, 14)),
         ("Offer a dry coat", "She pays double for the coat. 'I hate knitting sleeves.'",
          (COAT, -1), (CASH, 14))),

        ("LOW WATER",
         "A laundress has pegged up a row of white shirts. Each belongs to a man the river took. She needs a hand.",
         ("Carry them to town", "A woman knows the cuffs she put on. She presses coins on us.",
          (CASH, 6)),
         ("Mend the torn ones", "We sit sewing till the light goes. She feeds us at her table.",
          (FOOD, 18))),

        ("THE SOUNDING LINE",
         "Our guide has marked every inch of his pole. His boy scrapes off the top foot. 'Now it's safe for me.'",
         ("Give a swim lesson", "He kicks clear across the shallows. His father pays our fee.",
          (CASH, 5)),
         ("Mark the safe pool", "We plant a flag of red wool. The whole camp goes in laughing.",
          (COAT, -1), (HP, 9))),
    ),

    # 13 Fort Boise
    (
        ("THE FLYING HEN",
         "A hen struts along the stockade. The geese fly over. She takes a long look at us and spreads her wings.",
         ("Make a soft landing", "A pile of meal breaks her fall. The cook pays for her return.",
          (FOOD, -8), (CASH, 8)),
         ("Follow that bird", "She glides right into a hayloft. The eggs are still warm.",
          (FOOD, 9))),

        ("POSTAGE DUE",
         "A rider going east will take one sheet of paper for us. How do you fit a whole summer on a page?",
         ("Write home", "First we put down every name. Then we find room for the sky.",
          (HP, 4)),
         ("Sell the space", "A clerk writes one word. COME. He kisses it before he folds it.",
          (CASH, 5))),

        ("THE GREAT BOISE SHOW",
         "A girl walks a tightrope between wagons. She's six inches off the ground. Her mother is in tears.",
         ("Buy a front seat", "They raffle off the ring. We win a perfectly good wagon wheel.",
          (CASH, -4), (WHEEL, 1)),
         ("Pass the hat", "We get half the gate. Her mother takes a bow on the rope.",
          (CASH, 3))),
    ),

    # 14 Blue Mountains
    (
        ("THE TRACKER",
         "A boy has stalked one pair of tracks through the snow for an hour. He's just found the back of his own camp.",
         ("Hire him as a guide", "We make two full circles. On the third we find his lost ham.",
          (CASH, -3), (FOOD, 36)),
         ("Lend him a compass", "He leads us to a log cabin. Even our boots get a hot bath.",
          (HP, 4))),

        ("THE SAWYERS",
         "Two sisters saw a fallen pine. One counts the strokes in English. One counts in French.",
         ("Take an end", "By fifty our arms burn in two languages. We earn an axle.",
          (HP, -3), (AXLE, 1)),
         ("Cook their dinner", "Between them they teach us three ways to call a man a fool.",
          (HP, 3))),

        ("THE BLUE QUILT",
         "Snow falls on a woman tucking a quilt round a little grave. She says the cold wakes him up.",
         ("Offer her a blanket", "She keeps it on her lap. By dawn she's asleep on my shoulder.",
          (COAT, -1), (HP, 6)),
         ("Build her a fire", "We keep it low. In the morning she leaves us his little coat.",
          (COAT, 1))),
    ),

    # 15 Fort Walla Walla
    (
        ("THE BERRY TOLL",
         "A woman charges two cents to pick her blackberries. Her twins inspect our tongues on the way out.",
         ("Buy the whole row", "The twins tip their buckets into ours. Nobody passes.",
          (CASH, -5), (FOOD, 44)),
         ("Ask for work", "We paint the sign. The twins insist on purple letters.",
          (CASH, 4))),

        ("OLD FRIENDS",
         "On the fort wall hangs a sketch of our wagon. There's a line in pencil under it. HAVE THEY COME THROUGH?",
         ("Sign our names", "The clerk gives us a parcel. A wool coat that smells of home.",
          (COAT, 1)),
         ("Find the artist", "Ned! He breaks a loaf steaming hot. I know that crust.",
          (FOOD, 12), (HP, 4))),

        ("THE DANCE MASTER",
         "A fiddler needs someone to call a dance. The floor tilts badly to the left. So does the fiddler.",
         ("Call a square dance", "By midnight it's a triangle. We collect our wages in the corner.",
          (CASH, 6)),
         ("Level the floor", "A wheel under the porch does it. We dance till we're dizzy.",
          (WHEEL, -1), (HP, 9))),
    ),

    # 16 The Dalles
    (
        ("THE CARPENTER'S LAD",
         "A boy is fitting a tiny mast to a raft. A line of ants comes aboard. His father asks where they're headed.",
         ("Buy their passage", "They set sail for a loaf of bread. His father shares the rest.",
          (CASH, -2), (FOOD, 18)),
         ("Launch the fleet", "A gust fills the sail. We cheer until the white speck is gone.",
          (HP, 4))),

        ("TEN DOLLARS SHORT",
         "A family is selling its stove for the Barlow toll. The youngest girl is still baking her last batch.",
         ("Buy the stove", "By dusk we've eaten half a hillside of biscuits. The rest keep.",
          (CASH, -10), (FOOD, 56)),
         ("Find a buyer", "A boatman takes the stove. The girl pays us in hot gingerbread.",
          (FOOD, 10))),

        ("THE LAST LOAD",
         "Room for a trunk or a plow. The trunk holds all the pilot's letters from his wife in Oregon.",
         ("Help copy the letters", "He takes the plow. We know by heart how she takes her tea.",
          (CASH, 5)),
         ("Buy the plow", "He sails off reading. A farmer trades us his last ox for iron.",
          (CASH, -24), (OX, 1))),
    ),

    # 17 Oregon City. The score is final. Only the future is in play.
    # Variant (edition + landmark) % 3 rotates the order. The crock, school
    # and clock each reappear on the same journey as their opening story.
    (
        ("OUR FIRST SUPPER",
         "Ned sets his crock on our table. One seat left. Outside, a lantern comes slowly down the hill.",
         ("Leave the place set", "No knock. We tell stories of the ones we miss until the oil is gone."),
         ("Call out a welcome", "The stranger stays for soup. Next year we go to her wedding.")),

        ("WHAT ABOUT THE WAGON?",
         "Miss Pike made it! She needs a school. We need a house. The wagon has enough timber for one.",
         ("Build a house", "The round window faces east. Pa left the spokes in."),
         ("Roof the school", "Every time it rains the children hear the trail on the canvas.")),

        ("THE CLOCKMAKER",
         "A man sets his clocks by the sun. One has the same blue face as the one we left back home.",
         ("Take it home", "It loses a minute a day. By spring we have a whole afternoon."),
         ("Walk on", "We measure the years by the tall marks on the kitchen door.")),
    ),
)

WIDTH = 28
SECTOR = Struct("<96s30s124s30s30s96s96s8b2x")
GLYPHS = frozenset(ascii_letters + digits + " !\"#$%&'()*+,-./:;<=>?_")
UNITS = ("OX", "LB", "SHOTS", "COAT", "MEDS", "WHEEL", "AXLE", "TONGUE", "$", "HP")


def _wrap(text):
    """Minimize line count, then balance ragged edges without splitting words."""
    words = text.split(" ")

    @lru_cache(None)
    def best(start):
        if start == len(words):
            return 0, ()
        options = []
        for end in range(start + 1, len(words) + 1):
            line = " ".join(words[start:end])
            if len(line) > WIDTH:
                break
            score, rest = best(end)
            options.append((10000 + score + (WIDTH - len(line)) ** 2, (line,) + rest))
        if not options:
            raise ValueError("Word too long: " + words[start])
        return min(options)

    return "\n".join(best(0)[1])


def _field(text, lines):
    rows = text.split("\n")
    if len(rows) > lines or any(len(row) > WIDTH or not row.strip() for row in rows):
        raise ValueError(f"Exceeds {lines}x{WIDTH} or blank: {text!r}")
    unsupported = set("".join(rows)) - GLYPHS
    if unsupported:
        raise ValueError(f"Unknown text35 glyphs {unsupported!r} in {text!r}")
    # All fields have capacity for the maximum number of full-width rows,
    # including newlines and a final NUL. Struct.pack adds the zero padding.
    return text.encode("ascii")


def _choice(option, ending):
    label, outcome, *changes = option
    if len(changes) > 2 or bool(changes) == ending:
        raise ValueError("Need 1-2 effects per encounter choice and none for endings")
    if len(set(kind for kind, amount in changes)) != len(changes):
        raise ValueError("Duplicate effect kind")
    deltas = []
    costs = []
    for kind, amount in changes:
        if type(kind) is not int or not OX <= kind <= HP:
            raise ValueError(f"Invalid resource {kind!r}")
        if type(amount) is not int or amount == 0 or not -127 <= amount <= 127:
            raise ValueError(f"Invalid delta {amount!r}")
        if amount < 0:
            costs.append(" -$" + str(-amount) if kind == CASH else f" {amount} {UNITS[kind]}")
        deltas.extend((kind, amount))
    deltas.extend([0] * (4 - len(deltas)))
    return (_field(label.upper() + "".join(costs), 1), _field(_wrap(outcome), 3),
            deltas, bool(costs))


def _record(tale, story, ending):
    title, intro, first, second = story
    a, result_a, change_a, costs_a = _choice(first, ending)
    b, result_b, change_b, costs_b = _choice(second, ending)
    if a == b or result_a == result_b:
        raise ValueError("Choices must differ")
    if costs_a and costs_b:
        raise ValueError("Need a free choice")
    return SECTOR.pack(_field(tale, 3), _field(title, 1), _field(_wrap(intro), 4),
                       a, b, result_a, result_b, *change_a, *change_b)


def build():
    """Return SD data indexed by landmark * 3 + variant, with no header."""
    if SECTOR.size != 512 or len(STORIES) != FINISH + 1 or len(TALES) != len(STORIES):
        raise ValueError("Unexpected landmark count or sector layout")
    records = []
    seen = set()
    problems = []
    for place, (tale, stories) in enumerate(zip(TALES, STORIES)):
        if len(stories) != 3:
            raise ValueError(f"Expected three stories at {place}")
        for story in stories:
            try:
                for text in (story[0], story[1], story[2][1], story[3][1]):
                    if text in seen:
                        raise ValueError("Repeated story text: " + text)
                    seen.add(text)
                records.append(_record(tale, story, place == FINISH))
            except ValueError as exc:
                problems.append(f"{place} {story[0]}: {exc}")
    if problems:
        raise ValueError("\n".join(problems))
    return b"".join(records)


if __name__ == "__main__":
    blob = build()
    print(f"Validated {len(blob) // SECTOR.size} Cascade Path stories, {len(blob)} bytes.")
