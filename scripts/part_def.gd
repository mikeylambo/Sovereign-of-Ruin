class_name PartDef
extends Resource
## One content unit (GDD §13): object sprite + preferred socket + HP + one verb-changing property.

enum Socket { ARM, LEG }

@export var id: StringName
@export var display_name := ""
@export var visual_kind: StringName  ## Which PartVisual drawing to use (art swap point).
@export var prefers: Socket = Socket.ARM
@export var max_hp := 30.0
@export var length := 200.0  ## Grip -> tip, px.
@export var thickness := 30.0
@export var window_count := 4  ## Lit windows = HP display.
@export_group("Strike (frames @60)")
@export var damage := 10.0
@export var knockback := 400.0
@export var strike_startup := 6
@export var strike_active := 4
@export var strike_recovery := 10
@export var impact_tier := 0  ## 0 light, 1 heavy
@export var can_block := false
@export var block_reduction := 0.8
@export_group("As leg")
@export var stomp_radius := 110.0
@export var stomp_damage := 20.0
@export_group("World pose")
@export var world_upright := false  ## Stands on its grip end (lamp, shelter).
@export var ground_pad := 0.0  ## Extra clearance under the body (wheels).
