class_name Part
extends Node2D
## A part snapped into one of the core's sockets. Sockets, not simulation.

static var _uid := 0

var def: PartDef
var hp := 1.0
var socket: StringName
var uid := 0
var vis: PartVisual
var angle := 0.0
var blocking := false
var flash := 0.0
# strike state: -1 idle, 0 startup, 1 active, 2 recovery
var s_phase := -1
var s_t := 0.0
var s_aim := 0.0
var s_from := 0.0
var s_hit := {}
var origin_uid := 0  # the Rippable it came from


func setup(d: PartDef, sock: StringName) -> void:
	def = d
	hp = d.max_hp
	socket = sock
	_uid += 1
	uid = _uid
	vis = PartVisual.new()
	vis.def = d
	add_child(vis)


func is_arm() -> bool:
	return socket == &"ArmL" or socket == &"ArmR"


func ratio() -> float:
	return clampf(hp / def.max_hp, 0.0, 1.0)


func grip() -> Vector2:
	return global_position


func tip() -> Vector2:
	return global_position + Vector2.from_angle(angle) * def.length


func hit_radius() -> float:
	return def.thickness * 0.5 + (14.0 if blocking else 0.0)


func frames(f: int) -> float:
	return f / Tuning.FPS


func start_strike(aim_angle: float) -> void:
	s_phase = 0
	s_t = 0.0
	s_aim = aim_angle
	s_from = aim_angle + wrapf(angle - aim_angle, -PI, PI)
	s_hit.clear()


func refresh_visual(dt: float) -> void:
	flash = maxf(0.0, flash - dt * 6.0)
	vis.hp_ratio = ratio()
	vis.flash = flash
	vis.blocking = blocking
	vis.queue_redraw()
