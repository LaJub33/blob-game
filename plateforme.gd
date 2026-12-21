@tool
extends Node2D

const NAMES := ["L'Îlot", "L'Atoll", "Le Gruyère", "L'Éponge"]   # selon le nombre de trous

@export var extent_x := 700.0:
	set(v):
		extent_x = v
		_build()
@export var extent_y := 420.0:
	set(v):
		extent_y = v
		_build()
@export var rng_seed := 1:
	set(v):
		rng_seed = v
		_build()
@export_range(0, 3) var max_holes := 3
@export var wobble := 0.12            # amplitude des bosses du contour
@export var depth := 10.0
@export var top_color := Color("e9e4ff")
@export var side_color := Color("8b80c9")

var polygons: Array[PackedVector2Array] = []
var holes: Array[PackedVector2Array] = []
var hole_info: Array[Vector3] = []    # x, y = centre ; z = rayon d'encombrement
var shape_name := ""

func _enter_tree() -> void:
	add_to_group("platform")
	_build()

func pick_random_shape() -> void:
	rng_seed = randi()                 # le setter reconstruit la plateforme

# ---------- génération ----------

func _build() -> void:
	if extent_x <= 0.0 or extent_y <= 0.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed

	var outer := _blob(Vector2.ZERO, Vector2(extent_x, extent_y), wobble, rng)

	holes.clear()
	hole_info.clear()
	var wanted := rng.randi_range(0, max_holes)
	var tries := 0
	while holes.size() < wanted and tries < 60:
		tries += 1
		var c := Vector2(rng.randf_range(-0.6, 0.6) * extent_x, rng.randf_range(-0.45, 0.45) * extent_y)
		var r := rng.randf_range(0.12, 0.2) * extent_y
		var stretch := rng.randf_range(1.0, 1.6)
		if _too_close(c, r * stretch):
			continue
		holes.append(_blob(c, Vector2(r * stretch, r), 0.2, rng))
		hole_info.append(Vector3(c.x, c.y, r * stretch))

	shape_name = NAMES[holes.size()]
	polygons = _cut(outer)
	queue_redraw()

func _too_close(c: Vector2, r: float) -> bool:
	for h in hole_info:
		if c.distance_to(Vector2(h.x, h.y)) < r + h.z + 0.25 * extent_y:
			return true
	return false

## Forme molle : une ellipse dont le rayon ondule.
func _blob(center: Vector2, radii: Vector2, amp: float, rng: RandomNumberGenerator, n := 72) -> PackedVector2Array:
	var amps: Array[float] = []
	var phases: Array[float] = []
	for k in range(2, 6):
		amps.append(rng.randf_range(0.3, 1.0) * amp / (k - 1))
		phases.append(rng.randf() * TAU)
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		var r := 1.0
		for j in amps.size():
			r += amps[j] * sin((j + 2) * a + phases[j])
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y) * r)
	return pts

## Découpe en bandes verticales passant par le centre de chaque trou :
## chaque trou devient une encoche, il ne reste que des polygones simples.
func _cut(outer: PackedVector2Array) -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	if holes.is_empty():
		result.append(outer)
		return result
	var big := (extent_x + extent_y) * 4.0
	var cuts: Array[float] = [-big]
	for h in hole_info:
		cuts.append(h.x)
	cuts.append(big)
	cuts.sort()
	for i in cuts.size() - 1:
		var x0 := cuts[i] - 1.0          # 1 px de chevauchement entre bandes
		var x1 := cuts[i + 1] + 1.0
		var strip := PackedVector2Array([
			Vector2(x0, -big), Vector2(x1, -big), Vector2(x1, big), Vector2(x0, big)])
		var pieces := Geometry2D.intersect_polygons(outer, strip)
		for hole in holes:
			var next: Array[PackedVector2Array] = []
			for p in pieces:
				next.append_array(Geometry2D.clip_polygons(p, hole))
			pieces = next
		result.append_array(pieces)
	return result

# ---------- dessin ----------

func _draw() -> void:
	var offset := Vector2(0, depth)
	for poly in polygons:
		var side := PackedVector2Array()
		for p in poly:
			side.append(p + offset)
		draw_colored_polygon(side, side_color)
	for poly in polygons:
		draw_colored_polygon(poly, top_color)

# ---------- logique ----------

func contains(global_point: Vector2) -> bool:
	var p := to_local(global_point)
	for poly in polygons:
		if Geometry2D.is_point_in_polygon(p, poly):
			return true
	return false

## Point de départ vers le coin `corner`, en rentrant jusqu'à trouver
## un endroit solide, avec de la marge des deux côtés (bord et trous).
func spawn_point(corner: Vector2) -> Vector2:
	var target := Vector2(corner.x * extent_x, corner.y * extent_y) * 0.7071
	var t := 0.8
	while t > 0.05:
		var p := target * t
		if contains(to_global(p * 0.85)) and contains(to_global(p)) and contains(to_global(p * 1.15)):
			return to_global(p)
		t -= 0.02
	return global_position
