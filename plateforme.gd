@tool
extends Node2D

@export var radius := 420.0:
	set(value):
		radius = value
		_build()
@export var segments := 64
@export var depth := 36.0
@export var top_color := Color("e9e4ff")
@export var side_color := Color("8b80c9")

var polygon := PackedVector2Array()

func _enter_tree() -> void:
	add_to_group("platform")
	_build()

func _build() -> void:
	polygon.clear()
	for i in segments:
		polygon.append(Vector2.from_angle(TAU * i / segments) * radius)
	queue_redraw()

func _draw() -> void:
	var side := PackedVector2Array()
	for p in polygon:
		side.append(p + Vector2(0, depth))
	draw_colored_polygon(side, side_color)    # la tranche, dessinée décalée vers le bas
	draw_colored_polygon(polygon, top_color)  # le dessus

func contains(global_point: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(to_local(global_point), polygon)
## Renvoie un point de départ sur la diagonale `corner`
## (ex. Vector2(-1, 1) = bas-gauche), en coordonnées globales.
func spawn_point(corner: Vector2, ratio := 0.65) -> Vector2:
	var dir := corner.normalized()
	var far := 0.0
	for p in polygon:
		far = maxf(far, p.length())
	# on part de l'extérieur et on rentre jusqu'à toucher la plateforme
	var d := far
	while d > 0.0 and not Geometry2D.is_point_in_polygon(dir * d, polygon):
		d -= 4.0
	return to_global(dir * d * ratio)
