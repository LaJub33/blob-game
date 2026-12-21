@tool
extends Node2D

const SHAPE_NAMES := ["Le Disque", "Le Carré", "L'Anneau", "La Croix", "Les Îles", "Le Losange"]

@export_enum("Disque", "Carré", "Anneau", "Croix", "Îles", "Losange") var shape := 0:
	set(value):
		shape = value
		_build()
@export var extent := 420.0:          # demi-taille de la plateforme, en pixels
	set(value):
		extent = value
		_build()
@export var depth := 36.0
@export var top_color := Color("e9e4ff")
@export var side_color := Color("8b80c9")

var polygons: Array[PackedVector2Array] = []
var shape_name: String:
	get: return SHAPE_NAMES[shape]

func _enter_tree() -> void:
	add_to_group("platform")
	_build()

func pick_random_shape() -> void:
	var k := shape
	while k == shape:
		k = randi() % SHAPE_NAMES.size()
	shape = k

# ---------- construction des formes ----------

func _build() -> void:
	var s := extent
	polygons.clear()
	match shape:
		0:  # Disque
			polygons.append(_circle(Vector2.ZERO, s))
		1:  # Carré aux coins arrondis
			polygons.append(_rrect(0.86 * s, 0.86 * s, 0.22 * s))
		2:  # Anneau = deux demi-anneaux qui se chevauchent un peu
			polygons.append(_band(0.34 * s, s, -0.03, PI + 0.03))
			polygons.append(_band(0.34 * s, s, PI - 0.03, TAU + 0.03))
		3:  # Croix = deux rectangles arrondis superposés
			polygons.append(_rrect(s, 0.4 * s, 0.12 * s))
			polygons.append(_rrect(0.4 * s, s, 0.12 * s))
		4:  # Îles = deux disques + un pont
			polygons.append(_circle(Vector2(0.58 * s, 0), 0.46 * s))
			polygons.append(_circle(Vector2(-0.58 * s, 0), 0.46 * s))
			polygons.append(PackedVector2Array([
				Vector2(-0.6 * s, -0.15 * s), Vector2(0.6 * s, -0.15 * s),
				Vector2(0.6 * s, 0.15 * s), Vector2(-0.6 * s, 0.15 * s)]))
		5:  # Losange
			polygons.append(PackedVector2Array([
				Vector2(0, -s), Vector2(s, 0), Vector2(0, s), Vector2(-s, 0)]))
	queue_redraw()

func _circle(center: Vector2, r: float, n := 64) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		pts.append(center + Vector2.from_angle(TAU * i / n) * r)
	return pts

func _rrect(hx: float, hy: float, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var centers := [Vector2(hx - r, hy - r), Vector2(-hx + r, hy - r),
					Vector2(-hx + r, -hy + r), Vector2(hx - r, -hy + r)]
	for i in 4:
		for k in 9:
			pts.append(centers[i] + Vector2.from_angle(PI / 2 * (i + k / 8.0)) * r)
	return pts

func _band(r_in: float, r_out: float, a0: float, a1: float, n := 32) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		pts.append(Vector2.from_angle(lerpf(a0, a1, float(i) / n)) * r_out)
	for i in n + 1:
		pts.append(Vector2.from_angle(lerpf(a1, a0, float(i) / n)) * r_in)
	return pts

# ---------- dessin ----------

func _draw() -> void:
	var offset := Vector2(0, depth)
	for poly in polygons:          # d'abord toutes les tranches…
		var side := PackedVector2Array()
		for p in poly:
			side.append(p + offset)
		draw_colored_polygon(side, side_color)
	for poly in polygons:          # …puis tous les dessus
		draw_colored_polygon(poly, top_color)

# ---------- logique ----------

func contains(global_point: Vector2) -> bool:
	var p := to_local(global_point)
	for poly in polygons:
		if Geometry2D.is_point_in_polygon(p, poly):
			return true
	return false

## Point de départ sur la diagonale `corner` (ex. Vector2(-1, 1) = bas-gauche).
## Même logique que le prototype : on part de 70 % et on rentre jusqu'à trouver
## un point sur la plateforme avec un peu de marge vers l'extérieur.
func spawn_point(corner: Vector2) -> Vector2:
	var dir := corner.normalized()
	var d := 0.7 * extent
	while d > 0.0:
		var p := dir * d
		if contains(to_global(p)) and contains(to_global(p * 1.15)):
			return to_global(p)
		d -= 4.0
	return global_position
