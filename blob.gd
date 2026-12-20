extends RigidBody2D

signal fell                              # émis quand le blob a fini de tomber

@export var color: Color = Color("ff6b5e")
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
var falling := false
var fall_t := 0.0
var platform: Node


func _enter_tree() -> void:
	add_to_group("blobs")
	
func _ready() -> void:
	gravity_scale = 0.0
	linear_damp = 3.2
	lock_rotation = true
	platform = get_tree().get_first_node_in_group("platform")

func _physics_process(delta: float) -> void:
	if falling:
		fall_t += delta
		if fall_t >= FALL_TIME:
			hide()
			set_physics_process(false)
			fell.emit()
		queue_redraw()
		return

	if platform and not platform.contains(global_position):
		_start_fall()
		return

	var pressed := Input.is_action_pressed(action)
	hold = hold + delta if pressed else 0.0
	if not pressed or turn_while_moving:
		aim += turn_speed * TAU * delta
	if pressed:
		var t := clampf(hold / ramp_time, 0.0, 1.0)
		apply_central_force(Vector2.from_angle(aim) * lerpf(thrust_min, thrust_max, t * t))
	queue_redraw()

func _start_fall() -> void:
	falling = true
	collision_layer = 0      # ne percute plus personne
	collision_mask = 0
	linear_damp = 1.0        # continue sur sa lancée en tombant
	z_index = -1             # passe sous la plateforme

func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	state.linear_velocity = state.linear_velocity.limit_length(max_speed)

func _draw() -> void:
	var s := 1.0 - fall_t / FALL_TIME     # rétrécit et s'efface pendant la chute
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
