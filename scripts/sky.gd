class_name NightSky
extends Node2D
## Screen-space violet night: gradient, moon, searchlights, two parallax skyline layers.

var layers := []   # each: {p, col, win, blds:[{x,w,h,wins:[Rect2,...]}], span}
var stars := []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 140:
		stars.append(Vector3(rng.randf(), rng.randf() * 0.6, rng.randf_range(0.6, 2.0)))
	layers.append(_make_layer(rng, 0.12, Color(0.085, 0.05, 0.15), Color(0.55, 0.42, 0.75, 0.35), Vector2(260, 620), 9000.0))
	layers.append(_make_layer(rng, 0.32, Color(0.055, 0.032, 0.105), Color(0.75, 0.55, 0.8, 0.45), Vector2(320, 860), 9000.0))


func _make_layer(rng: RandomNumberGenerator, p: float, col: Color, win: Color, hrange: Vector2, span: float) -> Dictionary:
	var blds := []
	var x := 0.0
	while x < span:
		var w := rng.randf_range(120, 300)
		var h := rng.randf_range(hrange.x, hrange.y)
		var wins := []
		var cols := int(w / 26.0)
		var rows := int(h / 34.0)
		for r in rows:
			for c in cols:
				if rng.randf() < 0.22:
					wins.append(Rect2(10 + c * 26, 18 + r * 34, 9, 13))
		var spire := rng.randf() < 0.18
		blds.append({x = x, w = w, h = h, wins = wins, spire = spire})
		x += w + rng.randf_range(-20, 30)
	return {p = p, col = col, win = win, blds = blds, span = span}


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	var vs := get_viewport_rect().size
	var g := Game.inst
	if g == null or g.cam == null:
		return
	var cam := g.cam.get_screen_center_position()
	var z := g.cam.zoom.x
	var ground_sy := (Tuning.GROUND_Y - cam.y) * z + vs.y * 0.5
	var t := Time.get_ticks_msec() * 0.001
	# sky gradient
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(vs.x, 0), Vector2(vs.x, ground_sy), Vector2(0, ground_sy)]),
		PackedColorArray([Color(0.025, 0.012, 0.06), Color(0.035, 0.015, 0.075), Color(0.24, 0.09, 0.32), Color(0.2, 0.08, 0.3)]))
	draw_rect(Rect2(0, ground_sy, vs.x, vs.y), Color(0.03, 0.02, 0.05))
	# stars
	for s in stars:
		var a: float = 0.35 + 0.35 * sin(t * s.z + s.x * 40.0)
		draw_circle(Vector2(fposmod(s.x * vs.x - cam.x * 0.02, vs.x), s.y * ground_sy), 1.2, Color(0.8, 0.75, 1.0, a))
	# moon
	var moon := Vector2(vs.x * 0.78 - cam.x * 0.03, ground_sy * 0.24)
	Geo.draw_glow(self, moon, 320, Color(0.6, 0.45, 0.9, 0.22))
	Geo.draw_glow(self, moon, 150, Color(0.9, 0.8, 1.1, 0.35))
	draw_circle(moon, 70, Color(0.92, 0.88, 1.05))
	draw_circle(moon + Vector2(18, -10), 62, Color(0.86, 0.8, 1.0))
	draw_circle(moon + Vector2(-22, 16), 12, Color(0.8, 0.74, 0.95))
	draw_circle(moon + Vector2(20, 26), 8, Color(0.82, 0.76, 0.96))
	# sweeping searchlights
	for i in 2:
		var base := Vector2(vs.x * (0.25 + i * 0.5) - cam.x * 0.08, ground_sy)
		var a := -PI * 0.5 + sin(t * (0.35 + i * 0.12) + i * 2.0) * 0.55
		var d := Vector2.from_angle(a)
		var n := d.orthogonal()
		var far := base + d * 1600.0
		draw_polygon(PackedVector2Array([base - n * 6, base + n * 6, far + n * 120, far - n * 120]),
			PackedColorArray([Color(0.7, 0.6, 1.0, 0.05), Color(0.7, 0.6, 1.0, 0.05), Color(0.7, 0.6, 1.0, 0.0), Color(0.7, 0.6, 1.0, 0.0)]))
	# skyline layers
	for L in layers:
		var off: float = -cam.x * L.p * z
		var sc := lerpf(1.0, z, L.p * 2.0)
		for b in L.blds:
			var bx: float = fposmod(b.x * sc + off + 600.0, L.span * sc) - 600.0
			if bx > vs.x + 50.0 or bx + b.w * sc < -50.0:
				continue
			var top: float = ground_sy - b.h * sc
			var r := Rect2(bx, top, b.w * sc, b.h * sc)
			draw_rect(r, L.col)
			draw_line(Vector2(r.position.x, top), Vector2(r.end.x, top), L.col.lightened(0.18), 1.5)
			if b.spire:
				draw_colored_polygon(PackedVector2Array([Vector2(r.position.x + r.size.x * 0.4, top), Vector2(r.position.x + r.size.x * 0.5, top - 90 * sc), Vector2(r.position.x + r.size.x * 0.6, top)]), L.col)
				draw_circle(Vector2(r.position.x + r.size.x * 0.5, top - 90 * sc), 2.5, Color(2.0, 0.3, 0.4, 0.5 + 0.5 * sin(t * 3.0)))
			for w in b.wins:
				var wr: Rect2 = w
				draw_rect(Rect2(bx + wr.position.x * sc, top + wr.position.y * sc, wr.size.x * sc, wr.size.y * sc), L.win)
		# haze over each layer
		draw_polygon(PackedVector2Array([Vector2(0, ground_sy - 260), Vector2(vs.x, ground_sy - 260), Vector2(vs.x, ground_sy), Vector2(0, ground_sy)]),
			PackedColorArray([Color(0.25, 0.1, 0.35, 0.0), Color(0.25, 0.1, 0.35, 0.0), Color(0.25, 0.1, 0.35, 0.28), Color(0.25, 0.1, 0.35, 0.28)]))
