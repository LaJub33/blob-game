extends RigidBody2D

signal fell(blob: Node)

@export var color: Color = Color("ff6b5e")
@export var player_name := "Corail"
@export var action: StringName = &"forward-p1"
@export var radius := 40.0
@export var hit_boost := 0.5        # énergie ajoutée à chaque choc (0 = aucune)

@export_group("Rotation")
@export var turn_speed := 1.2
@export var turn_while_moving := false

@export_group("Avance")
@export var thrust_min := 600.0
@export var thrust_max := 3000.0
@export var ramp_time := 0.6
@export var max_speed := 1500.0

@export_group("Gelée")
@export var jelly_strength := 0.35     # déformation maximale au choc
@export var jelly_stiffness := 300.0   # raideur : plus haut = oscille plus vite
@export var jelly_damping := 12.0      # amortissement : plus bas = tremble plus longtemps

var jelly := 0.0          # déformation actuelle
var jelly_vel := 0.0      # vitesse de déformation
var jelly_angle := 0.0    # axe de la déformation

const FALL_TIME := 0.7

var aim := 0.0
var hold := 0.0
var active := false          # false pendant le compte à rebours
var falling := false
var fall_t := 0.0
var platform: Node
var damping:= 4

var spin_dir := 1.0          # 1 = sens horaire, -1 = sens anti-horaire
var was_pressed := false     # état du bouton à la frame précédente

var _layer := 1
var _mask := 1
var _reset_to: Variant = null

var touch_held := false

func _enter_tree() -> void:
	add_to_group("blobs")

func _ready() -> void:
	gravity_scale = 0.0
	linear_damp = damping
	lock_rotation = true
	_layer = collision_layer
	_mask = collision_mask
	platform = get_tree().get_first_node_in_group("platform")
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)

func reset_at(pos: Vector2, facing: float) -> void:
	_reset_to = pos
	aim = facing
	hold = 0.0
	falling = false
	fall_t = 0.0
	collision_layer = _layer
	collision_mask = _mask
	linear_damp = damping
	z_index = 0
	sleeping = false
	spin_dir = 1.0
	was_pressed = false
	show()
	set_physics_process(true)
	queue_redraw()

func _physics_process(delta: float) -> void:
	jelly_vel += (-jelly_stiffness * jelly - jelly_damping * jelly_vel) * delta
	jelly += jelly_vel * delta
	if falling:
		fall_t += delta
		if fall_t >= FALL_TIME:
			hide()
			set_physics_process(false)
			fell.emit(self)
		queue_redraw()
		return

	if not active:
		aim += turn_speed * TAU * delta * spin_dir
		queue_redraw()
		return

	if platform and not platform.contains(global_position):
		_start_fall()
		return

	var pressed := Input.is_action_pressed(action) or touch_held
	if pressed and not was_pressed:   # le bouton vient d'être enfoncé
		spin_dir = -spin_dir
		jelly_angle = aim
		jelly = -0.15
		jelly_vel = 0.0
	was_pressed = pressed
	hold = hold + delta if pressed else 0.0
	if not pressed or turn_while_moving:
		aim += turn_speed * TAU * delta * spin_dir
	if pressed and linear_velocity.length() < max_speed:
		var t := clampf(hold / ramp_time, 0.0, 1.0)
		apply_central_force(Vector2.from_angle(aim) * lerpf(thrust_min, thrust_max, t * t))
	queue_redraw()

func _start_fall() -> void:
	falling = true
	collision_layer = 0
	collision_mask = 0
	linear_damp = 6.0
	z_index = -1

func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if _reset_to != null:
		state.transform = Transform2D(0.0, _reset_to)
		state.linear_velocity = Vector2.ZERO
		state.angular_velocity = 0.0
		_reset_to = null
		return

func _draw() -> void:
	var s := 1.0 - fall_t / FALL_TIME
	# corps : écrasé/étiré le long de l'axe du choc, en gardant à peu près son volume
	var stretch := Vector2(1.0 + jelly, 1.0 - jelly * 0.6) * s
	draw_set_transform(Vector2.ZERO, jelly_angle, stretch)
	draw_circle(Vector2.ZERO, radius, Color(color, s))
	# flèche : dessinée sans déformation
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
	if falling:
		return
	var dir := Vector2.from_angle(aim)
	var side := dir.orthogonal() * radius * 0.38
	draw_colored_polygon(PackedVector2Array([
		dir * radius * 1.85,
		dir * radius * 1.3 + side,
		dir * radius * 1.3 - side,
	]), color)
	
func _on_body_entered(body: Node) -> void:
	if falling or not body.is_in_group("blobs"):
		return
	var other := body as RigidBody2D
	var away := (global_position - other.global_position).normalized()
	var impact := (linear_velocity - other.linear_velocity).length()
	apply_central_impulse(away * impact * hit_boost * mass)
	jelly_angle = away.angle()
	jelly = -clampf(impact / max_speed, 0.3, 1.0) * jelly_strength
	jelly_vel = 0.0
