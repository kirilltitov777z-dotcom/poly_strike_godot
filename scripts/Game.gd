extends Node
# Poly Strike — Godot 3.5 / GLES2. No external assets, everything generated.

const UP = Vector3(0, 1, 0)

var keys = {}
var state = "MENU"
var state_time = 0.0
var score_team = 0
var score_enemy = 0
var money = 800
var hp = 100
var armor = 0
var style_pts = 0.0
var style_timer = 0.0
var kills = 0
var deaths = 0
var round_num = 0
var bomb_planted = false
var bomb_time = 0.0
var bomb_defuse = 0.0
var message = ""

var player
var camera
var viewmodel
var hud
var bots = []
var crates = []
var waypoints = []
var tracers = []
var immediate

var weapon_names = ["AK-47", "M4A1-S", "AWP", "Desert Eagle", "MP5", "Нож"]
var weapon_defs = {
	"AK-47":       {"dmg": 32,  "rpm": 600, "clip": 30, "spread": 0.010, "range": 140, "auto": true,  "price": 2700},
	"M4A1-S":      {"dmg": 30,  "rpm": 666, "clip": 25, "spread": 0.008, "range": 140, "auto": true,  "price": 3100},
	"AWP":         {"dmg": 115, "rpm": 41,  "clip": 5,  "spread": 0.002, "range": 300, "auto": false, "price": 4750},
	"Desert Eagle":{"dmg": 58,  "rpm": 267, "clip": 7,  "spread": 0.012, "range": 90,  "auto": false, "price": 700},
	"MP5":         {"dmg": 22,  "rpm": 800, "clip": 30, "spread": 0.014, "range": 90,  "auto": true,  "price": 1250},
	"Нож":         {"dmg": 55,  "rpm": 150, "clip": 1,  "spread": 0.0,   "range": 2.2, "auto": false, "price": 0}
}
var cur_weapon = 0
var ammo = 30
var fire_cd = 0.0
var reload_cd = 0.0
var recoil = 0.0
var view_kick = 0.0
var bob_t = 0.0

var velocity = Vector3.ZERO
var bhop_chain = 0
var air_time = 0.0
var speed = 0.0
var fps = 60.0
var hitmark = 0.0
var hit_head = false

func _ready():
	randomize()
	Engine.target_fps = 60
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	build_world()
	build_player()
	build_hud()
	Sfx.init()
	state = "MENU"

func build_world():
	var world = World.new()
	var env = Environment.new()
	env.background_color = Color(0.42, 0.55, 0.68)
	env.fog_enabled = true
	env.fog_color = Color(0.42, 0.55, 0.68)
	env.fog_depth_begin = 18.0
	env.fog_depth_end = 85.0
	env.ambient_light_color = Color(0.55, 0.60, 0.68)
	env.ambient_light_energy = 0.55
	world.environment = env
	get_viewport().world = world

	var sun = DirectionalLight.new()
	sun.light_energy = 0.85
	sun.cast_shadow = false
	sun.rotation_degrees = Vector3(-55, 140, 0)
	add_child(sun)

	# floor and perimeter
	box(Vector3(0, -0.5, 0), Vector3(120, 1, 120), Color(0.44, 0.42, 0.37), true)
	box(Vector3(0, 3, -60), Vector3(120, 7, 2), Color(0.36, 0.35, 0.32), true)
	box(Vector3(0, 3, 60), Vector3(120, 7, 2), Color(0.36, 0.35, 0.32), true)
	box(Vector3(-60, 3, 0), Vector3(2, 7, 120), Color(0.36, 0.35, 0.32), true)
	box(Vector3(60, 3, 0), Vector3(2, 7, 120), Color(0.36, 0.35, 0.32), true)

	# sand / brick cover blocks
	var stone = Color(0.62, 0.55, 0.42)
	var brick = Color(0.55, 0.34, 0.28)
	box(Vector3(-14, 1.25, -10), Vector3(8, 2.5, 3), stone, true)
	box(Vector3(14, 1.25, -10), Vector3(8, 2.5, 3), stone, true)
	box(Vector3(0, 1.5, -22), Vector3(12, 3, 3), brick, true)
	box(Vector3(-22, 1.5, 10), Vector3(3, 3, 12), brick, true)
	box(Vector3(22, 1.5, 10), Vector3(3, 3, 12), brick, true)
	box(Vector3(0, 1.0, 26), Vector3(16, 2, 3), stone, true)
	box(Vector3(-8, 0.75, 40), Vector3(4, 1.5, 10), brick, true)
	box(Vector3(8, 0.75, 40), Vector3(4, 1.5, 10), brick, true)
	# ramp / parkour steps
	for i in range(4):
		box(Vector3(-30 + i * 2, 0.4 + i * 0.8, -30), Vector3(2, 0.8 + i * 1.6, 6), stone, true)

	# destructible crates
	var crate_positions = [
		Vector3(-6, 0.75, 4), Vector3(6, 0.75, 4), Vector3(0, 0.75, -8),
		Vector3(-18, 0.75, 26), Vector3(18, 0.75, 26), Vector3(0, 0.75, 14)
	]
	for p in crate_positions:
		var b = box(p, Vector3(2.6, 1.5, 2.6), Color(0.52, 0.36, 0.20), true)
		b.set_meta("crate", true)
		b.set_meta("hp", 4)
		crates.append(b)

	# bomb site marker (A)
	box(Vector3(20, 0.02, 20), Vector3(7, 0.04, 7), Color(0.15, 0.65, 0.25), false)

	waypoints = [
		Vector3(0, 0, -18), Vector3(-18, 0, -12), Vector3(18, 0, -12),
		Vector3(-24, 0, 12), Vector3(24, 0, 12), Vector3(0, 0, 32),
		Vector3(20, 0, 20), Vector3(-20, 0, 20), Vector3(0, 0, 6)
	]

	immediate = ImmediateGeometry.new()
	var im = SpatialMaterial.new()
	im.albedo_color = Color(1.0, 0.85, 0.2)
	im.emission = Color(1.0, 0.8, 0.1)
	im.emission_energy = 2.0
	im.unshaded = true
	immediate.material_override = im
	add_child(immediate)

func box(pos, size, color, solid):
	var mi = MeshInstance.new()
	var cm = CubeMesh.new()
	cm.size = size
	mi.mesh = cm
	var mat = SpatialMaterial.new()
	mat.albedo_color = color
	mat.metallic = 0.0
	mat.roughness = 1.0
	mi.material_override = mat
	if solid:
		var body = StaticBody.new()
		var shape = BoxShape.new()
		shape.extents = size * 0.5
		var cs = CollisionShape.new()
		cs.shape = shape
		body.add_child(cs)
		body.add_child(mi)
		body.translation = pos
		add_child(body)
		return body
	mi.translation = pos
	add_child(mi)
	return mi

func build_player():
	player = KinematicBody.new()
	var col = CollisionShape.new()
	var cap = CapsuleShape.new()
	cap.radius = 0.4
	cap.height = 1.8
	col.shape = cap
	col.translation = Vector3(0, 0.9, 0)
	player.add_child(col)
	var cam = Camera.new()
	cam.translation = Vector3(0, 1.6, 0)
	cam.fov = 90
	cam.near = 0.05
	cam.far = 120
	player.add_child(cam)
	camera = cam
	player.translation = Vector3(0, 0, 0)
	add_child(player)
	build_viewmodel()

func build_viewmodel():
	viewmodel = Node.new()
	viewmodel.translation = Vector3(0.30, -0.28, -0.62)
	camera.add_child(viewmodel)
	var parts = [
		[Vector3(0, 0, 0), Vector3(0.09, 0.10, 0.55)],
		[Vector3(0, 0.02, -0.42), Vector3(0.05, 0.05, 0.42)],
		[Vector3(0, -0.16, 0.10), Vector3(0.08, 0.24, 0.10)],
		[Vector3(0, 0.10, -0.08), Vector3(0.02, 0.05, 0.20)]
	]
	for p in parts:
		var mi = MeshInstance.new()
		var cm = CubeMesh.new()
		cm.size = p[1]
		mi.mesh = cm
		mi.translation = p[0]
		var mat = SpatialMaterial.new()
		mat.albedo_color = Color(0.24, 0.25, 0.27)
		mat.metallic = 0.0
		mat.roughness = 1.0
		mi.material_override = mat
		viewmodel.add_child(mi)

func build_hud():
	hud = Control.new()
	hud.set_script(load("res://scripts/Hud.gd"))
	add_child(hud)
	hud.setup(self)

func start_round():
	round_num += 1
	state = "BUY"
	state_time = 0.0
	bomb_planted = false
	bomb_time = 0.0
	bomb_defuse = 0.0
	hp = 100
	armor = min(armor, 100)
	velocity = Vector3.ZERO
	player.translation = Vector3(0, 0, 40)
	player.rotation = Vector3.ZERO
	camera.rotation = Vector3.ZERO
	message = "РАУНД " + str(round_num) + " — ЗАКУПКА: 1–6, Space — начать"
	for b in bots:
		b.node.queue_free()
	bots = []
	for i in range(4):
		spawn_bot(i)
	equip(cur_weapon)

func spawn_bot(i):
	var b = KinematicBody.new()
	var col = CollisionShape.new()
	var cap = CapsuleShape.new()
	cap.radius = 0.42
	cap.height = 1.8
	col.shape = cap
	col.translation = Vector3(0, 0.9, 0)
	b.add_child(col)
	var mi = MeshInstance.new()
	var cm = CapsuleMesh.new()
	cm.radius = 0.42
	cm.height = 1.8
	mi.mesh = cm
	mi.translation = Vector3(0, 0.9, 0)
	var mat = SpatialMaterial.new()
	mat.albedo_color = Color(0.78, 0.18, 0.18)
	mat.metallic = 0.0
	mat.roughness = 1.0
	mi.material_override = mat
	b.add_child(mi)
	var ang = TAU * float(i) / 5.0
	b.translation = Vector3(sin(ang) * 28, 0, -28 + cos(ang) * 6)
	b.set_meta("bot_index", i)
	add_child(b)
	bots.append({"node": b, "hp": 100, "alive": true,
		"target": waypoints[i % waypoints.size()], "shoot_cd": rand_range(0.5, 1.5),
		"wp": i % waypoints.size(), "defuse": 0.0})

func equip(idx):
	cur_weapon = clamp(idx, 0, weapon_names.size() - 1)
	var w = weapon_names[cur_weapon]
	var def = weapon_defs[w]
	ammo = def.clip
	reload_cd = 0.0
	for c in viewmodel.get_children():
		var mat = c.material_override
		if mat != null:
			mat.albedo_color = Color(0.24, 0.25, 0.27) if w != "Нож" else Color(0.70, 0.72, 0.75)

func buy(idx):
	if idx < 0 or idx >= weapon_names.size():
		return
	var w = weapon_names[idx]
	var price = weapon_defs[w].price
	if money < price:
		message = "НЕ ХВАТАЕТ ДЕНЕГ"
		return
	money -= price
	equip(idx)
	message = "КУПЛЕНО: " + w

func add_style(v):
	style_pts += v
	style_timer = 3.5
	if style_pts >= 100.0:
		style_pts -= 100.0
		money += 150
		message = "+150$ ЗА СТИЛЬ"

func hit_crate(body, dmg):
	var hp_left = body.get_meta("hp") - 1
	if hp_left <= 0:
		for c in crates:
			if c == body:
				crates.erase(c)
				break
		body.queue_free()
		Sfx.play("wood")
	else:
		body.set_meta("hp", hp_left)

func damage_bot(idx, dmg, headshot):
	if idx < 0 or idx >= bots.size():
		return
	var b = bots[idx]
	if not b.alive:
		return
	b.hp -= dmg
	hitmark = 0.25
	hit_head = headshot
	Sfx.play("hit" if not headshot else "head")
	if headshot:
		add_style(10)
	if b.hp <= 0:
		b.alive = false
		b.node.hide()
		kills += 1
		money += 300
		add_style(18 if not headshot else 30)
		message = "УБИЙСТВО" + (" В ГОЛОВУ" if headshot else "")
		Sfx.play("kill")

func damage_player(dmg):
	var absorbed = min(armor, dmg * 0.5)
	armor -= absorbed
	hp -= dmg - absorbed
	hitmark = 0.2
	hit_head = false
	Sfx.play("hurt")
	if hp <= 0:
		hp = 0
		deaths += 1
		score_enemy += 1
		message = "ТЫ УБИТ — РАУНД ПРОИГРАН"
		end_round(false)

func shoot():
	var w = weapon_names[cur_weapon]
	var def = weapon_defs[w]
	if ammo <= 0 or reload_cd > 0.0:
		if ammo <= 0:
			reload()
		return
	ammo -= 1
	fire_cd = 60.0 / def.rpm
	recoil = min(recoil + (0.09 if w != "AWP" else 0.35), 0.6)
	view_kick = 0.12
	Sfx.play("shot" if w != "AWP" else "awp")

	var basis = camera.global_transform.basis
	var dir = -basis.z.normalized()
	dir += basis.x * (randf() - 0.5) * def.spread
	dir += basis.y * (randf() - 0.5) * def.spread
	dir = dir.normalized()
	var from = camera.global_transform.origin
	var to = from + dir * def.range
	var hit = get_world().direct_space_state.intersect_ray(from, to, [player])
	var end = to
	if hit.size() > 0:
		end = hit.position
		var col = hit.collider
		if col is KinematicBody and col.has_meta("bot_index"):
			var headshot = hit.position.y > col.global_transform.origin.y + 1.35
			damage_bot(col.get_meta("bot_index"), def.dmg * (3 if headshot else 1), headshot)
		elif col.has_meta("crate"):
			hit_crate(col, def.dmg)
	tracers.append([from + basis.x * 0.12 + basis.y * -0.08, end, 0.09])
	if tracers.size() > 16:
		tracers.pop_front()

func reload():
	if reload_cd > 0.0 or ammo == weapon_defs[weapon_names[cur_weapon]].clip:
		return
	reload_cd = 1.6
	Sfx.play("reload")

func end_round(player_won):
	state = "ROUND_END"
	state_time = 0.0
	if player_won:
		score_team += 1
		money += 2000
		message = "РАУНД ВЫЙГРАН"
	else:
		score_enemy += 1
		money += 1400
		message = "РАУНД ПРОИГРАН"

func _input(event):
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var sens = 0.0022
		player.rotation.y -= event.relative.x * sens
		camera.rotation.x = clamp(camera.rotation.x - event.relative.y * sens, -1.45, 1.45)

	if event is InputEventMouseButton:
		if event.button_index == 1 and event.pressed:
			if state == "LIVE":
				shoot()
		if event.button_index == 2 and event.pressed and state == "LIVE":
			pass

	if event is InputEventKey:
		var sc = event.scancode
		if sc == 32 and event.pressed:  # Space
			if state == "MENU":
				money = 800
				start_round()
			elif state == "BUY":
				state = "LIVE"
				state_time = 0.0
				message = "ОГОНЬ!"
			elif state == "ROUND_END":
				start_round()
			elif state == "LIVE":
				var on_floor = player.is_on_floor()
				if on_floor:
					velocity.y = 8.4
					bhop_chain += 1
					if bhop_chain > 1:
						add_style(4)
					Sfx.play("jump")
				else:
					var kicked = false
					for i in range(player.get_slide_count()):
						var n = player.get_slide_collision(i).normal
						if abs(n.y) < 0.35:
							velocity += Vector3(n.x, 0, n.z) * 7.0
							velocity.y = max(velocity.y, 6.5)
							kicked = true
					if kicked:
						add_style(8)
						Sfx.play("jump")
					else:
						velocity.y = 8.4
		if sc == 16 or sc == 17:  # Shift
			keys["shift"] = event.pressed
		if sc == 69 and event.pressed and state == "LIVE":  # E
			try_bomb()
		if sc == 82 and event.pressed and state == "LIVE":  # R
			reload()
		if sc == 70 and event.pressed and state == "LIVE":  # F — knife inspect
			add_style(3)
			Sfx.play("reload")
		if sc == 66 and event.pressed and state == "BUY":  # B
			message = "ЗАКУПКА: 1–6"
		if sc == 16777217 and event.pressed:  # Esc
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
			message = "КЛИК ПО ОКНУ — продолжить"
		if sc >= 49 and sc <= 54 and event.pressed:  # 1..6
			var idx = sc - 49
			if state == "BUY" or state == "LIVE":
				buy(idx)
		if sc >= 49 and sc <= 57 and event.pressed:
			keys[str(sc)] = true

	if event is InputEventKey and not event.pressed:
		var sc2 = event.scancode
		if sc2 >= 49 and sc2 <= 57:
			keys[str(sc2)] = false

	if event is InputEventMouseButton and Input.get_mouse_mode() == Input.MOUSE_MODE_VISIBLE and event.pressed:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func try_bomb():
	if bomb_planted:
		return
	var d = Vector2(player.translation.x - 20, player.translation.z - 20).length()
	if d < 4.0:
		bomb_planted = true
		bomb_time = 40.0
		message = "C4 ЗАЛОЖЕН — 40 СЕК"
		Sfx.play("plant")
	else:
		message = "ПОДОЙДИ К ТОЧКЕ A"

func _physics_process(delta):
	if player == null:
		return
	var fwd = Vector3(-sin(player.rotation.y), 0, -cos(player.rotation.y))
	var right = Vector3(cos(player.rotation.y), 0, -sin(player.rotation.y))
	var wish = Vector3.ZERO
	if keys.has("W") and keys["W"]:
		wish += fwd
	if keys.has("S") and keys["S"]:
		wish -= fwd
	if keys.has("D") and keys["D"]:
		wish += right
	if keys.has("A") and keys["A"]:
		wish -= right
	if event_key(87): wish += fwd
	if event_key(83): wish -= fwd
	if event_key(68): wish += right
	if event_key(65): wish -= right
	wish = wish.normalized()

	var on_floor = player.is_on_floor()
	var sprint = keys.get("shift", false)
	var maxspeed = 6.0 if sprint else (10.5 if on_floor else 11.0)
	var accel = 12.0 if on_floor else 1.6
	var addspeed = maxspeed - velocity.dot(wish)
	if addspeed > 0.0:
		velocity += wish * min(accel * maxspeed * delta, addspeed)
	if on_floor:
		var fr = clamp(1.0 - 8.0 * delta, 0.0, 1.0)
		velocity.x *= fr
		velocity.z *= fr
		bhop_chain = 0
	velocity.y += -25.0 * delta
	velocity = player.move_and_slide(velocity, UP, true, 4, 0.8, true)
	speed = Vector2(velocity.x, velocity.z).length()

func event_key(sc):
	return Input.is_key_pressed(sc)

func _process(delta):
	fps = 1.0 / max(delta, 0.0001)
	state_time += delta
	fire_cd = max(0.0, fire_cd - delta)
	hitmark = max(0.0, hitmark - delta)
	recoil = lerp(recoil, 0.0, clamp(delta * 9.0, 0.0, 1.0))
	view_kick = lerp(view_kick, 0.0, clamp(delta * 12.0, 0.0, 1.0))
	if reload_cd > 0.0:
		reload_cd -= delta
		if reload_cd <= 0.0:
			ammo = weapon_defs[weapon_names[cur_weapon]].clip
			Sfx.play("reload_end")
	if style_timer > 0.0:
		style_timer -= delta
	elif style_pts > 0.0:
		style_pts = max(0.0, style_pts - delta * 6.0)

	# continuous fire
	var w = weapon_names[cur_weapon]
	if state == "LIVE" and weapon_defs[w].auto and Input.is_mouse_button_pressed(1) and fire_cd <= 0.0:
		shoot()

	# viewmodel animation
	if viewmodel != null:
		bob_t += delta * (speed * 0.7)
		viewmodel.translation = Vector3(
			0.30 + sin(bob_t) * 0.007 * min(speed / 8.0, 1.0),
			-0.28 + cos(bob_t * 2.0) * 0.006 * min(speed / 8.0, 1.0) - view_kick * 0.5,
			-0.62 + view_kick
		)
		viewmodel.rotation.x = recoil * 1.6
		camera.rotation.x = clamp(camera.rotation.x + recoil * 0.012, -1.45, 1.45)

	update_bots(delta)
	update_round(delta)
	update_tracers(delta)
	if hud != null:
		hud.refresh()

func update_bots(delta):
	if state != "LIVE":
		return
	for b in bots:
		if not b.alive:
			continue
		var node = b.node
		var origin = node.global_transform.origin
		var to_player = player.global_transform.origin - origin
		var dist = to_player.length()
		var eye = origin + Vector3(0, 1.4, 0)
		var p_eye = player.global_transform.origin + Vector3(0, 1.4, 0)
		var los = get_world().direct_space_state.intersect_ray(eye, p_eye, [node, player])
		var sees = los.size() == 0
		if sees and dist < 70.0:
			b.target = player.global_transform.origin
			b.shoot_cd -= delta
			if b.shoot_cd <= 0.0:
				b.shoot_cd = rand_range(0.35, 0.95)
				var chance = 0.28 if dist > 25.0 else 0.45
				if randf() < chance:
					damage_player(9)
					tracers.append([eye, p_eye, 0.08])
		else:
			if origin.distance_to(b.target) < 2.0:
				b.wp = (b.wp + 1) % waypoints.size()
				b.target = waypoints[b.wp]
		var dir = b.target - origin
		dir.y = 0
		if dir.length() > 0.8:
			dir = dir.normalized()
			var sc = 3.2 if sees else 2.4
			node.move_and_slide(Vector3(dir.x * sc, -4.0, dir.z * sc), UP)
		if sees:
			node.look_at(Vector3(player.global_transform.origin.x, origin.y, player.global_transform.origin.z), UP)

func update_round(delta):
	if state == "BUY" and state_time > 14.0:
		state = "LIVE"
		state_time = 0.0
		message = "ОГОНЬ!"
	elif state == "LIVE":
		var alive = 0
		for b in bots:
			if b.alive:
				alive += 1
		if alive == 0:
			end_round(true)
		if bomb_planted:
			bomb_time -= delta
			var defusing = 0
			for b in bots:
				if b.alive and Vector2(b.node.translation.x - 20, b.node.translation.z - 20).length() < 3.0:
					defusing += 1
			if defusing > 0:
				bomb_defuse += delta * defusing
				if bomb_defuse >= 5.0:
					bomb_planted = false
					message = "БОМБА ОБЕЗВРЕЖЕНА"
					end_round(false)
			if bomb_time <= 0.0:
				Sfx.play("boom")
				end_round(true)
	elif state == "ROUND_END" and state_time > 3.5:
		start_round()

func update_tracers(delta):
	immediate.clear()
	immediate.begin(Mesh.PRIMITIVE_LINES)
	var i = 0
	while i < tracers.size():
		tracers[i][2] -= delta
		if tracers[i][2] <= 0.0:
			tracers.remove(i)
		else:
			immediate.add_vertex(tracers[i][0])
			immediate.add_vertex(tracers[i][1])
			i += 1
	immediate.end()
