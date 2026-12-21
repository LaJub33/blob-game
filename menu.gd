extends Control

@onready var player_buttons: Array[Button] = [
	$Center/VBox/Joueurs/J2, $Center/VBox/Joueurs/J3, $Center/VBox/Joueurs/J4]
@onready var rounds_slider: HSlider = $Center/VBox/HBoxContainer/Manches
@onready var rounds_label: Label = $Center/VBox/HBoxContainer/NbManches
@onready var play_button: BaseButton = $Center/VBox/Jouer

func _ready() -> void:
	# boutons 2 / 3 / 4 : un seul enfoncé à la fois
	var group := ButtonGroup.new()
	for i in player_buttons.size():
		var b := player_buttons[i]
		var n := i + 2
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = (n == Config.players)
		b.pressed.connect(func(): _set_players(n))

	rounds_slider.value = Config.rounds_to_win
	rounds_slider.value_changed.connect(_on_rounds_changed)
	_on_rounds_changed(rounds_slider.value)

	play_button.pressed.connect(_on_play)

func _set_players(n: int) -> void:
	Config.players = n
	Config.save()

func _on_rounds_changed(v: float) -> void:
	Config.rounds_to_win = int(v)
	rounds_label.text = str(int(v))
	Config.save()

func _on_play() -> void:
	get_tree().change_scene_to_file("res://main.tscn")
