extends Control

@export var button_radius := 190.0
@export var hit_margin := 1.25        # zone de détection un peu plus large que le dessin

var blobs: Array = []
var corners: Array = []
var touches := {}                      # numéro du doigt → numéro du joueur

func setup(p_blobs: Array, p_corners: Array) -> void:
	blobs = p_blobs
	corners = p_corners
	queue_redraw()

func corner_pos(i: int) -> Vector2:
	var size := get_viewport_rect().size
	var c: Vector2 = corners[i]
	return Vector2(0.0 if c.x < 0 else size.x, 0.0 if c.y < 0 else size.y)

func _input(event: InputEvent) -> void:
	if not event is InputEventScreenTouch:
		return
	if event.pressed:
		var i := _player_at(event.position)
		if i >= 0:
			touches[event.index] = i
			_refresh()
			get_viewport().set_input_as_handled()
	elif touches.has(event.index):
		touches.erase(event.index)
		_refresh()

func _player_at(pos: Vector2) -> int:
	for i in blobs.size():
		if pos.distance_to(corner_pos(i)) < button_radius * hit_margin:
			return i
	return -1

func _refresh() -> void:
	var held := touches.values()
	for i in blobs.size():
		blobs[i].touch_held = held.has(i)
	queue_redraw()

func _draw() -> void:
	for i in blobs.size():
		var c := corner_pos(i)
		var r := button_radius * (1.08 if blobs[i].touch_held else 1.0)   # grossit quand on appuie
		draw_circle(c, r, blobs[i].color)
		draw_circle(c, r * 0.78, Color(0.07, 0.06, 0.14, 0.22))           # anneau intérieur, comme le prototype
