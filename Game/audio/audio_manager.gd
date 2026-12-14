
extends Node

# ==================================
# MUSICAS
# ==================================

@export_group("Musicas")

@export var music_menu: AudioStream
@export var music_exploration: AudioStream


# ==================================
# MOVIMENTACAO
# ==================================

@export_group("Movimentacao")

@export var jump: AudioStream
@export var land: AudioStream
@export var footsteps: AudioStream
@export var dash: AudioStream


# ==================================
# COMBATE
# ==================================

@export_group("Combate")

@export var attack_1: AudioStream
@export var attack_2: AudioStream
@export var player_hurt: AudioStream


# ==================================
# INTERACOES
# ==================================

@export_group("Interacoes")

@export var pickup: AudioStream
@export var heal: AudioStream
@export var save_point: AudioStream


# ==================================
# INTERFACE
# ==================================

@export_group("Interface")

@export var ui_hover: AudioStream
@export var ui_confirm: AudioStream


# ==================================
# REFERENCIAS
# ==================================

@onready var music_player: AudioStreamPlayer = $MusicPlayer

const SETTINGS_PATH: String = "user://audio_settings.cfg"

const BUS_NAMES: Array[StringName] = [
	&"Master",
	&"Music",
	&"SFX",
	&"UI",
	&"Ambience"
]


func _ready() -> void:
	music_player.bus = &"Music"
	load_volume_settings()
	SceneManager.load_scene_started.connect(clear_world_sounds)


# ==================================
# REPRODUZIR MUSICA
# ==================================

func play_music(stream: AudioStream) -> void:
	if stream == null:
		return

	if music_player.playing and music_player.stream == stream:
		return

	music_player.stop()
	music_player.volume_db = 0.0
	music_player.stream = stream
	music_player.play()


func stop_music() -> void:
	music_player.stop()


# ==================================
# REPRODUZIR EFEITOS SONOROS
# ==================================

func play_world(
	stream: AudioStream,
	world_position: Vector2,
	sound_volume_db: float = 0.0,
	random_pitch: bool = true
) -> void:

	if stream == null:
		return

	var sound: AudioStreamPlayer2D = AudioStreamPlayer2D.new()

	sound.stream = stream
	sound.bus = &"SFX"
	sound.volume_db = sound_volume_db
	sound.max_distance = 1000.0

	if random_pitch:
		sound.pitch_scale = randf_range(0.95, 1.05)

	add_child(sound)
	sound.global_position = world_position

	sound.finished.connect(sound.queue_free)
	sound.play()


# ==================================
# REPRODUZIR SOM DE INTERFACE
# ==================================

var last_hover_ms := -100
func play_ui(stream: AudioStream) -> void:
	if stream == ui_hover:
		var now := Time.get_ticks_msec()
		if now-last_hover_ms<70:return
		last_hover_ms=now
	if stream == null:
		return

	var sound: AudioStreamPlayer = AudioStreamPlayer.new()

	sound.stream = stream
	sound.bus = &"UI"
	if stream==ui_hover:sound.volume_db=-5.0

	add_child(sound)

	sound.finished.connect(sound.queue_free)
	sound.play()


# ==================================
# CONTROLE DE VOLUME
# ==================================

func set_bus_volume(bus_name: StringName, value: float) -> void:
	var bus_index: int = AudioServer.get_bus_index(bus_name)

	if bus_index == -1:
		push_warning("Bus nao encontrado: " + str(bus_name))
		return

	value = clampf(value, 0.0, 1.0)

	AudioServer.set_bus_mute(bus_index, value <= 0.0)

	if value > 0.0:
		AudioServer.set_bus_volume_db(
			bus_index,
			linear_to_db(value)
		)

	save_volume_settings()


func get_bus_volume(bus_name: StringName) -> float:
	var bus_index: int = AudioServer.get_bus_index(bus_name)

	if bus_index == -1:
		return 1.0

	if AudioServer.is_bus_mute(bus_index):
		return 0.0

	return db_to_linear(
		AudioServer.get_bus_volume_db(bus_index)
	)


# ==================================
# SALVAR CONFIGURACOES
# ==================================

func save_volume_settings() -> void:
	if SaveManager.laboratory: return
	var config: ConfigFile = ConfigFile.new()

	for bus_name in BUS_NAMES:
		config.set_value(
			"volume",
			str(bus_name),
			get_bus_volume(bus_name)
		)

	var error: Error = config.save(SETTINGS_PATH)

	if error != OK:
		push_warning("Erro ao salvar configuracoes de audio.")


func load_volume_settings() -> void:
	var config: ConfigFile = ConfigFile.new()

	if config.load(SETTINGS_PATH) != OK:
		return

	for bus_name in BUS_NAMES:
		if not config.has_section_key("volume", str(bus_name)):
			continue

		var bus_index: int = AudioServer.get_bus_index(bus_name)

		if bus_index == -1:
			continue

		var value: float = clampf(
			float(config.get_value("volume", str(bus_name))),
			0.0,
			1.0
		)

		AudioServer.set_bus_mute(bus_index, value <= 0.0)

		if value > 0.0:
			AudioServer.set_bus_volume_db(
				bus_index,
				linear_to_db(value)
			)

func clear_world_sounds() -> void:
	for voice in get_children():
		if voice is AudioStreamPlayer2D and voice.bus==&"SFX":
			voice.stop()
			voice.queue_free()
