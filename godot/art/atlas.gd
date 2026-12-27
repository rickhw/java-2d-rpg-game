extends RefCounted

const SHEETS = [
	preload("res://art/forest.png"), preload("res://art/items.png"),
	preload("res://art/people.png"), preload("res://art/crypt.png"),
	preload("res://art/props.png")
]
const NAMES = [
	"oak0 oak1 oak2 oak3 pine amber drytree trunk flowers fern bigrock straw shop cave column torch",
	"sword_normal axe pickaxe shield_wood shield_blue potion_red key lantern tent boots coin_bronze heart_full manacrystal_full blueheart chest chest_opened",
	"boy0 boy1 boy2 boy3 boy4 boy5 boy6 boy7 oldman0 oldman1 oldman2 merchant greenslime redslime bat0 bat1",
	"orc0 orc1 orc2 orc3 lord0 lord1 lord2 lord3 rage0 rage1 rage2 rage3 door door_iron destructiblewall metalplate",
	"counter bottles books barrels plant chandelier window banner statue obelisk bones pots downsteps upsteps fireball rock"
]
var frames = {}
var glow = GradientTexture2D.new()


func _init():
	for sheet in SHEETS.size():
		var texture = SHEETS[sheet]
		var names = NAMES[sheet].split(" ")
		var step = texture.get_size() / 4.0
		for i in 16:
			var part = AtlasTexture.new()
			part.atlas = texture
			var inset = Vector2(3, 3)
			part.region = Rect2(Vector2(i % 4, floori(i / 4.0)) * step + inset, step - inset * 2)
			part.filter_clip = true
			frames[names[i]] = part
	glow.gradient = Gradient.new()
	glow.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, .35), Color(1, 1, 1, 0)])
	glow.gradient.offsets = PackedFloat32Array([0, .45, 1])
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(.5, .5)
	glow.fill_to = Vector2(1, .5)
	glow.width = 128
	glow.height = 128


func frame(e, sleeping = false):
	var side = e.dir.x != 0
	var rear = e.dir == Vector2.UP
	var step = int(e.walk % 26 >= 13)
	match e.kind:
		"boy":
			if sleeping: return "tent"
			if e.swing and not rear: return "boy6" if side else "boy7"
			return "boy" + str((4 if side else (2 if rear else 0)) + step)
		"oldman": return "oldman" + str(1 if side else (2 if rear else 0))
		"orc", "skeletonlord":
			var prefix = "orc" if e.kind == "orc" else ("rage" if e.hp < 50 else "lord")
			return prefix + str(3 if e.swing else (1 if side else (2 if rear else 0)))
		"bat": return "bat" + str(int(e.walk % 16 > 7))
	return e.kind
