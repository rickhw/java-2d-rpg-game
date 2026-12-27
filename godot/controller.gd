extends "res://combat.gd"

const MENUS = {
	"title":["NEW GAME","LOAD GAME","QUIT"],
	"trade":["Buy","Sell","Leave"],
	"options":["Full Screen","Music","Sound Effect","Control","End Game","Back"],
	"confirm":["Yes","No"],
	"over":["Retry","Quit"]
}
var cursor = 0
var slot = 0
var mini = false
var debug = false
var fullscreen = false
var title_error = ""
var config_path = "user://settings.cfg"


func _ready():
	add_child(music)
	music.finished.connect(func():
		if track != "" and track != "fanfare": music.play())
	read_maps()
	var config = ConfigFile.new()
	if config.load(config_path) == OK:
		volumes = config.get_value("audio","volumes", [3, 3])
		fullscreen = config.get_value("display","full", false)
		apply_screen()


func apply_screen():
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


func settings():
	var config = ConfigFile.new()
	config.set_value("audio","volumes", volumes)
	config.set_value("display","full", fullscreen)
	config.save(config_path)
	music.volume_db = gain(0)


func menu(next, index = 0):
	state = next
	cursor = index
	slot = 0
	title_error = ""
	if next == "title":
		song("")
		music.stream_paused = false


func choose():
	match state:
		"title":
			match cursor:
				0: start()
				1:
					if not load_game(): title_error = "No saved game found."
				2: get_tree().quit()
		"trade":
			if cursor == 2: say(D.MERCHANT[1])
			else: menu("buy" if cursor == 0 else "sell")
		"options":
			match cursor:
				0:
					fullscreen = not fullscreen
					apply_screen()
					settings()
				3: menu("controls")
				4: menu("confirm")
				5: menu("play")
		"confirm":
			if cursor == 0: menu("title")
			else: menu("options", 4)
		"over":
			if cursor == 0: start(true)
			else: menu("title")


func transaction():
	if state == "buy":
		if slot >= D.SHOP.size(): return
		var kind = D.SHOP[slot]
		var price = D.ITEMS[kind][0]
		if coins < price: say(D.MERCHANT[2],"trade")
		elif not give(kind): say(D.MERCHANT[3],"trade")
		else:
			coins -= price
			sound("coin")
	elif slot < bag.size():
		if state == "bag": use_item(slot)
		elif slot in [weapon, shield, light]: say(D.MERCHANT[4],"trade")
		else:
			coins += D.ITEMS[bag[slot].kind][0] >> 1
			remove_item(slot)
			sound("coin")


func _input(event):
	if not event is InputEventKey or not event.pressed: return
	var key = event.keycode
	var enter = key in [KEY_ENTER, KEY_KP_ENTER]
	var dx = int(key in [KEY_D, KEY_RIGHT]) - int(key in [KEY_A, KEY_LEFT])
	var dy = int(key in [KEY_S, KEY_DOWN]) - int(key in [KEY_W, KEY_UP])
	if event.echo and not (dx or dy): return
	if key == KEY_R: read_maps()
	if state in MENUS:
		if dy:
			cursor = posmod(cursor + dy, MENUS[state].size())
			if state == "title": title_error = ""
			sound("cursor")
		if enter: choose()
		elif state == "options":
			if key == KEY_ESCAPE: menu("play")
			elif dx and cursor in [1, 2]:
				volumes[cursor - 1] = clampi(volumes[cursor - 1] + dx, 0, 5)
				settings()
				sound("cursor")
		elif state == "confirm" and key == KEY_ESCAPE: menu("options", 4)
		elif state == "trade" and key == KEY_ESCAPE: say(D.MERCHANT[1])
		return
	match state:
		"play":
			match key:
				KEY_C: menu("bag")
				KEY_M: state = "map"
				KEY_V: mini = not mini
				KEY_T: debug = not debug
				KEY_Z: spawn("enemies")
				KEY_X: god_mode = not god_mode
				KEY_ESCAPE: menu("options")
				KEY_P:
					state = "pause"
					music.stream_paused = true
			if enter and not hero.swing and not hero.guard and not hero.pushed and not interact():
				hero.swing = 1
				sound("swingweapon")
		"map":
			if key == KEY_M: state = "play"
		"pause":
			if key == KEY_P:
				music.stream_paused = false
				state = "play"
		"controls":
			if enter or key == KEY_ESCAPE: menu("options", 3)
		"dialogue":
			if enter:
				lines.pop_front()
				time = 0
				if lines.is_empty():
					menu(after_text)
					camera_y = 0
					if state == "ending": song("fanfare")
		"bag","buy","sell":
			if dx or dy:
				slot = clampi(slot % 5 + dx, 0, 4) + 5 * clampi(floori(slot / 5.0) + dy, 0, 3)
				sound("cursor")
			if enter: transaction()
			elif key == KEY_ESCAPE or (state == "bag" and key == KEY_C):
				if state == "bag": menu("play")
				else: menu("trade", int(state == "sell"))
		"ending":
			if time >= 1960 and enter: menu("title")


func _physics_process(_delta):
	time += 1
	match state:
		"play":
			play_tick()
			if state == "over": cursor = 0
		"transition":
			if time >= 50: arrive()
		"intro":
			camera_y -= 2
			if camera_y <= 16 * TILE: say(D.BOSS)
		"dialogue":
			if time <= lines[0].length() and time % 3 == 1: sound("speak")
		"sleep":
			if time >= 220:
				day = 0
				state = "play"
		"ending":
			if time == 1100: song("BlueBoyAdventure")
	queue_redraw()
