extends Control
# CS:GO-style HUD, fully drawn in _draw(). No fonts/images/scenes - default font only.

const W = 800
const H = 600
const BUY_TIME = 15.0
const DEFUSE_TIME = 5.0
const PLANT_TIME = 3.2
var g
var font
var map_rects = []
var buy_names = ["USP-S", "Desert Eagle", "MP5-SD", "AK-47", "M4A4", "AWP", "Knife", "Kevlar"]
var buy_prices = [0, 700, 1500, 2700, 3100, 4750, 0, 650]

func setup(game):
	g = game
	font = get_font("font", "Label")
	if font == null:
		font = get_font("font")
	# world-space zones (x_min, z_min, w, h) drawn on radar
	map_rects = [
		Rect2(-12, -62, 24, 22), Rect2(-42, -56, 30, 10), Rect2(-58, -56, 16, 26),
		Rect2(-58, -30, 28, 26), Rect2(-58, -4, 51, 10), Rect2(-7, -40, 14, 56),
		Rect2(-5, 16, 10, 26), Rect2(-12, 42, 24, 20), Rect2(6, -6, 24, 12),
		Rect2(30, -10, 12, 64), Rect2(12, 44, 18, 10), Rect2(28, -38, 30, 28),
		Rect2(48, -46, 10, 8), Rect2(12, -56, 46, 10), Rect2(-34, 44, 22, 8),
		Rect2(-46, 6, 12, 46)
	]

func refresh():
	if g == null:
		return
	update()

func txt(x, y, s, size, color, align = 0, shadow = true):
	if font == null:
		return
	var sc = size / 16.0
	var w = font.get_string_size(s).x * sc
	var px = x
	if align == 1:
		px = x - w * 0.5
	elif align == 2:
		px = x - w
	if shadow:
		draw_set_transform(Vector2(px + 1.5, y + 2.0), 0.0, Vector2(sc, sc))
		draw_string(font, Vector2.ZERO, s, Color(0, 0, 0, 0.72 * color.a))
	draw_set_transform(Vector2(px, y), 0.0, Vector2(sc, sc))
	draw_string(font, Vector2.ZERO, s, color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func bar(x, y, w, h, frac, col, bg = Color(0, 0, 0, 0.55)):
	draw_rect(Rect2(x, y, w, h), bg, true)
	draw_rect(Rect2(x, y, w * clamp(frac, 0.0, 1.0), h), col, true)
	draw_rect(Rect2(x, y, w, h), Color(1, 1, 1, 0.18), false, 1.0)

func _draw():
	if g == null:
		return
	draw_crosshair()
	draw_top_bar()
	draw_radar()
	draw_killfeed()
	draw_bottom_left()
	draw_bottom_right()
	draw_center_info()
	draw_buy_menu()
	draw_scope()
	draw_scoreboard()
	draw_flashes()
	if g.paused:
		draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, 0.55), true)
		txt(400, 300, "PAUSED", 34, Color(1, 1, 1), 1)
		txt(400, 334, "CLICK TO RESUME", 16, Color(0.85, 0.85, 0.85), 1)

func draw_crosshair():
	if g.state == "ROUND_END" or g.paused:
		return
	if g.zoomed and g.camera.fov < 70.0:
		return
	var c = Vector2(400, 300)
	var sp = 0.0
	if g.camera != null:
		sp = g.current_spread()
	var gap = 5.0 + sp * 380.0 + g.recoil * 8.0 + g.view_kick * 6.0
	var ln = 8.0
	var col = Color(0.30, 1.0, 0.35)
	if g.style_pts > 65.0:
		col = Color(1.0, 0.78, 0.2)
	var dirs = [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]
	for d in dirs:
		var a = c + d * gap
		var b = c + d * (gap + ln)
		draw_line(a, b, Color(0, 0, 0, 0.85), 4.0)
	for d in dirs:
		var a2 = c + d * gap
		var b2 = c + d * (gap + ln)
		draw_line(a2, b2, col, 2.0)
	draw_circle(c, 1.6, Color(0, 0, 0, 0.85))
	draw_circle(c, 1.0, col)
	if g.hitmark > 0.0:
		var hc = Color(1.0, 0.25, 0.2) if g.hit_head else Color(1, 1, 1)
		var a3 = g.hitmark / 0.22
		hc.a = clamp(a3 + 0.2, 0.0, 1.0)
		for d2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
			draw_line(c + d2 * 6, c + d2 * 13, Color(0, 0, 0, 0.8), 4.0)
			draw_line(c + d2 * 6, c + d2 * 13, hc, 2.0)

func fmt_time(t):
	var s = int(ceil(max(t, 0.0)))
	var m = int(s / 60)
	var r = s % 60
	return str(m) + ":" + ("0" if r < 10 else "") + str(r)

func draw_top_bar():
	draw_rect(Rect2(266, 6, 268, 40), Color(0.02, 0.03, 0.05, 0.64), true)
	draw_rect(Rect2(266, 6, 268, 40), Color(1, 1, 1, 0.16), false, 1.0)
	txt(284, 33, "CT " + str(g.score_enemy), 18, Color(0.55, 0.77, 1.0), 0)
	txt(516, 33, "T " + str(g.score_team), 18, Color(1.0, 0.72, 0.35), 2)
	if g.state == "BUY":
		txt(400, 32, "BUY " + fmt_time(BUY_TIME - g.state_time), 20, Color(0.55, 1.0, 0.55), 1)
	elif g.bomb_planted:
		txt(400, 32, fmt_time(g.round_time), 20, Color(0.7, 0.7, 0.7), 1)
	else:
		var tc = Color(1, 1, 1)
		if g.round_time < 15.0:
			tc = Color(1.0, 0.4, 0.35)
		txt(400, 32, fmt_time(g.round_time), 22, tc, 1)
	if g.bomb_planted:
		var pulse = 0.55 + 0.35 * abs(sin(g.state_time * 9.0))
		draw_rect(Rect2(330, 50, 140, 30), Color(0.35, 0.02, 0.02, 0.78), true)
		draw_rect(Rect2(330, 50, 140, 30), Color(1.0, 0.3, 0.25, pulse), false, 2.0)
		txt(400, 72, "C4 " + fmt_time(g.bomb_time), 20, Color(1.0, 0.45, 0.4), 1)
		if g.defuse_progress > 0.0:
			bar(336, 84, 128, 8, g.defuse_progress / DEFUSE_TIME, Color(1.0, 0.65, 0.15))
			txt(400, 104, "DEFUSING", 12, Color(1.0, 0.75, 0.3), 1)

func draw_radar():
	var rs = 150.0
	var rx = 640.0
	var ry = 12.0
	var cx = rx + rs * 0.5
	var cy = ry + rs * 0.5
	var sc = rs / 128.0
	draw_rect(Rect2(rx, ry, rs, rs), Color(0.03, 0.05, 0.07, 0.70), true)
	for r in map_rects:
		draw_rect(Rect2(cx + r.position.x * sc, cy + r.position.y * sc, r.size.x * sc, r.size.y * sc), Color(0.82, 0.76, 0.62, 0.26), true)
	var sa = Vector2(40, -24)
	var sb = Vector2(-44, -17)
	draw_rect(Rect2(cx + (sa.x - 5) * sc, cy + (sa.y - 5) * sc, 10 * sc, 10 * sc), Color(1.0, 0.6, 0.2, 0.55), true)
	txt(cx + sa.x * sc, cy + sa.y * sc + 4, "A", 12, Color(1, 0.92, 0.65), 1)
	draw_rect(Rect2(cx + (sb.x - 5) * sc, cy + (sb.y - 5) * sc, 10 * sc, 10 * sc), Color(1.0, 0.6, 0.2, 0.55), true)
	txt(cx + sb.x * sc, cy + sb.y * sc + 4, "B", 12, Color(1, 0.92, 0.65), 1)
	if g.bomb_planted:
		var bp = sa if g.bomb_site == "A" else sb
		var ba = 0.5 + 0.5 * abs(sin(g.state_time * 10.0))
		draw_circle(Vector2(cx + bp.x * sc, cy + bp.y * sc), 5.0, Color(1.0, 0.15, 0.1, ba + 0.3))
	# bots
	for b in g.bots:
		if b.alive and b.node != null:
			var p = b.node.translation
			var bp2 = Vector2(cx + p.x * sc, cy + p.z * sc)
			draw_circle(bp2, 3.2, Color(1.0, 0.22, 0.18, 0.95))
	# player arrow
	var pp = g.player.translation
	var pc = Vector2(cx + pp.x * sc, cy + pp.z * sc)
	var f = Vector2(-sin(g.yaw), -cos(g.yaw))
	var rgt = Vector2(cos(g.yaw), -sin(g.yaw))
	var arr = PoolVector2Array()
	arr.append(pc + f * 8.0)
	arr.append(pc - f * 5.0 + rgt * 4.5)
	arr.append(pc - f * 5.0 - rgt * 4.5)
	draw_colored_polygon(arr, Color(0.75, 1.0, 0.75))
	draw_rect(Rect2(rx, ry, rs, rs), Color(0.9, 0.9, 0.9, 0.35), false, 1.5)

func draw_killfeed():
	for i in range(g.killfeed.size()):
		var f = g.killfeed[i]
		var a = clamp(float(f["t"]), 0.0, 1.0)
		txt(W - 14, 186 + i * 20, f["text"], 13, Color(1, 1, 1, a), 2)

func draw_bottom_left():
	txt(16, 538, "$" + str(g.money), 20, Color(0.55, 0.95, 0.45), 0)
	txt(16, 558, "HP", 11, Color(0.75, 0.78, 0.82), 0)
	var hpcol = Color(1, 1, 1)
	if g.hp <= 30:
		hpcol = Color(1.0, 0.35, 0.3)
	txt(16, 588, str(int(g.hp)), 30, hpcol, 0)
	txt(92, 558, "ARMOR", 11, Color(0.75, 0.78, 0.82), 0)
	txt(92, 588, str(int(g.armor)), 30, Color(0.55, 0.78, 1.0), 0)
	txt(176, 558, "STYLE", 11, Color(0.75, 0.78, 0.82), 0)
	bar(176, 566, 124, 10, g.style_pts / 100.0, Color(1.0, 0.58, 0.18))
	txt(176, 592, str(int(g.style_pts)) + " / 100", 12, Color(1.0, 0.78, 0.45), 0)
	txt(176, 538, "FPS " + str(int(g.fps)) + "  SPEED " + str(int(g.speed * 34.0)), 11, Color(0.8, 0.85, 0.9, 0.85), 0)

func draw_bottom_right():
	var id = g.weapon_ids[g.cur_weapon]
	txt(784, 530, g.weapon_names[g.cur_weapon].to_upper(), 16, Color(0.88, 0.9, 0.94), 2)
	if id == "knife":
		txt(784, 572, "MELEE", 30, Color(1, 1, 1), 2)
	else:
		var magcol = Color(1, 1, 1)
		if g.ammo <= 3:
			magcol = Color(1.0, 0.4, 0.35)
		txt(736, 574, str(g.ammo), 40, magcol, 2)
		txt(744, 572, "/", 22, Color(0.7, 0.72, 0.76), 0)
		txt(760, 572, str(g.reserve), 22, Color(0.72, 0.75, 0.8), 0)
		txt(784, 592, "MAG / RESERVE", 10, Color(0.65, 0.68, 0.72, 0.85), 2)
	if g.reload_t > 0.0 and g.reload_total > 0.0:
		var rp = 1.0 - g.reload_t / g.reload_total
		bar(330, 540, 140, 9, rp, Color(1.0, 0.65, 0.2))
		txt(400, 532, "RELOADING", 14, Color(1.0, 0.85, 0.4), 1)
	elif id != "knife" and g.ammo == 0 and g.reserve > 0 and g.state == "LIVE":
		var pa = 0.55 + 0.45 * abs(sin(g.state_time * 8.0))
		txt(400, 532, "PRESS R TO RELOAD", 15, Color(1.0, 0.85, 0.35, pa), 1)

func draw_center_info():
	if g.message_time > 0.0 and g.message != "":
		var a = clamp(g.message_time * 1.6, 0.0, 1.0)
		txt(400, 452, g.message, 19, Color(1.0, 0.95, 0.75, a), 1)
	if g.state == "LIVE" and not g.bomb_planted and g.near_site() != "" and g.player.is_on_floor():
		txt(400, 424, "[E] HOLD TO PLANT C4 AT SITE " + g.near_site(), 16, Color(1.0, 0.85, 0.3), 1)
		if g.plant_progress > 0.0:
			bar(340, 434, 120, 9, g.plant_progress / PLANT_TIME, Color(1.0, 0.55, 0.2))
	# low health vignette
	if g.hp > 0 and g.hp <= 25 and g.state == "LIVE":
		draw_rect(Rect2(0, 0, W, 22), Color(0.8, 0.0, 0.0, 0.25), true)
		draw_rect(Rect2(0, H - 22, W, 22), Color(0.8, 0.0, 0.0, 0.25), true)

func draw_buy_menu():
	if g.state != "BUY":
		return
	var px = 200.0
	var py = 116.0
	var pw = 400.0
	var ph = 372.0
	draw_rect(Rect2(px, py, pw, ph), Color(0.03, 0.05, 0.08, 0.86), true)
	draw_rect(Rect2(px, py, pw, ph), Color(1.0, 0.82, 0.45, 0.55), false, 2.0)
	txt(400, 148, "BUY MENU", 24, Color(1.0, 0.85, 0.45), 1)
	txt(400, 168, "ROUND " + str(g.round_num) + "   |   $" + str(g.money), 13, Color(0.8, 0.85, 0.9), 1)
	var y0 = 198.0
	for i in range(8):
		var y = y0 + i * 27.0
		var equipped = (i < 7 and i == g.cur_weapon)
		if equipped:
			draw_rect(Rect2(px + 12, y - 15, pw - 24, 22), Color(1.0, 0.8, 0.3, 0.14), true)
		txt(px + 20, y, "[" + str(i + 1) + "]", 15, Color(1.0, 0.85, 0.45), 0)
		txt(px + 58, y, buy_names[i], 16, Color(1, 1, 1), 0)
		var right = ""
		var rcol = Color(0.7, 0.85, 0.7)
		if i == 7:
			if g.armor >= 100:
				right = "ARMOR FULL"
				rcol = Color(0.55, 0.75, 1.0)
			elif g.money >= 650:
				right = "$650"
				rcol = Color(0.6, 0.95, 0.55)
			else:
				right = "$650"
				rcol = Color(1.0, 0.4, 0.35)
		else:
			var id = g.weapon_ids[i]
			if g.owned.get(id, false):
				right = "OWNED"
				rcol = Color(0.55, 0.85, 0.55)
			else:
				var price = buy_prices[i]
				right = "$" + str(price)
				rcol = Color(0.6, 0.95, 0.55) if g.money >= price else Color(1.0, 0.4, 0.35)
		txt(px + pw - 20, y, right, 13, rcol, 2)
	txt(400, 438, "SPACE - START ROUND NOW  (" + fmt_time(BUY_TIME - g.state_time) + ")", 14, Color(0.6, 1.0, 0.6), 1)
	txt(400, 460, "WASD MOVE | SPACE JUMP/BHOP/WALLKICK | SHIFT WALK", 10, Color(0.7, 0.74, 0.8), 1)
	txt(400, 476, "R RELOAD | E PLANT C4 | TAB SCORES | ESC MOUSE", 10, Color(0.7, 0.74, 0.8), 1)

func draw_scope():
	if not (g.zoomed and g.camera.fov < 70.0):
		return
	draw_rect(Rect2(0, 0, 240, H), Color(0, 0, 0, 1), true)
	draw_rect(Rect2(560, 0, 240, H), Color(0, 0, 0, 1), true)
	draw_rect(Rect2(240, 0, 320, 110), Color(0, 0, 0, 1), true)
	draw_rect(Rect2(240, 490, 320, 110), Color(0, 0, 0, 1), true)
	draw_line(Vector2(240, 300), Vector2(560, 300), Color(0, 0, 0, 0.95), 2.0)
	draw_line(Vector2(400, 110), Vector2(400, 490), Color(0, 0, 0, 0.95), 2.0)
	draw_line(Vector2(300, 300), Vector2(380, 300), Color(0, 0, 0, 0.8), 5.0)
	draw_line(Vector2(420, 300), Vector2(500, 300), Color(0, 0, 0, 0.8), 5.0)
	draw_line(Vector2(400, 200), Vector2(400, 280), Color(0, 0, 0, 0.8), 5.0)
	draw_line(Vector2(400, 320), Vector2(400, 400), Color(0, 0, 0, 0.8), 5.0)

func draw_scoreboard():
	if not Input.is_key_pressed(KEY_TAB):
		return
	draw_rect(Rect2(140, 100, 520, 370), Color(0.03, 0.05, 0.08, 0.90), true)
	draw_rect(Rect2(140, 100, 520, 370), Color(1, 1, 1, 0.28), false, 2.0)
	txt(400, 134, "POLY STRIKE - SCOREBOARD", 20, Color(1.0, 0.85, 0.45), 1)
	txt(400, 160, "ROUND " + str(g.round_num) + "    CT " + str(g.score_enemy) + " : " + str(g.score_team) + " T", 16, Color(0.9, 0.93, 1.0), 1)
	txt(170, 198, "PLAYER", 13, Color(0.7, 0.75, 0.8), 0)
	txt(500, 198, "KILLS", 13, Color(0.7, 0.75, 0.8), 1)
	txt(570, 198, "DEATHS", 13, Color(0.7, 0.75, 0.8), 1)
	txt(635, 198, "STATUS", 13, Color(0.7, 0.75, 0.8), 2)
	draw_line(Vector2(158, 206), Vector2(642, 206), Color(1, 1, 1, 0.2), 1.0)
	txt(170, 230, "YOU  (T)", 16, Color(1.0, 0.75, 0.4), 0)
	txt(500, 230, str(g.kills), 16, Color(1, 1, 1), 1)
	txt(570, 230, str(g.deaths), 16, Color(1, 1, 1), 1)
	if g.hp > 0:
		txt(635, 230, "ALIVE", 14, Color(0.55, 0.95, 0.55), 2)
	else:
		txt(635, 230, "DEAD", 14, Color(1.0, 0.4, 0.35), 2)
	for i in range(g.bots.size()):
		var b = g.bots[i]
		var y = 258 + i * 26.0
		txt(170, y, g.bot_names[i % g.bot_names.size()] + "  (CT)", 15, Color(0.62, 0.8, 1.0), 0)
		txt(500, y, str(b.kills), 15, Color(1, 1, 1), 1)
		txt(570, y, "-", 15, Color(0.8, 0.8, 0.8), 1)
		if b.alive:
			txt(635, y, "ALIVE", 13, Color(0.55, 0.95, 0.55), 2)
		else:
			txt(635, y, "DEAD", 13, Color(1.0, 0.4, 0.35), 2)
	txt(400, 448, "RELEASE TAB TO CLOSE", 11, Color(0.7, 0.72, 0.76), 1)

func draw_flashes():
	if g.damage_flash > 0.0:
		var a = clamp(g.damage_flash, 0.0, 1.0) * 0.45
		draw_rect(Rect2(0, 0, W, 34), Color(0.85, 0.05, 0.05, a), true)
		draw_rect(Rect2(0, H - 34, W, 34), Color(0.85, 0.05, 0.05, a), true)
		draw_rect(Rect2(0, 0, 34, H), Color(0.85, 0.05, 0.05, a), true)
		draw_rect(Rect2(W - 34, 0, 34, H), Color(0.85, 0.05, 0.05, a), true)
	if g.white_flash > 0.0:
		draw_rect(Rect2(0, 0, W, H), Color(1, 1, 1, clamp(g.white_flash, 0.0, 1.0) * 0.85), true)
