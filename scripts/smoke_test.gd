extends Node
## GDD §41 smoke test: scripted run spawns core, rips 4 objects, kills enemies,
## loses a part, reaches results. Checks invariants every tick.
##   godot --headless --fixed-fps 60 -- --smoke
## With --capture (needs a display) it also saves screenshots to captures/.

var capture := false
var phase := &"rip"
var frame := 0
var phase_frame := 0
var errors: Array[String] = []
var forced_loss := false
var shots := {}
var seen_lost_uids := {}
var max_parts := 0
var log_lines: Array[String] = []


func _log(s: String) -> void:
	log_lines.append("[%5.1fs] %s" % [frame / 60.0, s])
	print(log_lines[-1])


func _set_phase(p: StringName) -> void:
	phase = p
	phase_frame = 0
	_log("phase -> %s" % p)


func drive(g: Game) -> void:
	frame += 1
	phase_frame += 1
	var c := g.core
	c.in_move = Vector2.ZERO
	c.in_rip_held = false
	c.in_strike_held = false
	_check_invariants(g)
	max_parts = maxi(max_parts, c.part_count())
	match phase:
		&"rip":
			if g.time_run > 12.0:
				g.time_run = 12.0  # hold the calm window while building
			if c.part_count() >= 4:
				_log("built a full body: %s" % ", ".join(c.parts().map(func(p): return String(p.def.id))))
				_shot(g, "02_full_body", 20)
				_set_phase(&"fight")
				g.time_run = 15.0
				return
			if c.rip_phase > 0:
				c.in_rip_held = true
				c.aim = c.rip_target.center()
				return
			var t := _nearest(g, c)
			if t == null:
				errors.append("no rippable left")
				_set_phase(&"end")
				return
			c.aim = t.center()
			if t.dist_from(c.position) > Tuning.rip_range * 0.8:
				c.in_move.x = signf(t.center().x - c.position.x)
			else:
				c.in_rip_held = true
			if g.stats.ripped == 1:
				_shot(g, "01_first_rip", 6)
		&"fight":
			var e := _nearest_enemy(g, c)
			if e:
				c.aim = e.hurt_center()
				var dx := e.position.x - c.position.x
				if absf(dx) > 170.0:
					c.in_move.x = signf(dx)
				if absf(dx) < 260.0 and frame % 10 == 0:
					c.buf_strike = Tuning.input_buffer_frames
				if absf(dx) < 140.0 and frame % 45 == 0:
					c.buf_stomp = Tuning.input_buffer_frames
				if g.alive_enemies() >= 3:
					_shot(g, "03_fight", 0)
			if g.stats.lost >= 1 and c.part_count() < 4 and not shots.has("04_rebuild"):
				# replace the lost limb mid-fight: Pillar 2
				var t := _nearest(g, c)
				if t and t.dist_from(c.position) < Tuning.rip_range * 0.9 or c.rip_phase > 0:
					c.in_rip_held = true
					c.aim = c.rip_target.center() if c.rip_phase > 0 else t.center()
					c.in_move.x = 0.0
			if g.stats.lost >= 1 and g.stats.ripped >= 5 and not shots.has("04_rebuild"):
				_shot(g, "04_rebuild", 0)
			if g.stats.kills >= 3 and g.stats.lost >= 1 and phase_frame > 600:
				_set_phase(&"end")
			elif phase_frame > 60 * 40:
				if g.stats.lost == 0 and c.part_count() > 0:
					forced_loss = true
					var p := c.most_damaged()
					c.damage_part(p, 9999, p.grip() + Vector2(0, -50))
					_log("forced a part loss (enemies never broke one)")
				_set_phase(&"end")
		&"end":
			if phase_frame == 1 and g.state == Game.State.PLAY:
				g.time_run = maxf(g.time_run, Tuning.run_length - 2.0)
			var e := _nearest_enemy(g, c)
			if e:
				c.aim = e.hurt_center()
			if g.state == Game.State.RESULTS:
				_shot(g, "05_results", 40)
				if phase_frame > 100 or not capture:
					_finish(g)


func _nearest(g: Game, c: Core) -> Rippable:
	var best: Rippable = null
	for r in g.rippables:
		if r.available() and (best == null or r.dist_from(c.position) < best.dist_from(c.position)):
			best = r
	return best


func _nearest_enemy(g: Game, c: Core) -> Enemy:
	var best: Enemy = null
	for e in g.enemies:
		if not e.dead and (best == null or absf(e.position.x - c.position.x) < absf(best.position.x - c.position.x)):
			best = e
	return best


func _check_invariants(g: Game) -> void:
	var c := g.core
	var seen := {}
	for s in Core.SOCKETS:
		var p: Part = c.sockets[s]
		if p == null:
			continue
		if seen.has(p.uid):
			errors.append("socket invariant: part %d in two sockets" % p.uid)
		seen[p.uid] = true
		if p.socket != s:
			errors.append("socket invariant: part says %s, sits in %s" % [p.socket, s])
	var kids := 0
	for ch in c.get_children():
		if ch is Part and not ch.is_queued_for_deletion():
			kids += 1
	if kids != c.part_count():
		errors.append("socket invariant: %d part nodes vs %d filled sockets" % [kids, c.part_count()])
	for r in g.rippables:
		if is_instance_valid(r) and g.lost_uids.has(r.uid):
			errors.append("lost part %d is rippable again" % r.uid)
	if c.position.x < 0.0 or c.position.x > Tuning.STREET_W:
		errors.append("core left bounds: %.0f" % c.position.x)


func _shot(g: Game, name: String, delay: int) -> void:
	if shots.has(name):
		return
	shots[name] = frame + delay
	if not capture:
		return
	get_tree().create_timer(delay / 60.0, true, true).timeout.connect(func():
		var img := get_viewport().get_texture().get_image()
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures"))
		img.save_png("res://captures/%s.png" % name)
		_log("captured %s" % name))


func _finish(g: Game) -> void:
	var s := g.stats
	_log("RESULTS: won=%s time=%.1f ripped=%d lost=%d kills=%d score=%d max_parts=%d" % [g.won, g.time_run, s.ripped, s.lost, s.kills, g.score(), max_parts])
	if s.ripped < 4:
		errors.append("ripped only %d" % s.ripped)
	if max_parts < 4:
		errors.append("never reached 4 parts")
	if s.kills < 1:
		errors.append("no kills")
	if s.lost < 1:
		errors.append("no part lost")
	if errors.is_empty():
		print("SMOKE TEST: PASS%s" % (" (part loss forced)" if forced_loss else ""))
		get_tree().quit(0)
	else:
		for e in errors.slice(0, 10):
			print("ERROR: ", e)
		print("SMOKE TEST: FAIL (%d errors)" % errors.size())
		get_tree().quit(1)
