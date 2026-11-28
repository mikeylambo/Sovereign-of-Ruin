class_name PartVisual
extends Node2D
## Procedural graybox art for a part (GDD §23). The ONLY place a part's look lives:
## swap this node for real art without touching logic. Local frame: grip at origin,
## part axis along +x, "top" of the object on -y.

const BODY := Color(0.05, 0.04, 0.085)
const BODY_HI := Color(0.10, 0.08, 0.16)
const RIM := Color(0.36, 0.30, 0.62)
const LIT := Color(0.32, 1.25, 1.55)
const UNLIT := Color(0.05, 0.11, 0.15)
const DANGER := Color(2.3, 0.28, 0.34)
const DANGER_OFF := Color(0.35, 0.05, 0.07)
const CRACK := Color(0.78, 0.72, 1.0, 0.85)
const SELECT := Color(0.5, 1.8, 2.3)

var def: PartDef
var hp_ratio := 1.0
var flash := 0.0
var cracked := 0.0
var highlight := 0.0      # >0 rip-targeted; 1 in range, ~0.35 out of range
var dead := false         # rubble look
var blocking := false
var _seed := 0
var _body := BODY
var _rim := RIM


func _ready() -> void:
	_seed = randi()


func _draw() -> void:
	if def == null:
		return
	var L := def.length
	var h := def.thickness
	_body = BODY.lerp(Color(1.4, 1.4, 1.7), flash * 0.85)
	_rim = RIM.lerp(Color(2, 2, 2.4), flash)
	if dead:
		_body = Color(0.035, 0.03, 0.05)
		_rim = Color(0.16, 0.13, 0.24)
	match def.visual_kind:
		&"lamp": _lamp(L, h)
		&"car": _car(L, h)
		&"dumpster": _dumpster(L, h)
		&"shelter": _shelter(L, h)
		_: draw_rect(Rect2(0, -h * 0.5, L, h), _body)
	if cracked > 0.01:
		_cracks(L, h)
	if blocking:
		draw_line(Vector2(L + 6, -h * 0.6), Vector2(L + 6, h * 0.6), Color(0.5, 1.6, 2.0, 0.9), 4.0)
	if highlight > 0.0:
		_brackets(L, h)


func _win(i: int, n: int) -> Color:
	if dead:
		return Color(0.03, 0.05, 0.07)
	var lit := ceili(hp_ratio * n - 0.001)
	if i >= lit:
		return UNLIT
	if hp_ratio <= 0.25:
		var t := Time.get_ticks_msec() * 0.001
		return DANGER if fmod(t * 7.0 + i * 0.37, 1.0) > 0.3 else DANGER_OFF
	return LIT


func _poly(pts: PackedVector2Array, fill: Color) -> void:
	draw_colored_polygon(pts, fill)
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, _rim, 1.6, true)


func _lamp(L: float, _h: float) -> void:
	# base plinth
	_poly(PackedVector2Array([Vector2(0, -12), Vector2(22, -8), Vector2(22, 8), Vector2(0, 12)]), _body)
	# pole
	_poly(PackedVector2Array([Vector2(20, -5), Vector2(L - 18, -3.5), Vector2(L - 18, 3.5), Vector2(20, 5)]), _body)
	# gooseneck + head overhanging on +y side
	_poly(PackedVector2Array([Vector2(L - 22, -4), Vector2(L - 2, -4), Vector2(L + 4, 6), Vector2(L + 2, 44),
		Vector2(L - 12, 46), Vector2(L - 12, 10), Vector2(L - 22, 4)]), _body)
	# windows: three slits up the pole, then the lamp lens
	for i in 3:
		var x := 40.0 + i * 46.0
		draw_rect(Rect2(x, -2.0, 24, 4), _win(i, 4))
	var lens := _win(3, 4)
	draw_rect(Rect2(L - 16, 18, 5, 24), lens)
	if not dead and hp_ratio > 0.0:
		Geo.draw_glow(self, Vector2(L - 22, 30), 34, Color(lens.r, lens.g, lens.b, 0.35))


func _car(L: float, h: float) -> void:
	var top := -h * 0.5
	var bot := h * 0.5
	var wr := h * 0.19
	# wheels
	for wx in [L * 0.22, L * 0.78]:
		draw_circle(Vector2(wx, bot - wr), wr, Color(0.02, 0.02, 0.03))
		draw_arc(Vector2(wx, bot - wr), wr, 0, TAU, 20, _rim, 1.5, true)
		draw_circle(Vector2(wx, bot - wr), wr * 0.35, BODY_HI)
	# lower body
	_poly(PackedVector2Array([Vector2(2, top + h * 0.40), Vector2(L - 6, top + h * 0.42), Vector2(L, top + h * 0.55),
		Vector2(L, bot - wr * 1.1), Vector2(0, bot - wr * 1.1), Vector2(0, top + h * 0.48)]), _body)
	# cabin
	_poly(PackedVector2Array([Vector2(L * 0.18, top + h * 0.41), Vector2(L * 0.32, top + 2), Vector2(L * 0.68, top + 2),
		Vector2(L * 0.84, top + h * 0.42)]), _body)
	# windows: three cabin panes + headlight
	var y0 := top + 7.0
	var y1 := top + h * 0.37
	_pane(Vector2(L * 0.25, y1), Vector2(L * 0.345, y0), Vector2(L * 0.42, y0), Vector2(L * 0.42, y1), _win(0, 4))
	draw_rect(Rect2(L * 0.45, y0, L * 0.13, y1 - y0), _win(1, 4))
	_pane(Vector2(L * 0.61, y1), Vector2(L * 0.61, y0), Vector2(L * 0.665, y0), Vector2(L * 0.77, y1), _win(2, 4))
	draw_rect(Rect2(L - 7, top + h * 0.56, 7, 7), _win(3, 4))
	draw_line(Vector2(6, top + h * 0.62), Vector2(L - 10, top + h * 0.62), BODY_HI, 1.0)


func _pane(a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([a, b, c, d]), col)


func _dumpster(L: float, h: float) -> void:
	var top := -h * 0.5
	var bot := h * 0.5
	for wx in [L * 0.2, L * 0.8]:
		draw_circle(Vector2(wx, bot - 6), 6, Color(0.02, 0.02, 0.03))
	_poly(PackedVector2Array([Vector2(2, top + 14), Vector2(L - 2, top + 14), Vector2(L - 10, bot - 10), Vector2(10, bot - 10)]), _body)
	# lid, slightly ajar
	_poly(PackedVector2Array([Vector2(-4, top + 14), Vector2(L + 4, top + 14), Vector2(L, top + 4), Vector2(2, top)]), _body)
	for rx in [L * 0.34, L * 0.66]:
		draw_line(Vector2(rx, top + 18), Vector2(rx, bot - 14), BODY_HI, 2.0)
	# glowing vents 2x2
	var idx := 0
	for row in 2:
		for col in 2:
			var x := 16.0 + col * (L * 0.5 - 4.0)
			var y := top + 26.0 + row * (h * 0.28)
			draw_rect(Rect2(x, y, L * 0.5 - 28.0, 6), _win(idx, 4))
			idx += 1


func _shelter(L: float, h: float) -> void:
	var top := -h * 0.5
	var bot := h * 0.5
	# glass panels between the posts
	var seg := (L - 34.0) / 4.0
	for i in 4:
		var c := _win(i, 4)
		c.a = 0.85 if c == LIT else 1.0
		draw_rect(Rect2(14 + i * seg + 3, top + 13, seg - 6, h - 26), c)
		draw_rect(Rect2(14 + i * seg + 3, top + 13, seg - 6, 3), Color(1, 1, 1, 0.15))
	# frame posts
	draw_rect(Rect2(8, top + 4, L - 26, 8), _body)
	draw_rect(Rect2(8, bot - 12, L - 26, 8), _body)
	draw_line(Vector2(8, top + 4), Vector2(L - 18, top + 4), _rim, 1.5)
	draw_line(Vector2(8, bot - 4), Vector2(L - 18, bot - 4), _rim, 1.5)
	for i in 5:
		draw_rect(Rect2(12 + i * seg, top + 10, 4, h - 20), _body)
	# base bar and roof canopy
	_poly(PackedVector2Array([Vector2(0, top), Vector2(12, top), Vector2(12, bot), Vector2(0, bot)]), _body)
	_poly(PackedVector2Array([Vector2(L - 20, top - 14), Vector2(L, top - 8), Vector2(L, bot + 8), Vector2(L - 20, bot + 14)]), _body)


func _cracks(L: float, h: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	var n := 1 + int(cracked * 4.0)
	for i in n:
		var p := Vector2(rng.randf_range(0.1, 0.9) * L, rng.randf_range(-0.4, 0.4) * h)
		var pts := PackedVector2Array([p])
		for j in 4:
			p += Vector2(rng.randf_range(-14, 14), rng.randf_range(-10, 10))
			pts.append(p)
		draw_polyline(pts, CRACK, 1.2)


func _brackets(L: float, h: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var pad := 10.0 + sin(t * 8.0) * 2.0
	var c := SELECT
	c.a = clampf(highlight, 0.0, 1.0)
	if highlight < 0.6:
		c = Color(0.55, 0.5, 0.75, 0.55)
	var r := Rect2(-pad, -h * 0.5 - pad, L + pad * 2.0, h + pad * 2.0)
	if def.visual_kind == &"lamp":
		r = Rect2(-pad, -14 - pad, L + pad * 2.0 + 6, 60 + pad * 2.0)
	var s := 14.0
	var cs := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	var dirs := [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
	for i in 4:
		var p: Vector2 = cs[i]
		var d: Vector2 = dirs[i]
		draw_line(p, p + Vector2(d.x * s, 0), c, 2.5)
		draw_line(p, p + Vector2(0, d.y * s), c, 2.5)
