class_name Rubble
extends Node2D
## Inert remains: lost parts and police wrecks. Decor only, never rippable.

var def: PartDef
var kind := &"part"   # &"part" or &"wreck"
var vis: PartVisual
var age := 0.0


func setup_part(d: PartDef, pos: Vector2) -> void:
	def = d
	vis = PartVisual.new()
	vis.def = d
	vis.dead = true
	vis.cracked = 1.0
	add_child(vis)
	var flat := randf() < 0.5
	rotation = randf_range(-0.12, 0.12) + (PI if flat else 0.0)
	position = Vector2(pos.x - d.length * 0.5 * cos(rotation), Tuning.GROUND_Y - d.thickness * 0.32 + randf_range(0, 10))


func setup_wreck(pos: Vector2, facing: float) -> void:
	kind = &"wreck"
	position = Vector2(pos.x, Tuning.GROUND_Y)
	scale.x = facing


func tick(dt: float) -> void:
	age += dt
	if kind == &"wreck":
		queue_redraw()


func _draw() -> void:
	if kind != &"wreck":
		return
	var L := 176.0
	var body := Color(0.06, 0.03, 0.03)
	draw_colored_polygon(PackedVector2Array([Vector2(-L * 0.5, -10), Vector2(-L * 0.5 + 6, -34), Vector2(-20, -40),
		Vector2(0, -58), Vector2(40, -52), Vector2(L * 0.5 - 10, -30), Vector2(L * 0.5, -8)]), body)
	draw_circle(Vector2(-L * 0.3, -6), 10, Color(0.02, 0.01, 0.01))
	draw_circle(Vector2(L * 0.32, -4), 9, Color(0.02, 0.01, 0.01))
	var t := age
	var heat := clampf(1.0 - t / 14.0, 0.15, 1.0)
	var flick := 0.75 + 0.25 * sin(t * 23.0) * sin(t * 7.0)
	Geo.draw_glow(self, Vector2(10, -40), 60.0 * heat, Color(1.8, 0.6, 0.15, 0.5 * heat * flick))
	Geo.draw_glow(self, Vector2(-30, -26), 34.0 * heat, Color(2.0, 0.8, 0.2, 0.6 * heat * flick))
