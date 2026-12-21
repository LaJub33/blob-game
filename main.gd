extends Node2D

const CORNERS := [Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(1, 1)]
const CORNER_PRESETS := [
	Control.PRESET_BOTTOM_LEFT, Control.PRESET_TOP_RIGHT,
	Control.PRESET_TOP_LEFT, Control.PRESET_BOTTOM_RIGHT,
]

@export var rounds_to_win := 3
@export var countdown := 2.4
@export var pause_between_rounds := 2.2
@export var pause_after_match := 3.5

@onready var platform := $Plateforme
@onready var hud: CanvasLayer = $HUD
@onready var message: Label = $HUD/Message
@onready var touch_controls := $HUD/TouchControls

var blobs: Array = []
var scores: Array[int] = []
var score_labels: Array[Label] = []
var round_over := false
var last_fallen: Node = null

func _layout() -> void:
	var size := get_viewport_rect().size
	platform.position = size / 2.0
	touch_controls.queue_redraw()
	$Murs/Droite.position.x = size.x
	$Murs/Bas.position.y = size.y
	platform.extent_x = size.x * 0.40
	platform.extent_y = size.y * 0.40

func _ready() -> void:
	get_viewport().size_changed.connect(_layout)
	_layout()
	rounds_to_win = Config.rounds_to_win
	var all := get_tree().get_nodes_in_group("blobs")
	blobs = all.slice(0, Config.players)
	for b in all.slice(Config.players):
		b.queue_free()	
	scores.resize(blobs.size())
	scores.fill(0)
	for b in blobs:
		b.fell.connect(_on_blob_fell)
	touch_controls.setup(blobs, CORNERS)
	_build_score_labels()
	start_round()

# ---------- manches ----------

func start_round() -> void:
	platform.pick_random_shape()
	round_over = false
	last_fallen = null
	for i in blobs.size():
		var pos: Vector2 = platform.spawn_point(CORNERS[i])
		blobs[i].active = false
		blobs[i].reset_at(pos, (platform.global_position - pos).angle())
	_update_scores()

	for n in [3, 2, 1]:
		_show("%d\n%s" % [n, platform.shape_name])
		await get_tree().create_timer(countdown / 3.0).timeout
	_show("Go !")
	for b in blobs:
		b.active = true
	await get_tree().create_timer(0.6).timeout
	if message.text == "Go !":
		_show("")

func _on_blob_fell(blob: Node) -> void:
	if round_over:
		return
	last_fallen = blob
	if blobs.any(func(b): return b.falling and b.visible):
		return
	var standing := blobs.filter(func(b): return not b.falling)
	if standing.size() > 1:
		return

	round_over = true
	var winner: Node = standing[0] if standing.size() == 1 else last_fallen
	var w := blobs.find(winner)
	scores[w] += 1
	_update_scores()

	if scores[w] >= rounds_to_win:
		_show("%s gagne !" % winner.player_name, winner.color)
		await get_tree().create_timer(pause_after_match).timeout
		scores.fill(0)
	else:
		_show("%s prend la manche" % winner.player_name, winner.color)
		await get_tree().create_timer(pause_between_rounds).timeout
	start_round()

# ---------- affichage ----------

func _show(text: String, color := Color("ffd447")) -> void:
	message.text = text
	message.add_theme_color_override("font_color", color)

func _build_score_labels() -> void:
	for i in blobs.size():
		var l := Label.new()
		l.add_theme_font_size_override("font_size", 40)
		l.add_theme_color_override("font_color", Color("120f24"))
		hud.add_child(l)
		var c: Vector2 = CORNERS[i]
		# le texte grandit vers l'intérieur de l'écran, pas vers le bord
		l.grow_horizontal = Control.GROW_DIRECTION_BEGIN if c.x > 0 else Control.GROW_DIRECTION_END
		l.grow_vertical = Control.GROW_DIRECTION_BEGIN if c.y > 0 else Control.GROW_DIRECTION_END
		l.set_anchors_and_offsets_preset(CORNER_PRESETS[i], Control.PRESET_MODE_MINSIZE, 24)
		score_labels.append(l)

func _update_scores() -> void:
	for i in blobs.size():
		var s := scores[i]
		score_labels[i].text = "%s  %s%s" % [
			blobs[i].player_name, "●".repeat(s), "○".repeat(rounds_to_win - s)]
