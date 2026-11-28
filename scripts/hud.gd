class_name Hud
extends Control
## HUD budget (GDD §20-22): HP ring lives on the core, part HP lives in windows,
## timer top-center. Plus title, onboarding prompts, results, reticle, spawn tells.

var g: Game
var title_font: FontVariation
var body_font: FontVariation
var flash_a := 0.0
var flash_col := Color.WHITE
var prompt_alpha := 0.0
var prompt_text := ""
var title_t := 0.0
var results_t := 0.0
var show_debug := false
var buttons := []   # [Rect2, action]
var hover_btn := -1
var banner := ""
var banner_t := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_font = FontVariation.new()
	title_font.base_font = ThemeDB.fallback_font
	title_font.spacing_glyph = 14
	title_font.variation_embolden = 0.6
	body_font = FontVariation.new()
	body_font.base_font = ThemeDB.fallback_font
	body_font.spacing_glyph = 4


func flash(c: Color, a: float) -> void:
	flash_col = c
	flash_a = maxf(flash_a, a)


func show_banner(text: String) -> void:
	banner = text
	banner_t = 0.0


func _process(dt: float) -> void:
	flash_a = maxf(0.0, flash_a - dt * 3.5)
	title_t += dt
	banner_t += dt
	if g and g.state == Game.State.RESULTS:
		results_t += dt
	else:
		results_t = 0.0
	var want := g.onboarding_prompt() if g else ""
	if want != prompt_text:
		prompt_alpha = maxf(0.0, prompt_alpha - dt * 4.0)
		if prompt_alpha <= 0.0:
			prompt_text = want
	else:
		prompt_alpha = minf(1.0, prompt_alpha + dt * 3.0)
	queue_redraw()


func _text(pos: Vector2, s: String, size: int, col: Color, font: Font = null, align := HORIZONTAL_ALIGNMENT_CENTER, outline := 0) -> void:
	var f := font if font else body_font
	var w := 2000.0
	var p := pos - Vector2(w * 0.5, 0) if align == HORIZONTAL_ALIGNMENT_CENTER else pos
	if outline > 0:
		draw_string_outline(f, p, s, align, w, size, outline, Color(0.02, 0.01, 0.05, col.a * 0.85))
	draw_string(f, p, s, align, w, size, col)


func _draw() -> void:
	if g == null:
		return
	var vs := get_viewport_rect().size
	var t := Time.get_ticks_msec() * 0.001
	buttons.clear()
	_vignette(vs, t)
	if g.state == Game.State.TITLE:
		_title(vs, t)
		return
	_spawn_tells(vs, t)
	# timer
	var remain := maxf(0.0, Tuning.run_length - g.time_run)
	var tc := Color(0.92, 0.9, 1.0)
	if remain <= 15.0 and g.state == Game.State.PLAY:
		tc = Color(1.0, 0.55 + 0.25 * sin(t * 8.0), 0.5)
	_text(Vector2(vs.x * 0.5, 74), "%d:%02d" % [int(remain) / 60, int(remain) % 60], 52, tc, title_font, HORIZONTAL_ALIGNMENT_CENTER, 8)
	var bar_w := 260.0
	draw_rect(Rect2(vs.x * 0.5 - bar_w * 0.5, 92, bar_w, 3), Color(1, 1, 1, 0.12))
	draw_rect(Rect2(vs.x * 0.5 - bar_w * 0.5, 92, bar_w * clampf(g.time_run / Tuning.run_length, 0, 1), 3), Color(0.5, 1.6, 2.0, 0.85))
	# onboarding prompt
	if prompt_text != "" and g.state == Game.State.PLAY:
		var pc := Color(0.85, 0.95, 1.0, prompt_alpha * (0.8 + 0.2 * sin(t * 4.0)))
		_text(Vector2(vs.x * 0.5, vs.y - 70), prompt_text, 30, pc, body_font, HORIZONTAL_ALIGNMENT_CENTER, 6)
	# banner (phase calls)
	if banner != "" and banner_t < 2.2:
		var a := clampf(banner_t * 5.0, 0, 1) * clampf((2.2 - banner_t) * 2.0, 0, 1)
		_text(Vector2(vs.x * 0.5, vs.y * 0.3), banner, 40, Color(1.0, 0.7, 0.45, a), title_font, HORIZONTAL_ALIGNMENT_CENTER, 8)
	if flash_a > 0.0:
		var fc := flash_col
		fc.a = flash_a
		draw_rect(Rect2(Vector2.ZERO, vs), fc)
	if g.state == Game.State.RESULTS:
		_results(vs, t)
	elif g.state == Game.State.PLAY:
		_reticle(t)
	if show_debug:
		_debug(vs)


func _vignette(vs: Vector2, t: float) -> void:
	var low := g.core != null and g.core.hp <= Tuning.core_max_hp * 0.25 and not g.core.dead and g.state == Game.State.PLAY
	var edge := Color(0.0, 0.0, 0.02, 0.55)
	if low:
		edge = Color(0.6, 0.02, 0.05, 0.55 + 0.2 * sin(t * 7.0))
	var th := vs.y * 0.22
	var clear := Color(edge.r, edge.g, edge.b, 0.0)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(vs.x, 0), Vector2(vs.x, th), Vector2(0, th)]), PackedColorArray([edge, edge, clear, clear]))
	draw_polygon(PackedVector2Array([Vector2(0, vs.y - th), Vector2(vs.x, vs.y - th), Vector2(vs.x, vs.y), Vector2(0, vs.y)]), PackedColorArray([clear, clear, edge, edge]))
	var tw := vs.x * 0.16
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(tw, 0), Vector2(tw, vs.y), Vector2(0, vs.y)]), PackedColorArray([edge, clear, clear, edge]))
	draw_polygon(PackedVector2Array([Vector2(vs.x - tw, 0), Vector2(vs.x, 0), Vector2(vs.x, vs.y), Vector2(vs.x - tw, vs.y)]), PackedColorArray([clear, edge, edge, clear]))


func _spawn_tells(vs: Vector2, t: float) -> void:
	for p in g.pending:
		var side: float = p.side
		var k: float = p.t / Tuning.spawn_telegraph
		var x := 28.0 if side < 0.0 else vs.x - 28.0
		var y := vs.y * Tuning.cam_ground_frac - 60.0
		var on := fmod(t * 8.0, 1.0) > 0.5
		var c := Color(2.2, 0.3, 0.2) if on else Color(2.0, 1.0, 0.2)
		c.a = 0.6 + 0.4 * k
		var d := -side
		for i in 3:
			var cx := x + d * i * 16.0
			draw_polyline(PackedVector2Array([Vector2(cx + side * 10, y - 16), Vector2(cx - side * 4, y), Vector2(cx + side * 10, y + 16)]), c, 4.0)


func _reticle(t: float) -> void:
	var m := get_local_mouse_position()
	var c := Color(0.85, 0.85, 1.0, 0.7)
	var r := 13.0
	if g.rip_hover and g.rip_hover_in_range:
		c = Color(0.5, 1.8, 2.2, 1.0)
		r = 16.0 + sin(t * 10.0) * 2.0
	draw_arc(m, r, 0, TAU, 32, c, 2.0, true)
	draw_circle(m, 2.5, c)
	for i in 4:
		var d := Vector2.from_angle(i * PI * 0.5)
		draw_line(m + d * (r + 3), m + d * (r + 9), c, 2.0)


func _title(vs: Vector2, t: float) -> void:
	var a := clampf(title_t * 1.2, 0, 1)
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.02, 0.0, 0.05, 0.35))
	_text(Vector2(vs.x * 0.5, vs.y * 0.36), "SOVEREIGN OF RUIN", 96, Color(1.15, 1.12, 1.4, a), title_font, HORIZONTAL_ALIGNMENT_CENTER, 12)
	draw_rect(Rect2(vs.x * 0.5 - 220, vs.y * 0.36 + 34, 440, 2), Color(0.5, 1.6, 2.0, a * 0.8))
	_text(Vector2(vs.x * 0.5, vs.y * 0.36 + 92), "THE CITY IS YOUR BODY.", 34, Color(0.55, 1.55, 1.9, a), title_font, HORIZONTAL_ALIGNMENT_CENTER, 6)
	var pa := a * (0.55 + 0.45 * sin(t * 3.0))
	_text(Vector2(vs.x * 0.5, vs.y * 0.66), "PRESS ANY KEY", 30, Color(0.95, 0.92, 1.0, pa), body_font, HORIZONTAL_ALIGNMENT_CENTER, 6)
	var ctl := "A/D move   W/S hover   RMB hold: rip   LMB strike (hold: block)   SPACE stomp   Q shed   R restart"
	_text(Vector2(vs.x * 0.5, vs.y - 60), ctl, 20, Color(0.7, 0.66, 0.85, a * 0.85), body_font, HORIZONTAL_ALIGNMENT_CENTER, 4)


func _results(vs: Vector2, t: float) -> void:
	var a := clampf(results_t * 2.0, 0, 1)
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.02, 0.0, 0.05, 0.6 * a))
	var win := g.won
	var head := "THE CITY KNEELS" if win else "THE CROWN FALLS"
	var hc := Color(0.6, 1.6, 2.0, a) if win else Color(2.0, 0.45, 0.4, a)
	var cy := vs.y * 0.3
	_text(Vector2(vs.x * 0.5, cy), head, 84, hc, title_font, HORIZONTAL_ALIGNMENT_CENTER, 12)
	var sub := "Survived the full %d seconds." % int(Tuning.run_length) if win else "Destroyed at %s." % _fmt(g.time_run)
	_text(Vector2(vs.x * 0.5, cy + 56), sub, 26, Color(0.85, 0.82, 1.0, a), body_font, HORIZONTAL_ALIGNMENT_CENTER, 4)
	var rows := [["TIME", _fmt(g.time_run)], ["PARTS RIPPED", str(g.stats.ripped)], ["PARTS LOST", str(g.stats.lost)],
		["UNITS DESTROYED", str(g.stats.kills)]]
	var y := cy + 140.0
	for i in rows.size():
		var ra := clampf((results_t - 0.25 - i * 0.12) * 4.0, 0, 1)
		_text(Vector2(vs.x * 0.5 - 300, y), rows[i][0], 26, Color(0.7, 0.66, 0.88, ra), body_font, HORIZONTAL_ALIGNMENT_LEFT)
		_text(Vector2(vs.x * 0.5 + 300 - 2000, y), rows[i][1], 30, Color(1, 1, 1, ra), body_font, HORIZONTAL_ALIGNMENT_RIGHT)
		draw_line(Vector2(vs.x * 0.5 - 300, y + 14), Vector2(vs.x * 0.5 + 300, y + 14), Color(1, 1, 1, 0.08 * ra), 1.0)
		y += 54.0
	var sa := clampf((results_t - 0.85) * 3.0, 0, 1)
	_text(Vector2(vs.x * 0.5, y + 46), "SCORE  %d" % g.score(), 48, Color(0.55, 1.6, 2.0, sa), title_font, HORIZONTAL_ALIGNMENT_CENTER, 8)
	var by := y + 120.0
	_button(Rect2(vs.x * 0.5 - 250, by, 230, 58), "RETRY  (R)", &"retry", sa)
	_button(Rect2(vs.x * 0.5 + 20, by, 230, 58), "QUIT  (ESC)", &"quit", sa)
	var m := get_local_mouse_position()
	draw_circle(m, 3, Color(1, 1, 1, 0.9))


func _button(r: Rect2, label: String, action: StringName, a: float) -> void:
	var hov := r.has_point(get_local_mouse_position())
	draw_rect(r, Color(0.5, 1.6, 2.0, (0.25 if hov else 0.08) * a))
	draw_rect(r, Color(0.5, 1.6, 2.0, 0.8 * a), false, 2.0)
	_text(Vector2(r.get_center().x, r.get_center().y + 10), label, 26, Color(1, 1, 1, a), body_font)
	buttons.append([r, action])


func button_at(p: Vector2) -> StringName:
	for b in buttons:
		if b[0].has_point(p):
			return b[1]
	return &""


func _fmt(s: float) -> String:
	return "%d:%04.1f" % [int(s) / 60, fmod(s, 60.0)]


func _debug(vs: Vector2) -> void:
	var lines := ["FPS %d   time x%.2f   enemies %d   pending %d" % [Engine.get_frames_per_second(), g.time_scale, g.alive_enemies(), g.pending.size()]]
	lines.append("core hp %.0f  pos (%.0f, %.0f)  vel %.0f" % [g.core.hp, g.core.position.x, g.core.position.y, g.core.vel.x])
	for s in Core.SOCKETS:
		var p: Part = g.core.sockets[s]
		lines.append("%s: %s" % [s, "-" if p == null else "%s %.0f/%.0f%s" % [p.def.display_name, p.hp, p.def.max_hp, "  [block]" if p.blocking else ""]])
	lines.append("rippables %d  rubble %d" % [g.rippables.size(), g.rubble_layer.get_child_count()])
	var y := 140.0
	draw_rect(Rect2(14, y - 30, 520, lines.size() * 26 + 16), Color(0, 0, 0, 0.55))
	for l in lines:
		draw_string(ThemeDB.fallback_font, Vector2(24, y), l, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.7, 1.0, 0.9))
		y += 26.0
