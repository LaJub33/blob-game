extends RigidBody2D

signal fell(blob: Node)

@export var color: Color = Color("ff6b5e")
@export var player_name := "Corail"
@export var action: StringName = &"forward-p1"
@export var radius := 40.0

@export_group("Rotation")
@export var turn_speed := 1.0
@export var turn_while_moving := false

@export_group("Avance")
@export var thrust_min := 800.0
@export var thrust_max := 3000.0
@export var ramp_time := 0.6
@export var max_speed := 700.0

const FALL_TIME := 0.7

var aim := 0.0
var hold := 0.0
var active := false          # false pendant le compte à rebours
var falling := false
var fall_t := 0.0
var platform: Node

var _layer := 1
var _mask := 1
var _reset_to: Variant = null

var touch_held := false

func _enter_tree() -> void:
	add_to_group("blobs")

func _ready() -> void:
	gravity_scale = 0.0
	linear_damp = 3.2
	lock_rotation = true
	_layer = collision_layer
	_mask = collision_mask
	platform = get_tree().get_first_node_in_group("platform")

func reset_at(pos: Vector2, facing: float) -> void:
	_reset_to = pos
	aim = facing
	hold = 0.0
	falling = false
	fall_t = 0.0
	collision_layer = _layer
	collision_mask = _mask
	linear_damp = 3.2
	z_index = 0
	sleeping = false
	show()
	set_physics_process(true)
	queue_redraw()

func _physics_process(delta: float) -> void:
	if falling:
		fall_t += delta
		if fall_t >= FALL_TIME:
			hide()
			set_physics_process(false)
			fell.emit(self)
		queue_redraw()
		return

	if not active:
		aim += turn_speed * TAU * delta
		queue_redraw()
		return

	if platform and not platform.contains(global_position):
		_start_fall()
		return

	var pressed := Input.is_action_pressed(action) or touch_held
	hold = hold + delta if pressed else 0.0
	if not pressed or turn_while_moving:
		aim += turn_speed * TAU * delta
	if pressed:
		var t := clampf(hold / ramp_time, 0.0, 1.0)
		apply_central_force(Vector2.from_angle(aim) * lerpf(thrust_min, thrust_max, t * t))
	queue_redraw()

func _start_fall() -> void:
	falling = true
	collision_layer = 0
	collision_mask = 0
	linear_damp = 1.0
	z_index = -1

func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if _reset_to != null:
		state.transform = Transform2D(0.0, _reset_to)
		state.linear_velocity = Vector2.ZERO
		state.angular_velocity = 0.0
		_reset_to = null
		return
	state.linear_velocity = state.linear_velocity.limit_length(max_speed)

func _draw() -> void:
	var s := 1.0 - fall_t / FALL_TIME
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
	draw_circle(Vector2.ZERO, radius, Color(color, s))
	if falling:
		return
	var dir := Vector2.from_angle(aim)
	var side := dir.orthogonal() * radius * 0.38
	draw_colored_polygon(PackedVector2Array([
		dir * radius * 1.85,
		dir * radius * 1.3 + side,
		dir * radius * 1.3 - side,
	]), color)
