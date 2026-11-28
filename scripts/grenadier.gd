class_name Grenadier
extends Officer
## From 0:45. Lobs a grenade at the core every 4 s. Tell: arc preview line + pin ping.

var throw_to := Vector2.ZERO


func _init() -> void:
	super._init()
	kind = &"grenadier"
	hp = Tuning.grenadier_hp
	max_hp = hp
	radius = 26.0
	height = 80.0
	range_v = Tuning.grenadier_range
	speed = Tuning.grenadier_speed
	windup = Tuning.grenadier_windup
	interval = Tuning.grenadier_interval
	fire_t = randf_range(0.8, 1.6)


func hand() -> Vector2:
	return position + Vector2(-10 * facing, -88)


func _begin_windup() -> void:
	wind_t = 0.0
	throw_to = core().position
	aim_pt = throw_to
	Sfx.play("ping", -4.0)


func _target() -> Vector2:
	return throw_to  # locked at windup start: moving the core away is the counterplay


func _fire() -> void:
	Game.inst.spawn_grenade(hand(), throw_to)
	Sfx.play("swing", -6.0, 0.8)


func arc_point(u: float) -> Vector2:
	var a := hand()
	var p := a.lerp(throw_to, u)
	var apex := maxf(160.0, absf(throw_to.x - a.x) * 0.35)
	p.y -= 4.0 * apex * u * (1.0 - u)
	return p


func _draw() -> void:
	var body := tint(Color(0.66, 0.24, 0.08))
	var dark := tint(WARM_DARK)
	var sw := sin(walk) * 6.0
	Geo.draw_glow(self, Vector2(0, -44), 70, Color(1.0, 0.45, 0.15, 0.28))
	draw_line(Vector2(-6, -34), Vector2(-8 + sw, 0), dark, 9.0)
	draw_line(Vector2(6, -34), Vector2(8 - sw, 0), dark, 9.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-16, -66), Vector2(16, -66), Vector2(13, -32), Vector2(-13, -32)]), body)
	draw_rect(Rect2(-13, -54, 26, 8), dark)
	for i in 3:
		draw_circle(Vector2(-8 + i * 8, -50), 2.0, AMBER * 0.9)
	draw_circle(Vector2(0, -74), 9.0, tint(Color(0.3, 0.13, 0.08)))
	draw_arc(Vector2(0, -75), 11.0, PI, TAU, 16, dark, 6.0)
	# throwing arm raised during windup
	var sh := Vector2(-6, -60)
	var h := sh + Vector2(10, 22)
	if wind_t >= 0.0:
		h = to_local(hand())
	draw_line(sh, h, body, 7.0)
	if wind_t >= 0.0 or fire_t < 0.6:
		var blink := 1.0 if fmod(age * 6.0, 1.0) > 0.5 else 0.3
		draw_circle(h, 6.0, Color(0.15, 0.1, 0.05))
		draw_circle(h, 2.5, RED * blink)
	# tell: arc preview to the locked target
	if wind_t >= 0.0 and not dead:
		var k := clampf(wind_t / windup, 0.0, 1.0)
		for i in 16:
			var u := float(i) / 16.0
			if u > k + 0.1:
				break
			draw_circle(to_local(arc_point(u)), 2.6, Color(2.2, 0.7, 0.15, 0.75))
		var tl := to_local(throw_to)
		var pulse := 0.6 + 0.4 * sin(age * 20.0)
		draw_set_transform(tl, 0.0, Vector2(1.0 / scale.x, 1.0))
		draw_arc(Vector2.ZERO, Tuning.grenade_radius * (0.4 + 0.6 * k), 0, TAU, 40, Color(2.2, 0.5, 0.1, 0.5 * pulse), 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
