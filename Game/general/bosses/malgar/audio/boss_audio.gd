extends Node

const MalgarScript = preload("res://general/bosses/malgar/malgar.gd")

@export_category("Battle Music")
@export var music_enabled: bool = true
@export var loop_music: bool = true
@export var music_player_path: NodePath = ^"MusicPlayer"
@export var battle_music: AudioStream = preload("res://general/bosses/malgar/audio/10_malgar_tema_batalha_v2.wav")

@export_category("Phase Two Music")
@export var phase_two_music: AudioStream = preload("res://general/bosses/malgar/audio/12_malgar_fase2_transicao_e_tema_v2.wav")
@export_range(0.0, 65.0, 0.05) var phase_two_loop_start_seconds: float = 6.0
@export_range(0.0, 65.0, 0.05) var phase_two_loop_end_seconds: float = 0.0

@export_category("Sound Effects")
@export var effects_enabled: bool = true
@export_range(-40.0, 6.0, 0.5) var effects_volume_db: float = -3.0
@export var heavy_sounds: Array[AudioStream] = [
	preload("res://general/bosses/malgar/audio/01_espada_pesada.wav"),
	preload("res://general/bosses/malgar/audio/01_espada_pesada_v2.wav"),
	preload("res://general/bosses/malgar/audio/01_espada_pesada_v3.wav"),
	preload("res://general/bosses/malgar/audio/01_espada_pesada_v4.wav")
]
@export var quick_sounds: Array[AudioStream] = [
	preload("res://general/bosses/malgar/audio/02_espada_rapida.wav"),
	preload("res://general/bosses/malgar/audio/02_espada_rapida_v2.wav"),
	preload("res://general/bosses/malgar/audio/02_espada_rapida_v3.wav"),
	preload("res://general/bosses/malgar/audio/02_espada_rapida_v4.wav")
]
@export var impact_sounds: Array[AudioStream] = [
	preload("res://general/bosses/malgar/audio/03_impacto_espada.wav"),
	preload("res://general/bosses/malgar/audio/03_impacto_espada_v2.wav"),
	preload("res://general/bosses/malgar/audio/03_impacto_espada_v3.wav"),
	preload("res://general/bosses/malgar/audio/03_impacto_espada_v4.wav")
]
@export var hurt_sounds: Array[AudioStream] = [
	preload("res://general/bosses/malgar/audio/07_malgar_dano.wav"),
	preload("res://general/bosses/malgar/audio/07_malgar_dano_v2.wav"),
	preload("res://general/bosses/malgar/audio/07_malgar_dano_v3.wav"),
	preload("res://general/bosses/malgar/audio/07_malgar_dano_v4.wav")
]

@export_category("Special Sounds")
@export var fire_wave_sounds: Array[AudioStream] = [
	preload("res://general/bosses/malgar/audio/04_onda_de_fogo.wav")
]
@export var charge_sounds: Array[AudioStream] = [
	preload("res://general/bosses/malgar/audio/05_acumulo_energia_1100ms.wav")
]
@export var explosion_sounds: Array[AudioStream] = [
	preload("res://general/bosses/malgar/audio/06_explosao_chamas.wav")
]
@export var roar_sounds: Array[AudioStream] = [
	preload("res://general/bosses/malgar/audio/08_malgar_rugido.wav")
]
@export var death_sounds: Array[AudioStream] = [
	preload("res://general/bosses/malgar/audio/09_malgar_morte.wav")
]

@export_category("Phase Two Transition")
@export var phase_transition_sound: AudioStream = preload("res://general/bosses/malgar/audio/11_malgar_transicao_fase2.wav")
@export_range(-40.0, 6.0, 0.5) var phase_transition_volume_db: float = -3.0
@export var phase_transition_bus: StringName = &"SFX"
@export var play_roar_with_transition: bool = false

@export_category("Synchronization")
# A antecipacao dos cortes depende da duracao dos WAVs.
@export_range(0, 8, 1) var heavy_lead_frames: int = 4
@export_range(0, 8, 1) var quick_lead_frames: int = 1
@export var hurt_min_interval: float = 0.18

@onready var boss: MalgarScript = get_parent() as MalgarScript

var sprite: AnimatedSprite2D
var music_player: AudioStreamPlayer
var battle_stream: AudioStream
var phase_two_stream: AudioStream
var phase_transition_player: AudioStreamPlayer
var previous_music: AudioStream
var previous_music_playing: bool = false
var owns_music: bool = false

var fighting: bool = false
var death_played: bool = false
var phase_two_seen: bool = false
var previous_hp: float = -1.0
var hurt_cooldown_left: float = 0.0
var swing_played: bool = false
var wave_seen: bool = false
var sword_hit_seen: bool = false
var explosion_id: int = 0
var explosion_seen: bool = false
var last_variant: Dictionary = {}


func _ready() -> void:
	if boss == null:
		push_error("BossAudio precisa ser filho direto do Malgar.")
		set_process(false)
		return

	sprite = boss.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite == null:
		push_error("BossAudio: AnimatedSprite2D nao encontrado.")
		set_process(false)
		return

	sprite.frame_changed.connect(_on_frame_changed)
	sprite.animation_changed.connect(_on_animation_changed)

	# O AudioManager ja existe no projeto.
	music_player = AudioManager.get_node_or_null(music_player_path) as AudioStreamPlayer
	if not is_instance_valid(music_player):
		music_player = AudioManager.find_child("MusicPlayer", true, false) as AudioStreamPlayer

	phase_transition_player = AudioStreamPlayer.new()
	phase_transition_player.name = "PhaseTransitionPlayer"
	add_child(phase_transition_player)

	battle_stream = _prepare_music(battle_music)
	phase_two_stream = _prepare_phase_two_music()
	if music_enabled and not is_instance_valid(music_player):
		push_warning("BossAudio: MusicPlayer nao encontrado no AudioManager. Confira Music Player Path.")


func _prepare_music(source: AudioStream) -> AudioStream:
	if source == null:
		return null

	if loop_music and source is AudioStreamWAV:
		# Nao modifica o recurso original importado.
		var wav := source.duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = maxi(1, roundi(wav.get_length() * wav.mix_rate))
		return wav

	return source


func _prepare_phase_two_music() -> AudioStream:
	if phase_two_music == null:
		return null
	if phase_two_music is AudioStreamWAV:
		var wav := phase_two_music.duplicate() as AudioStreamWAV
		var total: int = maxi(1, roundi(wav.get_length() * wav.mix_rate))
		var first: int = clampi(roundi(phase_two_loop_start_seconds * wav.mix_rate), 0, total - 1)
		var last: int = total
		if phase_two_loop_end_seconds > phase_two_loop_start_seconds:
			last = clampi(roundi(phase_two_loop_end_seconds * wav.mix_rate), first + 1, total)
		wav.loop_begin = first
		wav.loop_end = last
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD if loop_music else AudioStreamWAV.LOOP_DISABLED
		return wav
	return phase_two_music


func _process(delta: float) -> void:
	if not is_instance_valid(boss):
		return

	hurt_cooldown_left = maxf(0.0, hurt_cooldown_left - delta)

	if SaveManager.is_loading or SceneManager.is_transitioning:
		_reset_fight()
		return

	# Morte antes de verificar active: o boss_base desativa o combate ao morrer.
	if boss.is_dead:
		if not death_played:
			death_played = true
			_stop_phase_transition()
			if fighting:
				_play_variant(&"death", death_sounds, boss.global_position)
			_end_music()
		fighting = false
		return

	if not boss.active or not is_instance_valid(boss.target):
		_reset_fight()
		return

	if boss.target.hp <= 0.0:
		_reset_fight()
		return

	if not fighting:
		fighting = true
		if previous_hp < 0.0:
			previous_hp = boss.max_hp
		_start_music()

	# Permite ligar ou desligar a musica durante os testes.
	if not music_enabled and owns_music:
		_end_music()
	elif music_enabled and not owns_music:
		_start_music()

	if not effects_enabled:
		_stop_phase_transition()

	_update_hurt()
	_update_phase()

	# Mantem musica e a faixa cinematica, sem disparar eventos de golpes cancelados.
	if boss.state == MalgarScript.State.PHASE_TRANSITION or boss.phase_transition_pending:
		wave_seen = false
		sword_hit_seen = false
		explosion_id = 0
		explosion_seen = false
		return

	_update_attack_events()
	_update_explosion()


func _start_music() -> void:
	if owns_music or not music_enabled or battle_stream == null:
		return
	if not is_instance_valid(music_player):
		return
	previous_music = music_player.stream
	previous_music_playing = music_player.playing
	owns_music = true
	var use_second: bool = phase_two_stream != null and (boss.phase_two_completed or boss.state == MalgarScript.State.PHASE_TRANSITION)
	if use_second:
		var resume_at: float = phase_two_loop_start_seconds if boss.phase_two_completed else boss.phase_transition_elapsed
		_play_phase_two_music(resume_at)
	elif music_player.stream == battle_stream and not music_player.playing:
		music_player.play()
	else:
		AudioManager.play_music(battle_stream)


func _play_phase_two_music(from_seconds: float = 0.0) -> bool:
	if not music_enabled or not owns_music or phase_two_stream == null or not is_instance_valid(music_player):
		return false
	if music_player.stream == phase_two_stream and music_player.playing:
		return true
	# A mesma faixa ja possui a transicao: nunca sobrepoe o WAV 11.
	_stop_phase_transition()
	music_player.stop()
	music_player.stream = phase_two_stream
	music_player.play(clampf(from_seconds, 0.0, maxf(0.0, phase_two_stream.get_length() - 0.05)))
	return true


func _end_music() -> void:
	if not owns_music:
		return
	owns_music = false

	# Se a nova sala ja mudou a musica, nao sobrescreve essa escolha.
	if is_instance_valid(music_player) and (music_player.stream == battle_stream or music_player.stream == phase_two_stream):
		if previous_music_playing and previous_music != null:
			AudioManager.play_music(previous_music)
		else:
			AudioManager.stop_music()

	previous_music = null
	previous_music_playing = false


func _on_animation_changed() -> void:
	swing_played = false


func _on_frame_changed() -> void:
	if not is_instance_valid(boss) or boss.is_dead or not boss.active:
		return
	if boss.phase_transition_pending:
		return
	if SaveManager.is_loading or SceneManager.is_transitioning:
		return
	if not is_instance_valid(boss.target) or boss.target.hp <= 0.0:
		return
	if sprite.animation != &"attack" or boss.state != MalgarScript.State.ATTACK:
		swing_played = false
		return

	var quick: bool = (
		boss.current_attack == MalgarScript.AttackType.DOUBLE_SLASH
		and boss.combo_step == 2
	)
	var lead: int = quick_lead_frames if quick else heavy_lead_frames
	var trigger_frame: int = maxi(0, boss.hit_start_frame - lead)

	if sprite.frame < trigger_frame:
		swing_played = false
		return
	if swing_played:
		return

	swing_played = true
	# A onda de fogo usa a mesma animacao de corte do Malgar.
	if quick:
		_play_variant(&"quick", quick_sounds, boss.global_position)
	else:
		_play_variant(&"heavy", heavy_sounds, boss.global_position)


func _update_attack_events() -> void:
	# O codigo da IA marca wave_spawned no frame em que cria a onda.
	if boss.wave_spawned and not wave_seen:
		wave_seen = true
		var wave_position: Vector2 = boss.global_position + Vector2(
			boss.facing * boss.wave_spawn_offset, 0.0
		)
		_play_variant(&"wave", fire_wave_sounds, wave_position)
	elif not boss.wave_spawned:
		wave_seen = false

	# sword_has_hit e marcado pela hitbox real, nao pela animacao.
	if boss.sword_has_hit and not sword_hit_seen:
		sword_hit_seen = true
		_play_variant(&"impact", impact_sounds, boss.target.global_position)
	elif not boss.sword_has_hit:
		sword_hit_seen = false


func _update_hurt() -> void:
	if previous_hp >= 0.0 and boss.hp < previous_hp and hurt_cooldown_left <= 0.0:
		hurt_cooldown_left = maxf(0.0, hurt_min_interval)
		_play_variant(&"hurt", hurt_sounds, boss.global_position)
	previous_hp = boss.hp


func _update_phase() -> void:
	var transforming: bool = boss.state == MalgarScript.State.PHASE_TRANSITION
	if transforming and not phase_two_seen:
		phase_two_seen = true
		var combined_started: bool = _play_phase_two_music(boss.phase_transition_elapsed)
		if not combined_started:
			var transition_started: bool = _play_phase_transition()
			if not transition_started or play_roar_with_transition:
				_play_variant(&"roar", roar_sounds, boss.global_position)
	elif not transforming and not boss.phase_two_completed:
		phase_two_seen = false
		_stop_phase_transition()
	# Ao terminar a cinematica, deixa a faixa tocar ate o fim.


func _play_phase_transition() -> bool:
	if not effects_enabled or phase_transition_sound == null:
		return false
	if not is_instance_valid(phase_transition_player):
		return false

	var stream: AudioStream = phase_transition_sound
	if stream is AudioStreamWAV:
		var wav := stream.duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
		stream = wav

	phase_transition_player.stop()
	phase_transition_player.stream = stream
	phase_transition_player.volume_db = phase_transition_volume_db
	if AudioServer.get_bus_index(phase_transition_bus) >= 0:
		phase_transition_player.bus = phase_transition_bus
	else:
		phase_transition_player.bus = &"Master"
	phase_transition_player.play()
	return true


func _stop_phase_transition() -> void:
	if is_instance_valid(phase_transition_player):
		phase_transition_player.stop()


func _update_explosion() -> void:
	var effect = boss.active_explosion
	if not is_instance_valid(effect):
		explosion_id = 0
		explosion_seen = false
		return

	var id: int = effect.get_instance_id()
	if explosion_id != id:
		explosion_id = id
		explosion_seen = false
		_play_variant(&"charge", charge_sounds, boss.global_position)

	if effect.exploded and not explosion_seen:
		explosion_seen = true
		_play_variant(&"explosion", explosion_sounds, boss.global_position)


func _play_variant(group: StringName, streams: Array[AudioStream], world_position: Vector2) -> void:
	if not effects_enabled:
		return

	var available: Array[AudioStream] = []
	for stream in streams:
		if stream != null:
			available.append(stream)

	if available.is_empty():
		return

	var previous: AudioStream = last_variant.get(group, null)
	if available.size() > 1 and previous != null:
		available.erase(previous)

	var chosen: AudioStream = available[randi_range(0, available.size() - 1)]
	last_variant[group] = chosen
	# Sem pitch aleatorio: os WAVs ja foram criados com variacoes.
	AudioManager.play_world(chosen, world_position, effects_volume_db, false)


func _reset_fight() -> void:
	_stop_phase_transition()
	_end_music()
	fighting = false
	death_played = false
	phase_two_seen = false
	previous_hp = boss.hp
	hurt_cooldown_left = 0.0
	swing_played = false
	wave_seen = false
	sword_hit_seen = false
	explosion_id = 0
	explosion_seen = false
	last_variant.clear()


func _exit_tree() -> void:
	_stop_phase_transition()
	_end_music()
