class_name Projectile
extends Node2D
## Bullets (fast, visible, never hitscan) and grenades (ballistic airburst).

enum K { BULLET, GRENADE }

var k := K.BULLET
var vel := Vector2.ZERO
var life := 1.2
var done := false
# grenade
var from := Vector2.ZERO
var to := Vector2.ZERO
var t := 0.0
var apex := 200.0


func tick(dt: float) -> void:
	if done:
		return
	match k:
		K.BULLET:
			life -= dt
			var steps := 3
			for i in steps:
				position += vel * dt / steps
				var hit := Game.inst.core.hit_test(position, 4.0)
				if hit:
					Game.inst.on_bullet_hit(hit, position, vel)
					done = true
					return
			if life <= 0.0 or position.y > Tuning.GROUND_Y + 20.0:
				done = true
		K.GRENADE:
			t += dt
			var u := clampf(t / Tuning.grenade_flight, 0.0, 1.0)
			position = from.lerp(to, u)
			position.y -= 4.0 * apex * u * (1.0 - u)
			if u >= 1.0:
				done = true
				Game.inst.explode_grenade(position)
	queue_redraw()


func _draw() -> void:
	match k:
		K.BULLET:
			var tail := -vel.normalized() * 34.0
			draw_line(tail, Vector2.ZERO, Color(2.4, 1.1, 0.3, 0.9), 3.0)
			draw_circle(Vector2.ZERO, 2.5, Color(3.0, 2.2, 1.2))
		K.GRENADE:
			var blink := 1.0 if fmod(t * 10.0, 1.0) > 0.5 else 0.2
			draw_circle(Vector2.ZERO, 7.0, Color(0.15, 0.08, 0.04))
			draw_circle(Vector2(0, -3), 3.0, Color(2.4, 0.3, 0.15) * blink)
			Geo.draw_glow(self, Vector2.ZERO, 22, Color(2.2, 0.5, 0.1, 0.4 * blink))
			# landing marker
			var tl := to - position
			var u := clampf(t / Tuning.grenade_flight, 0.0, 1.0)
			draw_arc(tl, Tuning.grenade_radius * (1.0 - u * 0.15), 0, TAU, 48, Color(2.2, 0.45, 0.1, 0.35 + 0.4 * u), 2.0)
			draw_circle(tl, 4.0, Color(2.2, 0.45, 0.1, 0.8))
