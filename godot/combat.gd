extends "res://world.gd"


func tick_actor(e):
	for key in ["immune","stun","cooldown","show_hp"]:
		if e[key] > 0: e[key] -= 1
	if e.pushed > 0:
		e.pushed -= 1
		if not move_actor(e, e.push): e.pushed = 0
		return false
	return e.stun == 0


func push(e, direction, power):
	e.pushed = 10
	e.push = direction * (power + (5 if e == hero else D.ENEMIES[e.kind].speed))


func burst(pos, color):
	for x in [-1, 1]:
		for y in [-1, 1]:
			sparks.append({pos = pos + Vector2(32, 32), velocity = Vector2(x * 2, y * 2 - 1), life = 20, color = color})


func hurt(e, amount, direction):
	if hero.immune or god_mode: return
	var damage = maxi(1, amount - defense)
	if hero.guard and hero.dir == -direction:
		if hero.guard < 10:
			damage = 0
			sound("parry")
			notify("Parry!")
			if e.kind in D.ENEMIES:
				e.swing = 0
				e.stun = 60
				push(e, hero.dir, 5)
		else:
			damage = maxi(0, int((amount - defense) / 3.0))
			sound("blocked")
			notify("Guarding!")
	else: sound("receivedamage")
	hero.hp -= damage
	hero.immune = 61
	if damage and e.kind in ["orc","skeletonlord"]: push(hero, direction, 5)
	if hero.hp <= 0:
		state = "over"
		song("")
		sound("gameover")


func hit(e, power, direction, force):
	if e.immune or e.dead: return
	var stats = D.ENEMIES[e.kind]
	var damage = maxi(1, power * (5 if e.stun else 1) - stats.defense)
	e.hp -= damage
	e.immune = 41
	e.show_hp = 600
	e.chase = true
	push(e, direction, force)
	sound("hitmonster")
	notify(str(damage) + " damage!")
	if e.hp > 0: return
	e.dead = 40
	xp += stats.xp
	notify("Exp +" + str(stats.xp) + "!")
	if xp >= 5 * (1 << (level - 1)):
		level += 1
		sound("levelup")
		say(["You are level #" + str(level) + " now!\nYou feel stronger!"])


func drop(e):
	actors.erase(e)
	if e.kind == "skeletonlord":
		battle = false
		cleared = true
		song("Dungeon")
		open_gate()
	var roll = randi_range(1, 100)
	if roll < 100:
		var kind = "coin_bronze" if roll < 50 else ("heart_full" if roll < 75 else "manacrystal_full")
		actors.append(actor(kind, e.pos))


func strike():
	var rect = Rect2(hero.pos + Vector2(8, 16) + hero.dir * 56, Vector2(56, 56))
	for e in actors.duplicate():
		if not rect.intersects(body(e)): continue
		if e.kind in D.ENEMIES:
			hit(e, level * gear.power, hero.dir, gear.push)
		elif e.kind in ["drytree","destructiblewall"] and not e.immune:
			var tree = e.kind == "drytree"
			if bag[weapon].kind != ("axe" if tree else "pickaxe"): continue
			sound("cuttree" if tree else "chipwall")
			burst(e.pos, Color.SADDLE_BROWN if tree else Color.GRAY)
			e.immune = 21
			e.hp -= 1
			if e.hp == 0:
				if tree: e.kind = "trunk"
				else:
					actors.erase(e)
					if randi_range(1, 100) < 50: actors.append(actor("coin_bronze", e.pos))
	for shot in shots.duplicate():
		if rect.intersects(body(shot)):
			burst(shot.pos, Color.ORANGE_RED if shot.kind == "fireball" else Color.GRAY)
			shots.erase(shot)


func shoot(e):
	if e.cooldown or shots.any(func(s): return is_same(s.owner, e)): return
	var player = e == hero
	if player:
		if not mana: return
		mana -= 1
		sound("burning")
	var shot = actor("fireball" if player else "rock", e.pos)
	shot.owner = e
	shot.dir = e.dir
	shot.life = 120 if player else 80
	shots.append(shot)
	e.cooldown = 30


func projectiles():
	for shot in shots.duplicate():
		var fire = shot.kind == "fireball"
		shot.pos += shot.dir * (8 if fire else 3)
		shot.life -= 1
		shot.walk += 1
		var rect = body(shot).grow(-12)
		if fire:
			for e in actors:
				if e.kind in D.ENEMIES and not e.dead and rect.intersects(body(e)):
					hit(e, 3 * (level >> 1), shot.dir, 3)
					shot.life = 0
					break
		elif rect.intersects(body(hero)):
			hurt(shot, 2, shot.dir)
			shot.life = 0
		if shot.life <= 0:
			burst(shot.pos, Color.ORANGE_RED if fire else Color.GRAY)
			shots.erase(shot)
		if state != "play": return


func toward(offset):
	if abs(offset.x) > abs(offset.y): return Vector2(sign(offset.x), 0)
	return Vector2(0, sign(offset.y)) if offset.y else Vector2.DOWN


func pursue(e):
	var center = body(e).get_center()
	var goal = body(hero).get_center()
	var path = grids[area].get_id_path(Vector2i(center / TILE), Vector2i(goal / TILE))
	if path.size() < 2: return toward(goal - center)
	var step = Vector2(path[1] - path[0])
	var offset = Vector2(path[0] * TILE) + Vector2(32, 32) - center
	var correction = offset - step * offset.dot(step)
	if correction.length() > 4: return toward(correction)
	return step


func enemy(e):
	var boss = e.kind == "skeletonlord"
	if boss and not battle: return
	if e.dead:
		e.dead -= 1
		if not e.dead: drop(e)
		return
	if not tick_actor(e): return
	var rage = boss and e.hp < 50
	var stats = D.ENEMIES[e.kind]
	var damage = stats.attack + (5 if rage else 0)
	var speed = stats.speed + (3 if rage else 0)
	var offset = body(hero).get_center() - body(e).get_center()
	var distance = (abs(offset.x) + abs(offset.y)) / TILE
	if e.swing:
		e.swing += 1
		if e.swing > (25 if boss else 40):
			var reach = 170 if boss else 64
			var rect = body(e)
			rect.position += e.dir * reach
			rect.size = Vector2.ONE * reach
			if rect.intersects(body(hero)): hurt(e, damage, e.dir)
		if e.swing > (50 if boss else 85): e.swing = 0
		return
	e.ai += 1
	if boss:
		if distance < 10 and e.ai % 60 == 0: e.dir = toward(offset)
		elif distance >= 10 and e.ai % 120 == 0: e.dir = DIRS.pick_random()
	else:
		if e.chase and distance > (10 if e.kind == "bat" else 5) and randi() % 100 == 0:
			e.chase = false
			notify("The " + e.kind + " has stopped chasing!")
		elif not e.chase and e.kind != "bat" and distance < 3 and randi() % 100 == 0:
			e.chase = true
			notify("You've been targeted by " + e.kind + "!")
		if e.chase:
			e.dir = pursue(e)
			if e.kind == "redslime" and randi() % 200 == 0: shoot(e)
		elif e.ai % {"bat":10,"redslime":60}.get(e.kind, 120) == 0:
			e.dir = DIRS.pick_random()
	if boss or e.kind == "orc":
		var forward = offset.dot(e.dir)
		if forward > 0 and forward < TILE * (7 if boss else 4) and abs(offset.cross(e.dir)) < TILE * (5 if boss else 1):
			if randi() % (60 if boss else 30) == 0:
				e.swing = 1
				return
	if body(e).grow(5).intersects(body(hero)): hurt(e, damage, e.dir)
	move_actor(e, e.dir * speed)


func held(a, b):
	return Input.is_key_pressed(a) or Input.is_key_pressed(b)


func player_tick():
	if not tick_actor(hero): return
	if hero.swing:
		hero.swing += 1
		if hero.swing > gear.duration: hero.swing = 0
		elif hero.swing > gear.windup: strike()
	elif Input.is_key_pressed(KEY_SPACE):
		hero.guard += 1
	else:
		hero.guard = 0
		var dir = Vector2.ZERO
		if held(KEY_W, KEY_UP): dir = Vector2.UP
		elif held(KEY_S, KEY_DOWN): dir = Vector2.DOWN
		elif held(KEY_A, KEY_LEFT): dir = Vector2.LEFT
		elif held(KEY_D, KEY_RIGHT): dir = Vector2.RIGHT
		if dir:
			hero.idle = 0
			hero.walk += 1
			hero.dir = dir
			move_actor(hero, dir * 5)
		else:
			hero.walk = 0
			hero.idle += 1
	if held(KEY_F, KEY_J): shoot(hero)


func play_tick():
	day = (day + 1) % 3200
	player_tick()
	if god_mode:
		hero.hp = max_hp
		mana = max_mp
	if state != "play": return
	events()
	if state != "play": return
	collect()
	if state != "play": return
	for e in actors.duplicate():
		if e.kind in NPCS or e.kind in D.ENEMIES: e.walk += 1
		if e.kind in D.ENEMIES: enemy(e)
		elif e.kind == "oldman":
			e.ai += 1
			if e.ai % 120 == 0: e.dir = DIRS.pick_random()
			move_actor(e, e.dir)
		elif e.immune: e.immune -= 1
		if state != "play": return
	projectiles()
	for p in sparks:
		p.pos += p.velocity
		p.velocity.y += 0.25
		p.life -= 1
	sparks = sparks.filter(func(p): return p.life > 0)
	for n in notices: n[1] -= 1
	notices = notices.filter(func(n): return n[1] > 0)
