extends Control
# CS:GO-style HUD, fully drawn in code — no fonts, images or UI scenes.

var g
var l_info
var l_ammo
var l_hp
var l_money
var l_style
var l_msg
var l_score
var l_bomb
var W = 1024
var H = 768

func setup(game):
	g = game
	l_info = mk("info", Vector2(16, 16), 18, Color(0.9, 0.95, 1.0))
	l_ammo = mk("ammo", Vector2(W - 250, H - 70), 26, Color(1.0, 0.92, 0.4))
	l_hp = mk("hp", Vector2(16, H - 70), 22, Color(0.4, 1.0, 0.6))
	l_money = mk("money", Vector2(W - 250, 16), 22, Color(0.6, 1.0, 0.5))
	l_style = mk("style", Vector2(16, 100), 20, Color(1.0, 0.55, 0.15))
	l_msg = mk("msg", Vector2(W / 2 - 240, H - 130), 20, Color(1.0, 1.0, 1.0))
	l_score = mk("score", Vector2(W / 2 - 90, 16), 24, Color(1.0, 1.0, 1.0))
	l_bomb = mk("bomb", Vector2(W / 2 - 110, 90), 30, Color(1.0, 0.25, 0.2))

func mk(name, pos, size, color):
	var l = Label.new()
	l.name = name
	l.position = pos
	l.add_color_override("font_color", color)
	l.rect_scale = Vector2(size / 16.0, size / 16.0)
	add_child(l)
	return l

func refresh():
	if g == null:
		return
	l_info.text = "FPS " + str(int(g.fps)) + "   СПИД " + str(int(g.speed * 60)) + " u/min"
	l_ammo.text = str(g.ammo) + " / " + str(g.weapon_defs[g.weapon_names[g.cur_weapon]].clip) + "  " + g.weapon_names[g.cur_weapon]
	l_hp.text = "HP " + str(int(g.hp)) + "   БРОНЯ " + str(int(g.armor))
	l_money.text = "$" + str(g.money)
	l_style.text = "СТИЛЬ " + str(int(g.style_pts))
	l_msg.text = g.message
	l_score.text = str(g.score_team) + " : " + str(g.score_enemy)
	l_bomb.text = ("C4 " + str(int(g.bomb_time)) + " сек") if g.bomb_planted else ""
	update()

func _draw():
	if g == null:
		return
	var c = Vector2(W / 2, H / 2)
	var col = Color(0.1, 1.0, 0.15)
	if g.style_pts > 60.0:
		col = Color(1.0, 0.5, 0.1)
	draw_line(c + Vector2(-11, 0), c + Vector2(-3, 0), col, 2.0)
	draw_line(c + Vector2(3, 0), c + Vector2(11, 0), col, 2.0)
	draw_line(c + Vector2(0, -11), c + Vector2(0, -3), col, 2.0)
	draw_line(c + Vector2(0, 3), c + Vector2(0, 11), col, 2.0)
	if g.hitmark > 0.0:
		var hc = Color(1.0, 0.2, 0.2) if g.hit_head else Color(1.0, 1.0, 1.0)
		draw_line(c + Vector2(-9, -9), c + Vector2(-4, -4), hc, 2.0)
		draw_line(c + Vector2(9, -9), c + Vector2(4, -4), hc, 2.0)
		draw_line(c + Vector2(-9, 9), c + Vector2(-4, 4), hc, 2.0)
		draw_line(c + Vector2(9, 9), c + Vector2(4, 4), hc, 2.0)
	# radar top-right
	var rc = Vector2(W - 100, 110)
	draw_rect(Rect2(rc - Vector2(85, 85), Vector2(170, 170)), Color(0, 0, 0, 0.35))
	for b in g.bots:
		if not b.alive:
			continue
		var d = b.node.global_transform.origin - g.player.global_transform.origin
		var p = rc + Vector2(d.x, d.z) * 1.3
		if (p - rc).length() < 80.0:
			draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), Color(1.0, 0.2, 0.2))
	# bomb site
	var bd = Vector3(20, 0, 20) - g.player.global_transform.origin
	var bp = rc + Vector2(bd.x, bd.z) * 1.3
	if (bp - rc).length() < 80.0:
		draw_rect(Rect2(bp - Vector2(4, 4), Vector2(8, 8)), Color(0.2, 1.0, 0.3))
