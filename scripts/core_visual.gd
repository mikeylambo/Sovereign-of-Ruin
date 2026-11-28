class_name CoreVisual
extends Node2D
## The crown: always the brightest thing on screen, drawn above every part (Design Laws).

const SILVER := Color(1.12, 1.12, 1.3)
const CYAN := Color(0.45, 1.7, 2.1)

var core: Core


func _draw() -> void:
	if core == null:
		return
	var t := Time.get_ticks_msec() * 0.001
	var bob := Vector2(0, sin(core.bob_t * 2.3) * 3.0) if core.legs().is_empty() else Vector2.ZERO
	_tether(t)
	if core.dead:
		return
	var o := bob
	var R := Tuning.core_radius
	var hurt := core.hit_flash
	# aura
	Geo.draw_glow(self, o, 110, Color(0.45, 0.5, 1.0, 0.22))
	Geo.draw_glow(self, o, 56, Color(0.8, 0.85, 1.0, 0.28))
	# HP ring (HUD budget: lives on the core)
	var ratio := core.hp / Tuning.core_max_hp
	var ring_r := R + 18.0
	draw_arc(o, ring_r, 0, TAU, 64, Color(0.3, 0.3, 0.5, 0.35), 3.0, true)
	var rc := SILVER if ratio > 0.25 else Color(2.2, 0.3, 0.35) * (0.7 + 0.3 * sin(t * 14.0))
	rc.a = 1.0
	draw_arc(o, ring_r, -PI * 0.5, -PI * 0.5 + TAU * ratio, 64, rc, 3.5, true)
	# crown spikes
	var crown := Color(1.08, 1.08, 1.25).lerp(Color(2.4, 0.5, 0.5), hurt)
	for i in 5:
		var a := -PI * 0.5 + (i - 2) * 0.42
		var tip_len := 26.0 if i == 2 else (20.0 if absi(i - 2) == 1 else 14.0)
		var base_w := 0.17
		var p0 := o + Vector2.from_angle(a - base_w) * (R - 2.0)
		var p1 := o + Vector2.from_angle(a) * (R + tip_len)
		var p2 := o + Vector2.from_angle(a + base_w) * (R - 2.0)
		draw_colored_polygon(PackedVector2Array([p0, p1, p2]), crown)
	# band under the spikes
	draw_arc(o, R + 1.0, -PI * 0.5 - 1.05, -PI * 0.5 + 1.05, 24, crown, 4.0, true)
	# orb
	var orb := SILVER.lerp(Color(2.5, 0.6, 0.6), hurt)
	draw_circle(o, R, Color(0.75, 0.78, 1.0))
	draw_circle(o + Vector2(-3, -3), R - 4.0, orb)
	# the eye: a dark slit tracking the aim, cyan pupil
	var look := (core.aim - core.global_position - o).normalized()
	var eye := o + look * 8.0
	draw_set_transform(eye, look.angle(), Vector2(1.0, 0.55))
	draw_circle(Vector2.ZERO, 10.0, Color(0.05, 0.04, 0.1))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(eye + look * 2.0, 3.2, CYAN * 1.3)
	Geo.draw_glow(self, eye + look * 2.0, 14, Color(0.4, 1.4, 1.8, 0.6))


func _tether(t: float) -> void:
	var r := core.rip_target
	if core.rip_phase == 0 or r == null or not is_instance_valid(r):
		return
	var from := Vector2.ZERO
	var to := to_local(r.center())
	var k := 1.0
	if core.rip_phase == 1:
		k = Geo.ease_out(core.rip_t / Tuning.rip_startup)
	var pts := PackedVector2Array()
	var n := 18
	var dir := to - from
	var nrm := dir.orthogonal().normalized()
	for i in n + 1:
		var u := float(i) / n * k
		var wob := sin(u * 18.0 - t * 40.0) * (1.0 - u) * u * 28.0 * (1.0 if core.rip_phase == 1 else 0.25)
		pts.append(from + dir * u + nrm * wob)
	var w := 3.0 if core.rip_phase == 1 else 5.0
	draw_polyline(pts, Color(0.3, 1.0, 1.3, 0.25), w * 4.0, true)
	draw_polyline(pts, CYAN * 1.2, w, true)
	Geo.draw_glow(self, pts[pts.size() - 1], 30, Color(0.4, 1.5, 2.0, 0.7))
