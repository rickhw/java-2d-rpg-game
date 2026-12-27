extends SceneTree

# Run after importing the project. Keep saves isolated from normal play.
var game
var failures = 0
var checks = 0


func _initialize():
	call_deferred("run")


func check(ok, description):
	checks += 1
	if not ok:
		failures += 1
		push_error(description)


func press(key):
	var event = InputEventKey.new()
	event.keycode = key
	event.pressed = true
	game._input(event)


func tick(count):
	for i in count: game._physics_process(1.0 / 60)


func find_actor(kind, pos = Vector2.INF):
	for e in game.actors:
		if e.kind == kind and (pos == Vector2.INF or e.pos == pos * 64): return e
	return null


func stand(x, y, dir = Vector2.UP):
	game.hero.pos = Vector2(x, y) * 64
	game.hero.dir = dir


func portal(x, y, area):
	stand(x, y)
	game.events()
	check(game.state == "transition","enter portal at " + str(game.hero.pos))
	tick(50)
	check(game.area == area and game.state == "play","arrive in area " + str(area))
	game.events()
	check(game.state == "play","prevent immediate return")


func test_stage():
	var stage = game.stage
	var spawn = game.hero.pos
	var original_bag = game.bag.duplicate(true)
	for i in game.D.MAPS.size():
		game.area = i
		game.hero.pos = [Vector2(23, 21), Vector2(12, 13), Vector2(9, 41), Vector2(25, 22)][i] * 64
		stage.update_view()
		check(stage.zone == i and stage.geometry.visible, "active 3D stage")
		check(stage.tiles == game.tile_ids[i], "stage uses gameplay tiles")
		var feet = game.hero.pos / 64. + Vector2(.5, .94)
		check(game.SCREEN.has_point(stage.project(feet)), "player on screen")
		check(stage.scale_at(feet) > stage.scale_at(feet - Vector2(0, 3)), "perspective")
		var missing = stage.props.filter(func(item): return item.key != "exit" and not game.art.frames.has(item.key))
		check(missing.is_empty(), "all props have atlas frames")
		var walls = 0
		for y in 50:
			for x in 50:
				if stage.tiles[y][x] == 32: walls += 1
		check(walls > 0, "masonry tiles")
	game.area = 0
	game.hero.pos = spawn
	stage.update_view()
	var old_tiles = stage.tiles
	game.read_maps()
	stage.update_view()
	check(not is_same(old_tiles, stage.tiles), "reload refreshes stage")
	game.state = "map"
	stage.update_view()
	check(not stage.visible and not stage.geometry.visible, "map hides stage")
	game.state = "play"
	stage.update_view()
	check(game.bag == original_bag and game.hero.pos == spawn, "rendering preserves gameplay state")


func test_tree_occlusion():
	var stage = game.stage
	var spawn = game.hero.pos
	stand(23, 22, Vector2.RIGHT)
	for i in 72:
		if not game.move_actor(game.hero, Vector2(5, 0)): break
	check(game.hero.pos == Vector2(23 * 64 + 360, 22 * 64), "walk behind the forest canopy")
	var row = stage.props.filter(func(p): return p.key in stage.TREES and floori(p.foot.y) == 23)
	var expected = row.duplicate()
	row.reverse()
	row.sort_custom(stage.behind)
	check(row.size() > 1 and row == expected, "same-row crowns keep world order")
	var feet = game.hero.pos / 64.0 + Vector2(.5, .94)
	var tree = row.filter(func(p): return absf(p.foot.x - feet.x) < .5)
	check(not tree.is_empty() and stage.behind({foot = feet}, tree[0]), "foreground tree draws over hero")
	game.hero.pos = spawn
	game.hero.dir = Vector2.DOWN


func test_art():
	check(game.art.frames.size() == 80, "atlas frame count")
	for name in game.D.ITEMS.keys() + ["heart_full","manacrystal_full","rock","fireball","chest_opened","trunk"]:
		check(game.art.frames.has(name), "missing " + name)
	for texture in game.art.SHEETS:
		check(texture.get_size().x == texture.get_size().y and texture.get_image().detect_alpha() != Image.ALPHA_NONE, "square transparent atlas")
	check(game.D.SPAWNS.size() == 80,"placement count")
	check(game.backgrounds.size() == 4,"maps")
	for zone in game.maps:
		for e in zone:
			check(game.art.frames.has(game.art.frame(e)), e.kind)
	for kind in ["boy","orc","skeletonlord"]:
		var e = game.actor(kind, Vector2.ZERO)
		for direction in game.DIRS:
			e.dir = direction
			for hp in [30, 100]:
				e.hp = hp
				for swing in [0, 1, 42]:
					e.swing = swing
					check(game.art.frames.has(game.art.frame(e)), game.art.frame(e))
	for folder in ["sound","bgm"]:
		var count = 0
		for file in DirAccess.get_files_at("res://assets/" + folder):
			if file.ends_with(".wav"):
				count += 1
				check(game.asset(folder + "/" + file).get_length() > 0, file)
		check(count == (18 if folder == "sound" else 5), folder)


func hold(key, count):
	var event = InputEventKey.new()
	event.keycode = key
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	tick(count)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func test_keys():
	hold(KEY_W, 130)
	check(game.near_event() == Vector3i(0, 23, 12),"walk from spawn to pool and stop at water")
	press(KEY_ENTER)
	check(game.state == "dialogue","pool interaction after walking")
	press(KEY_ENTER)
	press(KEY_ENTER)
	hold(KEY_SPACE, 12)
	check(game.hero.guard == 12,"hold guard")
	tick(1)
	check(game.hero.guard == 0,"release guard")
	hold(KEY_J, 1)
	check(game.mana == 3 and game.shots.size() == 1,"shoot via keyboard")
	press(KEY_ESCAPE)
	press(KEY_DOWN)
	press(KEY_LEFT)
	check(game.volumes[0] == 2,"music volume")
	press(KEY_RIGHT)
	press(KEY_ESCAPE)
	press(KEY_T)
	press(KEY_X)
	tick(1)
	check(game.debug and game.god_mode and game.mana == 4,"debug controls")
	press(KEY_X)
	press(KEY_T)
	game.start()


func test_world():
	press(KEY_P)
	tick(60)
	check(game.day == 0 and game.state == "pause","pause")
	press(KEY_P)
	press(KEY_M)
	check(game.state == "map","map")
	press(KEY_M)
	press(KEY_V)
	check(game.mini,"mini map")
	stand(27, 16)
	game.collect()
	press(KEY_C)
	press(KEY_D)
	press(KEY_D)
	press(KEY_ENTER)
	check(game.light == 2,"lantern")
	press(KEY_C)
	stand(23, 12)
	game.hero.hp = 2
	press(KEY_ENTER)
	check(game.hero.hp == 6 and game.state == "dialogue","healing pool")
	press(KEY_ENTER)
	press(KEY_ENTER)
	game.start()
	check(game.load_game() and game.light == 2 and not find_actor("lantern"),"load pool save")
	portal(10, 39, 1)
	stand(12, 9)
	tick(1)
	press(KEY_ENTER)
	press(KEY_ENTER)
	check(game.state == "trade","merchant")
	press(KEY_ENTER)
	press(KEY_ENTER)
	press(KEY_ENTER)
	check(game.coins == 800 and game.bag[3].amount == 2,"stacked purchases")
	press(KEY_ESCAPE)
	press(KEY_DOWN)
	press(KEY_ENTER)
	for i in 3: press(KEY_RIGHT)
	press(KEY_ENTER)
	check(game.coins == 850 and game.bag[3].amount == 1,"sell one")
	press(KEY_ESCAPE)
	press(KEY_DOWN)
	press(KEY_ENTER)
	press(KEY_ENTER)
	portal(12, 13, 0)
	stand(30, 28, Vector2.DOWN)
	press(KEY_ENTER)
	check(find_actor("chest_opened") != null and game.bag.back().kind == "key","key chest")
	press(KEY_ENTER)
	stand(12, 13)
	game.use_item(4)
	check(not find_actor("door", Vector2(12, 12)),"unlock")
	press(KEY_ENTER)
	portal(12, 9, 2)


func push_route(pos, route):
	var rock = find_actor("bigrock", pos)
	for c in route:
		var dir = {"U":Vector2.UP,"D":Vector2.DOWN,"L":Vector2.LEFT,"R":Vector2.RIGHT}[c]
		# Place the hero behind each push, then use actual pixel collisions.
		game.hero.pos = rock.pos - dir * 64
		game.hero.dir = dir
		var goal = rock.pos + dir * 64
		for i in 45:
			game.move_actor(game.hero, dir * 5)
			if rock.pos == goal: break
		check(rock.pos == goal,"rock blocked en route to " + str(goal / 64))
		if rock.pos != goal: return
	check(rock.linked,"plate at " + str(rock.pos / 64))


func test_dungeon():
	stand(40, 40, Vector2.DOWN)
	press(KEY_ENTER)
	press(KEY_ENTER)
	game.use_item(game.bag.size() - 1)
	check(game.bag[game.weapon].kind == "pickaxe","pickaxe chest")
	# Clear enemies to isolate terrain and puzzle collisions.
	game.maps[2] = game.actors.filter(func(e): return e.kind != "bat")
	for wall in game.actors.duplicate():
		if wall.kind != "destructiblewall": continue
		game.hero.pos = wall.pos + Vector2.DOWN * 64
		game.hero.dir = Vector2.UP
		for i in 3:
			game.strike()
			tick(21)
	check(not find_actor("destructiblewall"),"mine walls")
	push_route(Vector2(11, 18),"LLLU")
	push_route(Vector2(20, 25),"RDRDDRRRRRRRRRRRRURRRRRDDDD")
	check(find_actor("door_iron") != null,"gate closed until third plate")
	push_route(Vector2(23, 14),"DLDDDDDDDLL")
	check(not find_actor("door_iron"),"gate opens")
	portal(8, 7, 3)
	stand(25, 27)
	tick(1)
	check(game.battle and game.state == "intro","boss trigger")
	tick(360)
	for i in 3: press(KEY_ENTER)
	check(game.state == "play" and game.track == "FinalBattle","battle starts")
	var boss = find_actor("skeletonlord")
	game.hero.guard = 1
	game.hurt(boss, 10, Vector2.DOWN)
	check(boss.stun == 60 and game.hero.hp == 6,"parry")
	game.hit(boss, 11, Vector2.UP, 5)
	check(boss.hp == 47 and "rage" in game.art.frame(boss),"counter and rage")
	tick(62)
	game.hit(boss, 50, Vector2.UP, 5)
	press(KEY_ENTER)
	tick(41)
	check(game.cleared and not find_actor("door_iron") and game.level == 2,"boss defeat")
	stand(25, 8)
	tick(1)
	press(KEY_ENTER)
	press(KEY_ENTER)
	check(game.state == "ending" and game.track == "fanfare","treasure")
	tick(2100)
	check(game.track == "BlueBoyAdventure","credits")
	press(KEY_ENTER)
	check(game.state == "title","return to title")


func test_combat():
	game.start()
	stand(23, 35, Vector2.DOWN)
	var slime = find_actor("greenslime", Vector2(23, 36))
	press(KEY_ENTER)
	tick(6)
	check(slime.hp == 8,"sword attack")
	game.shoot(game.hero)
	game.projectiles()
	check(game.mana == 3,"cast")
	game.hero.immune = 0
	game.day = 1800
	game.hurt(slime, 20, Vector2.UP)
	check(game.state == "over","game over")
	press(KEY_ENTER)
	check(game.state == "play" and game.hero.hp == 6,"retry")
	check(game.day == 0, "retry starts a fresh day after dying at night")
	tick(1)
	check(game.day == 1, "day cycle advances after retry")
	game.give("axe")
	game.use_item(2)
	stand(27, 13)
	for i in 2:
		press(KEY_ENTER)
		tick(41)
	check(find_actor("trunk") != null,"cut tree")
	game.give("tent")
	game.use_item(3)
	tick(220)
	check(game.day == 0 and game.state == "play","sleep")


func run():
	seed(12345)
	game = load("res://main.tscn").instantiate()
	game.save_path = "user://test-save-%d.dat" % OS.get_process_id()
	game.config_path = "user://test-settings-%d.cfg" % OS.get_process_id()
	root.add_child(game)
	game.set_physics_process(false)
	press(KEY_DOWN)
	press(KEY_ENTER)
	check(game.state == "title" and not game.title_error.is_empty(), "missing save on title screen")
	press(KEY_DOWN)
	check(game.cursor == 2 and game.title_error.is_empty(), "dismiss load error on selection change")
	press(KEY_DOWN)
	check(game.cursor == 0, "wrap back to New Game")
	press(KEY_ENTER)
	test_art()
	test_stage()
	test_tree_occlusion()
	test_keys()
	test_world()
	test_dungeon()
	test_combat()
	await create_timer(0.2).timeout
	for child in game.get_children():
		if child is AudioStreamPlayer: child.stop()
	DirAccess.remove_absolute(game.config_path)
	DirAccess.remove_absolute(game.save_path)
	game.queue_free()
	await process_frame
	await create_timer(0.2).timeout
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
