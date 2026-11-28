extends Node
## Every gameplay number lives here or in data/parts/*.tres (GDD §29.3, §31).

const FPS := 60.0
const STREET_W := 5760.0  # 3 screens
const GROUND_Y := 940.0

# --- Core -------------------------------------------------------------
var core_max_hp := 100.0
var core_radius := 24.0
var core_regen_per_s := 2.0
var core_regen_min_parts := 3
var hover_bare := 165.0          # core height above ground when floating
var leg_height_bonus := 80.0     # target extra height when standing on legs
var hover_adjust := 60.0         # W/S range
var hover_adjust_speed := 340.0

# --- Movement tiers: (top speed px/s, accel time s) GDD §9 --------------
var move_bare := Vector2(520, 0.08)
var move_arms := Vector2(420, 0.12)
var move_legs := Vector2(340, 0.18)
var move_full := Vector2(300, 0.20)
var decel_time := 0.06
var rip_move_mult := 0.6         # the 0.5 s pull is the punishable window

# --- Rip --------------------------------------------------------------
var rip_range := 280.0
var rip_startup := 0.15
var rip_flight := 0.35
var rip_target_slop := 70.0

# --- Combat -----------------------------------------------------------
var input_buffer_frames := 5
var block_hold_delay := 0.16
var stomp_startup := 0.11
var stomp_recovery := 0.26
var stomp_cooldown := 0.45
var shed_speed := 1500.0
var shed_damage := 30.0
var thrown_gravity := 2400.0
var strike_hit_pad := 10.0

# --- Enemies (GDD §14, §11 tell table) ---------------------------------
var enemy_gravity := 2600.0
var officer_hp := 20.0
var officer_range := Vector2(300, 500)
var officer_speed := 170.0
var officer_fire_interval := 1.6
var officer_windup := 0.4
var bullet_speed := 1500.0
var bullet_part_damage := 6.0
var bullet_core_damage := 7.0
var car_hp := 60.0
var car_interval := 5.0
var car_windup := 0.6
var car_charge_speed := 1150.0
var car_drive_speed := 620.0
var car_part_damage := 18.0
var car_core_damage := 14.0
var grenadier_hp := 30.0
var grenadier_range := Vector2(450, 700)
var grenadier_speed := 140.0
var grenadier_interval := 4.0
var grenadier_windup := 0.7
var grenade_flight := 0.95
var grenade_radius := 130.0
var grenade_core_damage := 20.0
var grenade_part_damage := 12.0

# --- Run / pacing (GDD §19): [start s, active cap, cadence s] -----------
var run_length := 90.0
var pacing := [[0.0, 0, 0.0], [15.0, 4, 4.0], [45.0, 7, 3.0], [75.0, 10, 2.0]]
var grenadier_start := 45.0
var spawn_min_dist := 400.0
var spawn_telegraph := 0.5
var supply_interval := 20.0
var supply_count := 2

# --- Score (GDD §5-6) -----------------------------------------------------
var score_kill := 100
var score_rip := 10
var score_lost := -50

# --- Feel: (hitstop frames, shake px) GDD §10 ------------------------------
var tier_light := Vector2(4, 3)
var tier_heavy := Vector2(7, 5)
var tier_climax := Vector2(10, 8)
var tier_limb_loss := Vector2(6, 5)

# --- Camera (GDD §15) --------------------------------------------------
var cam_smooth := 0.15
var cam_lookahead := 0.2
var cam_zoom_bare := 1.0
var cam_zoom_full := 0.85
var cam_punch := 0.03
var cam_punch_time := 0.1
var cam_ground_frac := 0.84      # ground line sits at this fraction of screen height

# --- Content -----------------------------------------------------------
var parts: Array[PartDef] = [
	preload("res://data/parts/streetlamp.tres"),
	preload("res://data/parts/car.tres"),
	preload("res://data/parts/dumpster.tres"),
	preload("res://data/parts/bus_shelter.tres"),
]
# GDD §16 street inventory
var street_inventory := {&"streetlamp": 8, &"car": 6, &"dumpster": 4, &"bus_shelter": 3}


func part(id: StringName) -> PartDef:
	for p in parts:
		if p.id == id:
			return p
	return null


func _ready() -> void:
	_bind(&"move_left", [KEY_A, KEY_LEFT])
	_bind(&"move_right", [KEY_D, KEY_RIGHT])
	_bind(&"hover_up", [KEY_W, KEY_UP])
	_bind(&"hover_down", [KEY_S, KEY_DOWN])
	_bind(&"stomp", [KEY_SPACE])
	_bind(&"shed", [KEY_Q])
	_bind(&"restart", [KEY_R])
	_bind(&"debug", [KEY_F1])
	_bind(&"timescale", [KEY_F2])
	_bind(&"quit", [KEY_ESCAPE])
	_bind_mouse(&"strike", MOUSE_BUTTON_LEFT)
	_bind_mouse(&"rip", MOUSE_BUTTON_RIGHT)


func _bind(action: StringName, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)


func _bind_mouse(action: StringName, button: MouseButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var e := InputEventMouseButton.new()
	e.button_index = button
	InputMap.action_add_event(action, e)
