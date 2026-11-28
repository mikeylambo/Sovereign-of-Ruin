class_name Fx
extends Node2D
## Lightweight particle layer. One instance blends normally (debris, dust),
## one additively (sparks, glows, rings). Particles are plain dictionaries.

enum K { CHUNK, SPARK, DUST, RING, GLOW, EMBER }

var additive := false
var items: Array = []


func setup(add: bool) -> void:
	additive = add
	if add:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m


func tick(dt: float) -> void:
	var g := Tuning.GROUND_Y
	for i in range(items.size() - 1, -1, -1):
		var p: Dictionary = items[i]
		p.t += dt
		if p.t >= p.life:
			items.remove_at(i)
			continue
		match p.k:
			K.CHUNK:
				p.vel.y += 2200.0 * dt
				p.pos += p.vel * dt
				p.rot += p.spin * dt
				if p.pos.y > p.floor and p.vel.y > 0.0:
					p.pos.y = p.floor
					p.vel = Vector2(p.vel.x * 0.45, -p.vel.y * 0.28)
					p.spin *= 0.5
			K.SPARK, K.EMBER:
				p.vel *= pow(p.drag, dt)
				p.vel.y += p.grav * dt
				p.pos += p.vel * dt
				if p.pos.y > g + 30.0 and p.vel.y > 0.0:
					p.vel.y *= -0.3
			K.DUST:
				p.vel *= pow(0.08, dt)
				p.pos += p.vel * dt
	queue_redraw()


func _draw() -> void:
	for p in items:
		var k: float = p.t / p.life
		match p.k:
			K.CHUNK:
				var c: Color = p.col
				c.a *= 1.0 - Geo.smooth((k - 0.7) / 0.3)
				draw_set_transform(p.pos, p.rot, Vector2.ONE)
				var s: Vector2 = p.size
				draw_rect(Rect2(-s * 0.5, s), c)
				draw_line(Vector2(-s.x * 0.5, -s.y * 0.5), Vector2(s.x * 0.5, -s.y * 0.5), c.lightened(0.25), 1.0)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			K.SPARK:
				var c: Color = p.col
				c.a *= 1.0 - k
				var tail: Vector2 = p.vel * 0.022 * p.len
				draw_line(p.pos, p.pos - tail, c, p.w)
			K.EMBER:
				var c: Color = p.col
				c.a *= (1.0 - k) * (0.6 + 0.4 * sin(p.t * 30.0 + p.size.x))
				draw_circle(p.pos, p.w, c)
			K.DUST:
				var c: Color = p.col
				c.a *= (1.0 - k) * (1.0 - k)
				var r: float = lerpf(p.r0, p.r1, Geo.ease_out(k))
				Geo.draw_glow(self, p.pos, r, c)
			K.RING:
				var c: Color = p.col
				c.a *= 1.0 - k
				var r: float = lerpf(p.r0, p.r1, Geo.ease_out(k))
				draw_arc(p.pos, r, 0.0, TAU, 64, c, maxf(1.0, p.w * (1.0 - k)))
			K.GLOW:
				var c: Color = p.col
				c.a *= 1.0 - Geo.ease_in(k)
				Geo.draw_glow(self, p.pos, p.r0 * (1.0 + 0.3 * k), c)


# --- emitters -----------------------------------------------------------

func debris(pos: Vector2, n: int, col: Color, speed: float, size := 10.0, up_bias := 0.6) -> void:
	for i in n:
		var a := randf_range(-PI, 0.0)
		var v := Vector2.from_angle(a) * randf_range(0.3, 1.0) * speed
		v.y -= speed * up_bias * randf()
		var s := randf_range(0.4, 1.0) * size
		items.append({k = K.CHUNK, pos = pos + Vector2(randf_range(-10, 10), randf_range(-10, 10)), vel = v,
			rot = randf() * TAU, spin = randf_range(-14, 14), size = Vector2(s, s * randf_range(0.4, 1.0)),
			col = col.darkened(randf() * 0.4), t = 0.0, life = randf_range(1.0, 1.8),
			floor = Tuning.GROUND_Y + randf_range(4, 60)})


func sparks(pos: Vector2, n: int, dir: Vector2, spread: float, col: Color, speed := 900.0, w := 2.0) -> void:
	for i in n:
		var a := dir.angle() + randf_range(-spread, spread)
		items.append({k = K.SPARK, pos = pos, vel = Vector2.from_angle(a) * speed * randf_range(0.35, 1.0),
			col = col, t = 0.0, life = randf_range(0.18, 0.45), drag = 0.02, grav = 1400.0,
			len = randf_range(0.6, 1.4), w = w})


func embers(pos: Vector2, n: int, col: Color, spread := 40.0) -> void:
	for i in n:
		items.append({k = K.EMBER, pos = pos + Vector2(randf_range(-spread, spread), randf_range(-spread * 0.5, spread * 0.5)),
			vel = Vector2(randf_range(-60, 60), randf_range(-260, -60)), col = col, t = 0.0,
			life = randf_range(0.6, 1.6), drag = 0.3, grav = -40.0, w = randf_range(1.5, 3.0), size = Vector2(randf() * 10.0, 0)})


func dust(pos: Vector2, n: int, col := Color(0.42, 0.36, 0.55, 0.5), spread := 60.0, r := 60.0) -> void:
	for i in n:
		var v := Vector2(randf_range(-1, 1) * spread * 4.0, randf_range(-120, -10))
		items.append({k = K.DUST, pos = pos + Vector2(randf_range(-spread, spread) * 0.5, randf_range(-10, 4)),
			vel = v, col = col, t = 0.0, life = randf_range(0.6, 1.2), r0 = r * 0.4, r1 = r * randf_range(0.9, 1.4)})


func ring(pos: Vector2, r0: float, r1: float, col: Color, life := 0.35, w := 6.0) -> void:
	items.append({k = K.RING, pos = pos, r0 = r0, r1 = r1, col = col, t = 0.0, life = life, w = w})


func glow(pos: Vector2, r: float, col: Color, life := 0.25) -> void:
	items.append({k = K.GLOW, pos = pos, r0 = r, col = col, t = 0.0, life = life})
