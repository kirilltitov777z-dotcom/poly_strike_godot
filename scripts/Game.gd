extends Node
# Poly Strike - Godot 3.5 / GLES2. Everything procedural: textures, Mirage-like map, weapons, bots, HUD.

const UP = Vector3(0, 1, 0)
const WALL_H = 4.5
const WALL_T = 1.4
const GRAVITY = 25.0
const JUMP_V = 8.2
const RUN_SPEED = 7.4
const WALK_SPEED = 3.8
const ROUND_TIME = 115.0
const BUY_TIME = 15.0
const BOMB_TIME = 40.0
const PLANT_TIME = 3.2
const DEFUSE_TIME = 5.0
const SITE_A = Vector2(40.0, -24.0)
const SITE_B = Vector2(-44.0, -17.0)

# ---------- game state ----------
var state = "BUY"
var state_time = 0.0
var score_team = 0
var score_enemy = 0
var money = 800
var hp = 100
var armor = 0
var kills = 0
var deaths = 0
var round_num = 1
var style_pts = 0.0
var style_timer = 0.0
var round_time = ROUND_TIME
var bomb_planted = false
var bomb_time = 0.0
var bomb_site = ""
var plant_progress = 0.0
var defuse_progress = 0.0
var paused = false
var message = ""
var message_time = 0.0
var killfeed = []
var fps = 60.0

# ---------- weapons ----------
var weapon_ids = ["usp", "deagle", "mp5", "ak47", "m4a4", "awp", "knife"]
var weapon_names = ["USP-S", "Desert Eagle", "MP5-SD", "AK-47", "M4A4", "AWP", "Knife"]
var weapon_defs = {
	"usp": {"dmg": 35, "rpm": 352, "mag": 12, "reserve": 24, "spread": 0.008, "range": 90, "auto": false, "price": 0, "reload": 2.0, "kick": 0.10, "sound": "usp", "zoom": 0},
	"deagle": {"dmg": 63, "rpm": 267, "mag": 7, "reserve": 35, "spread": 0.011, "range": 110, "auto": false, "price": 700, "reload": 1.9, "kick": 0.20, "sound": "deagle", "zoom": 0},
	"mp5": {"dmg": 27, "rpm": 750, "mag": 30, "reserve": 90, "spread": 0.010, "range": 100, "auto": true, "price": 1500, "reload": 2.1, "kick": 0.07, "sound": "mp5", "zoom": 0},
	"ak47": {"dmg": 36, "rpm": 600, "mag": 30, "reserve": 90, "spread": 0.009, "range": 140, "auto": true, "price": 2700, "reload": 2.4, "kick": 0.12, "sound": "shot", "zoom": 0},
	"m4a4": {"dmg": 33, "rpm": 666, "mag": 30, "reserve": 90, "spread": 0.008, "range": 140, "auto": true, "price": 3100, "reload": 2.3, "kick": 0.10, "sound": "shot", "zoom": 0},
	"awp": {"dmg": 115, "rpm": 41, "mag": 10, "reserve": 30, "spread": 0.0015, "range": 200, "auto": false, "price": 4750, "reload": 2.8, "kick": 0.38, "sound": "awp", "zoom": 35},
	"knife": {"dmg": 65, "rpm": 150, "mag": 1, "reserve": 0, "spread": 0.0, "range": 2.4, "auto": false, "price": 0, "reload": 0.1, "kick": 0.05, "sound": "knife", "zoom": 0}
}
var cur_weapon = 0
var owned = {"usp": true, "deagle": false, "mp5": false, "ak47": false, "m4a4": false, "awp": false, "knife": true}
var ammo = 12
var reserve = 24
var fire_cd = 0.0
var reload_t = 0.0
var reload_total = 1.0
var recoil = 0.0
var view_kick = 0.0
var muzzle_t = 0.0
var knife_anim = 0.0
var zoomed = false
var hitmark = 0.0
var hit_head = false
var damage_flash = 0.0
var white_flash = 0.0
var bob_t = 0.0
var flash_light_t = 0.0

# ---------- player ----------
var player
var camera
var viewmodel
var hud
var bots = []
var crates = []
var tracers = []
var waypoints = []
var immediate
var yaw = PI
var pitch = 0.0
var vel = Vector3.ZERO
var speed = 0.0
var jump_buffer = 0.0
var bhop_air = 0.0
var land_time = 0.0
var was_floor = true
var step_t = 0.0
var space_prev = false

# ---------- world building ----------
var mats = {}
var surfaces = {}
var vm_models = {}
var vm_mats = {}
var bot_mesh_cache = []
var bot_mats = {}
var _tex_kinds = {}

func _ready():
	randomize()
	Engine.target_fps = 60
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	Sfx.init()
	build_materials()
	build_world()
	build_player()
	build_viewmodels()
	build_hud()
	start_round()

# ============================================================
#  PROCEDURAL TEXTURES + MATERIALS
# ============================================================
func _h(x, y):
	var v = sin(float(x) * 12.9898 + float(y) * 78.233) * 43758.5453
	return v - floor(v)

func build_materials():
	mats["sand"] = make_mat("sand", "sand")
	mats["wall"] = make_mat("wall", "wall")
	mats["brick"] = make_mat("brick", "brick")
	mats["wood"] = make_mat("wood", "wood")
	mats["concrete"] = make_mat("concrete", "concrete")
	mats["metal"] = make_mat("metal", "metal")
	mats["door"] = make_mat("door", "door")
	mats["site"] = make_mat("site", "site")
	mats["grass"] = make_mat("grass", "grass")

func make_mat(key, kind):
	var img = Image.new()
	img.create(64, 64, false, Image.FORMAT_RGB8)
	img.lock()
	for y in range(64):
		for x in range(64):
			img.set_pixel(x, y, tex_pixel(kind, x, y))
	img.unlock()
	var tex = ImageTexture.new()
	tex.create_from_image(img, Texture.FLAG_MIPMAPS | Texture.FLAG_REPEAT | Texture.FLAG_FILTER)
	var m = SpatialMaterial.new()
	m.albedo_texture = tex
	m.albedo_color = Color(1, 1, 1)
	m.roughness = 1.0
	m.metallic = 0.0
	m.metallic_specular = 0.0
	m.params_diffuse_mode = SpatialMaterial.DIFFUSE_LAMBERT
	m.params_specular_mode = SpatialMaterial.SPECULAR_DISABLED
	m.params_cull_mode = SpatialMaterial.CULL_BACK
	return m

func _n(x, y, amt):
	var d = (_h(x, y) - 0.5) * amt
	return d

func tex_pixel(kind, x, y):
	var n = _n(x, y, 0.09)
	if kind == "sand":
		var c = Color(0.71 + n, 0.63 + n, 0.49 + n)
		if x % 32 == 0 or y % 32 == 0:
			c = Color(0.52, 0.45, 0.35)
		elif _h(x / 32, y / 32) > 0.72:
			c = Color(0.66 + n, 0.58 + n, 0.44 + n)
		return c
	elif kind == "wall":
		var row = int(y / 16)
		var off = 16 if row % 2 == 1 else 0
		var sx = (x + off) % 32
		var bias = (_h(row + 7, int((x + off) / 32)) - 0.5) * 0.07
		var c = Color(0.80 + bias + n, 0.71 + bias + n, 0.55 + bias + n)
		if y % 16 == 0 or sx == 0:
			c = Color(0.55, 0.47, 0.35)
		if y % 16 == 1 and sx > 1:
			c = Color(0.86 + bias, 0.78 + bias, 0.62 + bias)
		return c
	elif kind == "brick":
		var row2 = int(y / 8)
		var off2 = 8 if row2 % 2 == 1 else 0
		var sx2 = (x + off2) % 16
		var bias2 = (_h(row2 + 3, int((x + off2) / 16)) - 0.5) * 0.08
		var c = Color(0.64 + bias2 + n, 0.37 + bias2 + n * 0.6, 0.27 + bias2 + n * 0.5)
		if y % 8 == 0 or sx2 == 0:
			c = Color(0.80, 0.76, 0.68)
		return c
	elif kind == "wood":
		var plank = int(x / 16)
		var pb = (_h(plank, 5) - 0.5) * 0.08
		var grain = sin(float(y) * 0.7 + float(x) * 0.25 + plank * 2.0) * 0.025
		var c = Color(0.63 + pb + grain, 0.44 + pb + grain * 0.7, 0.23 + pb + grain * 0.5)
		if x % 16 == 0 or x % 16 == 15:
			c = Color(0.34, 0.22, 0.11)
		if x == 0 or x == 63 or y == 0 or y == 63:
			c = Color(0.38, 0.25, 0.12)
		var d1 = abs(((x + y) % 64) - 32)
		var d2 = abs(((x - y + 64) % 64) - 32)
		if d1 < 2 or d2 < 2:
			c = Color(0.40, 0.27, 0.13)
		return c
	elif kind == "concrete":
		var c = Color(0.57 + n, 0.58 + n, 0.60 + n)
		if x % 32 == 0 or y % 16 == 0:
			c = Color(0.44, 0.45, 0.47)
		elif _h(x / 8, y / 8) > 0.85:
			c = Color(0.50 + n, 0.51 + n, 0.53 + n)
		return c
	elif kind == "metal":
		var stripe = sin(float(y) * 1.3) * 0.04 + n
		var c = Color(0.44 + stripe, 0.48 + stripe, 0.53 + stripe)
		if (x % 32 == 6 or x % 32 == 26) and (y % 32 == 6 or y % 32 == 26):
			c = Color(0.22, 0.24, 0.27)
		return c
	elif kind == "door":
		var pk = int(x / 16)
		var pb3 = (_h(pk, 11) - 0.5) * 0.06
		var c = Color(0.16 + pb3, 0.44 + pb3, 0.44 + pb3)
		if x % 16 == 0 or x == 0 or x == 63 or y == 0 or y == 63:
			c = Color(0.07, 0.23, 0.24)
		if abs(y - 20) < 2 or abs(y - 42) < 2:
			c = Color(0.11, 0.34, 0.34)
		return c
	elif kind == "site":
		var c = Color(0.84, 0.56, 0.22)
		var t = (x + y) % 32
		if t < 7:
			c = Color(0.93, 0.88, 0.74)
		return c
	elif kind == "grass":
		var n2 = _n(x * 3, y * 3, 0.14)
		var c = Color(0.42 + n2, 0.50 + n2, 0.30 + n2 * 0.6)
		if _h(x / 2, y / 2) > 0.8:
			c = Color(0.36, 0.45, 0.26)
		return c
	return Color(1, 0, 1)

# ============================================================
#  WORLD GEOMETRY (merged per material, CS-style blockout)
# ============================================================
func get_st(name):
	if not surfaces.has(name):
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		surfaces[name] = st
	return surfaces[name]

func _wface(st, c, n, upv, hw, hh, s):
	var r = (-n).cross(upv)
	var a = c - r * hw + upv * hh
	var b = c + r * hw + upv * hh
	var cc = c + r * hw - upv * hh
	var d = c - r * hw - upv * hh
	st.add_normal(n); st.add_uv(Vector2(a.dot(r), -a.dot(upv)) * s); st.add_vertex(a)
	st.add_normal(n); st.add_uv(Vector2(b.dot(r), -b.dot(upv)) * s); st.add_vertex(b)
	st.add_normal(n); st.add_uv(Vector2(cc.dot(r), -cc.dot(upv)) * s); st.add_vertex(cc)
	st.add_normal(n); st.add_uv(Vector2(a.dot(r), -a.dot(upv)) * s); st.add_vertex(a)
	st.add_normal(n); st.add_uv(Vector2(cc.dot(r), -cc.dot(upv)) * s); st.add_vertex(cc)
	st.add_normal(n); st.add_uv(Vector2(d.dot(r), -d.dot(upv)) * s); st.add_vertex(d)

func wbox(pos, size, mat_name, solid = true, uv_scale = 0.5, meta = {}):
	var st = get_st(mat_name)
	var px = pos.x; var py = pos.y; var pz = pos.z
	var hx = size.x * 0.5; var hy = size.y * 0.5; var hz = size.z * 0.5
	_wface(st, Vector3(px, py, pz + hz), Vector3(0, 0, 1), Vector3(0, 1, 0), hx, hy, uv_scale)
	_wface(st, Vector3(px, py, pz - hz), Vector3(0, 0, -1), Vector3(0, 1, 0), hx, hy, uv_scale)
	_wface(st, Vector3(px + hx, py, pz), Vector3(1, 0, 0), Vector3(0, 1, 0), hz, hy, uv_scale)
	_wface(st, Vector3(px - hx, py, pz), Vector3(-1, 0, 0), Vector3(0, 1, 0), hz, hy, uv_scale)
	_wface(st, Vector3(px, py + hy, pz), Vector3(0, 1, 0), Vector3(0, 0, -1), hx, hz, uv_scale)
	_wface(st, Vector3(px, py - hy, pz), Vector3(0, -1, 0), Vector3(0, 0, 1), hx, hz, uv_scale)
	if solid:
		var body = StaticBody.new()
		var cs = CollisionShape.new()
		var shape = BoxShape.new()
		shape.extents = size * 0.5
		cs.shape = shape
		body.add_child(cs)
		body.translation = pos
		for k in meta.keys():
			body.set_meta(k, meta[k])
		add_child(body)
		return body
	return null

# wall running along Z at fixed x, from z0 to z1
func wall_x(x, z0, z1, mat_name = "wall", h = WALL_H):
	var zc = (z0 + z1) * 0.5
	var lz = abs(z1 - z0) + WALL_T
	wbox(Vector3(x, h * 0.5, zc), Vector3(WALL_T, h, lz), mat_name, true, 0.5)

# wall running along X at fixed z, from x0 to x1
func wall_z(z, x0, x1, mat_name = "wall", h = WALL_H):
	var xc = (x0 + x1) * 0.5
	var lx = abs(x1 - x0) + WALL_T
	wbox(Vector3(xc, h * 0.5, z), Vector3(lx, h, WALL_T), mat_name, true, 0.5)

# doorway frame (decorative + solid posts)
func door_frame(x, z, along_x, mat_name = "door"):
	var h = 3.6
	if along_x:
		wbox(Vector3(x - 2.3, h * 0.5, z), Vector3(0.6, h, WALL_T + 0.2), mat_name, true, 0.5)
		wbox(Vector3(x + 2.3, h * 0.5, z), Vector3(0.6, h, WALL_T + 0.2), mat_name, true, 0.5)
		wbox(Vector3(x, h + 0.3, z), Vector3(5.2, 0.7, WALL_T + 0.2), mat_name, true, 0.5)
	else:
		wbox(Vector3(x, h * 0.5, z - 2.3), Vector3(WALL_T + 0.2, h, 0.6), mat_name, true, 0.5)
		wbox(Vector3(x, h * 0.5, z + 2.3), Vector3(WALL_T + 0.2, h, 0.6), mat_name, true, 0.5)
		wbox(Vector3(x, h + 0.3, z), Vector3(WALL_T + 0.2, 0.7, 5.2), mat_name, true, 0.5)

func commit_world():
	for k in surfaces.keys():
		var st = surfaces[k]
		var mesh = st.commit()
		var mi = MeshInstance.new()
		mi.mesh = mesh
		mesh.surface_set_material(0, mats[k])
		mi.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	surfaces.clear()

func add_crate(pos, size = Vector3(1.5, 1.5, 1.5)):
	var body = StaticBody.new()
	var cs = CollisionShape.new()
	var shape = BoxShape.new()
	shape.extents = size * 0.5
	cs.shape = shape
	body.add_child(cs)
	var mi = MeshInstance.new()
	var cm = CubeMesh.new()
	cm.size = size
	mi.mesh = cm
	mi.material_override = mats["wood"]
	mi.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)
	body.translation = pos
	body.set_meta("crate", true)
	body.set_meta("hp", 4)
	add_child(body)
	crates.append(body)
	return body

# ============================================================
#  DE_MIRAGE INSPIRED LAYOUT (blockout)
# ============================================================
func build_world():
	var world = World.new()
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.68, 0.84)
	env.ambient_light_color = Color(0.74, 0.77, 0.85)
	env.ambient_light_energy = 0.78
	env.fog_enabled = true
	env.fog_color = Color(0.62, 0.72, 0.84)
	env.fog_depth_begin = 38.0
	env.fog_depth_end = 130.0
	world.environment = env
	get_viewport().world = world

	var sun = DirectionalLight.new()
	sun.light_color = Color(1.0, 0.95, 0.84)
	sun.light_energy = 0.95
	sun.shadow_enabled = false
	sun.rotation_degrees = Vector3(-55, -35, 0)
	add_child(sun)

	# ground + perimeter
	wbox(Vector3(0, -0.5, 0), Vector3(140, 1, 140), "sand", true, 0.5)
	wall_x(-64, -66, 66, "wall", 9)
	wall_x(64, -66, 66, "wall", 9)
	wall_z(-64, -66, 66, "wall", 9)
	wall_z(64, -66, 66, "wall", 9)

	# ---- T spawn (north, x -12..12, z -62..-40) ----
	wall_x(-12, -62, -56, "wall")
	wall_x(-12, -46, -40, "wall")
	wall_x(12, -62, -56, "wall")
	wall_x(12, -46, -40, "wall")
	wall_z(-40, -12, -7, "wall")
	wall_z(-40, 7, 12, "wall")

	# ---- T -> B corridor (x -42..-12, z -56..-46) ----
	wall_z(-56, -42, -12, "wall")
	wall_z(-46, -42, -12, "wall")

	# ---- B apartments (x -58..-42, z -56..-30) ----
	wall_z(-56, -58, -42, "wall")
	wall_x(-58, -56, -30, "brick")
	wall_x(-42, -46, -30, "wall")

	# ---- B site (x -58..-30, z -30..-4) ----
	wall_x(-58, -30, -4, "wall")
	wall_x(-30, -30, -4, "brick")
	wall_z(-30, -42, -30, "wall")
	wall_z(-4, -58, -50, "wall")
	wall_z(-4, -36, -30, "wall")
	wbox(Vector3(-44, 0.03, -18), Vector3(18, 0.06, 16), "site", false, 0.5)
	wbox(Vector3(-48, 1.25, -10.5), Vector3(7, 2.5, 3.0), "metal", true, 0.5)          # van
	wbox(Vector3(-38, 0.5, -28), Vector3(8, 1.0, 1.4), "wood", true, 0.5)              # bench
	wbox(Vector3(-33, 1.5, -19), Vector3(1.5, 3.0, 8.0), "brick", true, 0.5)           # pillar
	add_crate(Vector3(-40, 0.75, -18))
	add_crate(Vector3(-38.5, 0.75, -18))
	add_crate(Vector3(-40, 2.25, -18))

	# ---- Connector / underpass (x -58..-7, z -4..6) ----
	wall_x(-58, -4, 6, "wall")
	wall_z(-4, -30, -7, "wall")
	wall_z(6, -58, -46, "brick")
	wall_z(6, -34, -7, "brick")
	wbox(Vector3(-30, 1.0, 4.2), Vector3(3, 2.0, 1.2), "concrete", true, 0.5)

	# ---- Mid (x -7..7, z -40..16) ----
	wall_x(-7, -40, -4, "wall")
	wall_x(-7, 6, 16, "wall")
	wall_x(7, -40, -6, "wall")
	wall_x(7, 6, 16, "wall")
	wall_z(16, -7, -5, "wall")
	wall_z(16, 5, 7, "wall")
	wbox(Vector3(-4.5, 1.7, -22), Vector3(5.0, 3.4, 1.0), "door", true, 0.5)   # mid doors
	wbox(Vector3(4.5, 1.7, -22), Vector3(5.0, 3.4, 1.0), "door", true, 0.5)
	wbox(Vector3(0, 4.0, -22), Vector3(14, 1.0, 1.0), "wood", true, 0.5)
	wbox(Vector3(4.2, 1.5, -34), Vector3(4.0, 3.0, 6.0), "wall", true, 0.5)    # top mid block
	add_crate(Vector3(-4.2, 0.75, -12))                                        # mid boxes
	add_crate(Vector3(4.2, 0.75, -12))

	# ---- Mid -> CT corridor (x -5..5, z 16..42) ----
	wall_x(-5, 16, 42, "wall")
	wall_x(5, 16, 42, "wall")

	# ---- CT spawn (x -12..12, z 42..62) ----
	wall_z(42, -12, -5, "wall")
	wall_z(42, 5, 12, "wall")
	wall_x(-12, 42, 44, "wall")
	wall_x(-12, 52, 62, "wall")
	wall_x(12, 42, 44, "wall")
	wall_x(12, 54, 62, "wall")
	add_crate(Vector3(-8, 0.75, 58))
	add_crate(Vector3(8, 0.75, 58))

	# ---- Short / catwalk (x 6..30, z -6..6) ----
	wall_z(-6, 6, 30, "wall")
	wall_z(6, 6, 30, "wall")
	wbox(Vector3(18, 1.2, -4.6), Vector3(4.0, 2.4, 1.2), "concrete", true, 0.5)

	# ---- Short/Jungle vertical corridor (x 30..42, z -10..54) ----
	wall_x(42, -10, 54, "brick")
	wall_x(30, -10, -6, "wall")
	wall_x(30, 6, 44, "wall")
	wall_z(54, 30, 42, "wall")

	# ---- CT -> A corridor (x 12..30, z 44..54) ----
	wall_z(44, 12, 30, "wall")
	wall_z(54, 12, 30, "wall")

	# ---- A site (x 28..58, z -38..-10) ----
	wall_x(28, -38, -10, "wall")
	wall_x(58, -38, -10, "brick")
	wall_z(-10, 28, 30, "wall")
	wall_z(-10, 42, 58, "wall")
	wall_z(-38, 28, 48, "wall")
	wall_x(48, -46, -38, "wall")
	wall_x(58, -56, -38, "brick")
	wbox(Vector3(40, 0.03, -24), Vector3(18, 0.06, 16), "site", false, 0.5)
	wbox(Vector3(52, 1.5, -24), Vector3(2.5, 3.0, 2.5), "brick", true, 0.5)   # pillar
	wbox(Vector3(37, 0.6, -34), Vector3(10, 1.2, 8.0), "concrete", true, 0.5) # palace platform
	wbox(Vector3(37, 0.3, -29.4), Vector3(6, 0.6, 1.6), "concrete", true, 0.5)
	add_crate(Vector3(40, 0.75, -22))
	add_crate(Vector3(42.6, 0.75, -22))
	add_crate(Vector3(37.8, 0.75, -24.6))
	add_crate(Vector3(40, 2.25, -22))

	# ---- T -> A corridor + ramp ----
	wall_z(-56, 12, 58, "wall")
	wall_z(-46, 12, 48, "wall")
	wbox(Vector3(35, 1.0, -48.6), Vector3(5, 2.0, 1.2), "concrete", true, 0.5)

	# ---- Market + CT -> B corridor ----
	wall_x(-46, 6, 52, "brick")
	wall_x(-34, 6, 44, "wall")
	wall_z(52, -46, -34, "wall")
	wall_z(44, -34, -12, "wall")
	wall_z(52, -34, -12, "wall")
	wbox(Vector3(-35.5, 1.0, 30), Vector3(1.4, 2.0, 3.0), "wood", true, 0.5)

	# T spawn + B corridor cover crates
	add_crate(Vector3(-7, 0.75, -58))
	add_crate(Vector3(7, 0.75, -58))
	wbox(Vector3(-27, 1.0, -53), Vector3(5, 2.0, 1.2), "concrete", true, 0.5)

	# decorative cover near T spawn

	commit_world()

	# waypoints for bots (x, y, z)
	waypoints = [
		Vector3(0, 0, 46), Vector3(-22, 0, 48), Vector3(-40, 0, 48), Vector3(-40, 0, 12),
		Vector3(-42, 0, 1), Vector3(-43, 0, -17), Vector3(-20, 0, 1), Vector3(0, 0, 2),
		Vector3(0, 0, -16), Vector3(0, 0, -30), Vector3(0, 0, -50), Vector3(18, 0, 0),
		Vector3(36, 0, -2), Vector3(36, 0, -16), Vector3(36, 0, 20), Vector3(22, 0, 48),
		Vector3(55.5, 0, -20), Vector3(53, 0, -42), Vector3(53, 0, -51), Vector3(30, 0, -51),
		Vector3(-30, 0, -51), Vector3(-50, 0, -48), Vector3(-51, 0, -22), Vector3(0, 0, 30),
		Vector3(0, 0, 12), Vector3(-8, 0, 50), Vector3(8, 0, 50), Vector3(-44, 0, 28),
		Vector3(-43, 0, -7), Vector3(36, 0, 48)
	]

	# tracer ImmediateGeometry
	immediate = ImmediateGeometry.new()
	var im = SpatialMaterial.new()
	im.albedo_color = Color(1.0, 0.88, 0.35)
	im.emission_enabled = true
	im.emission = Color(1.0, 0.8, 0.2)
	im.emission_energy = 2.0
	im.flags_unshaded = true
	immediate.material_override = im
	add_child(immediate)

# ============================================================
#  BOX MESH HELPERS (viewmodels / bots / humanoids)
# ============================================================
func add_box_xf(st, xf, size):
	var h = size * 0.5
	var faces = [
		[Vector3(0, 0, h.z), Vector3(0, 0, 1), Vector3(0, 1, 0), h.x, h.y],
		[Vector3(0, 0, -h.z), Vector3(0, 0, -1), Vector3(0, 1, 0), h.x, h.y],
		[Vector3(h.x, 0, 0), Vector3(1, 0, 0), Vector3(0, 1, 0), h.z, h.y],
		[Vector3(-h.x, 0, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0), h.z, h.y],
		[Vector3(0, h.y, 0), Vector3(0, 1, 0), Vector3(0, 0, -1), h.x, h.z],
		[Vector3(0, -h.y, 0), Vector3(0, -1, 0), Vector3(0, 0, 1), h.x, h.z]
	]
	for f in faces:
		var c = f[0]
		var n = f[1]
		var upv = f[2]
		var hw = f[3]
		var hh = f[4]
		var r = (-n).cross(upv)
		var a = c - r * hw + upv * hh
		var b = c + r * hw + upv * hh
		var cc = c + r * hw - upv * hh
		var d = c - r * hw - upv * hh
		var nn = xf.basis.xform(n).normalized()
		var ax = xf.xform(a)
		var bx = xf.xform(b)
		var cx = xf.xform(cc)
		var dx = xf.xform(d)
		st.add_normal(nn); st.add_uv(Vector2(0, 0)); st.add_vertex(ax)
		st.add_normal(nn); st.add_uv(Vector2(1, 0)); st.add_vertex(bx)
		st.add_normal(nn); st.add_uv(Vector2(1, 1)); st.add_vertex(cx)
		st.add_normal(nn); st.add_uv(Vector2(0, 0)); st.add_vertex(ax)
		st.add_normal(nn); st.add_uv(Vector2(1, 1)); st.add_vertex(cx)
		st.add_normal(nn); st.add_uv(Vector2(0, 1)); st.add_vertex(dx)

func add_part(st, center, size, rot_deg = Vector3.ZERO):
	var basis = Basis()
	if rot_deg.x != 0.0:
		basis = basis.rotated(Vector3(1, 0, 0), deg2rad(rot_deg.x))
	if rot_deg.y != 0.0:
		basis = basis.rotated(Vector3(0, 1, 0), deg2rad(rot_deg.y))
	if rot_deg.z != 0.0:
		basis = basis.rotated(Vector3(0, 0, 1), deg2rad(rot_deg.z))
	add_box_xf(st, Transform(basis, center), size)

func part_st():
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

func st_mesh(st, mat):
	var mesh = st.commit()
	mesh.surface_set_material(0, mat)
	return mesh

# ============================================================
#  PLAYER + VIEWMODELS
# ============================================================
func build_player():
	player = KinematicBody.new()
	var col = CollisionShape.new()
	var cap = CapsuleShape.new()
	cap.radius = 0.38
	# Godot 3.5 CapsuleShape is Z-aligned and height excludes the caps:
	# rotate it upright and use cylinder height 1.8 - 2*radius -> total 1.8m.
	cap.height = 1.8 - 2.0 * 0.38
	col.shape = cap
	col.rotation_degrees = Vector3(90, 0, 0)
	col.translation = Vector3(0, 0.9, 0)
	player.add_child(col)
	var cam = Camera.new()
	cam.translation = Vector3(0, 1.62, 0)
	cam.fov = 90
	cam.near = 0.04
	cam.far = 160
	player.add_child(cam)
	camera = cam
	camera.current = true
	yaw = PI
	pitch = 0.0
	player.rotation = Vector3(0, yaw, 0)
	player.translation = Vector3(0, 0.05, -50)
	add_child(player)

	viewmodel = Spatial.new()
	viewmodel.translation = Vector3(0.27, -0.25, -0.44)
	camera.add_child(viewmodel)

func vm_mat(key, color, unshaded = false):
	if vm_mats.has(key):
		return vm_mats[key]
	var m = SpatialMaterial.new()
	m.albedo_color = color
	m.roughness = 1.0
	m.metallic = 0.0
	m.metallic_specular = 0.0
	m.params_diffuse_mode = SpatialMaterial.DIFFUSE_LAMBERT
	m.params_specular_mode = SpatialMaterial.SPECULAR_DISABLED
	if unshaded:
		m.flags_unshaded = true
	vm_mats[key] = m
	return m

func build_viewmodels():
	vm_mat("gun", Color(0.15, 0.16, 0.19))
	vm_mat("wood", Color(0.46, 0.29, 0.14))
	vm_mat("steel", Color(0.58, 0.60, 0.64))
	vm_mat("skin", Color(0.74, 0.57, 0.43))
	vm_mat("mag", Color(0.24, 0.25, 0.28))
	vm_mat("blade", Color(0.78, 0.81, 0.86))
	vm_mat("flash", Color(1.0, 0.9, 0.45), true)
	for id in weapon_ids:
		var node = Spatial.new()
		viewmodel.add_child(node)
		var parts = vm_gun_parts(id)
		var by_mat = {}
		for p in parts:
			var key = p[0]
			if not by_mat.has(key):
				by_mat[key] = part_st()
			add_part(by_mat[key], p[1], p[2], p[3] if p.size() > 3 else Vector3.ZERO)
		for key in by_mat.keys():
			var mi = MeshInstance.new()
			mi.mesh = st_mesh(by_mat[key], vm_mat(key, Color(1, 1, 1)))
			mi.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
			node.add_child(mi)
		# magazine
		var mag = null
		var mag_rest = Vector3.ZERO
		var mag_rot = Vector3.ZERO
		var md = vm_mag_def(id)
		if md.size() > 0:
			var mst = part_st()
			add_box_xf(mst, Transform(), md[0])
			mag = MeshInstance.new()
			mag.mesh = st_mesh(mst, vm_mat("mag", Color(1, 1, 1)))
			mag.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
			mag_rest = md[1]
			mag_rot = md[2]
			mag.translation = mag_rest
			mag.rotation_degrees = mag_rot
			node.add_child(mag)
		# muzzle flash quad
		var flash = MeshInstance.new()
		var qm = QuadMesh.new()
		qm.size = Vector2(0.24, 0.24)
		flash.mesh = qm
		flash.material_override = vm_mat("flash", Color(1, 1, 1))
		flash.translation = Vector3(0, 0.03, vm_muzzle_z(id))
		flash.visible = false
		flash.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
		node.add_child(flash)
		vm_models[id] = {"node": node, "mag": mag, "mag_rest": mag_rest, "mag_rot": mag_rot, "flash": flash}
		node.visible = false

func vm_muzzle_z(id):
	if id == "usp": return -0.63
	if id == "deagle": return -0.44
	if id == "mp5": return -0.58
	if id == "ak47": return -0.78
	if id == "m4a4": return -0.80
	if id == "awp": return -0.96
	return -0.50

func vm_mag_def(id):
	# returns [size, rest_position, rest_rotation_deg] or [] if no mag
	if id == "usp": return [Vector3(0.042, 0.15, 0.062), Vector3(0, -0.13, -0.035), Vector3(-16, 0, 0)]
	if id == "deagle": return [Vector3(0.05, 0.16, 0.07), Vector3(0, -0.13, -0.045), Vector3(-16, 0, 0)]
	if id == "mp5": return [Vector3(0.05, 0.22, 0.075), Vector3(0, -0.17, -0.20), Vector3(8, 0, 0)]
	if id == "ak47": return [Vector3(0.055, 0.24, 0.085), Vector3(0, -0.17, -0.20), Vector3(14, 0, 0)]
	if id == "m4a4": return [Vector3(0.055, 0.22, 0.08), Vector3(0, -0.17, -0.20), Vector3(6, 0, 0)]
	if id == "awp": return [Vector3(0.055, 0.13, 0.12), Vector3(0, -0.14, -0.22), Vector3(0, 0, 0)]
	return []

func vm_gun_parts(id):
	var p = []
	if id == "usp":
		p.append(["gun", Vector3(0, 0.02, -0.16), Vector3(0.055, 0.075, 0.30)])
		p.append(["gun", Vector3(0, 0.02, -0.46), Vector3(0.052, 0.052, 0.30)])
		p.append(["gun", Vector3(0, -0.10, -0.03), Vector3(0.055, 0.16, 0.085), Vector3(-16, 0, 0)])
		p.append(["steel", Vector3(0, 0.062, -0.04), Vector3(0.02, 0.015, 0.03)])
		p.append(["steel", Vector3(0, 0.062, -0.30), Vector3(0.02, 0.015, 0.03)])
		p.append(["skin", Vector3(0.005, -0.11, -0.02), Vector3(0.09, 0.11, 0.115)])
		p.append(["skin", Vector3(-0.015, -0.12, -0.09), Vector3(0.085, 0.10, 0.11)])
	elif id == "deagle":
		p.append(["steel", Vector3(0, 0.03, -0.20), Vector3(0.065, 0.09, 0.38)])
		p.append(["gun", Vector3(0, 0.03, -0.39), Vector3(0.05, 0.06, 0.05)])
		p.append(["gun", Vector3(0, -0.10, -0.04), Vector3(0.06, 0.17, 0.09), Vector3(-16, 0, 0)])
		p.append(["steel", Vector3(0, 0.082, -0.08), Vector3(0.022, 0.02, 0.03)])
		p.append(["skin", Vector3(0.005, -0.11, -0.02), Vector3(0.09, 0.11, 0.115)])
		p.append(["skin", Vector3(-0.015, -0.13, -0.08), Vector3(0.085, 0.10, 0.11)])
	elif id == "mp5":
		p.append(["gun", Vector3(0, 0.02, -0.18), Vector3(0.07, 0.10, 0.40)])
		p.append(["steel", Vector3(0, 0.03, -0.44), Vector3(0.055, 0.06, 0.22)])
		p.append(["gun", Vector3(0, -0.02, 0.05), Vector3(0.055, 0.10, 0.18), Vector3(-6, 0, 0)])
		p.append(["gun", Vector3(0, -0.10, -0.04), Vector3(0.055, 0.14, 0.08), Vector3(-12, 0, 0)])
		p.append(["skin", Vector3(0, -0.04, -0.30), Vector3(0.09, 0.085, 0.16)])
		p.append(["skin", Vector3(0, -0.13, -0.28), Vector3(0.085, 0.10, 0.10), Vector3(-10, 0, 0)])
		p.append(["steel", Vector3(0, 0.085, -0.30), Vector3(0.03, 0.03, 0.20)])
	elif id == "ak47":
		p.append(["gun", Vector3(0, 0.03, -0.22), Vector3(0.07, 0.095, 0.42)])
		p.append(["wood", Vector3(0, 0.015, -0.46), Vector3(0.075, 0.08, 0.20)])
		p.append(["gun", Vector3(0, 0.045, -0.64), Vector3(0.035, 0.035, 0.22)])
		p.append(["wood", Vector3(0, -0.04, 0.10), Vector3(0.06, 0.11, 0.26), Vector3(-8, 0, 0)])
		p.append(["wood", Vector3(0, -0.11, -0.04), Vector3(0.055, 0.15, 0.08), Vector3(-16, 0, 0)])
		p.append(["steel", Vector3(0, 0.09, -0.50), Vector3(0.035, 0.04, 0.26)])
		p.append(["steel", Vector3(0, 0.06, -0.70), Vector3(0.02, 0.045, 0.035)])
		p.append(["steel", Vector3(0, 0.06, -0.36), Vector3(0.02, 0.045, 0.035)])
		p.append(["skin", Vector3(0, -0.11, -0.02), Vector3(0.09, 0.11, 0.115)])
		p.append(["skin", Vector3(0, -0.07, -0.44), Vector3(0.085, 0.08, 0.14)])
	elif id == "m4a4":
		p.append(["gun", Vector3(0, 0.03, -0.22), Vector3(0.07, 0.10, 0.44)])
		p.append(["gun", Vector3(0, 0.03, -0.48), Vector3(0.08, 0.085, 0.22)])
		p.append(["steel", Vector3(0, 0.04, -0.68), Vector3(0.035, 0.035, 0.20)])
		p.append(["gun", Vector3(0, -0.02, 0.11), Vector3(0.06, 0.12, 0.24)])
		p.append(["gun", Vector3(0, -0.10, -0.04), Vector3(0.055, 0.14, 0.08), Vector3(-16, 0, 0)])
		p.append(["gun", Vector3(0, 0.10, -0.12), Vector3(0.03, 0.05, 0.20)])
		p.append(["steel", Vector3(0, 0.045, -0.74), Vector3(0.02, 0.05, 0.03)])
		p.append(["skin", Vector3(0, -0.10, -0.02), Vector3(0.09, 0.11, 0.115)])
		p.append(["skin", Vector3(0, -0.04, -0.46), Vector3(0.085, 0.08, 0.16)])
	elif id == "awp":
		p.append(["gun", Vector3(0, 0.03, -0.20), Vector3(0.07, 0.10, 0.42)])
		p.append(["steel", Vector3(0, 0.05, -0.70), Vector3(0.04, 0.04, 0.48)])
		p.append(["gun", Vector3(0, 0.15, -0.20), Vector3(0.055, 0.055, 0.34)])
		p.append(["steel", Vector3(0, 0.15, -0.38), Vector3(0.075, 0.075, 0.06)])
		p.append(["steel", Vector3(0, 0.15, -0.02), Vector3(0.075, 0.075, 0.06)])
		p.append(["steel", Vector3(0.075, 0.07, -0.06), Vector3(0.07, 0.03, 0.03)])
		p.append(["gun", Vector3(0, -0.04, 0.10), Vector3(0.06, 0.12, 0.26)])
		p.append(["gun", Vector3(0, -0.10, -0.04), Vector3(0.055, 0.14, 0.08), Vector3(-16, 0, 0)])
		p.append(["skin", Vector3(0, -0.10, -0.02), Vector3(0.09, 0.11, 0.115)])
		p.append(["skin", Vector3(0, -0.05, -0.46), Vector3(0.085, 0.08, 0.16)])
	elif id == "knife":
		p.append(["blade", Vector3(0, 0.025, -0.30), Vector3(0.018, 0.075, 0.36)])
		p.append(["blade", Vector3(0, 0.045, -0.49), Vector3(0.014, 0.045, 0.07)])
		p.append(["gun", Vector3(0, 0.0, -0.10), Vector3(0.09, 0.03, 0.03)])
		p.append(["wood", Vector3(0, -0.01, -0.01), Vector3(0.05, 0.06, 0.18), Vector3(-20, 0, 0)])
		p.append(["skin", Vector3(0, -0.06, 0.04), Vector3(0.095, 0.12, 0.125), Vector3(-15, 0, 0)])
	return p

# ============================================================
#  BOTS (humanoid, CT blue team) + ROUND FLOW
# ============================================================
var bot_spawns = [Vector3(-2, 0, 48), Vector3(2, 0, 48), Vector3(-5, 0, 51), Vector3(5, 0, 51)]
var bot_routes = [
	[0, 15, 29, 14, 12, 13, 16, 17, 18, 19, 10, 9, 8, 7, 6, 4, 28, 5, 22, 21, 20, 19, 10, 9, 8, 7, 24, 23, 0],
	[0, 25, 1, 2, 27, 3, 4, 28, 5, 22, 21, 20, 19, 10, 9, 8, 7, 24, 23, 0],
	[0, 29, 14, 12, 11, 7, 8, 9, 10, 19, 20, 21, 22, 5, 28, 4, 6, 7, 24, 23, 0],
	[0, 1, 2, 27, 3, 4, 28, 5, 22, 21, 20, 19, 10, 9, 8, 7, 6, 4, 3, 27, 2, 1, 25, 0]
]
var bot_names = ["BOT Alpha", "BOT Bravo", "BOT Charlie", "BOT Delta"]
var _bot_meshes = []

func get_bot_meshes():
	if _bot_meshes.size() > 0:
		return _bot_meshes
	var m_vest = vm_mat("ct_vest", Color(0.20, 0.36, 0.62))
	var m_pants = vm_mat("ct_pants", Color(0.18, 0.19, 0.23))
	var m_skin = vm_mat("ct_skin", Color(0.74, 0.57, 0.43))
	var m_gun = vm_mat("ct_gun", Color(0.12, 0.13, 0.15))
	var s_vest = part_st()
	var s_pants = part_st()
	var s_skin = part_st()
	var s_gun = part_st()
	# legs
	add_part(s_pants, Vector3(-0.13, 0.42, 0), Vector3(0.18, 0.84, 0.22))
	add_part(s_pants, Vector3(0.13, 0.42, 0), Vector3(0.18, 0.84, 0.22))
	# boots
	add_part(s_pants, Vector3(-0.13, 0.06, -0.04), Vector3(0.20, 0.12, 0.30))
	add_part(s_pants, Vector3(0.13, 0.06, -0.04), Vector3(0.20, 0.12, 0.30))
	# torso + vest
	add_part(s_vest, Vector3(0, 1.12, 0), Vector3(0.48, 0.62, 0.28))
	add_part(s_pants, Vector3(0, 0.84, 0), Vector3(0.44, 0.12, 0.26))
	# arms (rotated forward holding a rifle)
	add_part(s_vest, Vector3(-0.30, 1.08, -0.14), Vector3(0.14, 0.50, 0.14), Vector3(-58, 0, 0))
	add_part(s_vest, Vector3(0.30, 1.08, -0.18), Vector3(0.14, 0.50, 0.14), Vector3(-66, 12, 0))
	# hands
	add_part(s_skin, Vector3(-0.19, 0.98, -0.36), Vector3(0.11, 0.11, 0.11))
	add_part(s_skin, Vector3(0.16, 1.02, -0.42), Vector3(0.11, 0.11, 0.11))
	# neck + head + helmet
	add_part(s_skin, Vector3(0, 1.47, 0), Vector3(0.13, 0.10, 0.13))
	add_part(s_skin, Vector3(0, 1.62, 0), Vector3(0.27, 0.27, 0.27))
	add_part(s_vest, Vector3(0, 1.77, 0), Vector3(0.31, 0.09, 0.31))
	# rifle
	add_part(s_gun, Vector3(0.14, 1.14, -0.46), Vector3(0.07, 0.10, 0.62))
	add_part(s_gun, Vector3(0.14, 1.10, -0.66), Vector3(0.05, 0.16, 0.07))
	_bot_meshes.append([st_mesh(s_vest, m_vest), m_vest])
	_bot_meshes.append([st_mesh(s_pants, m_pants), m_pants])
	_bot_meshes.append([st_mesh(s_skin, m_skin), m_skin])
	_bot_meshes.append([st_mesh(s_gun, m_gun), m_gun])
	return _bot_meshes

func spawn_bot(index):
	var b = KinematicBody.new()
	var col = CollisionShape.new()
	var cap = CapsuleShape.new()
	cap.radius = 0.36
	cap.height = 1.8 - 2.0 * 0.36
	col.shape = cap
	col.rotation_degrees = Vector3(90, 0, 0)
	col.translation = Vector3(0, 0.9, 0)
	b.add_child(col)
	for pair in get_bot_meshes():
		var mi = MeshInstance.new()
		mi.mesh = pair[0]
		mi.material_override = pair[1]
		mi.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
		b.add_child(mi)
	var sp = bot_spawns[index % bot_spawns.size()]
	b.translation = Vector3(sp.x, 0.05, sp.z)
	b.set_meta("bot_index", index)
	add_child(b)
	var route = bot_routes[index % bot_routes.size()]
	var tgt = waypoints[route[0]]
	b.look_at(Vector3(tgt.x, b.translation.y, tgt.z), UP)
	bots.append({
		"node": b, "hp": 100, "alive": true, "route": route, "ri": 0,
		"target": tgt, "see": false, "see_time": 0.0, "shoot_cd": rand_range(0.4, 1.0),
		"stuck": 0.0, "last_pos": b.translation, "strafe_dir": 1.0, "strafe_t": rand_range(0.5, 1.5),
		"kills": 0, "defusing": false, "dead_t": 0.0
	})

func start_round():
	state = "BUY"
	state_time = 0.0
	round_time = ROUND_TIME
	bomb_planted = false
	bomb_time = 0.0
	bomb_site = ""
	plant_progress = 0.0
	defuse_progress = 0.0
	hp = 100
	vel = Vector3.ZERO
	jump_buffer = 0.0
	land_time = 0.0
	bhop_air = 0.0
	yaw = PI
	pitch = 0.0
	zoomed = false
	yaw = PI
	player.rotation = Vector3(0, yaw, 0)
	camera.rotation = Vector3.ZERO
	camera.fov = 90
	player.translation = Vector3(0, 0.05, -50)
	for b in bots:
		if b.node != null:
			b.node.queue_free()
	bots.clear()
	for i in range(bot_spawns.size()):
		spawn_bot(i)
	cur_weapon = clamp(cur_weapon, 0, weapon_ids.size() - 1)
	refill_for_round()
	equip(cur_weapon, false)
	set_message("ROUND " + str(round_num) + " - BUY TIME: 1-8 TO BUY, SPACE TO START")

func refill_for_round():
	var id = weapon_ids[cur_weapon]
	var d = weapon_defs[id]
	ammo = d.mag
	reserve = d.reserve

func set_message(txt, t = 3.0):
	message = txt
	message_time = t

func equip(idx, announce = true):
	idx = clamp(idx, 0, weapon_ids.size() - 1)
	cur_weapon = idx
	var id = weapon_ids[cur_weapon]
	var d = weapon_defs[id]
	ammo = d.mag
	reserve = d.reserve
	reload_t = 0.0
	fire_cd = 0.0
	zoom_t = 0.0
	zoomed = false
	for k in vm_models.keys():
		vm_models[k].node.visible = (k == id)
	viewmodel.visible = true
	viewmodel.translation = Vector3(0.27, -0.25, -0.44)
	viewmodel.rotation = Vector3.ZERO
	if announce:
		set_message("EQUIPPED: " + weapon_names[cur_weapon], 1.6)

func killfeed_add(txt):
	killfeed.append({"text": txt, "t": 5.0, "color": Color(1, 1, 1)})
	if killfeed.size() > 5:
		killfeed.pop_front()

func add_style(v):
	style_pts += v
	style_timer = 4.0
	if style_pts >= 100.0:
		style_pts -= 100.0
		money += 150
		killfeed_add("STYLE +$150")

var zoom_t = 0.0

# ============================================================
#  BUY / SHOOT / DAMAGE / ROUND END
# ============================================================
func select_slot(slot):
	# slots 1..8: 1 usp, 2 deagle, 3 mp5, 4 ak47, 5 m4a4, 6 awp, 7 knife, 8 kevlar
	if state == "ROUND_END":
		return
	if slot == 8:
		if armor >= 100:
			set_message("KEVLAR ALREADY FULL", 1.4)
			return
		if not in_buy_zone():
			set_message("NOT IN BUY ZONE", 1.4)
			return
		if money < 650:
			set_message("NOT ENOUGH MONEY - KEVLAR $650", 1.4)
			Sfx.play("empty")
			return
		money -= 650
		armor = 100
		Sfx.play("buy")
		set_message("BOUGHT: KEVLAR", 1.4)
		return
	if slot < 1 or slot > 7:
		return
	var idx = slot - 1
	var id = weapon_ids[idx]
	if id == "knife" or owned.get(id, false):
		equip(idx, false)
		Sfx.play("reload_end", -10.0)
		if state == "BUY":
			set_message("EQUIPPED: " + weapon_names[idx], 1.2)
		return
	# not owned -> try to buy
	if not in_buy_zone():
		set_message("NOT IN BUY ZONE", 1.4)
		return
	var price = weapon_defs[id].price
	if money < price:
		set_message("NOT ENOUGH MONEY - " + weapon_names[idx] + " $" + str(price), 1.6)
		Sfx.play("empty")
		return
	money -= price
	owned[id] = true
	equip(idx, false)
	Sfx.play("buy")
	set_message("BOUGHT: " + weapon_names[idx] + " ($" + str(price) + ")", 1.8)

func in_buy_zone():
	if state == "BUY":
		return true
	var p = player.translation
	return p.z < -40.0 and p.z > -62.0 and abs(p.x) < 12.0

func start_live():
	if state != "BUY":
		return
	state = "LIVE"
	state_time = 0.0
	round_time = ROUND_TIME
	set_message("GO GO GO!", 1.6)
	Sfx.play("win", -10.0)

func reload():
	if reload_t > 0.0 or state != "LIVE":
		return
	var id = weapon_ids[cur_weapon]
	var d = weapon_defs[id]
	if id == "knife" or ammo >= d.mag or reserve <= 0:
		return
	reload_total = d.reload
	reload_t = d.reload
	zoomed = false
	Sfx.play("reload", -6.0)

func finish_reload():
	var id = weapon_ids[cur_weapon]
	var d = weapon_defs[id]
	var need = d.mag - ammo
	var take = min(need, reserve)
	ammo += take
	reserve -= take
	Sfx.play("reload_end", -8.0)

func current_spread():
	var id = weapon_ids[cur_weapon]
	var d = weapon_defs[id]
	var s = d.spread
	if speed > 1.8:
		s += 0.025 * clamp(speed / RUN_SPEED, 0.0, 1.3)
	if not player.is_on_floor():
		s += 0.045
	if zoomed:
		s *= 0.25
	return s

func shoot():
	if state != "LIVE" or reload_t > 0.0 or paused:
		return
	if fire_cd > 0.0:
		return
	var id = weapon_ids[cur_weapon]
	var d = weapon_defs[id]
	var space = get_viewport().find_world().direct_space_state
	var basis = camera.global_transform.basis
	var from = camera.global_transform.origin
	var dir = -basis.z.normalized()
	if id == "knife":
		fire_cd = 60.0 / d.rpm
		knife_anim = 0.22
		view_kick = 0.08
		Sfx.play("knife", -6.0)
		var hitk = space.intersect_ray(from, from + dir * d.range, [player])
		if hitk.size() > 0:
			var ck = hitk.collider
			if ck is KinematicBody and ck.has_meta("bot_index"):
				var hsk = hitk.position.y > ck.global_transform.origin.y + 1.44
				damage_bot(ck.get_meta("bot_index"), d.dmg * (4.5 if hsk else 1.0), hsk, true)
			elif ck.has_meta("crate"):
				hit_crate(ck)
		return
	if ammo <= 0:
		if reserve > 0:
			reload()
		else:
			Sfx.play("empty", -6.0)
			fire_cd = 0.25
			set_message("OUT OF AMMO - BUY AMMO IN SPAWN (1-6)", 1.6)
		return
	ammo -= 1
	fire_cd = 60.0 / d.rpm
	recoil = min(recoil + d.kick, 1.6)
	view_kick = 0.08 + d.kick * 0.25
	muzzle_t = 0.045
	pitch = clamp(pitch + d.kick * 0.016, -1.5, 1.5)
	Sfx.play(d.sound, -4.0)
	if id == "awp":
		zoomed = false
	var sp = current_spread()
	var sx = (randf() - 0.5) * 2.0 * sp
	var sy = (randf() - 0.5) * 2.0 * sp
	dir = (dir + basis.x * sx + basis.y * sy).normalized()
	var to = from + dir * d.range
	var hit = space.intersect_ray(from, to, [player])
	var end = to
	if hit.size() > 0:
		end = hit.position
		var col = hit.collider
		if col is KinematicBody and col.has_meta("bot_index"):
			var headshot = hit.position.y > col.global_transform.origin.y + 1.44
			var mult = 4.0 if headshot else 1.0
			damage_bot(col.get_meta("bot_index"), d.dmg * mult, headshot, false)
		elif col.has_meta("crate"):
			hit_crate(col)
		else:
			# bullet puff spark
			add_style(0)
	# tracer from gun muzzle side
	var start = from + basis.x * 0.14 + basis.y * -0.10
	tracers.append([start, end, 0.07])
	if tracers.size() > 14:
		tracers.pop_front()


func hit_crate(body):
	var left = int(body.get_meta("hp")) - 1
	Sfx.play("wood", -6.0)
	if left <= 0:
		crates.erase(body)
		body.queue_free()
		add_style(2)
	else:
		body.set_meta("hp", left)

func damage_bot(idx, dmg, headshot, melee = false):
	if idx < 0 or idx >= bots.size():
		return
	var b = bots[idx]
	if not b.alive:
		return
	b.hp -= dmg
	hitmark = 0.22
	hit_head = headshot
	Sfx.play("head" if headshot else "hit", -6.0)
	var pname = "YOU"
	var wname = "KNIFE" if melee else weapon_names[cur_weapon].to_upper()
	if b.hp <= 0.0:
		b.alive = false
		b.dead_t = 0.0
		b.node.visible = false
		b.node.translation = Vector3(0, -30, 0)
		b.node.set_meta("bot_index", -1)
		b.node.collision_layer = 0
		b.node.get_child(0).disabled = true
		kills += 1
		money += 300
		add_style(10 if headshot else 6)
		if melee:
			add_style(4)
		var txt = pname + "  [" + wname + ("" if not headshot else " HS") + "]  " + bot_names[idx % bot_names.size()]
		killfeed_add(txt)
		set_message("KILLED " + bot_names[idx % bot_names.size()] + (" - HEADSHOT!" if headshot else ""), 2.0)
		Sfx.play("kill", -6.0)
		# clear bot_index meta hazard: remove node from tree so stale meta never hits
		b.node.queue_free()
		b.node = null

func damage_player(dmg, attacker = -1):
	if state != "LIVE" or hp <= 0:
		return
	var absorbed = min(armor, dmg * 0.5)
	armor -= absorbed
	hp -= int(round(dmg - absorbed))
	damage_flash = 0.55
	Sfx.play("hurt", -8.0)
	if hp <= 0:
		hp = 0
		deaths += 1
		if attacker >= 0 and attacker < bots.size():
			bots[attacker].kills += 1
			killfeed_add(bot_names[attacker % bot_names.size()] + "  [M4A4]  YOU")
		end_round(false, "YOU DIED - CT WIN")

func defuse_bomb():
	bomb_planted = false
	end_round(false, "BOMB DEFUSED - CT WIN")

func end_round(player_won, reason = ""):
	if state == "ROUND_END":
		return
	state = "ROUND_END"
	state_time = 0.0
	if player_won:
		score_team += 1
		money += 3000
		var txt = "ROUND WON"
		if reason != "":
			txt += " - " + reason
		set_message(txt + "  (+$3000)", 3.5)
		Sfx.play("win", -6.0)
	else:
		score_enemy += 1
		money += 1400
		var rtxt = reason if reason != "" else "ROUND LOST"
		set_message(rtxt + "  (+$1400)", 3.5)
		Sfx.play("lose", -6.0)
	round_num += 1
	var id = weapon_ids[cur_weapon]
	var d = weapon_defs[id]
	ammo = d.mag
	reserve = d.reserve
	reload_t = 0.0
	zoomed = false
	zoom_t = 0.0

# ============================================================
#  INPUT
# ============================================================
func _input(event):
	if event is InputEventMouseMotion:
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED and not paused:
			var sens = 0.0022
			if zoomed:
				sens *= 0.35
			yaw -= event.relative.x * sens
			pitch = clamp(pitch - event.relative.y * sens, -1.5, 1.5)
	elif event is InputEventMouseButton and event.pressed:
		if Input.get_mouse_mode() == Input.MOUSE_MODE_VISIBLE:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			paused = false
			return
		if event.button_index == BUTTON_LEFT:
			if state == "LIVE":
				shoot()
		elif event.button_index == BUTTON_RIGHT:
			if state == "LIVE" and weapon_ids[cur_weapon] == "awp" and reload_t <= 0.0:
				zoomed = not zoomed
		elif event.button_index == BUTTON_WHEEL_UP and state == "LIVE":
			cycle_owned(-1)
		elif event.button_index == BUTTON_WHEEL_DOWN and state == "LIVE":
			cycle_owned(1)
	elif event is InputEventKey and event.pressed and not event.echo:
		var sc = event.scancode
		if sc == KEY_ESCAPE:
			if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
				Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
				paused = true
			else:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
				paused = false
		elif sc == KEY_SPACE:
			if state == "BUY":
				start_live()
			elif state == "ROUND_END":
				pass
			else:
				jump_buffer = 0.14
		elif sc == KEY_R:
			reload()
		elif sc == KEY_B:
			set_message("BUY MENU: 1 USP | 2 DEAGLE | 3 MP5 | 4 AK-47 | 5 M4A4 | 6 AWP | 7 KNIFE | 8 KEVLAR", 2.6)
		elif sc == KEY_1: select_slot(1)
		elif sc == KEY_2: select_slot(2)
		elif sc == KEY_3: select_slot(3)
		elif sc == KEY_4: select_slot(4)
		elif sc == KEY_5: select_slot(5)
		elif sc == KEY_6: select_slot(6)
		elif sc == KEY_7: select_slot(7)
		elif sc == KEY_8: select_slot(8)

func cycle_owned(dir):
	var start = cur_weapon
	for i in range(weapon_ids.size()):
		var idx = (start + dir * (i + 1) + weapon_ids.size() * 4) % weapon_ids.size()
		if owned.get(weapon_ids[idx], false):
			equip(idx, false)
			ammo = weapon_defs[weapon_ids[idx]].mag
			return

# ============================================================
#  PHYSICS + GAMEPLAY TICK
# ============================================================
func _physics_process(delta):
	if player == null:
		return
	fps = lerp(fps, 1.0 / max(delta, 0.0001), 0.08)
	if paused:
		return
	if state == "BUY":
		state_time += delta
		vel = Vector3.ZERO
		vel = player.move_and_slide(Vector3(0, -2.0, 0), UP, true, 4, 0.85, true)
		speed = 0.0
		if state_time >= BUY_TIME:
			start_live()
	elif state == "LIVE":
		state_time += delta
		update_live(delta)
	elif state == "ROUND_END":
		state_time += delta
		vel = Vector3.ZERO
		player.move_and_slide(Vector3(0, -2.0, 0), UP, true, 4, 0.85, true)
		speed = 0.0
		if state_time >= 4.0:
			start_round()
	update_tracers(delta)

func near_site():
	var p = player.translation
	if Vector2(p.x - SITE_A.x, p.z - SITE_A.y).length() < 9.0:
		return "A"
	if Vector2(p.x - SITE_B.x, p.z - SITE_B.y).length() < 9.0:
		return "B"
	return ""

func update_live(delta):
	# planting lock
	var area = near_site()
	var want_plant = Input.is_key_pressed(KEY_E) and not bomb_planted and area != "" and player.is_on_floor()
	if want_plant:
		plant_progress += delta
		vel.x = 0.0
		vel.z = 0.0
		if plant_progress >= PLANT_TIME:
			plant_bomb(area)
	else:
		plant_progress = max(0.0, plant_progress - delta * 2.5)
		move_player(delta)

	jump_buffer = max(0.0, jump_buffer - delta)
	fire_cd = max(0.0, fire_cd - delta)
	if reload_t > 0.0:
		reload_t -= delta
		if reload_t <= 0.0:
			reload_t = 0.0
			finish_reload()
	# auto fire
	if not paused and reload_t <= 0.0 and fire_cd <= 0.0 and Input.is_mouse_button_pressed(BUTTON_LEFT):
		var id = weapon_ids[cur_weapon]
		if weapon_defs[id].auto:
			shoot()
	update_bots(delta)
	# round timer
	if not bomb_planted:
		round_time -= delta
		if round_time <= 0.0:
			round_time = 0.0
			end_round(false, "TIME RAN OUT - CT WIN")
			return
	# alive enemies
	var alive = 0
	for b in bots:
		if b.alive:
			alive += 1
	if alive == 0:
		end_round(true, "ENEMIES ELIMINATED")
		return
	# bomb
	if bomb_planted:
		bomb_time -= delta
		var site = SITE_A if bomb_site == "A" else SITE_B
		var any_defuse = false
		for b in bots:
			if b.alive and b.node != null:
				var d = Vector2(b.node.translation.x - site.x, b.node.translation.z - site.y).length()
				if d < 2.6:
					any_defuse = true
					b.defusing = true
				else:
					b.defusing = false
		if any_defuse:
			defuse_progress += delta
			if defuse_progress >= DEFUSE_TIME:
				defuse_bomb()
				return
		else:
			defuse_progress = max(0.0, defuse_progress - delta * 2.0)
		if bomb_time <= 0.0:
			bomb_time = 0.0
			white_flash = 1.0
			Sfx.play("boom", 0.0)
			end_round(true, "BOMB DETONATED")

func plant_bomb(area):
	bomb_planted = true
	bomb_time = BOMB_TIME
	bomb_site = area
	plant_progress = 0.0
	defuse_progress = 0.0
	Sfx.play("plant", -4.0)
	add_style(3)
	killfeed_add("BOMB PLANTED AT SITE " + area)
	for b in bots:
		b.defusing = false

func move_player(delta):
	var fwd = Vector3(-sin(yaw), 0.0, -cos(yaw))
	var right = Vector3(cos(yaw), 0.0, -sin(yaw))
	var wish = Vector3.ZERO
	if Input.is_key_pressed(KEY_W): wish += fwd
	if Input.is_key_pressed(KEY_S): wish -= fwd
	if Input.is_key_pressed(KEY_D): wish += right
	if Input.is_key_pressed(KEY_A): wish -= right
	var maxspeed = WALK_SPEED if Input.is_key_pressed(KEY_SHIFT) else RUN_SPEED
	if not player.is_on_floor():
		maxspeed = max(maxspeed, min(Vector2(vel.x, vel.z).length(), RUN_SPEED * 1.15))
	var on_floor = player.is_on_floor()
	var hspeed = Vector2(vel.x, vel.z).length()
	if wish.length() > 0.01:
		var wn = wish.normalized()
		var accel = 11.0 if on_floor else 2.4
		var addspeed = maxspeed - vel.dot(wn)
		if addspeed > 0.0:
			vel += wn * min(accel * maxspeed * delta, addspeed)
	var jumped = false
	if on_floor:
		if jump_buffer > 0.0:
			# buffered jump right on landing = bhop
			if land_time < 0.12 and hspeed > 5.0:
				add_style(4)
				killfeed_add("BHOP!")
			vel.y = JUMP_V
			jump_buffer = 0.0
			jumped = true
			on_floor = false
			bhop_air = 0.0
			land_time = 0.0
			Sfx.play("jump", -14.0)
		else:
			land_time += delta
			bhop_air = 0.0
			# ground friction
			var sp = Vector2(vel.x, vel.z).length()
			if sp > 0.01:
				var drop = max(sp, 1.0) * 6.0 * delta
				var nf = max(sp - drop, 0.0) / sp
				vel.x *= nf
				vel.z *= nf
	else:
		bhop_air += delta
		if jump_buffer > 0.0:
			# wall-kick
			var kicked = false
			for i in range(player.get_slide_count()):
				var col = player.get_slide_collision(i)
				if col == null:
					continue
				var n = col.normal
				if abs(n.y) < 0.4:
					vel.x += n.x * 7.5
					vel.z += n.z * 7.5
					vel.y = max(vel.y, 7.0)
					kicked = true
			if kicked:
				jump_buffer = 0.0
				add_style(8)
				killfeed_add("WALL KICK!")
				Sfx.play("jump", -8.0)
	# gravity
	vel.y = max(vel.y - GRAVITY * delta, -40.0)
	# step sounds
	if on_floor and hspeed > 2.0:
		step_t -= delta * hspeed
		if step_t <= 0.0:
			step_t = 3.2
			Sfx.play("land", -22.0)
	var was_on = player.is_on_floor()
	vel = player.move_and_slide(vel, UP, true, 4, 0.85, true)
	if player.is_on_floor() and not was_on:
		bhop_air = 0.0
		if vel.y < -6.0:
			Sfx.play("land", -12.0)
	speed = Vector2(vel.x, vel.z).length()

# ============================================================
#  BOT AI
# ============================================================
func update_bots(delta):
	var space = get_viewport().find_world().direct_space_state
	var player_eye = player.translation + Vector3(0, 1.55, 0)
	var player_pos = player.translation
	var bomb_pos = Vector3(0, 0, 0)
	if bomb_site == "A":
		bomb_pos = Vector3(SITE_A.x, 0, SITE_A.y)
	elif bomb_site == "B":
		bomb_pos = Vector3(SITE_B.x, 0, SITE_B.y)
	for i in range(bots.size()):
		var b = bots[i]
		if not b.alive or b.node == null:
			continue
		var node = b.node
		var origin = node.translation
		var eye = origin + Vector3(0, 1.52, 0)
		var to_player = player_eye - eye
		var dist = to_player.length()
		var sees = false
		if hp > 0 and dist < 70.0:
			var los = space.intersect_ray(eye, player_eye, [node])
			if los.size() > 0 and los.collider == player:
				sees = true
		b.see = sees
		var defuse_target = bomb_planted
		var bd = 0.0
		var bomb_los = false
		if defuse_target:
			bd = Vector2(origin.x - bomb_pos.x, origin.z - bomb_pos.z).length()
			var bhit = space.intersect_ray(origin + Vector3(0, 1.0, 0), bomb_pos + Vector3(0, 0.8, 0), [node])
			bomb_los = bhit.size() == 0
		var go_bomb = defuse_target and bomb_los
		var face = b.target
		if sees:
			face = player_pos
		elif go_bomb:
			face = bomb_pos
		var fdir = Vector3(face.x - origin.x, 0.0, face.z - origin.z)
		if fdir.length() > 0.2:
			node.look_at(Vector3(origin.x + fdir.x, origin.y, origin.z + fdir.z), UP)
		# committed to defusing when at the bomb
		if defuse_target and bd < 2.2:
			b.defusing = true
			node.move_and_slide(Vector3(0, -8.0, 0), UP, true, 4, 0.85, true)
			continue
		b.defusing = false
		if sees:
			b.see_time += delta
			b.shoot_cd -= delta
			if b.shoot_cd <= 0.0 and b.see_time > 0.4:
				b.shoot_cd = rand_range(0.30, 0.80)
				var chance = 0.28
				if dist < 8.0:
					chance = 0.55
				elif dist < 20.0:
					chance = 0.40
				if randf() < chance:
					damage_player(9, i)
					var muzzle = origin + Vector3(0, 1.25, 0) + (-node.transform.basis.z) * 0.7
					var miss = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 0.7
					tracers.append([muzzle, player_eye + miss, 0.06])
					if tracers.size() > 20:
						tracers.pop_front()
			b.strafe_t -= delta
			if b.strafe_t <= 0.0:
				b.strafe_t = rand_range(0.6, 1.6)
				b.strafe_dir = -b.strafe_dir
			var right = node.transform.basis.x
			var sv = right * b.strafe_dir * 1.5
			node.move_and_slide(Vector3(sv.x, -6.0, sv.z), UP, true, 4, 0.85, true)
		else:
			b.see_time = 0.0
			b.shoot_cd = max(b.shoot_cd, 0.25)
			var tgt = bomb_pos if go_bomb else b.target
			var dir = Vector3(tgt.x - origin.x, 0.0, tgt.z - origin.z)
			if dir.length() < 1.3:
				if not go_bomb:
					b.ri = (b.ri + 1) % b.route.size()
					b.target = waypoints[b.route[b.ri]]
			else:
				dir = dir.normalized()
				var spd = 4.1 if defuse_target else 3.4
				node.move_and_slide(Vector3(dir.x * spd, -8.0, dir.z * spd), UP, true, 4, 0.85, true)
		b.stuck += delta
		if b.stuck > 1.6:
			if origin.distance_to(b.last_pos) < 0.7 and not sees and not go_bomb:
				b.ri = (b.ri + 1) % b.route.size()
				b.target = waypoints[b.route[b.ri]]
			b.last_pos = origin
			b.stuck = 0.0

func update_tracers(delta):
	if immediate == null:
		return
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

# ============================================================
#  PER-FRAME: CAMERA, VIEWMODEL, TIMERS, HUD
# ============================================================
func _process(delta):
	if player == null:
		return
	player.rotation.y = yaw
	camera.rotation.x = clamp(pitch, -1.5, 1.5)
	message_time = max(0.0, message_time - delta)
	hitmark = max(0.0, hitmark - delta)
	damage_flash = max(0.0, damage_flash - delta * 1.6)
	white_flash = max(0.0, white_flash - delta * 1.4)
	view_kick = lerp(view_kick, 0.0, clamp(delta * 14.0, 0.0, 1.0))
	recoil = lerp(recoil, 0.0, clamp(delta * 7.0, 0.0, 1.0))
	if style_timer > 0.0:
		style_timer -= delta
	elif style_pts > 0.0:
		style_pts = max(0.0, style_pts - delta * 5.0)
	var i = 0
	while i < killfeed.size():
		killfeed[i].t -= delta
		if killfeed[i].t <= 0.0:
			killfeed.remove(i)
		else:
			i += 1

	var id = weapon_ids[cur_weapon]
	var d = weapon_defs[id]
	# zoom
	var target_fov = 90.0
	if zoomed and id == "awp":
		target_fov = d.zoom
	camera.fov = lerp(camera.fov, target_fov, clamp(delta * 14.0, 0.0, 1.0))
	zoom_t = clamp((90.0 - camera.fov) / 55.0, 0.0, 1.0)

	# viewmodel animation
	if viewmodel != null and vm_models.has(id):
		var model = vm_models[id]
		bob_t += delta * max(speed, 0.0) * 1.35
		var bob_amt = clamp(speed / RUN_SPEED, 0.0, 1.0) * (1.0 if player.is_on_floor() else 0.15)
		var sway_x = sin(bob_t) * 0.008 * bob_amt
		var sway_y = abs(cos(bob_t)) * 0.007 * bob_amt
		var pos = Vector3(0.27 + sway_x, -0.25 - sway_y - view_kick * 0.04, -0.44 + view_kick * 0.85)
		var rot = Vector3(view_kick * 1.5, 0.0, 0.0)
		if reload_t > 0.0:
			var rp = clamp(1.0 - reload_t / max(reload_total, 0.01), 0.0, 1.0)
			var sw = sin(rp * PI)
			pos.y -= 0.11 * sw
			pos.z -= 0.03 * sw
			rot.z = -0.45 * sw
			rot.x -= 0.32 * sw
			if model.mag != null:
				var drop = 0.0
				if rp < 0.30:
					drop = rp / 0.30
				elif rp < 0.55:
					drop = 1.0
				elif rp < 0.80:
					drop = 1.0 - (rp - 0.55) / 0.25
				model.mag.translation = model.mag_rest + Vector3(0.0, -0.34 * drop, 0.05 * drop)
				model.mag.visible = drop < 0.985
		else:
			if model.mag != null:
				model.mag.translation = model.mag_rest
				model.mag.rotation_degrees = model.mag_rot
				model.mag.visible = true
		if knife_anim > 0.0:
			knife_anim = max(0.0, knife_anim - delta)
			var kp = 1.0 - knife_anim / 0.22
			var ks = sin(kp * PI)
			rot.y = -0.95 * ks
			rot.z = 0.45 * ks
			pos.z -= 0.14 * ks
			pos.x -= 0.12 * ks
		viewmodel.translation = pos
		viewmodel.rotation = rot
		muzzle_t = max(0.0, muzzle_t - delta)
		model.flash.visible = muzzle_t > 0.0
		if muzzle_t > 0.0:
			model.flash.rotation.z = randf() * TAU
			var fscale = 0.7 + randf() * 0.6
			model.flash.scale = Vector3(fscale, fscale, fscale)
		viewmodel.visible = not (zoomed and id == "awp" and reload_t <= 0.0)
	if hud != null:
		hud.refresh()

func build_hud():
	hud = Control.new()
	hud.set_script(load("res://scripts/Hud.gd"))
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.rect_size = Vector2(800, 600)
	add_child(hud)
	hud.setup(self)
