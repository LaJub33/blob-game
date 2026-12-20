extends Node2D

# Coin de chaque joueur, comme dans le prototype :
# P1 bas-gauche, P2 haut-droite, P3 haut-gauche, P4 bas-droite
const CORNERS := [Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(1, 1)]

@onready var platform := $Plateforme

func _ready() -> void:
	spawn_blobs()

func spawn_blobs() -> void:
	var blobs := get_tree().get_nodes_in_group("blobs")
	for i in blobs.size():
		var blob = blobs[i]
		blob.global_position = platform.spawn_point(CORNERS[i])
		blob.aim = (platform.global_position - blob.global_position).angle()  # flèche vers le centre
