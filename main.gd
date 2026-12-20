extends Node2D

const CORNERS := [Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(1, 1)]

@export var rounds_to_win := 3
@export var countdown := 2.4
@export var pause_between_rounds := 2.2

@onready var platform := $Plateforme

var blobs: Array = []
var scores: Array[int] = []
var round_over := false
var last_fallen: Node = null

func _ready() -> void:
	blobs = get_tree().get_nodes_in_group("blobs")
	scores.resize(blobs.size())
	scores.fill(0)
	for b in blobs:
		b.fell.connect(_on_blob_fell)
	start_round()

func start_round() -> void:
	round_over = false
	for i in blobs.size():
		var pos: Vector2 = platform.spawn_point(CORNERS[i])
		blobs[i].active = false
		blobs[i].reset_at(pos, (platform.global_position - pos).angle())
	print("3… 2… 1…")
	await get_tree().create_timer(countdown).timeout
	print("Go !")
	for b in blobs:
		b.active = true

func _on_blob_fell(blob: Node) -> void:
	if round_over:
		return
	last_fallen = blob
	# on attend que toutes les chutes en cours soient terminées
	if blobs.any(func(b): return b.falling and b.visible):
		return
	var standing := blobs.filter(func(b): return not b.falling)
	if standing.size() > 1:
		return

	round_over = true
	# un survivant → il gagne ; personne debout → le dernier tombé gagne
	var winner: Node = standing[0] if standing.size() == 1 else last_fallen
	var w := blobs.find(winner)
	scores[w] += 1
	print("Joueur %d prend la manche. Score : %s" % [w + 1, scores])
	if scores[w] >= rounds_to_win:
		print("Joueur %d gagne la partie !" % (w + 1))
		scores.fill(0)

	await get_tree().create_timer(pause_between_rounds).timeout
	start_round()
