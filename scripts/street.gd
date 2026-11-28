class_name Street
extends Node2D
## World-space storefront row and the street surface (non-interactive backdrop).

var blds := []
var front := false


func build(is_front: bool) -> void:
	front = is_front
	if front:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var x := -1400.0
	while x < Tuning.STREET_W + 1400.0:
		var w := rng.randf_range(280, 520)
		var h := rng.randf_range(300, 760)
		var wins := []
		var cols := int((w - 30) / 46.0)
		var rows := int((h - 190) / 64.0)
		for r in rows:
			for c in cols:
				wins.append({r = Rect2(24 + c * 46, 30 + r * 64, 24, 34), lit = rng.randf() < 0.3, warm = rng.randf() < 0.5})
		var sign_col: Color = [Color(1.6, 0.35, 1.2), Color(0.9, 0.5, 1.8), Color(1.7, 0.5, 0.8)][rng.randi() % 3]
		blds.append({x = x, w = w, h = h, wins = wins, shop = rng.randf() < 0.75, sign = rng.randf() < 0.45, sign_col = sign_col,
			awning = rng.randf() < 0.5, tone = rng.randf_range(0.0, 0.03)})
		x += w + rng.randf_range(0, 18)


func _draw() -> void:
	var gy := Tuning.GROUND_Y
	if front:
		# sidewalk, curb, road
		draw_rect(Rect2(-2000, gy, Tuning.STREET_W + 4000, 34), Color(0.1, 0.075, 0.15))
		draw_line(Vector2(-2000, gy), Vector2(Tuning.STREET_W + 2000, gy), Color(0.3, 0.24, 0.45), 2.0)
		draw_rect(Rect2(-2000, gy + 34, Tuning.STREET_W + 4000, 10), Color(0.16, 0.12, 0.22))
		draw_rect(Rect2(-2000, gy + 44, Tuning.STREET_W + 4000, 900), Color(0.035, 0.028, 0.06))
		var x := -2000.0
		while x < Tuning.STREET_W + 2000.0:
			draw_rect(Rect2(x, gy + 118, 90, 6), Color(0.35, 0.3, 0.45, 0.35))
			x += 220.0
		# street-end barricades so the bounds read
		for bx in [0.0, Tuning.STREET_W]:
			draw_rect(Rect2(bx - 8, gy - 60, 16, 60), Color(0.18, 0.06, 0.05))
			draw_rect(Rect2(bx - 60, gy - 52, 120, 12), Color(0.24, 0.08, 0.05))
			for i in 4:
				draw_rect(Rect2(bx - 56 + i * 30, gy - 52, 14, 12), Color(1.2, 0.55, 0.12, 0.8))
		return
	var t := Time.get_ticks_msec() * 0.001
	for b in blds:
		var top: float = gy - b.h
		var col := Color(0.07 + b.tone, 0.045 + b.tone * 0.5, 0.11 + b.tone)
		draw_rect(Rect2(b.x, top, b.w, b.h), col)
		draw_line(Vector2(b.x, top), Vector2(b.x + b.w, top), Color(0.22, 0.17, 0.35), 2.0)
		draw_rect(Rect2(b.x - 6, top - 10, b.w + 12, 10), col.lightened(0.05))
		for w in b.wins:
			var r: Rect2 = w.r
			r.position += Vector2(b.x, top)
			if r.end.y > gy - 170:
				continue
			var c := Color(0.08, 0.05, 0.12)
			if w.lit:
				c = Color(0.62, 0.48, 0.42, 0.75) if w.warm else Color(0.5, 0.4, 0.7, 0.7)
			draw_rect(r, c)
		if b.shop:
			var sr := Rect2(b.x + 20, gy - 130, b.w - 40, 110)
			draw_rect(sr, Color(0.28, 0.16, 0.3, 0.9))
			draw_rect(Rect2(sr.position, Vector2(sr.size.x, 6)), Color(0.45, 0.3, 0.5))
			Geo.draw_glow(self, sr.get_center() + Vector2(0, 30), sr.size.x * 0.6, Color(0.6, 0.35, 0.6, 0.18))
			if b.awning:
				draw_colored_polygon(PackedVector2Array([Vector2(sr.position.x - 10, sr.position.y - 26), Vector2(sr.end.x + 10, sr.position.y - 26),
					Vector2(sr.end.x + 26, sr.position.y + 4), Vector2(sr.position.x - 26, sr.position.y + 4)]), Color(0.13, 0.07, 0.17))
		if b.sign:
			var flick := 1.0 if sin(t * 13.0 + b.x) > -0.95 else 0.25
			var sp := Vector2(b.x + b.w * 0.5 - 50, gy - 190)
			draw_rect(Rect2(sp, Vector2(100, 22)), Color(0.05, 0.03, 0.07))
			draw_rect(Rect2(sp + Vector2(8, 8), Vector2(84, 6)), b.sign_col * flick)
			Geo.draw_glow(self, sp + Vector2(50, 11), 90, Color(b.sign_col.r, b.sign_col.g, b.sign_col.b, 0.18 * flick))
