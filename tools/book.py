"""Text leaves. Short blocks are indexed directly so nothing lives in SRAM."""
from textwrap import fill
def words(s):
    return s.split('|')
names=words("Independence|Kansas River|Big Blue River|Fort Kearny|Chimney Rock|Fort Laramie|Independence Rock|South Pass|Green River|Fort Bridger|Soda Springs|Fort Hall|Snake River|Fort Boise|Blue Mountains|Fort Walla Walla|The Dalles|Oregon City")
history=[
"At Courthouse Square in Independence, merchants outfitted wagons for a road with no single starting line. Other trains left from towns up the Missouri.",
"Also called the Kaw, this river carried the traffic of several trails. Pappin's Ferry served freighters and emigrants alike. A queue could form on the bank.",
"Nearby Alcove Spring was a favorite camp. Water tumbled over a shelf of rock into a cold pool. On the Big Blue, high water could keep wagons waiting for days.",
"In 1848 the Army moved its post from the Missouri to the Platte, where the wagons actually were. The first Fort Kearny had stood at today's Nebraska City.",
"Clay and sandstone rise like a chimney on the North Platte. More emigrants wrote about this spire in their diaries than any other landmark along this route.",
"The trails to Oregon, Utah and California converged here. In 1848 this was still a trade post. The US Army would buy it the following year.",
"Fur trappers celebrated July 4 here in 1830. Later travelers carved so many names in the granite that it became a trail register nearly 1,900 feet long.",
"The climb is so gentle you could miss the Continental Divide. A gap about twenty miles wide made the crossing possible with a loaded wagon.",
"The Sublette Cutoff took a shorter line across the dry Green River basin. The trade was water for miles. The longer way led south to Fort Bridger.",
"Jim Bridger and Louis Vasquez set up shop in 1843. Their post lay on the older, longer way across the basin. The shortcut opened the next year.",
"Cold water sparkles in the Bear River valley. Emigrants tasted the naturally fizzy springs here. Hooper Springs still bubbles today.",
"At this Hudson's Bay Company trading post, the trail turned west. Wagons followed the south side of the Snake toward Three Island Crossing.",
"The islands divided the swim into stages at Three Island Crossing. Some parties stayed south of the Snake and crossed a drier stretch of country instead.",
"Where the Boise met the Snake, Thomas McKay built a rival to Fort Hall in 1834. The trading post had an adobe wall, livestock pasture and a two-acre garden.",
"After following the Snake, trains left it at Farewell Bend. Ahead lay the steep Blues. One early route continued to the Whitman mission at Waiilatpu.",
"From the fort, travelers could head down the Columbia. Some rode the water on makeshift rafts. Others followed the banks with their livestock.",
"The Barlow Road opened in 1846 south of Mount Hood. Its first toll was $5 a wagon plus 10 cents a head for stock. Our game uses a flat $10.",
"Long before the wagons, Clackamas and Kalapuya people shared fishing and trading sites at Willamette Falls. Settlement meant dispossession for Native families."
]
guides=[
"1848 / OUTFIT\nName five travelers. Pick a job\nand month with Left or Right.\nBanker $1600 / carpenter $800\nFarmer $400. Score x1, x2, x3.\nA accepts the supply list.",
"ON THE ROAD\nHold A to step out. B camps.\nLeft / right changes camera.\nHold Down for a scenic ride.\nUp opens your trail map.\nAt a sign Up opens a story.",
"CAMP / SAVE\nMove up or down. Change meals\nor pace with Left and Right.\nTreat an illness in Party.\nSave at camp or automatically\nat departures and landmarks.",
"HUNT / FISH\nWalk to aim. Tap A to shoot or\nhold it for a clear shot.\nFish with Left and Right. Let\nthe hook sink. Pulse A to reel.\nEase off before the line snaps.",
"RIVERS / EXTRAS\nCheck risk. Wait out high flow.\nRaft left or right. Dock right.\nOn title Up shows best scores.\nLeft films / Right songbook.\nDown toggles the speaker."
]
incidents=words("A  Treat with medicine\nB  Take to camp|A  Fit spare if aboard\nB  Repair at camp|A  Defend with 3+ bullets\nB  Give up 75 lb of flour|A  Search for two days\nB  Leave one ox behind|Lost 40 lb and a coat.\nA  Put out the fire|Add up to 25 lb of food.\nA  Gather berries|Three days to clear it.\nA  Start digging|A  Move on|A  Shelter for two days\nB  Lose 50 lb and two coats|A  Boil water for a day\nB  Risk dysentery|A  Shelter for three days\nB  Lose an ox and medicine|A  Share 50 lb of food\nB  Keep moving")
tables={
'PLACES':names,
'STAMPS':words('Banker|Carpenter|Farmer|Five alive|No hunting|Hit dock|Barlow Road|2007 miles|130 days|4000 points|No cash|15 stories'),
'JOBS':words('Banker|Carpenter|Farmer'),
'MONTHS':words('Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec'),
'WEATHER':words('Fair|Hot|Rain|Storm|Snow|Frost'),
'PACES':words('Steady|Strenuous|Grueling'),
'DIETS':words('Filling|Meager|Bare bones'),
'ITEMS':words('Oxen|Food lb|Bullets|Clothes|Medicine|Wheel|Axle|Tongue'),
'SICK':words('Well|Dysentery|Cholera|Measles|Typhoid|Broken arm|Snake bite|Fever|Exhaustion|Hunger|Drowned'),
'GRAVES':words('One more hill|Send flour|I see the sea|No more rivers'),
'EVENTS':words('Fallen ill|Breakdown|Night riders|Ox wandered off|Wagon fire|Wild berries|Pass blocked|Trail grave|Twister|Bad water|Whiteout|Empty pantry|Hunted game|Traded|Crossed safely|Wagon swamped|A burial|Ran the Columbia|Caught trout'),
'OPTIONS':incidents,
'HEALTH':words('Dire|Poor|Fair|Good'),
'AILS':words('is well|has dysentery|has cholera|has measles|has typhoid|has a broken arm|has a snake bite|has a fever'),
'NEWS':words('Someone is ill|Broken wagon|Riders come in the night.|An ox has wandered off.|There is fire in the wagon!|You find wild berries.|The trail is blocked.|A grave beside the trail.|A twister is coming!|The water here is bad.|A blizzard closes in.|A family asks for food.'),
'LEAVES':[fill(s,width=30) for s in history],
'GUIDES':guides,
'CAMPS':words('Continue|Party / stock|Hunt|Rest|Pace|Meals|Trade|Trail map|Camp talk|Fish|Logbook|Save|Sound|Save & quit'),
'TIPS':words("Six make a good team.\nSpeed peaks at ten oxen.|A filling meal costs 3 lb\nper person each day.|Stock up before a hunt.\nSave three for night watch.|Carry two outfits per person\nfor the cold high passes.|Spend one to cure illness\nand restore 25 health.|A spare wheel saves days.\nCarpenters repair faster.|A spare axle saves days.\nCarpenters repair faster.|The tongue joins wagon and\nteam. Carry a spare."),
'FORKS':words("Green River / shorter|Fort Bridger / +86 miles|The Dalles / shorter|Walla Walla / +50 miles|Raft the Columbia|Barlow Road / $10"),
'FERRYOPT':words("Ford the river|Caulk and float|Ferry $5|Wait one day"),
}
# 3 x 5 capitals with a blank column and vertical room for a cursor.
glyphs=dict(zip("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ",
"75557 26227 71747 71717 55711 74717 74757 71222 75757 75717 25755 65656 34443 65556 74647 74644 34553 55755 72227 11152 55655 44447 57755 65555 25552 65644 25573 65655 34216 72222 55557 55552 55775 55255 55222 71247".split()))
glyphs.update(dict(zip(" !\"#$%&'()*+,-./:;<=>?_", "00000 22202 55000 57575 76372 51245 25653 22000 24442 21112 05250 02720 00024 00700 00002 11244 02020 02024 12421 07070 42124 71202 00007".split())))
def font():
    values=[]
    for ch in range(32,96):
        pat=glyphs.get(chr(ch),'00000')
        for x in (4,2,1):values.append(sum(2<<y for y,c in enumerate(pat) if int(c)&x))
    return ','.join(map(str,values))
