class_name Core
extends Node2D
## The crown. Owns HP, movement and the SocketRig (GDD §29.3).

signal part_attached(part: Part)
signal part_lost(part: Part)
signal core_hit(dmg: float)

const SOCKETS: Array[StringName] = [&"ArmL", &"ArmR", &"LegL", &"LegR"]
const OFFSETS := {
	&"ArmL": Vector2(-30, 4), &"ArmR": Vector2(30, 4),
	&"LegL": Vector2(-15, 22), &"LegR": Vector2(15, 22),
}

var hp := 100.0
var vel := Vector2.ZERO
var facing := 1.0
var aim := Vector2.ZERO
var hover_off := 0.0
var base_y := 0.0
var lift := 0.0
var sockets := {&"ArmL": null, &"ArmR": null, &"LegL": null, &"LegR": null}
var visual: CoreVisual
var dead := false
var hit_flash := 0.0
var bob_t := 0.0

# input, written by Game (or the smoke-test driver)
var in_move := Vector2.ZERO
var in_strike_held := false
var in_rip_held := false
var buf_strike := 0
var buf_stomp := 0
var buf_shed := 0

var next_arm := &"ArmR"
var strike_held_t := 0.0
var rip_target: Rippable = null
var rip_phase := 0  # 0 none, 1 startup (tether), 2 flight
var rip_t := 0.0
var stomp_t := -1.0
var stomp_cd := 0.0
var stomp_done := false
var walk_phase := 0.0
var _last_step := 0


func setup(x: float) -> void:
	hp = Tuning.core_max_hp
	base_y = Tuning.GROUND_Y - Tuning.hover_bare
	position = Vector2(x, base_y)
	aim = position + Vector2(300, 0)
	visual = CoreVisual.new()
	visual.core = self
	visual.z_index = 3
	add_child(visual)


# --- queries -----------------------------------------------------------

func parts() -> Array:
	var out := []
	for s in SOCKETS:
		if sockets[s] != null:
			out.append(sockets[s])
	return out


func part_count() -> int:
	return parts().size()


func legs() -> Array:
	var out := []
	for s in [&"LegL", &"LegR"]:
		if sockets[s] != null:
			out.append(sockets[s])
	return out


func arms() -> Array:
	var out := []
	for s in [&"ArmL", &"ArmR"]:
		if sockets[s] != null:
			out.append(sockets[s])
	return out


func socket_world(s: StringName) -> Vector2:
	var o: Vector2 = OFFSETS[s]
	return position + Vector2(o.x * facing, o.y)


func most_damaged() -> Part:
	var best: Part = null
	for p: Part in parts():
		if best == null or p.ratio() < best.ratio() or (is_equal_approx(p.ratio(), best.ratio()) and p.hp < best.hp):
			best = p
	return best


func striking() -> bool:
	for p: Part in arms():
		if p.s_phase >= 0:
			return true
	return false


## Where a shooter should aim: closest point on the nearest part, else the core.
func nearest_part_point(from: Vector2) -> Vector2:
	var best := position
	var best_d := INF
	for p: Part in parts():
		var c := Geo.closest_on_seg(from, p.grip(), p.tip())
		var d := from.distance_to(c)
		if d < best_d:
			best_d = d
			best = c
	return best


## Parts shield the core: test them first.
func hit_test(pt: Vector2, r: float) -> Object:
	for p: Part in parts():
		if Geo.dist_to_seg(pt, p.grip(), p.tip()) <= p.hit_radius() + r:
			return p
	if pt.distance_to(position) <= Tuning.core_radius + r:
		return self
	return null


# --- tick --------------------------------------------------------------

func tick(dt: float) -> void:
	if dead:
		return
	bob_t += dt
	hit_flash = maxf(0.0, hit_flash - dt * 4.0)
	if not striking():
		facing = 1.0 if aim.x >= position.x else -1.0
	_move(dt)
	_rip(dt)
	_strike(dt)
	_stomp(dt)
	if buf_shed > 0:
		buf_shed = 0
		var p := most_damaged()
		if p:
			eject(p, true)
	_pose(dt)
	if part_count() >= Tuning.core_regen_min_parts:
		hp = minf(Tuning.core_max_hp, hp + Tuning.core_regen_per_s * dt)
	buf_strike = maxi(0, buf_strike - 1)
	buf_stomp = maxi(0, buf_stomp - 1)
	visual.queue_redraw()


func _tier() -> Vector2:
	var n := part_count()
	if n >= 4:
		return Tuning.move_full
	if legs().size() > 0:
		return Tuning.move_legs
	if n > 0:
		return Tuning.move_arms
	return Tuning.move_bare


func _move(dt: float) -> void:
	var tier := _tier()
	var top := tier.x * (Tuning.rip_move_mult if rip_phase > 0 else 1.0)
	var target := in_move.x * top
	# instant turn: no skid (Pillar 3)
	if in_move.x != 0.0 and vel.x != 0.0 and signf(vel.x) != signf(in_move.x):
		vel.x = 0.0
	var accel_time := tier.y if absf(target) >= absf(vel.x) else Tuning.decel_time
	vel.x = move_toward(vel.x, target, top / accel_time * dt)
	position.x += vel.x * dt
	var lo := 60.0
	var hi := Tuning.STREET_W - 60.0
	if position.x < lo or position.x > hi:
		position.x = clampf(position.x, lo, hi)
		vel.x = 0.0
	hover_off = clampf(hover_off + in_move.y * Tuning.hover_adjust_speed * dt, -Tuning.hover_adjust, Tuning.hover_adjust)
	var h := height_target()
	base_y = lerpf(base_y, Tuning.GROUND_Y - h, 1.0 - exp(-dt * 14.0))
	position.y = base_y + lift
	var lg := legs()
	if lg.size() > 0 and absf(vel.x) > 20.0:
		walk_phase += absf(vel.x) * dt / 52.0
		var step := int(floor(walk_phase / PI))
		if step != _last_step:
			_last_step = step
			Game.inst.fx.dust(Vector2(position.x + facing * 30.0, Tuning.GROUND_Y), 3, Color(0.4, 0.34, 0.52, 0.35), 30.0, 34.0)
			Sfx.play("step", -10.0, 0.9)


## Core height above ground. Legs stand the body taller; leg length sets stance (rigid sockets).
func height_target() -> float:
	var lg := legs()
	if lg.is_empty():
		return Tuning.hover_bare - hover_off
	var min_len := 9999.0
	for p in lg:
		min_len = minf(min_len, p.def.length)
	var hip := minf(min_len * 0.93, Tuning.hover_bare + Tuning.leg_height_bonus - 22.0)
	hip = clampf(hip - hover_off * 0.5, 60.0, min_len * 0.99)
	return hip + 22.0


# --- rip ---------------------------------------------------------------

func choose_socket(d: PartDef) -> StringName:
	var order: Array[StringName] = [&"ArmR", &"ArmL", &"LegR", &"LegL"]
	if d.prefers == PartDef.Socket.LEG:
		order = [&"LegR", &"LegL", &"ArmR", &"ArmL"]
	for s in order:
		if sockets[s] == null:
			return s
	return most_damaged().socket


func socket_rest_angle(s: StringName) -> float:
	if s == &"LegL" or s == &"LegR":
		return PI * 0.5
	return _arm_rest(s, (aim - socket_world(s)).angle())


func _rip(dt: float) -> void:
	if rip_phase == 0:
		if in_rip_held and stomp_t < 0.0:
			var r := Game.inst.find_rip_target(aim, position)
			if r:
				rip_target = r
				rip_phase = 1
				rip_t = 0.0
				Sfx.play("hum", -6.0, 1.0, 0.02)
		return
	if not is_instance_valid(rip_target):
		rip_target = null
		rip_phase = 0
		return
	if not in_rip_held:
		# released early: object drops, cracked, still rippable
		if rip_phase == 1:
			rip_target.cancel_charge()
		else:
			rip_target.drop()
		rip_target = null
		rip_phase = 0
		return
	rip_t += dt
	if rip_phase == 1:
		rip_target.charge(clampf(rip_t / Tuning.rip_startup, 0.0, 1.0))
		if rip_t >= Tuning.rip_startup:
			rip_phase = 2
			rip_t = 0.0
			var base := rip_target.to_global(Vector2(rip_target.def.length * 0.15, 0))
			rip_target.tear_loose()
			Game.inst.on_tear(rip_target, base)
	else:
		var s := choose_socket(rip_target.def)
		var k := clampf(rip_t / Tuning.rip_flight, 0.0, 1.0)
		var flip := facing
		rip_target.fly(k, socket_world(s), socket_rest_angle(s), flip, dt)
		if k >= 1.0:
			_attach(rip_target, s)


func _attach(r: Rippable, s: StringName) -> void:
	var old: Part = sockets[s]
	if old:
		eject(old, true)
	var p := Part.new()
	p.setup(r.def, s)
	p.origin_uid = r.uid
	p.angle = r.rotation
	p.flash = 1.0
	sockets[s] = p
	add_child(p)
	rip_target = null
	rip_phase = 0
	Game.inst.remove_rippable(r)
	_pose(0.0)
	part_attached.emit(p)


## Shed or replace: thrown as a projectile that lands as rubble.
func eject(p: Part, thrown: bool) -> void:
	sockets[p.socket] = null
	var v: Vector2
	if thrown:
		v = (aim - p.grip()).normalized() * Tuning.shed_speed + Vector2(0, -260)
	else:
		v = Vector2(facing * randf_range(-1.0, 0.4) * 260.0 + (p.grip().x - position.x) * 3.0, -520)
	Game.inst.spawn_debris_part(p, v, thrown)
	if not thrown and not dead:
		part_lost.emit(p)
	else:
		Game.inst.on_shed(p)
	p.queue_free()


func damage_part(p: Part, dmg: float, from: Vector2) -> void:
	if p.blocking and (from - p.grip()).dot(Vector2.from_angle(p.angle)) > 0.0:
		dmg *= 1.0 - p.def.block_reduction
		Game.inst.on_block(p, from)
	p.hp -= dmg
	p.flash = 1.0
	if p.hp <= 0.0:
		eject(p, false)


func take_damage(dmg: float) -> void:
	if dead:
		return
	hp -= dmg
	hit_flash = 1.0
	core_hit.emit(dmg)
	if hp <= 0.0:
		hp = 0.0
		dead = true
		for p: Part in parts():
			eject(p, false)
		Game.inst.on_core_destroyed()


# --- strike / block ---------------------------------------------------

func _arm_rest(s: StringName, aim_ang: float) -> float:
	var r := lerp_angle(aim_ang, PI * 0.5, 0.6)
	return r + (0.2 if s == &"ArmL" else -0.06) * facing


func _next_strike_arm() -> Part:
	var first: Part = sockets[next_arm]
	var other_s := &"ArmL" if next_arm == &"ArmR" else &"ArmR"
	var second: Part = sockets[other_s]
	if first and first.s_phase < 0:
		return first
	if second and second.s_phase < 0 and (first == null or first.s_phase >= 1):
		return second
	return null


func _strike(dt: float) -> void:
	strike_held_t = strike_held_t + dt if in_strike_held else 0.0
	for p: Part in arms():
		p.blocking = p.def.can_block and strike_held_t >= Tuning.block_hold_delay and p.s_phase < 0 and rip_phase == 0
	if buf_strike > 0 and rip_phase == 0:
		var p := _next_strike_arm()
		if p:
			buf_strike = 0
			p.start_strike((aim - socket_world(p.socket)).angle())
			next_arm = &"ArmL" if p.socket == &"ArmR" else &"ArmR"
	for p: Part in arms():
		if p.s_phase < 0:
			continue
		var sw := socket_world(p.socket)
		var wind := p.s_aim - facing * 2.1
		var end := p.s_aim + facing * 0.6
		var st := p.frames(p.def.strike_startup)
		var ac := p.frames(p.def.strike_active)
		var rc := p.frames(p.def.strike_recovery)
		var prev := p.angle
		p.s_t += dt
		if p.s_phase == 0:
			p.angle = lerpf(p.s_from, wind, Geo.ease_out(p.s_t / st))
			if p.s_t >= st:
				p.s_phase = 1
				p.s_t -= st
				prev = wind
				Sfx.play("swing", -3.0, 1.25 - p.def.max_hp / 160.0)
		if p.s_phase == 1:
			p.angle = lerpf(wind, end, Geo.ease_in(p.s_t / ac) * 0.6 + (p.s_t / ac) * 0.4)
			_strike_hits(p, sw, prev, p.angle)
			if p.s_t >= ac:
				p.s_phase = 2
				p.s_t -= ac
		elif p.s_phase == 2:
			var rest := _arm_rest(p.socket, (aim - sw).angle())
			rest = end + wrapf(rest - end, -PI, PI)
			p.angle = lerpf(end, rest, Geo.ease_out(p.s_t / rc))
			if p.s_t >= rc:
				p.s_phase = -1


func _strike_hits(p: Part, sw: Vector2, a0: float, a1: float) -> void:
	for i in 5:
		var a := lerpf(a0, a1, i / 4.0)
		var tip := sw + Vector2.from_angle(a) * p.def.length
		for e: Enemy in Game.inst.enemies:
			if e.dead or p.s_hit.has(e.get_instance_id()):
				continue
			if Geo.dist_to_seg(e.hurt_center(), sw, tip) <= e.radius + p.def.thickness * 0.5 + Tuning.strike_hit_pad:
				p.s_hit[e.get_instance_id()] = true
				var kdir := Vector2(facing, -0.55).normalized()
				e.take_hit(p.def.damage, kdir * p.def.knockback)
				Game.inst.on_enemy_struck(e, p.def.impact_tier, Geo.closest_on_seg(e.hurt_center(), sw, tip))


# --- stomp -------------------------------------------------------------

func _stomp(dt: float) -> void:
	stomp_cd = maxf(0.0, stomp_cd - dt)
	if buf_stomp > 0 and stomp_t < 0.0 and stomp_cd <= 0.0 and legs().size() > 0 and rip_phase == 0:
		buf_stomp = 0
		stomp_t = 0.0
		stomp_done = false
	if stomp_t < 0.0:
		lift = 0.0
		return
	stomp_t += dt
	var su := Tuning.stomp_startup
	if stomp_t < su:
		lift = -46.0 * Geo.ease_out(stomp_t / su)
	else:
		if not stomp_done:
			stomp_done = true
			var radius := 0.0
			var dmg := 0.0
			for p: Part in legs():
				if p.def.stomp_radius > radius:
					radius = p.def.stomp_radius
					dmg = p.def.stomp_damage
			Game.inst.do_stomp(Vector2(position.x, Tuning.GROUND_Y), radius, dmg)
		var k := (stomp_t - su) / Tuning.stomp_recovery
		lift = lerpf(34.0, 0.0, Geo.ease_out(k))
		if k >= 1.0:
			stomp_t = -1.0
			lift = 0.0
			stomp_cd = Tuning.stomp_cooldown


# --- pose --------------------------------------------------------------

func _pose(dt: float) -> void:
	var walk_amt := clampf(absf(vel.x) / 160.0, 0.0, 1.0)
	for s in SOCKETS:
		var p: Part = sockets[s]
		if p == null:
			continue
		var o: Vector2 = OFFSETS[s]
		p.position = Vector2(o.x * facing, o.y)
		if p.is_arm():
			p.z_index = 1 if s == &"ArmR" else -1
			if p.s_phase < 0:
				var aim_ang := (aim - socket_world(s)).angle()
				var target := aim_ang if p.blocking else _arm_rest(s, aim_ang)
				p.angle = lerp_angle(p.angle, target, 1.0 if dt == 0.0 else 1.0 - exp(-dt * 20.0))
		else:
			p.z_index = -2
			var hip := socket_world(s)
			var h := Tuning.GROUND_Y - hip.y
			var d := acos(clampf(h / p.def.length, 0.0, 1.0))
			var off := 0.0 if s == &"LegR" else PI
			var idle := d if s == &"LegR" else -d
			var dev := lerpf(idle, d * sin(walk_phase + off), walk_amt)
			p.angle = PI * 0.5 - dev * facing
		p.rotation = p.angle
		p.scale.y = facing
		p.refresh_visual(dt)
