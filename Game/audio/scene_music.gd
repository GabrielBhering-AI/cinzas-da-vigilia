
extends Node

@export var music: AudioStream


func _ready() -> void:
	if music != null:
		AudioManager.play_music(music)
