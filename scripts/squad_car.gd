class_name SquadCar
extends Enemy
## Charges along the ground every 5 s, then parks. Tell: headlights flare, rev, siren spike.

enum S { ENTER, PARKED, WINDUP, CHARGE, BRAKE }

const L := 180.0
const H := 62.0

var st := S.ENTER
var t := 0.0
var park_x := 0.0
var charge_from := 0.0
var hits := {}
var lights_t := 0.0
var shake := 0.0


func _init() -> void:
	kind = &"squad_car"
	hp = Tuning.car_hp
	max_hp = hp
	radius = 46.0
	height = 56.0
	heavy = true


func hurt_center() -> Vector2:
	return position + Vector2(0, -30)


func enter_from(x: float) -> void:
	position = Vector2(x, Tuning.GROUND_Y)
	var c := core()
	var side := signf(x - c.position.x)
	park_x = clampf(c.position.x + side * randf_range(620, 820), 120.0, Tuning.STREET_W - 120.0)
	facing = signf(park_x - x)


func tick(dt: float) -> void:
	super.tick(dt)
	lights_t += dt
	shake = maxf(0.0, shake - dt * 4.0)
	if dead:
		return
	var c := core()
	t += dt
	match st:
		S.ENTER:
			facing = signf(park_x - position.x) if absf(park_x - position.x) > 1.0 else facing
			position.x = move_toward(position.x, park_x, Tuning.car_drive_speed * dt)
			if absf(position.x - park_x) < 2.0:
				st = S.PARKED
				t = randf_range(0.0, 2.0)
		S.PARKED:
			facing = signf(c.position.x - position.x) if not c.dead else facing
			if t >= Tuning.car_interval - Tuning.car_windup and on_screen(0.0) and not c.dead:
				st = S.WINDUP
				t = 0.0
				Sfx.play("rev", -3.0)
		S.WINDUP:
			shake = 1.0
			if t >= Tuning.car_windup:
				st = S.CHARGE
				t = 0.0
				charge_from = position.x
				hits.clear()
		S.CHARGE:
			position.x += facing * Tuning.car_charge_speed * dt
			_collide(c)
			var passed := (position.x - c.position.x) * facing > 260.0
			if passed or absf(position.x - charge_from) > 1500.0 or position.x < 40.0 or position.x > Tuning.STREET_W - 40.0:
				st = S.BRAKE
				t = 0.0
		S.BRAKE:
			var sp := lerpf(Tuning.car_charge_speed, 0.0, clampf(t / 0.35, 0.0, 1.0))
			position.x += facing * sp * dt
			if fmod(t, 0.05) < dt:
				Game.inst.fx.dust(position + Vector2(-facing * 50, 0), 1, Color(0.45, 0.35, 0.45, 0.35), 10, 30)
			if t >= 0.35:
				st = S.PARKED
				t = 0.0
	position.x = clampf(position.x, -240.0, Tuning.STREET_W + 240.0)
	scale.x = facing


func _rect() -> Rect2:
	return Rect2(position.x - L * 0.5, position.y - H, L, H)


func _collide(c: Core) -> void:
	var r := _rect()
	for p in c.parts():
		if hits.has(p.uid):
			continue
		for i in 6:
			var pt: Vector2 = p.grip().lerp(p.tip(), i / 5.0)
			if r.grow(p.hit_radius()).has_point(pt):
				hits[p.uid] = true
				Game.inst.on_rammed(self, pt)
				c.damage_part(p, Tuning.car_part_damage, position)
				c.vel.x += facing * 420.0
				break
	if not hits.has(&"core"):
		var cp := c.position
		var nearest := Vector2(clampf(cp.x, r.position.x, r.end.x), clampf(cp.y, r.position.y, r.end.y))
		if nearest.distance_to(cp) <= Tuning.core_radius:
			hits[&"core"] = true
			Game.inst.on_rammed(self, cp)
			c.take_damage(Tuning.car_core_damage)


func _draw() -> void:
	var sx := randf_range(-2, 2) * shake
	draw_set_transform(Vector2(sx, 0), 0.0, Vector2.ONE)
	var body := tint(Color(0.2, 0.06, 0.05))
	var dark := tint(WARM_DARK)
	var x0 := -L * 0.5
	# wheels
	for wx in [x0 + L * 0.2, x0 + L * 0.8]:
		draw_circle(Vector2(wx, -13), 13, Color(0.03, 0.02, 0.02))
		draw_circle(Vector2(wx, -13), 5, dark)
	# body
	draw_colored_polygon(PackedVector2Array([Vector2(x0, -18), Vector2(x0, -38), Vector2(x0 + 30, -40), Vector2(x0 + 52, -60),
		Vector2(x0 + 128, -60), Vector2(x0 + 150, -40), Vector2(L * 0.5, -36), Vector2(L * 0.5, -18)]), body)
	draw_line(Vector2(x0 + 4, -38), Vector2(L * 0.5 - 4, -36), AMBER * 0.5, 1.5)
	# warm windows
	draw_colored_polygon(PackedVector2Array([Vector2(x0 + 58, -42), Vector2(x0 + 70, -56), Vector2(x0 + 96, -56), Vector2(x0 + 96, -42)]), Color(0.35, 0.12, 0.05))
	draw_colored_polygon(PackedVector2Array([Vector2(x0 + 100, -42), Vector2(x0 + 100, -56), Vector2(x0 + 124, -56), Vector2(x0 + 138, -42)]), Color(0.35, 0.12, 0.05))
	# light bar: alternating red / amber
	var on := fmod(lights_t * 5.0, 1.0) > 0.5
	draw_rect(Rect2(x0 + 78, -67, 12, 6), RED if on else RED * 0.15)
	draw_rect(Rect2(x0 + 92, -67, 12, 6), AMBER * 0.3 if on else AMBER)
	Geo.draw_glow(self, Vector2(x0 + 84 if on else x0 + 98, -64), 40, (RED if on else AMBER) * Color(1, 1, 1, 0.45))
	# headlights; flare is the charge tell
	var flare := 0.0
	if st == S.WINDUP:
		flare = 0.5 + 0.5 * clampf(t / Tuning.car_windup, 0.0, 1.0)
	elif st == S.CHARGE:
		flare = 1.0
	var hl := Vector2(L * 0.5 - 4, -32)
	draw_rect(Rect2(hl.x - 4, hl.y - 3, 8, 7), Color(2.0, 1.7, 1.0) * (1.0 + flare))
	if flare > 0.0:
		Geo.draw_glow(self, hl, 50 + 70 * flare, Color(2.0, 1.6, 0.9, 0.55 * flare))
		draw_colored_polygon(PackedVector2Array([hl, hl + Vector2(340, -50), hl + Vector2(340, 40)]), Color(1.6, 1.3, 0.7, 0.12 * flare))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
