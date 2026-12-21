extends Node

const PATH := "user://settings.cfg"

var players := 2
var rounds_to_win := 3

func _ready() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		players = cf.get_value("game", "players", players)
		rounds_to_win = cf.get_value("game", "rounds_to_win", rounds_to_win)

func save() -> void:
	var cf := ConfigFile.new()
	cf.set_value("game", "players", players)
	cf.set_value("game", "rounds_to_win", rounds_to_win)
	cf.save(PATH)
