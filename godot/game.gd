extends "res://controller.gd"

const SCREEN = Rect2(0, 0, 1280, 768)
const TITLE_ART = preload("res://title.png")
const TITLE = "M/A Legend"
const GOLD = Color("ffcf78")
const CREAM = Color("fff1d2")
const CYAN = Color("86e7df")
const WHITE = Color.WHITE
var art = preload("res://art/atlas.gd").new()
var stage = preload("res://art/stage.gd").new()


func _ready():
	super()
	add_child(stage)
	stage.setup(self, art)


func _process(delta):
	stage.update_view(delta)


func text(s, x, y, size = 32, color = WHITE, align = HORIZONTAL_ALIGNMENT_LEFT, width = -1):
	var font = asset("font/x12y16pxMaruMonica.ttf")
	draw_string(font, Vector2(x, y), str(s), align, width, size, color)


func center(s, y, size = 48, color = WHITE, offset = 0):
	text(s, offset, y, size, color, HORIZONTAL_ALIGNMENT_CENTER, 1280)


func paragraph(s, x, y, size, spacing):
	for line in s.split("\n"):
		text(line, x, y, size)
		y += spacing


func diamond(x, y, radius = 5, color = GOLD):
	draw_colored_polygon(PackedVector2Array([Vector2(x - radius, y), Vector2(x, y - radius),
		Vector2(x + radius, y), Vector2(x, y + radius)]), color)


func rule(x, y, length):
	draw_line(Vector2(x, y), Vector2(x + length, y), Color(GOLD, .43), 1)
	diamond(x + length * .5, y, 4)


func panel(x, y, w, h):
	var box = Rect2(x, y, w, h)
	draw_rect(box.grow(4), Color(.01, .02, .04, .57))
	draw_rect(box, Color("0a1c25f6"))
	draw_rect(box, Color("b99054"), false, 2)
	draw_rect(box.grow(-5), Color("665b43"), false, 1)
	for i in [x + 5, x + w - 5]:
		for j in [y + 5, y + h - 5]:
			diamond(i, j, 5)
			diamond(i, j, 2, Color("713c1f"))


func icon(kind, x, y, size = 64):
	draw_texture_rect(art.frames[kind], Rect2(x, y, size, size), false)


func show_map(small):
	var side = 188 if small else 578
	var pos = Vector2(1055, 38) if small else Vector2(351, 106)
	var first = Vector2.ZERO
	var span = 50.
	if not small:
		draw_texture_rect(TITLE_ART, SCREEN, false, Color(.17, .24, .3))
		center(["World","Merchant's Lodge","Dungeon   I","Dungeon   II"][area], 66, 46, GOLD)
		center("M    Return", 742, 25)
	if area == 1:
		first = Vector2(7, 4)
		span = 11.
	elif small:
		span = 20.
		first = (hero.pos / 64. - Vector2(10, 10)).floor().clamp(Vector2.ZERO, Vector2(30, 30))
	panel(pos.x - 13, pos.y - 13, side + 26, side + 26)
	var step = side / span
	draw_texture_rect_region(backgrounds[area], Rect2(pos, Vector2.ONE * side), Rect2(first, Vector2.ONE * span))
	for y in range(int(first.y), int(first.y + span)):
		for x in range(int(first.x), int(first.x + span)):
			var id = tile_ids[area][y][x]
			var point = pos + (Vector2(x, y) - first + Vector2(.5, .5)) * step
			if id == 16:
				var hue = Color("49734e") if (x + y) % 3 else Color("729553")
				draw_circle(point, step * .43, hue)
				draw_circle(point - Vector2(.07, .09) * step, step * .25, hue.lightened(.13))
			elif id in [33, 36, 37]:
				draw_circle(point, step * 1.36, Color("142d35"))
				icon("shop" if id == 33 else "cave", point.x - step, point.y - step, step * 2)
			elif id in [18, 19] and (x * 13 + y * 11) % 23 == 0:
				draw_arc(point, step * .61, .4, 2.8, 8, Color("65baba"), 1.)
			elif id >= 20 and id <= 31:
				draw_circle(point, step * .36, Color("449e9c"))
			elif id == 3: draw_circle(point, step * .39, Color("edce94"))
			elif id == 32: draw_rect(Rect2(point - Vector2.ONE * step * .47, Vector2.ONE * step * .94), Color("415260"))
	var loc = pos + (hero.pos / 64. + Vector2(.5, .5) - first) * step
	draw_circle(loc, 9, Color("11232b"))
	draw_circle(loc, 7, GOLD)
	draw_circle(loc, 4, Color("2976d1"))
	draw_line(loc, loc + hero.dir * 12, CREAM, 3)


func hud():
	var extra = floori((level + 1) / 8.) * 30
	var width = max(124, min(8, level + 2) * 32, max_mp * 23)
	panel(23, 22, width + 96, 88 + extra)
	icon("boy0", 26, 30, 69)
	for i in level + 2:
		var x = 101 + i % 8 * 32
		var y = 33 + floori(i / 8.) * 30
		draw_texture_rect(art.frames.heart_full, Rect2(x, y, 30, 30), false, Color(.29, .29, .35))
		if hero.hp > i * 2 + 1: icon("heart_full", x, y, 30)
		elif hero.hp > i * 2: draw_texture_rect_region(art.frames.heart_full, Rect2(x, y, 15, 30), Rect2(0, 0, 154, 307))
	for i in max_mp:
		draw_texture_rect(art.frames.manacrystal_full, Rect2(103 + i * 23, 68 + extra, 26, 26), false, WHITE if mana > i else Color(.29, .29, .35))
	if area == 0 and not debug and not god_mode:
		var phase = "Day" if day < 600 else ("Dusk" if day < 1600 else ("Night" if day < 2200 else "Dawn"))
		panel(1105, 689, 150, 53)
		if phase == "Night":
			draw_circle(Vector2(1136, 715), 11, CYAN)
			draw_circle(Vector2(1141, 711), 10, Color("0a1c25"))
		else:
			draw_circle(Vector2(1136, 715), 8, GOLD)
			for i in 8:
				var v = Vector2.RIGHT.rotated(i * PI / 4)
				draw_line(Vector2(1136, 715) + v * 10, Vector2(1136, 715) + v * 14, GOLD, 2)
		text(phase, 1163, 724, 28, CREAM)
	if battle:
		for e in actors:
			if e.kind != "skeletonlord": continue
			panel(300, 648, 680, 93)
			center("Skeleton Lord", 689, 32, GOLD)
			draw_rect(Rect2(325, 703, 630, 14), Color("431b2b"))
			draw_rect(Rect2(325, 703, 630 * maxf(0, e.hp / 100.), 14), Color("df4850"))
			draw_rect(Rect2(325, 703, 630 * maxf(0, e.hp / 100.), 4), Color("ff947b"))
	var y = 167 + extra
	for n in notices.slice(-7):
		var w = asset("font/x12y16pxMaruMonica.ttf").get_string_size(n[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		draw_rect(Rect2(24, y - 26, w + 50, 35), Color("0a1c25ce"))
		diamond(40, y - 9, 4)
		text(n[0], 57, y, 26, CREAM)
		y += 39
	if debug or god_mode:
		var label = "GOD MODE" if god_mode else ""
		if debug: label += "  %s   %s   %d FPS" % [D.MAPS[area], Vector2i(hero.pos / TILE), Engine.get_frames_per_second()]
		text(label, 32, 740, 26)


func list_menu(y, size, space):
	for i in MENUS[state].size():
		if i == cursor:
			draw_rect(Rect2(523, y - size + 3, 234, size + 12), Color("324048"))
			diamond(541, y - size * .34, 6)
			diamond(739, y - size * .34, 6)
		center(MENUS[state][i], y, size, GOLD if i == cursor else CREAM)
		y += space


func inventory(shop, active):
	var x = 110 if shop else 776
	panel(x, 53, 394, 387)
	text("Merchant" if shop else "Inventory", x + 30, 106, 38, GOLD)
	rule(x + 28, 124, 338)
	for i in 20:
		var px = x + 29 + i % 5 * 68
		var py = 144 + floori(i / 5.) * 68
		var equipped = not shop and i in [weapon, shield, light]
		var selected = active and i == slot
		var box = Rect2(px, py, 63, 63)
		draw_rect(box, Color("51402c") if selected else (Color("174541") if equipped else Color("152d36")))
		draw_rect(box, GOLD if selected else (CYAN if equipped else Color("405055")), false, 3 if selected else 1)
		if shop and i < D.SHOP.size(): icon(D.SHOP[i], px + 6, py + 6, 51)
		elif not shop and i < bag.size():
			icon(bag[i].kind, px + 6, py + 6, 51)
			if equipped: diamond(px + 7, py + 7, 4, CYAN)
			if bag[i].amount > 1:
				text(bag[i].amount, px + 40, py + 58, 24, Color.BLACK)
				text(bag[i].amount, px + 38, py + 56, 24)
	if not active: return
	panel(x, 453, 394, 182)
	if slot >= (D.SHOP.size() if shop else bag.size()):
		text("Empty slot", x + 28, 500, 28, CREAM)
		return
	var item = D.ITEMS[D.SHOP[slot] if shop else bag[slot].kind]
	text(item[1], x + 28, 500, 31, GOLD)
	paragraph(item[2], x + 28, 541, 26, 31)
	if state != "bag":
		icon("coin_bronze", x + 273, 471, 30)
		text(item[0] if shop else item[0] >> 1, x + 311, 496, 26, GOLD)
	text("Enter   " + ("Buy" if shop else ("Sell" if state == "sell" else "Equip / Use")), x + 14, 686, 25, CREAM)
	text("Esc   Back", x + 277, 686, 25, CREAM)


func character():
	panel(110, 53, 394, 652)
	icon("boy0", 124, 72, 105)
	text("Blue Boy", 246, 114, 39, GOLD)
	text("Level  " + str(level), 247, 153, 27, CYAN)
	rule(142, 190, 330)
	var labels = ["Life","Mana","Strength","Dexterity","Attack","Defense","Exp","Next Level","Coin"]
	var values = ["%d / %d" % [hero.hp, max_hp],"%d / %d" % [mana, max_mp], level, level, gear.power * level, defense, xp, 5 << (level - 1), coins]
	for i in labels.size():
		text(labels[i], 145, 230 + 36 * i, 28, CREAM)
		text(values[i], 300, 230 + 36 * i, 28, CYAN if i < 2 else GOLD, HORIZONTAL_ALIGNMENT_RIGHT, 166)
	rule(142, 543, 330)
	for i in 3:
		var index = [weapon, shield, light][i]
		var x = 157 + i * 116
		text(["Weapon","Shield","Light"][i], x - 18, 590, 24, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 104)
		if index >= 0: icon(bag[index].kind, x, 607, 63)
		else: diamond(x + 32, 638, 4, Color("57736d"))
	inventory(false, true)


func options():
	panel(367, 64, 546, 640)
	if state == "confirm":
		center("End the game and return", 209, 34, GOLD)
		center("to the title screen?", 258, 34, GOLD)
		rule(440, 318, 400)
		list_menu(410, 36, 64)
	elif state == "controls":
		center("Controls", 130, 44, GOLD)
		rule(410, 155, 460)
		paragraph("Move\nConfirm/Attack\nGuard\nShoot/Cast\nCharacter\nPause\nMap / Mini Map\nOptions", 424, 205, 28, 49)
		for i in 8:
			text(["WASD / Arrows","Enter","Space","F / J","C","P","M / V","Esc"][i], 667, 205 + i * 49, 28, CYAN, HORIZONTAL_ALIGNMENT_RIGHT, 186)
		center("Back", 645, 32, GOLD)
	else:
		center("Options", 135, 44, GOLD)
		rule(410, 160, 460)
		for i in 6:
			var y = 229 + i * 80
			if i == cursor:
				draw_rect(Rect2(396, y - 39, 488, 54), Color("234047"))
				diamond(423, y - 11)
			text(MENUS[state][i], 451, y, 32, GOLD if i == cursor else CREAM)
			if i == 0: text("On" if fullscreen else "Off", 780, y, 30, CYAN)
			elif i <= 2:
				for j in 5:
					draw_rect(Rect2(704 + j * 27, y - 22, 22, 17), CYAN if j < volumes[i - 1] else Color("43545b"))


func dialogue(message):
	panel(127, 534, 1026, 194)
	var portrait = "boy0"
	if area == 1 or state == "trade": portrait = "merchant"
	elif camera_y: portrait = "lord0"
	elif message in D.ENDING: portrait = "blueheart"
	else:
		for group in D.STEVE:
			if message in group: portrait = "oldman0"
	icon(portrait, 150, 558, 136)
	draw_line(Vector2(309, 562), Vector2(309, 700), Color(GOLD, .45), 1)
	paragraph(message.left(time) if state == "dialogue" else message, 341, 591, 26, 39)
	diamond(1114, 692 + 3 * sin(time * .09), 6)


func ending():
	draw_rect(SCREEN, Color(0, 0, 0, clampf((time - 300) / 200.0, 0, 1)))
	if time < 500: return
	draw_texture_rect(TITLE_ART, SCREEN, false, Color(.2, .25, .34, minf(1., (time - 500) / 150.)))
	if time < 1580: icon("blueheart", 598, 53, 84)
	if time < 1100:
		var story = ["After the fierce battle with the Skeleton Lord,","the Blue Boy finally found the legendary treasure.","But this is not the end of his journey.","The Blue Boy's adventure has just begun."]
		for i in 4: center(story[i], 200 + i * 70, 38, Color(1, 1, 1, minf(1, (time - 500) / 200.0)))
	elif time < 1580: center(TITLE, 384, 120, GOLD)
	else:
		var y = 384 - maxi(0, time - 2060)
		for line in ("Program/Music/Art/Story\nRyiSnow" + "\n".repeat(11) + "Special Thanks\nSomeone\nSomeone\nSomeone\nThank you for playing!").split("\n"):
			center(line, y, 38)
			y += 40


func draw_title():
	draw_texture_rect(TITLE_ART, SCREEN, false)
	var gold = Color("ffcf76")
	var ivory = Color("fff5d9")
	var seconds = time / 60.0
	# Fireflies in the shadows along the edge of the clearing.
	for i in 28:
		var phase = seconds * 0.8 + i * 2.4
		var pos = Vector2(35 + (i * 137) % 670, 80 + (i * 213) % 600)
		pos += Vector2(12 * cos(phase), 16 * sin(phase * 0.7))
		var pulse = 0.5 + 0.5 * sin(phase)
		draw_circle(pos, 5, Color(gold, 0.09 * pulse))
		draw_circle(pos, 1.5, Color(gold, 0.85 * pulse))

	var lettering = asset("font/Purisa Bold.ttf")
	draw_string(lettering, Vector2(78, 270), TITLE, HORIZONTAL_ALIGNMENT_LEFT, -1, 64, Color("00161c"))
	draw_string(lettering, Vector2(76, 266), TITLE, HORIZONTAL_ALIGNMENT_LEFT, -1, 64, ivory)
	draw_line(Vector2(87, 313), Vector2(235, 313), gold)
	draw_line(Vector2(267, 313), Vector2(415, 313), gold)
	draw_set_transform(Vector2(251, 313), PI / 4)
	draw_rect(Rect2(-5, -5, 10, 10), gold)
	draw_set_transform(Vector2.ZERO)

	for i in MENUS.title.size():
		var y = 404 + 66 * i
		var selected = i == cursor
		if selected:
			var x = 124 + 4 * sin(seconds * 3)
			draw_colored_polygon(PackedVector2Array([
				Vector2(x, y - 24), Vector2(x + 15, y - 14),
				Vector2(x, y - 4), Vector2(x + 4, y - 14)
			]), gold)
		text(MENUS.title[i], 162, y, 40, gold if selected else ivory)
	if title_error: text(title_error, 99, 615, 28, ivory)


func _draw():
	if state == "title":
		draw_title()
		return
	if state == "map":
		show_map(false)
		return
	if state in ["options","controls","confirm","buy","sell","bag","over","trade","pause"]: draw_rect(SCREEN, Color(.01, .035, .07, .46))
	match state:
		"play": hud()
		"pause":
			panel(390, 274, 500, 210)
			center("Paused", 371, 58, GOLD)
			center("P    Resume", 436, 29, CREAM)
		"dialogue": dialogue(lines[0])
		"transition": draw_rect(SCREEN, Color(0, 0, 0, time / 50.))
		"bag": character()
		"trade":
			dialogue(D.MERCHANT[0][0])
			panel(489, 191, 302, 261)
			list_menu(267, 36, 65)
		"buy","sell":
			if state == "buy": inventory(true, true)
			inventory(false, state == "sell")
			panel(534, 53, 212, 78)
			icon("coin_bronze", 561, 72, 39)
			text(coins, 619, 103, 31, GOLD)
		"options","controls","confirm": options()
		"over":
			panel(365, 171, 550, 426)
			center("Game Over", 294, 76, GOLD)
			rule(418, 342, 444)
			list_menu(430, 42, 78)
		"ending": ending()
	if mini and state == "play": show_map(true)
