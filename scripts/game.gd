class_name Game
extends Node2D
## Run flow, world, spawning/pacing, game feel (hitstop / shake / camera) and event fan-out.

enum State { TITLE, PLAY, RESULTS }

static var inst: Game

var state := State.TITLE
var world: Node2D
var core: Core
var cam: Camera2D
var hud: Hud
var fx: Fx
var fxa: Fx
var backdrop: Street
var ground: Street
var rubble_layer: Node2D
var rip_layer: Node2D
var enemy_layer: Node2D
var proj_layer: Node2D

var rippables: Array = []
var enemies: Array = []
var projectiles: Array = []
var debris: Array = []
var pending: Array = []
var lost_uids := {}

var time_run := 0.0
var spawn_t := 0.0
var supply_t := 0.0
var won := false
var end_t := -1.0
var stats := {ripped = 0, lost = 0, kills = 0}
var done_rip := false
var done_strike := false
var done_stomp := false
var last_phase := 0

var hitstop_t := 0.0
var shake_amp := 0.0
var punch_t := 0.0
var time_scale := 1.0
var cam_pos := Vector2.ZERO
var rip_hover: Rippable = null
var rip_hover_in_range := false
var driver: Node = null   # smoke-test / capture driver


func _ready() -> void:
	inst = self
	randomize()
	_env()
	cam = Camera2D.new()
	add_child(cam)
	cam.make_current()
	var sky_layer := CanvasLayer.new()
	sky_layer.layer = -1
	add_child(sky_layer)
	var sky := NightSky.new()
	sky_layer.add_child(sky)
	var hud_layer := CanvasLayer.new()
	hud_layer.layer = 10
	add_child(hud_layer)
	hud = Hud.new()
	hud.g = self
	hud_layer.add_child(hud)
	_build_world()
	var args := OS.get_cmdline_user_args()
	if "--smoke" in args or "--capture" in args:
		driver = load("res://scripts/smoke_test.gd").new()
		driver.capture = "--capture" in args
		add_child(driver)
		start_run()


func _env() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_strength = 0.85
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	for i in 7:
		env.set_glow_level(i, i >= 1 and i <= 4)
	we.environment = env
	add_child(we)


# --- world -------------------------------------------------------------

func _build_world() -> void:
	if world:
		world.queue_free()
	rippables.clear()
	enemies.clear()
	projectiles.clear()
	debris.clear()
	pending.clear()
	lost_uids.clear()
	world = Node2D.new()
	add_child(world)
	backdrop = Street.new()
	backdrop.build(false)
	backdrop.z_index = -10
	world.add_child(backdrop)
	ground = Street.new()
	ground.build(true)
	ground.z_index = -9
	world.add_child(ground)
	rubble_layer = _layer(-5)
	rip_layer = _layer(0)
	enemy_layer = _layer(2)
	core = Core.new()
	core.z_index = 4
	world.add_child(core)
	core.setup(Tuning.STREET_W * 0.5)
	core.part_attached.connect(_on_part_attached)
	core.part_lost.connect(_on_part_lost)
	core.core_hit.connect(_on_core_hit)
	proj_layer = _layer(6)
	fx = Fx.new()
	fx.setup(false)
	fx.z_index = 8
	world.add_child(fx)
	fxa = Fx.new()
	fxa.setup(true)
	fxa.z_index = 9
	world.add_child(fxa)
	_place_street_objects()
	cam_pos = core.position
	_update_camera(1.0, true)


func _layer(z: int) -> Node2D:
	var n := Node2D.new()
	n.z_index = z
	world.add_child(n)
	return n


## GDD §16: 8 lamps, 6 cars, 4 dumpsters, 3 shelters along a 3-screen street.
func _place_street_objects() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001
	var list: Array[StringName] = []
	for id in Tuning.street_inventory:
		for i in Tuning.street_inventory[id]:
			list.append(id)
	# deterministic interleave so every screen has a mix
	var order: Array[StringName] = []
	var pools := {}
	for id in Tuning.street_inventory:
		pools[id] = Tuning.street_inventory[id]
	while order.size() < list.size():
		for id in [&"streetlamp", &"car", &"streetlamp", &"dumpster", &"bus_shelter", &"car"]:
			if pools[id] > 0:
				order.append(id)
				pools[id] -= 1
	var n := order.size()
	var margin := 240.0
	var step := (Tuning.STREET_W - margin * 2.0) / n
	for i in n:
		var x := margin + step * (i + 0.5) + rng.randf_range(-step * 0.25, step * 0.25)
		_add_rippable(Tuning.part(order[i]), x)


func _add_rippable(d: PartDef, x: float) -> Rippable:
	var r := Rippable.new()
	rip_layer.add_child(r)
	r.setup(d, x)
	rippables.append(r)
	return r


func remove_rippable(r: Rippable) -> void:
	rippables.erase(r)
	if r == rip_hover:
		rip_hover = null
	r.queue_free()


# --- run flow ------------------------------------------------------------

func start_run() -> void:
	state = State.PLAY
	time_run = 0.0
	spawn_t = 0.0
	supply_t = Tuning.supply_interval
	end_t = -1.0
	won = false
	last_phase = 0
	stats = {ripped = 0, lost = 0, kills = 0}
	if driver == null:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	Sfx.play("ui", -4.0, 1.0, 0.0)


func restart() -> void:
	_build_world()
	start_run()


func end_run(win: bool) -> void:
	if state != State.PLAY:
		return
	won = win
	state = State.RESULTS
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if win:
		Sfx.play("win", -2.0, 1.0, 0.0)
		hud.flash(Color(0.6, 1.4, 1.8), 0.5)


func score() -> int:
	return stats.kills * Tuning.score_kill + stats.ripped * Tuning.score_rip + stats.lost * Tuning.score_lost


func onboarding_prompt() -> String:
	if state != State.PLAY:
		return ""
	if not done_rip:
		return "Hold  RMB  on a lamp"
	if not done_strike:
		return "LMB  to strike"
	if not done_stomp:
		return "SPACE  to stomp  (needs a leg)"
	return ""


func alive_enemies() -> int:
	var n := 0
	for e: Enemy in enemies:
		if not e.dead:
			n += 1
	return n


func view_rect() -> Rect2:
	var vs := get_viewport_rect().size / cam.zoom
	return Rect2(cam.get_screen_center_position() - vs * 0.5, vs)


# --- input ---------------------------------------------------------------

func _unhandled_input(e: InputEvent) -> void:
	if driver:
		return
	if e.is_action_pressed(&"debug"):
		hud.show_debug = not hud.show_debug
	if e.is_action_pressed(&"timescale"):
		var scales := [1.0, 0.5, 0.25, 2.0]
		time_scale = scales[(scales.find(time_scale) + 1) % scales.size()]
	match state:
		State.TITLE:
			if (e is InputEventKey and e.pressed and not e.echo) or (e is InputEventMouseButton and e.pressed):
				if not e.is_action(&"debug") and not e.is_action(&"timescale"):
					if e.is_action(&"quit"):
						get_tree().quit()
					else:
						start_run()
		State.PLAY:
			if e.is_action_pressed(&"restart"):
				restart()
			elif e.is_action_pressed(&"quit"):
				end_run(false)
		State.RESULTS:
			if e.is_action_pressed(&"restart") or (e is InputEventKey and e.pressed and e.keycode == KEY_ENTER):
				restart()
			elif e.is_action_pressed(&"quit"):
				get_tree().quit()
			elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and hud.results_t > 0.9:
				var b := hud.button_at(hud.get_local_mouse_position())
				if b == &"retry":
					restart()
				elif b == &"quit":
					get_tree().quit()


func _read_input() -> void:
	core.aim = get_global_mouse_position()
	if state != State.PLAY:
		core.in_move = Vector2.ZERO
		core.in_rip_held = false
		core.in_strike_held = false
		return
	core.in_move = Vector2(Input.get_axis(&"move_left", &"move_right"), Input.get_axis(&"hover_up", &"hover_down"))
	core.in_strike_held = Input.is_action_pressed(&"strike")
	core.in_rip_held = Input.is_action_pressed(&"rip")
	if Input.is_action_just_pressed(&"strike"):
		core.buf_strike = Tuning.input_buffer_frames
	if Input.is_action_just_pressed(&"stomp"):
		core.buf_stomp = Tuning.input_buffer_frames
	if Input.is_action_just_pressed(&"shed"):
		core.buf_shed = 1


# --- main loop -----------------------------------------------------------

func _physics_process(real_dt: float) -> void:
	if driver:
		driver.drive(self)
	else:
		_read_input()
	var dt := real_dt * time_scale
	if state == State.RESULTS:
		dt *= 0.15
	_update_rip_hover()
	if hitstop_t > 0.0:
		hitstop_t -= real_dt
	else:
		_tick_world(dt)
	_update_camera(real_dt, false)


func _tick_world(dt: float) -> void:
	if state == State.PLAY:
		time_run += dt
		if not core.dead and time_run >= Tuning.run_length:
			time_run = Tuning.run_length
			end_run(true)
		_update_spawner(dt)
	if end_t >= 0.0:
		end_t -= dt / maxf(time_scale, 0.01)
		if end_t < 0.0:
			end_run(false)
	core.tick(dt)
	for r in rippables.duplicate():
		if is_instance_valid(r):
			r.tick(dt)
	for e in enemies.duplicate():
		e.tick(dt)
		if e.remove_me:
			enemies.erase(e)
			e.queue_free()
	for p in projectiles.duplicate():
		p.tick(dt)
		if p.done:
			projectiles.erase(p)
			p.queue_free()
	for d in debris.duplicate():
		d.tick(dt)
		if d.done:
			debris.erase(d)
			d.queue_free()
	for rb in rubble_layer.get_children():
		rb.tick(dt)
	fx.tick(dt)
	fxa.tick(dt)
	if Engine.get_physics_frames() % 2 == 0:
		backdrop.queue_redraw()
	ground.queue_redraw()


func _update_rip_hover() -> void:
	var r := find_rip_target(core.aim, core.position)
	rip_hover_in_range = r != null
	if r == null and state == State.PLAY:
		for c in rippables:
			if c.available() and c.contains(core.aim, 18.0):
				r = c
				break
	for c in rippables:
		c.highlight = 0.0
	if core.rip_phase > 0 and is_instance_valid(core.rip_target):
		core.rip_target.highlight = 1.0
	elif r and state == State.PLAY:
		r.highlight = 1.0 if rip_hover_in_range else 0.35
	rip_hover = r


func find_rip_target(aim: Vector2, from: Vector2) -> Rippable:
	var best: Rippable = null
	var best_d := INF
	for r in rippables:
		if not r.available() or r.dist_from(from) > Tuning.rip_range:
			continue
		if r.contains(aim, 18.0):
			return r
		var d := Geo.dist_to_seg(aim, r.seg()[0], r.seg()[1])
		if d < Tuning.rip_target_slop and d < best_d:
			best = r
			best_d = d
	return best


# --- pacing (GDD §19) ------------------------------------------------------

func _phase_row() -> Array:
	var row: Array = Tuning.pacing[0]
	for r in Tuning.pacing:
		if time_run >= r[0]:
			row = r
	return row


func _update_spawner(dt: float) -> void:
	var idx := Tuning.pacing.find(_phase_row())
	if idx != last_phase:
		last_phase = idx
		match idx:
			1: hud.show_banner("THE CITY RESISTS")
			2: hud.show_banner("GRENADIERS")
			3: hud.show_banner("CRESCENDO")
		Sfx.play("siren", -8.0, 0.9)
	var row := _phase_row()
	var cap: int = row[1]
	spawn_t -= dt
	if cap > 0 and spawn_t <= 0.0 and alive_enemies() + pending.size() < cap:
		spawn_t = row[2]
		_queue_spawn(_pick_kind())
	for p in pending.duplicate():
		p.t += dt
		if p.t >= Tuning.spawn_telegraph:
			pending.erase(p)
			_spawn(p.kind, p.side)
	supply_t -= dt
	if supply_t <= 0.0:
		supply_t = Tuning.supply_interval
		_supply_drop()


func _pick_kind() -> StringName:
	var cars := 0
	var gren := 0
	for e: Enemy in enemies:
		if not e.dead:
			cars += 1 if e.kind == &"squad_car" else 0
			gren += 1 if e.kind == &"grenadier" else 0
	var r := randf()
	if time_run >= Tuning.grenadier_start and r < 0.3 and gren < 3:
		return &"grenadier"
	if r > 0.75 and cars < 2:
		return &"squad_car"
	return &"officer"


func _queue_spawn(kind: StringName) -> void:
	var v := view_rect()
	var sides := [-1.0, 1.0]
	sides.shuffle()
	var side: float = sides[0]
	for s in sides:
		var x := _edge_x(v, s)
		if x > -200.0 and x < Tuning.STREET_W + 200.0 and absf(x - core.position.x) >= Tuning.spawn_min_dist:
			side = s
			break
	pending.append({kind = kind, side = side, t = 0.0})
	Sfx.play("siren", -14.0, randf_range(0.9, 1.1))


func _edge_x(v: Rect2, side: float) -> float:
	return v.position.x - 90.0 if side < 0.0 else v.end.x + 90.0


func _spawn(kind: StringName, side: float) -> void:
	var x := _edge_x(view_rect(), side)
	if absf(x - core.position.x) < Tuning.spawn_min_dist:
		x = core.position.x + side * Tuning.spawn_min_dist
	var e: Enemy
	match kind:
		&"squad_car":
			var c := SquadCar.new()
			c.enter_from(x)
			e = c
		&"grenadier":
			e = Grenadier.new()
			e.position = Vector2(x, Tuning.GROUND_Y)
		_:
			e = Officer.new()
			e.position = Vector2(x, Tuning.GROUND_Y)
	enemy_layer.add_child(e)
	enemies.append(e)


## Fresh supply: civilian cars drive in and park (GDD §16).
func _supply_drop() -> void:
	var v := view_rect()
	for i in Tuning.supply_count:
		var side := -1.0 if i % 2 == 0 else 1.0
		var r := _add_rippable(Tuning.part(&"car"), _edge_x(v, side) - 85.0)
		r.state = Rippable.S.DRIVING
		r.drive_to = clampf(core.position.x + side * randf_range(260, 520), 150.0, Tuning.STREET_W - 320.0)


# --- spawning helpers used by entities -------------------------------------

func spawn_bullet(pos: Vector2, vel: Vector2) -> void:
	var p := Projectile.new()
	p.k = Projectile.K.BULLET
	p.position = pos
	p.vel = vel
	proj_layer.add_child(p)
	projectiles.append(p)
	fxa.glow(pos, 30, Color(2.5, 1.2, 0.3, 0.8), 0.08)


func spawn_grenade(from: Vector2, to: Vector2) -> void:
	var p := Projectile.new()
	p.k = Projectile.K.GRENADE
	p.from = from
	p.to = to
	p.position = from
	p.apex = maxf(160.0, absf(to.x - from.x) * 0.35)
	proj_layer.add_child(p)
	projectiles.append(p)


func spawn_debris_part(p: Part, v: Vector2, thrown: bool) -> void:
	var d := DebrisPart.new()
	d.setup(p.def, p.grip(), p.angle, v, thrown, p.ratio())
	proj_layer.add_child(d)
	debris.append(d)
	lost_uids[p.origin_uid] = true


func land_rubble(d: DebrisPart) -> void:
	var rb := Rubble.new()
	rubble_layer.add_child(rb)
	rb.setup_part(d.def, d.mid())
	fx.dust(Vector2(d.mid().x, Tuning.GROUND_Y), 8)
	fx.debris(Vector2(d.mid().x, Tuning.GROUND_Y - 10), 6, Color(0.14, 0.11, 0.2), 380)
	Sfx.play("crunch", -6.0, 0.8)
	add_shake(3.0)
	_trim_rubble()


func _trim_rubble() -> void:
	var kids := rubble_layer.get_children()
	if kids.size() > 48:
		kids[0].queue_free()


# --- feel ------------------------------------------------------------------

func hitstop(frames: float) -> void:
	hitstop_t = maxf(hitstop_t, frames / Tuning.FPS)


func add_shake(px: float) -> void:
	shake_amp = maxf(shake_amp, px)


func impact(tier: Vector2) -> void:
	hitstop(tier.x)
	add_shake(tier.y)


func _update_camera(dt: float, snap: bool) -> void:
	var n := core.part_count()
	var z := lerpf(Tuning.cam_zoom_bare, Tuning.cam_zoom_full, n / 4.0)
	if punch_t > 0.0:
		punch_t -= dt
		z *= 1.0 + Tuning.cam_punch * sin(clampf(punch_t / Tuning.cam_punch_time, 0, 1) * PI)
	var cur_z := cam.zoom.x
	cur_z = z if snap else lerpf(cur_z, z, 1.0 - exp(-dt * 4.0))
	cam.zoom = Vector2(cur_z, cur_z)
	var vs := get_viewport_rect().size / cur_z
	var look := (core.aim - core.position) * Tuning.cam_lookahead
	look.x = clampf(look.x, -320.0, 320.0)
	var target := Vector2(core.position.x + look.x, Tuning.GROUND_Y - vs.y * (Tuning.cam_ground_frac - 0.5))
	target.x = clampf(target.x, vs.x * 0.5 - 150.0, Tuning.STREET_W - vs.x * 0.5 + 150.0)
	if snap:
		cam_pos = target
	else:
		cam_pos = cam_pos.lerp(target, 1.0 - exp(-dt / Tuning.cam_smooth * 2.3))
	shake_amp = maxf(0.0, shake_amp - dt * 30.0)
	var sh := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_amp
	cam.position = cam_pos + sh / cur_z


# --- events -----------------------------------------------------------------

func on_tear(r: Rippable, base: Vector2) -> void:
	fx.debris(base, 14, Color(0.16, 0.13, 0.24), 520, 12)
	fx.dust(Vector2(base.x, Tuning.GROUND_Y), 6)
	fxa.sparks(base, 10, Vector2.UP, 1.2, Color(0.5, 1.5, 2.0), 700)
	Sfx.play("tear", -2.0)
	add_shake(2.0)


func _on_part_attached(p: Part) -> void:
	stats.ripped += 1
	done_rip = true
	impact(Tuning.tier_light)
	fxa.ring(p.grip(), 10, 70, Color(0.5, 1.6, 2.0), 0.3, 5.0)
	fxa.glow(p.grip(), 80, Color(0.6, 1.6, 2.0, 0.9), 0.2)
	fxa.sparks(p.grip(), 8, Vector2.from_angle(p.angle), 1.4, Color(0.6, 1.6, 2.2), 600)
	Sfx.play("snap", 0.0, 1.0 - (p.def.max_hp - 30.0) / 200.0)


func _on_part_lost(p: Part) -> void:
	stats.lost += 1
	impact(Tuning.tier_limb_loss)
	punch_t = Tuning.cam_punch_time
	var at := p.grip().lerp(p.tip(), 0.3)
	fxa.sparks(at, 22, Vector2.UP, PI, Color(2.2, 1.6, 0.8), 900, 2.5)
	fxa.glow(at, 90, Color(2.0, 0.6, 0.3, 0.7), 0.2)
	fx.debris(at, 10, Color(0.12, 0.1, 0.18), 480, 12)
	Sfx.play("crunch", 0.0, 0.85)


func on_shed(p: Part) -> void:
	Sfx.play("whoosh", -2.0, 0.9)
	fxa.ring(p.grip(), 10, 50, Color(0.5, 1.4, 2.0, 0.6), 0.2, 3.0)


func _on_core_hit(dmg: float) -> void:
	impact(Tuning.tier_climax)
	hud.flash(Color(1.0, 0.1, 0.15), 0.22)
	fxa.glow(core.position, 120, Color(2.2, 0.4, 0.4, 0.8), 0.2)
	fxa.sparks(core.position, 14, Vector2.UP, PI, Color(2.2, 2.0, 2.4), 700)
	Sfx.play("core_hit", -1.0)


func on_core_destroyed() -> void:
	fxa.ring(core.position, 20, 420, Color(1.8, 1.8, 2.4), 0.8, 10)
	fxa.glow(core.position, 300, Color(2.0, 2.0, 2.6, 1.0), 0.5)
	fxa.sparks(core.position, 60, Vector2.UP, PI, Color(1.8, 1.8, 2.4), 1400, 3.0)
	fx.debris(core.position, 20, Color(0.7, 0.7, 0.9), 700, 10)
	Sfx.play("shatter", 2.0)
	hitstop(14)
	add_shake(14)
	hud.flash(Color(1, 1, 1), 0.6)
	end_t = 1.6


func on_enemy_struck(e: Enemy, tier: int, at: Vector2) -> void:
	done_strike = true
	impact(Tuning.tier_heavy if tier >= 1 else Tuning.tier_light)
	fxa.sparks(at, 12 if tier >= 1 else 7, Vector2(signf(e.position.x - core.position.x), -0.4), 0.8, Color(2.4, 1.4, 0.5), 800)
	fxa.glow(at, 60 if tier >= 1 else 36, Color(2.2, 1.6, 1.0, 0.8), 0.12)
	Sfx.play("crunch" if tier >= 1 else "hit", -2.0 if tier >= 1 else -1.0)


func on_enemy_killed(e: Enemy) -> void:
	stats.kills += 1
	if e is SquadCar:
		fxa.ring(e.position + Vector2(0, -30), 10, 220, Color(2.2, 0.9, 0.3), 0.45, 8)
		fxa.glow(e.position + Vector2(0, -40), 220, Color(2.4, 1.0, 0.3, 1.0), 0.35)
		fxa.embers(e.position + Vector2(0, -40), 24, Color(2.2, 0.8, 0.2))
		fx.debris(e.position + Vector2(0, -30), 18, Color(0.2, 0.06, 0.05), 800, 14)
		fx.dust(e.position, 10, Color(0.25, 0.18, 0.22, 0.6), 80, 90)
		Sfx.play("explode", 0.0)
		add_shake(6.0)
		var w := Rubble.new()
		rubble_layer.add_child(w)
		w.setup_wreck(e.position, e.facing)
		e.remove_me = true
		e.visible = false
	else:
		fxa.sparks(e.hurt_center(), 8, Vector2.UP, PI, Color(2.4, 1.0, 0.3), 500)


func on_bullet_hit(hit: Object, pos: Vector2, vel: Vector2) -> void:
	if hit is Part:
		var p: Part = hit
		fxa.sparks(pos, 8, -vel, 0.9, Color(2.4, 1.6, 0.7), 600)
		Sfx.play("spark", -6.0)
		core.damage_part(p, Tuning.bullet_part_damage, pos - vel.normalized() * 50.0)
	elif hit is Core:
		core.take_damage(Tuning.bullet_core_damage)


func on_block(p: Part, from: Vector2) -> void:
	fxa.sparks(p.tip(), 6, from - p.tip(), 0.8, Color(0.6, 1.6, 2.2), 500)
	Sfx.play("hit", -8.0, 1.6)


func on_rammed(c: SquadCar, at: Vector2) -> void:
	impact(Tuning.tier_heavy)
	fxa.sparks(at, 18, Vector2(-c.facing, -0.5), 0.9, Color(2.4, 1.4, 0.5), 900)
	fx.debris(at, 8, Color(0.2, 0.08, 0.06), 500)
	Sfx.play("crunch", 0.0, 0.9)


func explode_grenade(pos: Vector2) -> void:
	var R := Tuning.grenade_radius
	fxa.ring(pos, 10, R, Color(2.4, 0.9, 0.3), 0.35, 8)
	fxa.glow(pos, R * 1.3, Color(2.4, 1.0, 0.3, 0.9), 0.3)
	fxa.sparks(pos, 26, Vector2.UP, PI, Color(2.4, 1.2, 0.4), 900)
	fx.dust(pos, 8, Color(0.3, 0.2, 0.25, 0.55), 60, 80)
	Sfx.play("explode", -1.0)
	add_shake(5.0)
	if core.dead:
		return
	for p in core.parts():
		if Geo.dist_to_seg(pos, p.grip(), p.tip()) <= R:
			core.damage_part(p, Tuning.grenade_part_damage, pos)
	if pos.distance_to(core.position) <= R + Tuning.core_radius:
		core.take_damage(Tuning.grenade_core_damage)


func do_stomp(at: Vector2, radius: float, dmg: float) -> void:
	done_stomp = true
	impact(Tuning.tier_climax)
	hud.flash(Color(0.6, 1.4, 1.8), 0.12)
	fxa.ring(at, 20, radius * 1.25, Color(0.6, 1.6, 2.2), 0.4, 10)
	fxa.ring(at, 10, radius * 0.8, Color(1.6, 1.6, 2.0), 0.25, 5)
	fx.dust(at, 16, Color(0.45, 0.38, 0.6, 0.6), radius, 80)
	fx.debris(at, 16, Color(0.16, 0.12, 0.22), 700, 10, 1.0)
	Sfx.play("boom", 0.0)
	for e: Enemy in enemies:
		if e.dead:
			continue
		var dx: float = e.position.x - at.x
		if absf(dx) <= radius + e.radius and e.position.y > at.y - 160.0:
			e.take_hit(dmg, Vector2(signf(dx) * 380.0, -900.0))
