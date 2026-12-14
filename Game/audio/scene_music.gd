
extends Node

@export var music: AudioStream


func _ready() -> void:
	var path := get_parent().scene_file_path
	if path.begins_with("res://levels/0"):
		AudioManager.room(path)
	elif music!=null and not path.begins_with("res://tile_screen/"):
		AudioManager.play_music(music)
