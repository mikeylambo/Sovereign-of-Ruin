class_name Enemy
extends Node2D
## Base police unit. Warm-coloured so it never reads as a part (Value rule).

const WARM_BODY := Color(0.24, 0.08, 0.06)
const WARM_DARK := Color(0.13, 0.04, 0.03)
const AMBER := Color(1.7, 0.75, 0.18)
const RED := Color(2.2, 0.25, 0.15)

var kind := &""
var hp := 20.0
var max_hp := 20.0
var vel := Vector2.ZERO
var airborne := false
var dead := false
var facing := -1.0
var flash := 0.0
var spin := 0.0
var radius := 24.0
var height := 70.0
var fade := 1.0
var remove_me := false
var age := 0.0
var heavy := false


func hurt_center() -> Vector2:
	return position + Vector2(0, -height * 0.5)


func core() -> Core:
	return Game.inst.core


func take_hit(dmg: float, knock: Vector2) -> void:
	if dead:
		return
	hp -= dmg
	flash = 1.0
	if heavy:
		vel.x += knock.x * 0.35
	else:
		vel = knock
		airborne = true
		spin = randf_range(6.0, 12.0) * signf(knock.x)
	if hp <= 0.0:
		dead = true
		if not heavy:
			vel = knock * 1.35 + Vector2(0, -300)
			airborne = true
			spin = randf_range(10.0, 18.0) * signf(knock.x)
		Game.inst.on_enemy_killed(self)


func tick(dt: float) -> void:
	age += dt
	flash = maxf(0.0, flash - dt * 6.0)
	if airborne:
		vel.y += Tuning.enemy_gravity * dt
		position += vel * dt
		rotation += spin * dt
		if position.y >= Tuning.GROUND_Y and vel.y > 0.0:
			position.y = Tuning.GROUND_Y
			if dead or absf(vel.y) < 500.0:
				airborne = false
				vel = Vector2(vel.x * 0.3, 0)
				Game.inst.fx.dust(position, 3, Color(0.45, 0.3, 0.35, 0.4), 30, 30)
			else:
				vel.y *= -0.35
				vel.x *= 0.6
	elif not dead:
		rotation = lerp_angle(rotation, 0.0, 1.0 - exp(-dt * 12.0))
		vel.x = move_toward(vel.x, 0.0, 2600.0 * dt)
		position.x += vel.x * dt
	if dead and not airborne:
		rotation = lerp_angle(rotation, PI * 0.5 * signf(spin), 1.0 - exp(-dt * 10.0))
		fade -= dt * 0.8
		if fade <= 0.0:
			remove_me = true
	position.x = clampf(position.x, -260.0, Tuning.STREET_W + 260.0)
	modulate.a = clampf(fade, 0.0, 1.0)
	queue_redraw()


func tint(c: Color) -> Color:
	return c.lerp(Color(2.5, 2.3, 2.2), flash * 0.8)


func on_screen(margin := 30.0) -> bool:
	return Game.inst.view_rect().grow(-margin).has_point(position + Vector2(0, -20))
