class_name Officer
extends Enemy
## Keeps 300-500 px, fires at the nearest part every 1.6 s. Tell: arm raises, laser line, click.

var fire_t := 1.0
var wind_t := -1.0
var aim_pt := Vector2.ZERO
var walk := 0.0
var muzzle_flash := 0.0
var range_v := Vector2.ZERO
var speed := 0.0
var windup := 0.0
var interval := 0.0


func _init() -> void:
	kind = &"officer"
	hp = Tuning.officer_hp
	max_hp = hp
	radius = 22.0
	height = 74.0
	range_v = Tuning.officer_range
	speed = Tuning.officer_speed
	windup = Tuning.officer_windup
	interval = Tuning.officer_fire_interval
	fire_t = randf_range(0.6, 1.4)


func muzzle() -> Vector2:
	var sh := position + Vector2(6 * facing, -52)
	return sh + (aim_pt - sh).normalized() * 30.0 if wind_t >= 0.0 else sh + Vector2(facing * 24, 18)


func tick(dt: float) -> void:
	super.tick(dt)
	muzzle_flash = maxf(0.0, muzzle_flash - dt * 10.0)
	if dead or airborne:
		wind_t = -1.0
		return
	var c := core()
	if c.dead:
		return
	var dx := c.position.x - position.x
	facing = signf(dx) if dx != 0.0 else facing
	scale.x = facing
	var dist := absf(dx)
	var want := 0.0
	if dist < range_v.x:
		want = -signf(dx)
	elif dist > range_v.y:
		want = signf(dx)
	if wind_t >= 0.0:
		want = 0.0
	position.x += want * speed * dt
	walk += absf(want) * dt * 11.0
	fire_t -= dt
	if wind_t < 0.0 and fire_t <= 0.0 and on_screen():
		_begin_windup()
	if wind_t >= 0.0:
		wind_t += dt
		if wind_t < windup - 0.12:
			aim_pt = _target()
		if wind_t >= windup:
			_fire()
			wind_t = -1.0
			fire_t = interval * randf_range(0.9, 1.15)


func _begin_windup() -> void:
	wind_t = 0.0
	aim_pt = _target()
	Sfx.play("click", -6.0)


func _target() -> Vector2:
	return core().nearest_part_point(position + Vector2(0, -52))


func _fire() -> void:
	var m := muzzle()
	Game.inst.spawn_bullet(m, (aim_pt - m).normalized() * Tuning.bullet_speed)
	muzzle_flash = 1.0
	Sfx.play("shot", -5.0)


func _draw() -> void:
	var body := tint(WARM_BODY)
	var dark := tint(WARM_DARK)
	var rim := tint(AMBER * 0.6)
	var sw := sin(walk) * 6.0
	Geo.draw_glow(self, Vector2(0, -40), 70, Color(1.0, 0.45, 0.15, 0.28))
	# legs
	draw_line(Vector2(-4, -32), Vector2(-6 + sw, 0), dark, 7.0)
	draw_line(Vector2(5, -32), Vector2(6 - sw, 0), dark, 7.0)
	# torso
	draw_colored_polygon(PackedVector2Array([Vector2(-12, -60), Vector2(12, -60), Vector2(10, -30), Vector2(-10, -30)]), body)
	draw_line(Vector2(-10, -34), Vector2(10, -34), AMBER * 0.8, 2.0)
	draw_circle(Vector2(5, -52), 2.2, AMBER)
	# head + cap
	draw_circle(Vector2(0, -68), 8.0, tint(Color(0.32, 0.14, 0.09)))
	draw_rect(Rect2(-9, -79, 18, 6), dark)
	draw_rect(Rect2(-2, -77, 15, 3), dark)
	draw_line(Vector2(-12, -60), Vector2(12, -60), rim, 1.5)
	# gun arm
	var sh := Vector2(4, -54)
	var hand := sh + Vector2(10, 20)
	if wind_t >= 0.0:
		var a := (to_local(aim_pt) - sh).normalized()
		hand = sh + a * 26.0
	draw_line(sh, hand, body, 6.0)
	draw_line(hand, hand + (hand - sh).normalized() * 9.0, Color(0.08, 0.06, 0.06), 4.0)
	if muzzle_flash > 0.0:
		Geo.draw_glow(self, hand + (hand - sh).normalized() * 14.0, 26 * muzzle_flash, Color(2.5, 1.4, 0.4, muzzle_flash))
	# tell: laser line
	if wind_t >= 0.0 and not dead:
		var locked := wind_t >= windup - 0.12
		var k := clampf(wind_t / windup, 0.0, 1.0)
		var c := Color(2.4, 0.2, 0.12, 0.25 + 0.55 * k)
		var m := to_local(muzzle())
		var tgt := to_local(aim_pt)
		draw_line(m, tgt, c, 2.6 if locked else 1.2)
		draw_circle(tgt, 4.0 if locked else 2.5, c)
