extends "res://controller.gd"

const SCREEN = Rect2(0, 0, 1280, 768)
const TITLE_ART = preload("res://title.png")
const TITLE = "M/A Legend"
const BOY = "player/walking/boy_down_1"
const WHITE = Color.WHITE
var lamp: GradientTexture2D


func text(s, x, y, size = 32, color = WHITE, align = HORIZONTAL_ALIGNMENT_LEFT, width = -1):
	var font = asset("font/x12y16pxMaruMonica.ttf")
	draw_string(font, Vector2(x, y), str(s), align, width, size, color)


func center(s, y, size = 48, color = WHITE, offset = 0):
	text(s, offset, y, size, color, HORIZONTAL_ALIGNMENT_CENTER, 1280)


func paragraph(s, x, y, size, spacing):
	for line in s.split("\n"):
		text(line, x, y, size)
		y += spacing


func panel(x, y, w, h):
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.71)
	style.border_color = WHITE
	style.set_border_width_all(5)
	style.set_corner_radius_all(14)
	draw_style_box(style, Rect2(x + 3, y + 3, w - 6, h - 6))


func picture(path, pos, size = Vector2(64, 64), alpha = 1.0):
	draw_texture_rect(asset(path + ".png"), Rect2(pos, size), false, Color(1, 1, 1, alpha))


func icon(kind, x, y, size = 64):
	picture("objects/" + kind, Vector2(x, y), Vector2(size, size))


func sprite(e):
	var k = e.kind
	var direction = DIRECTIONS[DIRS.find(e.dir)]
	var interval = 25 if k in NPCS or k in D.ENEMIES else 13
	var frame = "1" if e.walk % (interval * 2) < interval else "2"
	if k == "boy" and e.idle: frame = "1" if e.idle % 62 < 31 else "2"
	var suffix = "_" + direction + "_" + frame
	if k == "boy":
		if state == "sleep": return "objects/tent"
		if e.swing:
			return "player/attacking/" + gear.folder + "/boy_" + gear.sprite + "_" + direction + ("_1" if e.swing <= gear.windup else "_2")
		if e.guard: return "player/guarding/boy_guard_" + direction
		return "player/walking/boy" + suffix
	if k in D.ENEMIES:
		var phase = "_phase2" if k == "skeletonlord" and e.hp < 50 else ""
		var folder = ("attacking" if e.swing else "walking") + phase
		if e.swing:
			var early = e.swing <= (25 if k == "skeletonlord" else 40)
			suffix = "_attack_" + direction + ("_1" if early else "_2")
		elif k not in ["orc","skeletonlord"]: suffix = "_down_" + frame
		return "monster/" + k + "/" + folder + "/" + k + phase + suffix
	if k in TERRAIN: return "tiles_interactive/" + k
	match k:
		"oldman": return "npc/oldman" + suffix
		"merchant": return "npc/merchant_down_" + frame
		"bigrock": return "npc/bigrock"
		"fireball": return "projectiles/fireball" + suffix
		"rock": return "projectiles/rock_down_1"
	return "objects/" + k


func draw_actor(e, origin):
	var pos = e.pos + origin
	var boss = e.kind == "skeletonlord"
	var size = Vector2.ONE * (320 if boss else 64)
	if e.show_hp and not boss and not e.dead:
		health_bar(pos - Vector2(0, 14), 64, 10, e)
	if e.swing:
		pos += size * e.dir.min(Vector2.ZERO)
		size *= Vector2.ONE + e.dir.abs()
	if not SCREEN.intersects(Rect2(pos, size)): return
	if e.dead and e.dead % 8 < 4: return
	picture(sprite(e), pos, size, 0.3 if e.immune and e.kind not in TERRAIN else 1.0)


func health_bar(pos, w, h, e):
	draw_rect(Rect2(pos - Vector2.ONE, Vector2(w + 2, h + 2)), Color.BLACK)
	draw_rect(Rect2(pos, Vector2(w * float(maxi(0, e.hp)) / D.ENEMIES[e.kind].hp, h)), Color(0.9, 0, 0.1))


func lighting():
	var alpha = clampf(minf(day - 600, 3200 - day) / 1000.0, 0, 1) if area == 0 else 1.0
	if area == 1: alpha = 0
	if state == "sleep": alpha = clampf(minf(time, 220 - time) / 100.0, 0, 1)
	if light < 0: draw_rect(SCREEN, Color(0, 0, 0.1, 0.9 * alpha))
	else:
		if not lamp:
			lamp = GradientTexture2D.new()
			lamp.width = 1280
			lamp.height = 1280
			lamp.gradient = Gradient.new()
			lamp.gradient.colors = PackedColorArray([Color(0, 0, 0.1, 0), Color(0, 0, 0.1, 0.9)])
			lamp.fill = GradientTexture2D.FILL_RADIAL
			lamp.fill_from = Vector2(0.5, 0.5)
			lamp.fill_to = Vector2(0.5 + 250.0 / 1280, 0.5)
		draw_texture(lamp, Vector2(0, -256), Color(1, 1, 1, alpha))
	if area == 0:
		var phase = "Day" if day < 600 else ("Dusk" if day < 1600 else ("Night" if day < 2200 else "Dawn"))
		text(phase, 1152, 704, 50)


func landscape():
	var camera = Vector2(hero.pos.x, camera_y if camera_y else hero.pos.y)
	var origin = CENTER - Vector2(32, 32) - camera
	draw_texture_rect(backgrounds[area], Rect2(origin, Vector2(3200, 3200)), false)
	var sprites = [hero] + shots
	for e in actors:
		if e.kind in TERRAIN: draw_actor(e, origin)
		else: sprites.append(e)
	sprites.sort_custom(func(a, b): return a.pos.y < b.pos.y)
	for e in sprites: draw_actor(e, origin)
	for p in sparks: draw_rect(Rect2(p.pos + origin, Vector2(6, 6)), p.color)
	lighting()


func show_map(small):
	var size = 200 if small else 500
	var pos = Vector2(1030, 50) if small else CENTER - Vector2(250, 250)
	draw_texture_rect(backgrounds[area], Rect2(pos, Vector2.ONE * size), false, Color(1, 1, 1, 0.8 if small else 1))
	picture(BOY, pos + hero.pos * size / 3200.0 - Vector2.ONE * (6 if small else 0), Vector2.ONE * (21 if small else 10))


func hud():
	for i in level + 2:
		var x = 32 + i % 8 * 32
		var y = 32 + floori(i / 8.0) * 32
		icon("heart_blank", x, y, 32)
		if hero.hp > i * 2: icon("heart_full" if hero.hp > i * 2 + 1 else "heart_half", x, y, 32)
	for i in max_mp:
		icon("manacrystal_full" if mana > i else "manacrystal_blank", 27 + i * 25, 96, 32)
	if battle:
		for e in actors:
			if e.kind == "skeletonlord":
				text("Skeleton Lord", 320, 660, 32)
				health_bar(Vector2(320, 675), 640, 20, e)
	var y = 280
	for n in notices.slice(-8):
		text(n[0], 66, y + 2, 28, Color.BLACK)
		text(n[0], 64, y, 28)
		y += 34
	if debug or god_mode:
		var label = "GOD MODE" if god_mode else ""
		if debug: label += "  %s   %s   %d FPS" % [D.MAPS[area], Vector2i(hero.pos / TILE), Engine.get_frames_per_second()]
		text(label, 32, 740, 26)


func list_menu(y, size, space):
	for i in MENUS[state].size():
		var label = MENUS[state][i]
		center(label, y, size)
		if i == cursor:
			var font = asset("font/x12y16pxMaruMonica.ttf")
			text(">", 640 - font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / 2 - 64, y, size)
		y += space


func inventory(shop, active):
	var x = 128 if shop else 832
	panel(x, 64, 384, 320)
	for i in 20:
		var px = x + 20 + i % 5 * 67
		var py = 84 + floori(i / 5.0) * 67
		if not shop and i in [weapon, shield, light]: draw_rect(Rect2(px, py, 64, 64), Color(0.95, 0.68, 0.15))
		if shop and i < D.SHOP.size(): icon(D.SHOP[i], px, py)
		elif not shop and i < bag.size():
			icon(bag[i].kind, px, py)
			if bag[i].amount > 1:
				text(bag[i].amount, px + 36, py + 62, 28, Color.BLACK)
				text(bag[i].amount, px + 34, py + 60, 28)
		if active and i == slot: draw_rect(Rect2(px, py, 64, 64), WHITE, false, 3)
	if not active: return
	panel(x, 396, 384, 192)
	if slot >= (D.SHOP.size() if shop else bag.size()): return
	var item = D.ITEMS[D.SHOP[slot] if shop else bag[slot].kind]
	paragraph("[" + item[1] + "]\n" + item[2], x + 24, 440, 28, 32)
	if state != "bag":
		panel(x, 608, 200, 80)
		icon("coin_bronze", x + 16, 625, 44)
		text(item[0] if shop else item[0] >> 1, x + 78, 662)


func character():
	panel(64, 64, 320, 640)
	var labels = ["Level","Life","Mana","Strength","Dexterity","Attack","Defense","Exp","Next Level","Coin"]
	var values = [level,"%d/%d" % [hero.hp, max_hp],"%d/%d" % [mana, max_mp], level, level, gear.power * level, defense, xp, 5 << (level - 1), coins]
	for i in labels.size():
		text(labels[i], 84, 128 + 32 * i)
		text(values[i], 210, 128 + 32 * i, 32, WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 144)
	for i in 3:
		var index = [weapon, shield, light][i]
		text(["Weapon","Shield","Light"][i], 84, 502 + i * 76)
		if index >= 0: icon(bag[index].kind, 290, 455 + i * 76)
	inventory(false, true)


func options():
	panel(384, 64, 512, 640)
	if state == "confirm":
		center("End the game and return", 168, 34)
		center("to the title screen?", 218, 34)
		list_menu(410, 36, 64)
	elif state == "controls":
		center("Control", 130)
		paragraph("Move\nConfirm/Attack\nGuard\nShoot/Cast\nCharacter\nPause\nMap / Mini Map\nOptions", 428, 200, 28, 50)
		paragraph("WASD / Arrows\nEnter\nSpace\nF / J\nC\nP\nM / V\nEsc", 670, 200, 28, 50)
		center("> Back", 645, 32)
	else:
		center("Options", 136)
		for i in 6:
			var y = 222 + i * 80
			if i == cursor: text(">", 420, y)
			text(MENUS[state][i], 464, y)
			if i == 0: draw_rect(Rect2(758, y - 26, 26, 26), WHITE, fullscreen, 3)
			elif i <= 2:
				draw_rect(Rect2(718, y - 26, 125, 24), WHITE, false, 2)
				draw_rect(Rect2(718, y - 26, 25 * volumes[i - 1], 24), WHITE)


func ending():
	draw_rect(SCREEN, Color(0, 0, 0, clampf((time - 300) / 200.0, 0, 1)))
	if time < 500: return
	if time < 1100:
		var story = ["After the fierce battle with the Skeleton Lord,","the Blue Boy finally found the legendary treasure.","Bue this is not the end of his joureny.","The Blue Boy's adventure has just begun."]
		for i in 4: center(story[i], 200 + i * 70, 38, Color(1, 1, 1, minf(1, (time - 500) / 200.0)))
	elif time < 1580: center(TITLE, 384, 120)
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
	landscape()
	match state:
		"play","pause":
			hud()
			if state == "pause": center("PAUSED", 384, 80)
		"dialogue":
			panel(192, 32, 960, 192)
			paragraph(lines[0].left(time), 256, 96, 24, 38)
		"transition": draw_rect(SCREEN, Color(0, 0, 0, time / 50.0))
		"bag": character()
		"trade":
			panel(192, 32, 960, 192)
			paragraph(D.MERCHANT[0][0], 256, 96, 24, 38)
			panel(496, 250, 288, 260)
			list_menu(320, 36, 64)
		"buy","sell":
			if state == "buy": inventory(true, true)
			inventory(false, state == "sell")
			panel(520, 606, 300, 84)
			text("Your Coin: " + str(coins), 550, 660)
		"options","controls","confirm": options()
		"over":
			draw_rect(SCREEN, Color(0, 0, 0, 0.65))
			center("Game Over", 300, 110)
			list_menu(470, 50, 76)
		"ending": ending()
	if mini and state != "ending": show_map(true)
