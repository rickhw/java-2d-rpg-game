extends RefCounted

# Initial placements from AssetSetter.java, in tile coordinates.
const SPAWNS = [
	[0, "lantern", 27, 16],
	[0, "tent", 30, 12],
	[0, "axe", 33, 7],
	[0, "shield_blue", 10, 34],
	[0, "door", 14, 28],
	[0, "door", 12, 12],
	[0, "chest", 30, 29, "key"],
	[2, "chest", 40, 41, "pickaxe"],
	[2, "chest", 13, 16, "potion_red"],
	[2, "chest", 26, 34, "potion_red"],
	[2, "chest", 27, 15, "potion_red"],
	[2, "door_iron", 18, 23],
	[3, "blueheart", 25, 8],
	[3, "door_iron", 25, 15],
	[0, "oldman", 18, 20],
	[1, "merchant", 12, 7],
	[2, "bigrock", 20, 25],
	[2, "bigrock", 11, 18],
	[2, "bigrock", 23, 14],
	[0, "greenslime", 23, 36],
	[0, "greenslime", 23, 37],
	[0, "greenslime", 23, 38],
	[0, "greenslime", 23, 39],
	[0, "greenslime", 37, 9],
	[0, "redslime", 36, 9],
	[0, "redslime", 35, 40],
	[0, "greenslime", 33, 39],
	[0, "greenslime", 34, 39],
	[0, "greenslime", 35, 39],
	[0, "orc", 12, 33],
	[0, "greenslime", 12, 32],
	[2, "bat", 34, 39],
	[2, "bat", 36, 25],
	[2, "bat", 39, 26],
	[2, "bat", 28, 11],
	[2, "bat", 10, 19],
	[3, "skeletonlord", 23, 16],
	[0, "drytree", 27, 12],
	[0, "drytree", 28, 12],
	[0, "drytree", 29, 12],
	[0, "drytree", 31, 12],
	[0, "drytree", 32, 12],
	[0, "drytree", 33, 12],
	[0, "drytree", 30, 21],
	[0, "drytree", 14, 40],
	[0, "drytree", 13, 40],
	[0, "drytree", 13, 41],
	[0, "drytree", 12, 41],
	[0, "drytree", 11, 41],
	[0, "drytree", 10, 41],
	[0, "drytree", 10, 40],
	[0, "drytree", 30, 30],
	[0, "drytree", 30, 31],
	[0, "drytree", 29, 31],
	[0, "drytree", 28, 31],
	[0, "drytree", 27, 31],
	[0, "drytree", 27, 30],
	[0, "drytree", 27, 29],
	[0, "drytree", 27, 28],
	[0, "drytree", 27, 27],
	[2, "destructiblewall", 18, 30],
	[2, "destructiblewall", 17, 30],
	[2, "destructiblewall", 17, 31],
	[2, "destructiblewall", 17, 32],
	[2, "destructiblewall", 18, 34],
	[2, "destructiblewall", 18, 33],
	[2, "destructiblewall", 10, 22],
	[2, "destructiblewall", 10, 24],
	[2, "destructiblewall", 38, 18],
	[2, "destructiblewall", 38, 19],
	[2, "destructiblewall", 38, 20],
	[2, "destructiblewall", 38, 21],
	[2, "destructiblewall", 18, 13],
	[2, "destructiblewall", 18, 14],
	[2, "destructiblewall", 22, 28],
	[2, "destructiblewall", 30, 28],
	[2, "destructiblewall", 32, 28],
	[2, "metalplate", 20, 22],
	[2, "metalplate", 8, 17],
	[2, "metalplate", 39, 31],
]

const STEVE = [
	[
		"Hello, Rick! I used to be an adventurer like \nyou. Then I took an arrow in the knee...",
		"So you've come to this island to fin the \ntreasure?",
		"I used to be a great wizard but now ... I'm \na bit too old for taking an adventure.",
		"Well, good luck on you.",
		"Hey, you, you're finally awake."
	],
	[
		"If you become tired, rest at the water.",
		"However, the monsters reappear if you rest.\nI don't why but hta's how it works.",
		"In any case, don't push yourself to hard."
	],
	[
		"I wonder how to open that door ..."
	]
]

const MERCHANT = [
	[
		"Hello, Rick! You're finally awake and found me. I have some good stuff.\nDo you ant to trade?"
	],
	[
		"Come again, hehe!!"
	],
	[
		"You need more coin to buy that!"
	],
	[
		"You cannot carry any more!"
	],
	[
		"You cannot sell in equipped item!!"
	]
]

const BOSS = [
	"No one can steal my treasure!",
	"You will die here!",
	"WELCOME TO YOUR DOOM!"
]

const ENDING = [
	"You pick up a beautiful blue gem.",
	"You find the Blue Heart, the legendary treasure!"
]

const MAPS = ["worldmap", "indoor01", "dungeon01", "dungeon02"]
const MUSIC = ["BlueBoyAdventure", "Merchant", "Dungeon", "Dungeon"]
const PORTALS = {
	Vector3i(0, 10, 39): Vector3i(1, 12, 13), Vector3i(1, 12, 13): Vector3i(0, 10, 39),
	Vector3i(0, 12, 9): Vector3i(2, 9, 41), Vector3i(2, 9, 41): Vector3i(0, 12, 9),
	Vector3i(2, 8, 7): Vector3i(3, 26, 41), Vector3i(3, 26, 41): Vector3i(2, 8, 7)
}
const ENEMIES = {
	"greenslime": {hp = 10, speed = 1, attack = 2, defense = 0, xp = 2},
	"redslime": {hp = 20, speed = 2, attack = 4, defense = 0, xp = 8},
	"orc": {hp = 10, speed = 1, attack = 8, defense = 2, xp = 20},
	"bat": {hp = 10, speed = 4, attack = 1, defense = 0, xp = 10},
	"skeletonlord": {hp = 100, speed = 1, attack = 10, defense = 2, xp = 100}
}
const WEAPONS = {
	"sword_normal": {power = 2, push = 2, windup = 5, duration = 25, folder = "sword", sprite = "attack"},
	"axe": {power = 4, push = 10, windup = 20, duration = 40, folder = "axe", sprite = "axe"},
	"pickaxe": {power = 4, push = 10, windup = 10, duration = 20, folder = "pickaxe", sprite = "pick"}
}
const SHOP = ["potion_red","key","axe","sword_normal","shield_blue","shield_wood","tent","lantern","boots"]
const STACK = ["potion_red","key","tent"]
const ITEMS = {
	"potion_red": [100,"Red Potion","Heals your life by 5."],
	"key": [350,"Key","It opens a door."],
	"axe": [75,"Woodcutter's Axe","A bit rusty but still\ncan cut some trees.\nAttack: 4"],
	"sword_normal": [150,"Normal Sword","An old sword.\nAttack: 2"],
	"shield_blue": [300,"Blue Shield","A shiny blue shield.\nDefense: 2"],
	"shield_wood": [50,"Wood Shield","Made by wood.\nDefense: 1"],
	"tent": [300,"Tent","You can sleep until\nnext morning."],
	"lantern": [200,"Lantern","Illuminates your\nsurroundings."],
	"boots": [150,"Boots",""],
	"pickaxe": [75,"Pickaxe","You will dig it.\nAttack: 4"]
}
