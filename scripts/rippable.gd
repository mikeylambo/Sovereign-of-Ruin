class_name Rippable
extends Node2D
## A city object that references a PartDef and can be torn loose into a socket (GDD §29.3).

enum S { IDLE, CHARGING, FLYING, FALLING, DRIVING }

static var _uid := 0

var def: PartDef
var vis: PartVisual
var state := S.IDLE
var uid := 0
var cracked := 0.0
var charge_k := 0.0
var highlight := 0.0
var fly_from := Vector2.ZERO
var fly_rot0 := 0.0
var vel := Vector2.ZERO
var drive_to := 0.0
var _prev := Vector2.ZERO


func setup(d: PartDef, x: float) -> void:
	def = d
	_uid += 1
	uid = _uid
	vis = PartVisual.new()
	vis.def = d
	add_child(vis)
	position = Vector2(x, rest_y())
	rotation = rest_rot()


func rest_rot() -> float:
	return -PI * 0.5 if def.world_upright else 0.0


func rest_y() -> float:
	if def.world_upright:
		return Tuning.GROUND_Y
	return Tuning.GROUND_Y - def.thickness * 0.5 - def.ground_pad


func center() -> Vector2:
	return to_global(Vector2(def.length * 0.5, 0))


func seg() -> Array:
	return [to_global(Vector2.ZERO), to_global(Vector2(def.length, 0))]


func dist_from(p: Vector2) -> float:
	var s := seg()
	return maxf(0.0, Geo.dist_to_seg(p, s[0], s[1]) - def.thickness * 0.5)


func contains(p: Vector2, slop: float) -> bool:
	var l := to_local(p)
	var h := def.thickness
	var r := Rect2(-slop, -h * 0.5 - slop, def.length + slop * 2.0, h + slop * 2.0)
	if def.visual_kind == &"lamp":
		r = Rect2(-slop, -16 - slop, def.length + slop * 2.0, 64 + slop * 2.0)
	return r.has_point(l)


func available() -> bool:
	return state == S.IDLE or state == S.DRIVING


# --- rip sequence (driven by Core) ------------------------------------

func charge(k: float) -> void:
	state = S.CHARGING
	charge_k = k
	cracked = maxf(cracked, k)


func cancel_charge() -> void:
	state = S.IDLE
	charge_k = 0.0
	vis.position = Vector2.ZERO


func tear_loose() -> void:
	state = S.FLYING
	vis.position = Vector2.ZERO
	fly_from = position
	fly_rot0 = rotation
	_prev = position


func fly(k: float, target: Vector2, target_rot: float, flip: float, dt: float) -> void:
	var e := Geo.ease_in(k)
	var ctrl := (fly_from + target) * 0.5 + Vector2(0, -170)
	var a := fly_from.lerp(ctrl, e)
	var b := ctrl.lerp(target, e)
	_prev = position
	position = a.lerp(b, e)
	if dt > 0.0:
		vel = (position - _prev) / dt
	rotation = lerp_angle(fly_rot0, target_rot, Geo.smooth(k))
	scale.y = flip if k > 0.5 else 1.0


func drop() -> void:
	state = S.FALLING
	scale.y = 1.0
	vel = vel.limit_length(900.0)


func tick(dt: float) -> void:
	match state:
		S.CHARGING:
			var amp := 2.0 + charge_k * 6.0
			vis.position = Vector2(randf_range(-amp, amp), randf_range(-amp, amp) * 0.5)
		S.FALLING:
			vel.y += Tuning.thrown_gravity * dt
			position += vel * dt
			rotation = lerp_angle(rotation, rest_rot(), 1.0 - exp(-dt * 7.0))
			if position.y >= rest_y() and vel.y > 0.0:
				position.y = rest_y()
				rotation = rest_rot()
				state = S.IDLE
				Game.inst.fx.dust(Vector2(center().x, Tuning.GROUND_Y), 6)
				Sfx.play("step", -4.0, 0.8)
		S.DRIVING:
			var dir := signf(drive_to - position.x)
			position.x += dir * 420.0 * dt
			if absf(drive_to - position.x) < 8.0:
				state = S.IDLE
	vis.cracked = cracked
	vis.highlight = highlight
	vis.queue_redraw()
	queue_redraw()


func _draw() -> void:
	# streetlamps cast a pool of light while still planted: the city shows its resources
	if def.visual_kind == &"lamp" and state == S.IDLE:
		draw_set_transform(Vector2.ZERO, -rotation, Vector2.ONE)
		var head := Vector2(30, -def.length + 14)
		var pts := PackedVector2Array([head + Vector2(-6, 0), head + Vector2(6, 0), Vector2(110, 0), Vector2(-50, 0)])
		var cols := PackedColorArray([Color(0.4, 1.0, 1.2, 0.16), Color(0.4, 1.0, 1.2, 0.16), Color(0.3, 0.8, 1.0, 0.0), Color(0.3, 0.8, 1.0, 0.0)])
		draw_polygon(pts, cols)
		draw_set_transform(Vector2(30, 0), -rotation, Vector2(1.6, 0.28))
		Geo.draw_glow(self, Vector2.ZERO, 70, Color(0.4, 1.0, 1.3, 0.22))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
