extends RigidBody2D

@export var color: Color = Color("ff6b5e")
@export var action: StringName = &"forward-p1"
@export var radius := 40.0

@export_group("Rotation")
@export var turn_speed := 1.0           # tours par seconde
@export var turn_while_moving := false   # continue de tourner pendant l'appui ?

@export_group("Avance")
@export var thrust_min := 1000.0         # poussée au moment de l'appui10
@export var thrust_max := 3000.0        # poussée une fois la montée terminée
@export var ramp_time := 0.6            # secondes pour passer de min à max
@export var max_speed := 700.0          # vitesse plafond (px/s)

var aim := 0.0
var hold := 0.0                         # durée d'appui en cours

func _ready() -> void:
	gravity_scale = 0.0
	linear_damp = 2.7
	lock_rotation = true

func _physics_process(delta: float) -> void:
	var pressed := Input.is_action_pressed(action)
	hold = hold + delta if pressed else 0.0

	if not pressed or turn_while_moving:
		aim += turn_speed * TAU * delta

	if pressed:
		var t := clampf(hold / ramp_time, 0.0, 1.0)
		var thrust := lerpf(thrust_min, thrust_max, t * t)   # t² : démarrage doux, puis ça accélère
		apply_central_force(Vector2.from_angle(aim) * thrust)

	queue_redraw()

func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	state.linear_velocity = state.linear_velocity.limit_length(max_speed)

func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, color)
	var dir := Vector2.from_angle(aim)
	var side := dir.orthogonal() * radius * 0.38
	draw_colored_polygon(PackedVector2Array([
		dir * radius * 1.85,
		dir * radius * 1.3 + side,
		dir * radius * 1.3 - side,
	]), color)
