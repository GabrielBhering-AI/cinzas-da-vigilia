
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
	process_mode=Node.PROCESS_MODE_ALWAYS
	music_player.bus = &"Music"
	get_tree().scene_changed.connect(_sync_room)
	load_volume_settings()
	SceneManager.load_scene_started.connect(clear_world_sounds)


# ==================================
# REPRODUZIR MUSICA
# ==================================

const SCORE = [
	preload("res://audio/music/soundtrack/01_tela_titulo.wav"),
	preload("res://audio/music/soundtrack/02_terras_abandonadas.wav"),
	preload("res://audio/music/soundtrack/03_dominio_eclipse.wav"),
	preload("res://audio/music/soundtrack/05_santuarios.wav"),
	preload("res://audio/music/soundtrack/06A_despertar_da_chama.wav"),
	preload("res://audio/music/soundtrack/06B_ultimo_juramento.wav"),
	preload("res://audio/music/lich/ashes_of_a_king.wav")
]
const TRIM = [-4.,-7.,-7.,-10.,-4.,-2.,-4.]
const OVERLAP = [1.45,3.,3.,2.2,2.,0.,3.]
var cue := -1
var region := 1
var resume := {}
var fade_in: Tween
var tail: AudioStreamPlayer
var fade_out: Tween
var cinematic := false
var boss_owner: Node
var sanctum := false
var dwell := 0.0

func _clean_tail():
	if fade_out: fade_out.kill()
	if is_instance_valid(tail):
		tail.stop()
		tail.queue_free()
		tail = null

func _release(seconds:float):
	if fade_in: fade_in.kill()
	_clean_tail()
	if not music_player.playing:return
	var at := music_player.get_playback_position()
	if cue in [1,2]: resume[cue]=at
	if seconds>0:
		tail=AudioStreamPlayer.new()
		tail.bus=&"Music"
		tail.stream=music_player.stream
		tail.volume_db=music_player.volume_db
		add_child(tail)
		tail.play(at)
		fade_out=create_tween()
		fade_out.tween_property(tail,"volume_linear",0.,seconds).set_trans(Tween.TRANS_SINE)
		fade_out.tween_callback(tail.stop)
	music_player.stop()

# Compensação limitada à curva do slider. A dinâmica da gravação permanece intacta.
func score_level(id:int) -> float:
	var bus_db:=AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Music"))
	return db_to_linear(TRIM[id]+clampf(-bus_db*.65,0.,18.))

func score(id:int,seconds:=2.0,at:=-1.0):
	if id==cue and music_player.playing and at<0:return
	_release(seconds)
	cue=id
	music_player.stream=SCORE[id]
	music_player.volume_db=-75
	var offset:float=at if at>=0 else resume.get(id,0.)
	if offset>=music_player.stream.get_length()-float(OVERLAP[id]):offset=0.
	music_player.play(offset)
	fade_in=create_tween()
	fade_in.tween_property(music_player,"volume_linear",score_level(id),seconds).set_trans(Tween.TRANS_SINE)

func title():
	cinematic=false
	boss_owner=null
	sanctum=false
	score(0)
	resume.clear()

func _sync_room():
	var scene=get_tree().current_scene
	if scene!=null:room(scene.scene_file_path)

func room(path:String):
	if not path.begins_with("res://levels/0"):return
	if cinematic and Memories.ending_active:return
	if cue==-1 and music_player.playing and "09_malgar" in path:return
	cinematic=false
	if is_instance_valid(boss_owner) and boss_owner.is_inside_tree() and path.ends_with("/17_trono.tscn"):return
	boss_owner=null
	region=2 if "02_dominio_do_eclipse" in path else 1
	dwell=0
	sanctum=path.get_file().begins_with("save_")
	score(3 if sanctum else region,2.4)

func claim_battle(owner_node:Node):
	boss_owner=owner_node
	_clean_tail()
	if fade_in:fade_in.kill()
	if cue in [1,2]:resume[cue]=music_player.get_playback_position()
	cue=-1

func narrative():
	cinematic=true
	if not is_instance_valid(boss_owner) or boss_owner.get("current_track")!=5:
		score(6,1.6,0.)

func awaken():
	if cue==4:return
	if is_instance_valid(boss_owner) and boss_owner.has_method("fade_elegy"):
		boss_owner.fade_elegy()
	score(4,2.4)

func _process(delta:float):
	if cue<0:return
	if cue!=5:
		var limit:float=17.7 if cue==4 else SCORE[cue].get_length()-OVERLAP[cue]
		if not music_player.playing or music_player.get_playback_position()>=limit:
			score(cue,OVERLAP[cue],11.8 if cue==4 else 0.)
	if cinematic or cue==0 or SceneManager.is_transitioning or SaveManager.is_loading or get_tree().paused:return
	var p=get_tree().get_first_node_in_group("Player")
	if not is_instance_valid(p) or p.hp<=0:return
	var scene=get_tree().current_scene
	if scene==null or scene.scene_file_path.get_file().begins_with("save_"):return
	var near:=false
	for altar in get_tree().get_nodes_in_group("score_altar"):
		if altar.global_position.distance_to(p.global_position)<(115 if sanctum else 78):near=true
	if near==sanctum:
		dwell=0
		return
	dwell+=delta
	if dwell>0.35:
		sanctum=near
		dwell=0
		score(3 if near else region,2.2)

func play_music(stream: AudioStream) -> void:
	if stream==null or cinematic or is_instance_valid(boss_owner):return
	if stream==music_menu:title();return
	if stream in SCORE:
		boss_owner=null
		score(SCORE.find(stream))
		return
	if music_player.playing and music_player.stream==stream:return
	_release(0.0)
	cue=-1
	music_player.volume_db=0.
	music_player.stream=stream
	music_player.play()

func stop_music():
	_release(0.)
	cue=-1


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

	if bus_name==&"Music" and cue>=0 and value>0:
		if fade_in:fade_in.kill()
		fade_in=create_tween()
		fade_in.tween_property(music_player,"volume_linear",score_level(cue),.09)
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
