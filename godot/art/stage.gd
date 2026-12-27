extends Node2D

# A world unit is one gameplay tile. Geometry follows the original 50 x 50
# collision grid. Sprites and their ground shadows use the same projection.
const GROUND = preload("res://art/ground.gdshader")
const FOCUS = preload("res://art/focus.gdshader")
const SURFACES = preload("res://art/terrain.png")
const WHITE = Color.WHITE
const TREES = ["oak0", "oak1", "oak2", "oak3", "pine", "amber"]
const SIZES = {
	"boy": 1.22, "oldman": 1.26, "merchant": 1.22, "skeletonlord": 4.65,
	"orc": 1.44, "bat": .96, "greenslime": .91, "redslime": .91,
	"door": 1.27, "door_iron": 1.3, "bigrock": .98, "drytree": 1.48,
	"destructiblewall": 1.08, "metalplate": .96, "trunk": .77, "chest": .91,
	"chest_opened": .91, "blueheart": .84, "coin_bronze": .4, "rock": .4
}
var g
var art
var camera = Camera3D.new()
var geometry = Node3D.new()
var grade = ShaderMaterial.new()
var filter = ColorRect.new()
var tiles
var zone = -1
var props = []
var focus = Vector2.ZERO
var clock = 0.0
var lamps = PackedVector2Array()
var landmarks = []
var game_visible = false


func setup(game, atlas):
	g = game
	art = atlas
	z_index = -2
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(geometry)
	add_child(camera)
	camera.fov = 33
	camera.current = true
	grade.shader = FOCUS
	filter.material = grade
	filter.size = Vector2(1280, 768)
	filter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(filter)
	hide()


func cell(x, y):
	if x < 0 or y < 0 or x >= 50 or y >= 50: return 0
	return tiles[y][x]


func material(wall, mask):
	var mat = ShaderMaterial.new()
	mat.shader = GROUND
	mat.set_shader_parameter("atlas", SURFACES)
	mat.set_shader_parameter("terrain", mask)
	mat.set_shader_parameter("area", zone)
	mat.set_shader_parameter("masonry", wall)
	return mat


func mesh(shape, pos, mat):
	var node = MeshInstance3D.new()
	node.mesh = shape
	node.position = pos
	node.material_override = mat
	geometry.add_child(node)


func prop(key, x, y, size):
	props.append({key = key, foot = Vector2(x, y), size = size})


func build():
	for node in geometry.get_children(): node.queue_free()
	props.clear()
	zone = g.area
	tiles = g.tile_ids[zone]
	var map = Image.create(50, 50, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 4242 + zone
	var blocks = []
	for y in 50:
		for x in 50:
			var id = cell(x, y)
			var road = 1.0 if id == 3 else (.27 if id >= 4 and id <= 15 else 0.0)
			var water = id >= 18 and id <= 31
			var wall = id == 32
			var mask = Color(road, float(water), float(id == 17), float(wall or id == 16))
			if zone > 0: mask.r = float(id != 0)
			map.set_pixel(x, y, mask)
			if wall:
				# Merge consecutive masonry tiles into strips.
				if cell(x - 1, y) != 32:
					var width = 1
					while cell(x + width, y) == 32: width += 1
					blocks.append(Vector3i(x, y, width))
				if zone >= 2 and cell(x, y + 1) == 17:
					if (x + 3 * y) % 5 == 0: prop("torch", x + .5, y + 1.04, 1.14)
					elif zone == 2 and (x + y) % 6 == 0:
						prop(["pots","bones","obelisk","statue"][x % 4], x + .5, y + 1.1, 1.55 if x % 4 >= 2 else .86)
					elif (x + 2 * y) % 7 == 0: prop("column", x + .5, y + 1, 1.64)
			if id == 16:
				var variant = rng.randf()
				var key = TREES[rng.randi_range(0, 3)]
				if variant < .17: key = "pine"
				elif variant < .21: key = "amber"
				prop(key, x + rng.randf_range(.39, .61), y + .9, rng.randf_range(1.46, 1.99))
				if rng.randf() < .32: prop("fern", x + .24, y + 1, .52)
			elif id == 1 or id == 2 or (id >= 4 and id <= 15):
				if id == 2 or rng.randf() < .33:
					prop(["flowers","fern","straw"][rng.randi_range(0, 2)], x + rng.randf_range(.1, .9), y + .9, rng.randf_range(.32, .56))
			elif id == 33: prop("shop", x + .5, y + .9, 2.56)
			elif id in [36, 37]:
				var gate = "cave" if zone == 0 else ("downsteps" if id == 36 else "upsteps")
				prop(gate, x + .5, y + .95, 1.49)
			elif id == 35: prop("counter", x + .5, y + 1.12, 1.45)
	if zone == 1:
		for x in [10.5, 14.5]:
			prop("plant", x, 12.92, 1.06)
			prop("window", x, 7.1, 1.46)
			prop("barrels", x, 8.12, .95)
		prop("books", 11.64, 7.16, 1.55)
		prop("bottles", 13.4, 7.16, 1.55)
		prop("banner", 12.5, 6.77, 1.19)
		prop("chandelier", 9.7, 10.1, .93)
		prop("chandelier", 15.3, 10.1, .93)
		prop("exit", 12.5, 13.8, 1.)
	if zone == 3:
		for x in [20.5, 30.5]:
			for y in [17.0, 25.0]: prop("torch", x, y, 1.65)
		for x in [21.8, 29.2]:
			prop("statue", x, 16, 2.6)
			prop("obelisk", x, 27.2, 1.65)
		for x in [24, 27]: prop("statue", x, 9.5, 1.5)
	var mask = ImageTexture.create_from_image(map)
	var floor_mesh = PlaneMesh.new()
	floor_mesh.size = Vector2(50, 50)
	mesh(floor_mesh, Vector3(25, 0, 25), material(false, mask))
	var stone = material(true, mask)
	for b in blocks:
		var box = BoxMesh.new()
		box.size = Vector3(b.z, .62, 1)
		mesh(box, Vector3(b.x + b.z * .5, .31, b.y + .5), stone)


func update_view(delta = 0.0):
	game_visible = not g.state in ["title","map"]
	visible = game_visible
	geometry.visible = game_visible
	if not game_visible: return
	if zone != g.area or not is_same(tiles, g.tile_ids[g.area]): build()
	if g.state != "pause": clock += delta
	focus = Vector2(g.hero.pos.x, g.camera_y if g.camera_y else g.hero.pos.y) / 64. + Vector2(.5, .5)
	# Keep the boss and its attack telegraph in view without changing hit boxes.
	if zone == 1:
		focus = Vector2(12.5, 10.6)
	if g.battle and not g.camera_y:
		for enemy in g.actors:
			if enemy.kind == "skeletonlord":
				var boss = enemy.pos / 64. + Vector2(2.5, 2.5)
				focus += (boss - focus).limit_length(6.) * .38
	var target = Vector3(focus.x, 0, focus.y - .15)
	var distance = 14.4 if zone == 1 else (19.0 if zone == 3 else 16.5)
	camera.position = target + Vector3(0, .8, .6) * distance
	camera.look_at(target)
	camera.force_update_transform()
	grade.set_shader_parameter("clock", clock)
	grade.set_shader_parameter("offset", focus * 74.)
	grade.set_shader_parameter("area", zone)
	grade.set_shader_parameter("night", clampf(minf(g.day - 600, 3200 - g.day) / 1000., 0, 1))
	grade.set_shader_parameter("lantern", g.light >= 0)
	grade.set_shader_parameter("hero", project(g.hero.pos / 64. + Vector2(.5, .5)))
	grade.set_shader_parameter("fade", clampf(minf(g.time, 220 - g.time) / 100., 0, 1) if g.state == "sleep" else 0.)
	queue_redraw()


func project(p):
	return camera.unproject_position(Vector3(p.x, 0, p.y))


func scale_at(p):
	return (project(p + Vector2.RIGHT).x - project(p).x)


func halo(p, size, color):
	draw_texture_rect(art.glow, Rect2(p - size * .5, size), false, color)


func stamp(key, p, size, tint = WHITE, flip = false):
	var rect = Rect2(p - size * .5, size)
	if flip: rect.size.x *= -1
	draw_texture_rect(art.frames[key], rect, false, tint)


func shadow(p, size):
	halo(p + Vector2(-.09, -.025) * size, Vector2(1.14, .36) * size, Color(.015, .032, .035, .91))


func lit(p, size, fire = false):
	if lamps.size() < 12: lamps.append(p)
	var f = .8 + .12 * sin(clock * 8 + p.x) if fire else .8
	halo(p, Vector2.ONE * size * f, Color(1, .55, .07, .45))


func scenery(entry):
	var key = entry.key
	var p = entry.screen
	var s = entry.pixels
	var center = p - Vector2(0, s * .48)
	if key in ["window","chandelier"]: lit(center, s * 1.7, true)
	if key == "exit":
		draw_polyline(PackedVector2Array([p + Vector2(-16, -12), p, p + Vector2(16, -12)]), Color("ffdd85"), 4)
		return
	var tint = WHITE
	if key in ["cave","upsteps","downsteps","shop","statue","obelisk","books","bottles","barrels","plant"]:
		var to_player = entry.foot - (g.hero.pos / 64. + Vector2(.5, .94))
		if abs(to_player.x) < entry.size * .4 and to_player.y > -.02 and to_player.y < entry.size:
			tint.a = .36
	if key in TREES:
		for point in landmarks:
			var offset = entry.foot - point
			if abs(offset.x) < .82 and offset.y > .05 and offset.y < 2.35:
				tint.a = .23
				break
		center.x += sin(clock * 1.4 + entry.foot.x * 5) * 1.4
	if key == "torch" or key == "lantern":
		lit(p - Vector2(0, s * .63), s * 1.6, true)
	if key == "shop": lit(p - Vector2(0, s * .29), s)
	stamp(key, center, Vector2.ONE * s, tint)


func weapon(e, p, s):
	var side = -1 if e.dir.x < 0 else 1
	if e.guard:
		var loc = p + Vector2(e.dir.x * .25, .13 + e.dir.y * .16) * s
		stamp(g.bag[g.shield].kind, loc, Vector2.ONE * s * .54)
		halo(loc, Vector2.ONE * s * .96, Color(.37, .87, 1., .55 if e.guard < 10 else .13))
	if not e.swing: return
	var t = clampf(float(e.swing - g.gear.windup) / 7., 0., 1.)
	var angle = e.dir.angle() + side * lerpf(-1.15, .92, t)
	var hilt = p + Vector2(.16 * side, .09) * s
	draw_set_transform(hilt, angle + PI / 4.)
	stamp(g.bag[g.weapon].kind, Vector2(.24, -.24) * s, Vector2.ONE * s * .74)
	draw_set_transform(Vector2.ZERO)
	if t > 0. and e.swing < g.gear.windup + 11:
		for i in 12:
			var a = angle - side * i * .13
			draw_arc(hilt, s * .77, a, a + .14, 4, Color(1, .92, .59, .91 - i * .07), 6 - i * .45, true)


func actor(entry):
	var e = entry.entity
	var k = e.kind
	var p = entry.screen
	var s = entry.pixels
	if e.dead and e.dead % 8 < 4: return
	var from_player = entry.foot - (g.hero.pos / 64. + Vector2(.5, .94))
	if k in ["drytree","destructiblewall","door","door_iron"] and abs(from_player.x) < .78 and from_player.y > .4 and from_player.y < 1.8:
		stamp(k, p - Vector2(0, s * .48), Vector2.ONE * s, Color(1, 1, 1, .36))
		return
	if k == "metalplate":
		stamp(k, p - Vector2(0, s * .29), Vector2(1., .75) * s)
		return
	if k in ["fireball","rock"]:
		var head = p - Vector2(0, 24)
		if k == "fireball": lit(head, 110)
		draw_set_transform(head, e.dir.angle())
		stamp(k, Vector2(-12, 0), Vector2.ONE * s * 1.33)
		draw_set_transform(Vector2.ZERO)
		return
	var size = Vector2.ONE * s
	var center = p - Vector2(0, s * .48)
	var key = art.frame(e, g.state == "sleep")
	var moving = k in g.D.ENEMIES or k in ["boy","oldman","merchant"]
	var tint = WHITE
	if moving:
		var stride = e.walk * .24 if e.walk else clock * 2.6
		size.y *= 1. + sin(stride) * .025
		center.y += sin(stride) * s * .018
		if k == "bat": center.y -= s * .38
		if k.ends_with("slime"): center.y += s * .18
		if e.swing and k != "boy":
			var delay = 25 if k == "skeletonlord" else 40
			var swing = clampf((e.swing - delay) / 8., 0., 1.)
			center += e.dir * s * (swing-.3) * .23
			if e.swing >= delay and e.swing < delay + 12:
				draw_arc(center, s * .67, e.dir.angle() - 1.1, e.dir.angle() + 1.1, 32, Color(1, .43, .12, .86), 7, true)
		if e.immune: tint.a = .5 if e.immune % 8 < 4 else .88
		if e.stun: tint = Color(1, .73, .43)
		if e.show_hp and k != "skeletonlord" and not e.dead:
			var bar = Rect2(center - Vector2(29, s * .54), Vector2(58, 6))
			draw_rect(bar.grow(2), Color("161523"))
			draw_rect(Rect2(bar.position, bar.size * Vector2(float(e.hp) / g.D.ENEMIES[k].hp, 1)), Color("f06452"))
	elif k not in g.OBSTACLES and k not in ["bigrock","drytree","trunk"]:
		center.y += sin(clock * 3. + p.x * .01) * 3 - 7
		halo(center, Vector2.ONE * s * 1.8, Color(.99, .74, .2, .55))
		if k == "lantern" or k == "blueheart": lit(center, s * 2.)
	if k == "bigrock" and e.linked:
		halo(center, Vector2.ONE * s * 1.7, Color(.17, 1, .85, .98))
		draw_arc(p - Vector2(0, s * .22), s * .53, 0, TAU, 42, Color("71fff3"), 2, true)
	if k == "boy" and g.light >= 0: halo(center, Vector2.ONE * s * 1.6, Color(1, .63, .14, .31))
	stamp(key, center, size, tint, moving and e.dir.x < 0)
	if k == "boy" and key != "tent": weapon(e, center, s)


func _draw():
	if not game_visible: return
	var entries = []
	lamps.clear()
	landmarks.clear()
	for item in props:
		var distance = (item.foot - focus).abs()
		if distance.x > 13 or distance.y > 10: continue
		entries.append(item)
		if item.key in ["shop","cave","downsteps","upsteps"]: landmarks.append(item.foot)
	for e in g.actors + [g.hero] + g.shots:
		var foot = e.pos / 64. + (Vector2(2.5, 4.65) if e.kind == "skeletonlord" else Vector2(.5, .94))
		var size = 1.6 if e.kind == "boy" and g.state == "sleep" else SIZES.get(e.kind, .61)
		landmarks.append(foot)
		entries.append({foot = foot, size = size, entity = e, key = e.kind})
	var visible_entries = []
	for item in entries:
		var p = project(item.foot)
		var s = scale_at(item.foot) * item.size
		if p.x < -s or p.x > 1280 + s or p.y < 0 or p.y > 768 + s: continue
		item.screen = p
		item.pixels = s
		if item.key not in ["fireball","metalplate","exit","chandelier"]: shadow(p, s)
		visible_entries.append(item)
	visible_entries.sort_custom(func(a, b): return a.foot.y < b.foot.y)
	for item in visible_entries:
		if item.key == "metalplate": actor(item)
	for item in visible_entries:
		if item.key == "metalplate": continue
		if item.has("entity"): actor(item)
		else: scenery(item)
	for spark in g.sparks:
		var pos = project(spark.pos / 64.)
		halo(pos, Vector2(18, 18), Color(spark.color, .76))
		draw_circle(pos, 3, spark.color.lightened(.35))
	for i in 54:
		var p = Vector2(fposmod(i * 137.7 - focus.x * 68. + sin(clock + i) * 12., 1280.), fposmod(i * 87.3 - focus.y * 55. - clock * 9., 768.))
		var tint = Color(1, .91, .52, .38 + .35 * sin(clock * 2. + i))
		halo(p, Vector2(13, 13), Color(tint, tint.a * .36))
		draw_circle(p, 1.5, tint)
	grade.set_shader_parameter("count", lamps.size())
	lamps.resize(12)
	grade.set_shader_parameter("lights", lamps)
