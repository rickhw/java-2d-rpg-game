extends Node2D

const D = preload("res://data.gd")
const TILE = 64
const CENTER = Vector2(640, 384)
const DIRS = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
const DIRECTIONS = ["up","down","left","right"]
const NPCS = ["bigrock","oldman","merchant"]
const TERRAIN = ["drytree","destructiblewall","metalplate","trunk"]
const OBSTACLES = ["door","door_iron","chest","chest_opened","drytree","destructiblewall"]
const ASSETS = "res://assets/"
const BOX = {
	"boy": Rect2(8, 16, 48, 40), "oldman": Rect2(8, 16, 48, 48), "bigrock": Rect2(4, 4, 56, 56),
	"chest": Rect2(4, 16, 56, 48), "chest_opened": Rect2(4, 16, 56, 48),
	"greenslime": Rect2(4, 20, 52, 40), "redslime": Rect2(4, 20, 52, 40),
	"bat": Rect2(16, 28, 36, 20), "orc": Rect2(4, 4, 56, 60),
	"skeletonlord": Rect2(48, 48, 224, 272)
}
var backgrounds = []
var tile_ids = []
var grids = []
var resources = {}
var area = 0
var maps = [[], [], [], []]
var actors: Array:
	get: return maps[area]
var hero: Dictionary
var state = "title"
var time = 0
var day = 0
var cleared = false
var battle = false
var camera_y = 0.0
var destination = Vector3i.ZERO
var last_gate = Vector2.INF
var shots = []
var sparks = []
var notices = []
var lines = []
var after_text = "play"
var bag = []
var weapon = 0
var shield = 1
var light = -1
var level = 1
var xp = 0
var coins = 1000
var mana = 4
var max_hp: int:
	get: return 4 + 2 * level
var max_mp: int:
	get: return 3 + level
var gear: Dictionary:
	get: return D.WEAPONS[bag[weapon].kind]
var defense: int:
	get: return level * (2 if bag[shield].kind == "shield_blue" else 1)
var music = AudioStreamPlayer.new()
var volumes = [3, 3]
var track = ""
var god_mode = false


func asset(path):
	if not resources.has(path):
		resources[path] = load(ASSETS + path)
	return resources[path]


func read_maps():
	backgrounds.clear()
	tile_ids.clear()
	grids.clear()
	var info = FileAccess.get_file_as_string(ASSETS + "maps_v2/tiledata.txt").replace("\r","").split("\n", false)
	for map_name in D.MAPS:
		var grid = AStarGrid2D.new()
		grid.region = Rect2i(0, 0, 50, 50)
		grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
		grid.update()
		var image = Image.create(50, 50, false, Image.FORMAT_RGBA8)
		var ids = []
		var rows = FileAccess.get_file_as_string(ASSETS + "maps_v2/" + map_name + ".txt").strip_edges().split("\n")
		for y in 50:
			var row = rows[y].strip_edges().split(" ", false)
			ids.append([])
			for x in 50:
				var id = int(row[x])
				ids[y].append(id)
				grid.set_point_solid(Vector2i(x, y), info[id * 2 + 1] == "true")
				var color = Color("6b925f")
				if id == 0: color = Color("101c25")
				elif id == 16: color = Color("254f46")
				elif id >= 18 and id <= 31: color = Color("28728a")
				elif id == 32: color = Color("34424f")
				elif id >= 33 and id != 34: color = Color("ffb54c")
				elif id >= 3: color = Color("dbbc82")
				image.set_pixel(x, y, color)
		tile_ids.append(ids)
		backgrounds.append(ImageTexture.create_from_image(image))
		grids.append(grid)


func sound(id):
	var fx = AudioStreamPlayer.new()
	add_child(fx)
	fx.stream = asset("sound/" + id + ".wav")
	fx.volume_db = gain(1)
	fx.finished.connect(fx.queue_free)
	fx.play()


func gain(i):
	return [-80, -20, -12, -5, 1, 6][volumes[i]]


func song(id):
	if track == id: return
	track = id
	music.stop()
	if id != "":
		music.stream = asset("bgm/" + id + ".wav")
		music.volume_db = gain(0)
		music.play()


func actor(kind, pos):
	return {kind = kind, pos = pos, dir = Vector2.DOWN, idle = 0, walk = 0, swing = 0, hp = 1, immune = 0,
		stun = 0, push = Vector2.ZERO, pushed = 0, guard = 0, chase = false, ai = 0, cooldown = 0,
		dead = 0, talk = 0, loot = "", linked = false, show_hp = 0}


func spawn(group = "all"):
	for zone in maps:
		zone.assign(zone.filter(func(e): return not belongs(e.kind, group)))
	for entry in D.SPAWNS:
		var kind = entry[1]
		if not belongs(kind, group) or (kind == "skeletonlord" and cleared): continue
		var e = actor(kind, Vector2(entry[2], entry[3]) * TILE)
		if kind in D.ENEMIES: e.hp = D.ENEMIES[kind].hp
		if entry.size() > 4: e.loot = entry[4]
		if kind == "drytree": e.hp = 2
		if kind == "destructiblewall": e.hp = 3
		maps[entry[0]].append(e)


func belongs(kind, group):
	return group == "all" or (group == "enemies" and kind in D.ENEMIES) or (group == "npc" and kind in NPCS)


func start(retry = false):
	day = 0
	if not retry:
		level = 1
		xp = 0
		coins = 1000
		bag = [{kind = "sword_normal", amount = 1}, {kind = "shield_wood", amount = 1}]
		weapon = 0
		shield = 1
		light = -1
		cleared = false
		spawn()
	else:
		maps[3] = maps[3].filter(func(e): return e.kind != "door_iron" or e.pos.y != 28 * TILE)
		spawn("npc")
		spawn("enemies")
	hero = actor("boy", Vector2(23, 21) * TILE)
	hero.hp = max_hp
	mana = max_mp
	area = 0
	battle = false
	last_gate = Vector2.INF
	camera_y = 0
	notices.clear()
	shots.clear()
	sparks.clear()
	state = "play"
	song(D.MUSIC[area])


func body(e) -> Rect2:
	var rect: Rect2 = BOX.get(e.kind, Rect2(0, 0, 64, 64))
	rect.position += e.pos
	return rect


func solid(rect):
	var a = Vector2i(rect.position.floor() / TILE)
	var b = Vector2i((rect.end - Vector2.ONE) / TILE)
	if rect.position.x < 0 or rect.position.y < 0 or b.x >= 50 or b.y >= 50: return true
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			if grids[area].is_point_solid(Vector2i(x, y)): return true
	return false


func move_actor(e, step):
	var target = body(e)
	target.position += step
	if solid(target): return false
	if not is_same(e, hero) and target.intersects(body(hero)): return false
	for other in actors:
		if is_same(e, other) or other.dead: continue
		if other.kind in OBSTACLES or other.kind in NPCS or other.kind in D.ENEMIES:
			if not target.intersects(body(other)): continue
			if is_same(e, hero) and other.kind == "bigrock" and move_actor(other, e.dir * 4):
				plates(other)
			return false
	e.pos += step
	return true


func plates(rock):
	var linked = false
	var count = 0
	for e in actors:
		if e.kind == "metalplate":
			var offset = (e.pos - rock.pos).abs()
			if max(offset.x, offset.y) < 8: linked = true
		if e.kind == "bigrock" and e.linked and not is_same(e, rock): count += 1
	if linked and not rock.linked: sound("unlock")
	rock.linked = linked
	if linked and count == 2: open_gate()


func open_gate():
	for e in actors.duplicate():
		if e.kind == "door_iron":
			actors.erase(e)
			sound("dooropen")


func say(dialogue, next = "play"):
	lines = dialogue.duplicate()
	state = "dialogue"
	time = 0
	after_text = next


func notify(message):
	notices.append([message, 180])


func give(kind):
	if kind in D.STACK:
		for item in bag:
			if item.kind == kind:
				item.amount += 1
				return true
	if bag.size() >= 20: return false
	bag.append({kind = kind, amount = 1})
	return true


func remove_item(index):
	bag[index].amount -= 1
	if bag[index].amount > 0: return
	bag.remove_at(index)
	if weapon > index: weapon -= 1
	if shield > index: shield -= 1
	if light > index: light -= 1


func near_event():
	var rect = body(hero)
	var tile = (rect.get_center() / TILE).floor()
	if not rect.intersects(Rect2(tile * TILE + Vector2(23, 23), Vector2(2, 2))): return Vector3i(-1, -1, -1)
	return Vector3i(area, int(tile.x), int(tile.y))


func events():
	var event = near_event()
	if hero.pos.distance_to(last_gate) > TILE: last_gate = Vector2.INF
	if event in D.PORTALS and last_gate == Vector2.INF:
		destination = D.PORTALS[event]
		state = "transition"
		time = 0
		sound("stairs")
	elif event == Vector3i(3, 25, 27) and not cleared and not battle:
		battle = true
		actors.append(actor("door_iron", Vector2(25, 28) * TILE))
		sound("dooropen")
		song("FinalBattle")
		state = "intro"
		camera_y = hero.pos.y


func arrive():
	if D.MUSIC[area] != D.MUSIC[destination.x]: spawn("npc")
	area = destination.x
	hero.pos = Vector2(destination.y, destination.z) * TILE
	last_gate = hero.pos
	spawn("enemies")
	shots.clear()
	sparks.clear()
	song(D.MUSIC[area])
	state = "play"


func facing(kinds):
	var reach = body(hero)
	reach.position += hero.dir * 32
	for e in actors:
		if e.kind in kinds and reach.intersects(body(e)): return e
	return null


func interact():
	if hero.dir == Vector2.UP:
		match near_event():
			Vector3i(0, 23, 12):
				hero.hp = max_hp
				mana = max_mp
				sound("coin")
				var saved = save_game()
				say(["You drink the water. \nYour life and mana have been recovered.\n" + ("(The progress has been saved)" if saved else "(Save failed)"),"Damn, this is good water."])
				return true
			Vector3i(1, 12, 9):
				say(D.MERCHANT[0],"trade")
				return true
	var e = facing(NPCS + ["door","door_iron","chest","chest_opened"])
	if not e: return false
	match e.kind:
		"oldman":
			e.dir = -hero.dir
			say(D.STEVE[e.talk])
			e.talk = (e.talk + 1) % D.STEVE.size()
		"merchant": say(D.MERCHANT[0],"trade")
		"bigrock": say(["It's a big rock."])
		"door": say(["You need a key to open this."])
		"door_iron": say(["It won't budge. \nPerhaps there's a key?"])
		"chest_opened": say(["It's empty."])
		"chest":
			var item = D.ITEMS[e.loot][1]
			var msg = "You open the chest and find a " + item + "!\n"
			if give(e.loot):
				e.kind = "chest_opened"
				sound("unlock")
				say([msg + "You obtain the " + item + "!"])
			else: say([msg + "... But you cannot carry any more!"])
	return true


func collect():
	for e in actors.duplicate():
		if not body(hero).intersects(body(e)): continue
		match e.kind:
			"blueheart":
				song("")
				say(D.ENDING,"ending")
			"coin_bronze":
				coins += 1
				sound("coin")
				notify("Coin +1")
			"heart_full":
				hero.hp = min(max_hp, hero.hp + 2)
				sound("powerup")
				notify("Life +2")
			"manacrystal_full":
				mana = min(max_mp, mana + 1)
				sound("powerup")
				notify("Mana +1")
			_:
				if not e.kind in D.ITEMS: continue
				if not give(e.kind):
					if notices.is_empty(): notify("You cannot carry any more!")
					continue
				notify("Got a " + D.ITEMS[e.kind][1] + "!")
				sound("coin")
		actors.erase(e)


func use_item(index):
	var kind = bag[index].kind
	if kind in D.WEAPONS: weapon = index
	elif kind.begins_with("shield"): shield = index
	elif kind == "lantern": light = -1 if light == index else index
	elif kind in D.STACK:
		match kind:
			"key":
				var door = facing(["door"])
				if not door:
					say(["What are you doing? Nothing happened."])
					return
				actors.erase(door)
				sound("unlock")
				say(["You use the Key and open the door"])
			"potion_red":
				hero.hp = min(max_hp, hero.hp + 5)
				sound("powerup")
				say(["You drink the Red Potion!\nYour life has been recovered by 5."])
			"tent":
				sound("sleep")
				hero.hp = max_hp
				mana = max_mp
				state = "sleep"
				time = 0
		remove_item(index)

var save_path = "user://save.dat"


func save_game():
	var file = FileAccess.open(save_path, FileAccess.WRITE)
	if not file: return false
	file.store_var([1, hero, maps, bag, weapon, shield, light, level, xp, coins, mana, day, cleared])
	file.flush()
	return file.get_error() == OK


func load_game():
	var file = FileAccess.open(save_path, FileAccess.READ)
	if not file: return false
	var data = file.get_var()
	if not data is Array or data.size() != 13 or data[0] != 1: return false
	start()
	hero = data[1]
	maps = data[2]
	bag = data[3]
	weapon = data[4]
	shield = data[5]
	light = data[6]
	level = data[7]
	xp = data[8]
	coins = data[9]
	mana = data[10]
	day = data[11]
	cleared = data[12]
	return true
