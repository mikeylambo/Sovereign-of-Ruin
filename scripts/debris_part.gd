class_name DebrisPart
extends Node2D
## A part leaving the body: shed (thrown, harmful) or lost (tumbling, harmless).
## Lands as rubble: never rippable again.

var def: PartDef
var vis: PartVisual
var vel := Vector2.ZERO
var spin := 0.0
var harmful := false
var hit := {}
var done := false


func setup(d: PartDef, pos: Vector2, rot: float, v: Vector2, harm: bool, hp_ratio: float) -> void:
	def = d
	position = pos
	rotation = rot
	vel = v
	harmful = harm
	spin = randf_range(8.0, 14.0) * (1.0 if v.x >= 0.0 else -1.0)
	vis = PartVisual.new()
	vis.def = d
	vis.hp_ratio = hp_ratio if harm else 0.0
	vis.cracked = 1.0
	add_child(vis)


func mid() -> Vector2:
	return to_global(Vector2(def.length * 0.5, 0))


func tick(dt: float) -> void:
	if done:
		return
	vel.y += Tuning.thrown_gravity * dt
	position += vel * dt
	rotation += spin * dt
	if harmful:
		for e: Enemy in Game.inst.enemies:
			if e.dead or hit.has(e.get_instance_id()):
				continue
			var a := to_global(Vector2.ZERO)
			var b := to_global(Vector2(def.length, 0))
			if Geo.dist_to_seg(e.hurt_center(), a, b) <= e.radius + def.thickness * 0.5:
				hit[e.get_instance_id()] = true
				var kdir := Vector2(signf(vel.x), -0.6).normalized()
				e.take_hit(Tuning.shed_damage, kdir * 700.0)
				Game.inst.on_enemy_struck(e, 1, e.hurt_center())
				vel.x *= 0.4
	if mid().y >= Tuning.GROUND_Y - def.thickness * 0.3 and vel.y > 0.0:
		done = true
		Game.inst.land_rubble(self)
	vis.queue_redraw()
