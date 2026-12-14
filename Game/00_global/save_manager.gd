extends Node

const SLOTS: Array[String] = ["save_01", "save_02", "save_03"]
const DEFAULT_LEVEL: String = "res://levels/00_tutorial/00_limiar.tscn"
const LEGACY_REGION_ENTRY: String = "res://levels/01_terras_abandonadas/01_vila.tscn"

var current_slot: int = 0
var narrative_lab_mode := false
var save_data: Dictionary
var discovered_areas: Array = []
var persistent_data: Dictionary
var has_active_checkpoint: bool = false
var is_loading: bool = false


func _ready() -> void:
	pass


# DEBUG INPUT
func _unhandled_key_input(event: InputEvent) -> void:
	if is_loading or SceneManager.is_transitioning or Memories.mode != "":
		return
	if event is InputEventKey:
		if not event.pressed or event.echo:
			return
		match event.keycode:
			KEY_F5:
				save_game()
			KEY_F7:
				load_game()
			KEY_1:
				current_slot = 0
			KEY_2:
				current_slot = 1
			KEY_3:
				current_slot = 2


# NEW GAME
func prepare_new_game(scene_path: String) -> void:
	has_active_checkpoint = false
	discovered_areas = []
	persistent_data = {}
	var valid_path: String = SceneManager.resolve_scene_path(scene_path)
	var scene_uid: String = SceneManager.get_scene_uid(valid_path)
	if not scene_uid.is_empty():
		discovered_areas.append(scene_uid)
	save_data = {
		"scene_path": valid_path,
		"scene_uid": scene_uid,
		"x": 60,
		"y": 230,
		"hp": 10,
		"max_hp": 10,
		"heal_charges": 1,
		"max_heal_charges": 1,
		"upgrade_levels": {},
		"progression_version": 1,
		"map_version": 69,
		"essence_hits": 0,
		"dash": false,
		"dash_upgrade": false,
		"double_jump": false,
		"double_jump_upgrade": false,
		"morph_roll": false,
		"discovered_areas": discovered_areas,
		"persistent_data": persistent_data
	}


func start_new_game(scene_path: String, retained: Dictionary = {}) -> bool:
	if is_loading or SceneManager.is_transitioning:
		return false
	if not SceneManager.is_valid_scene(scene_path):
		push_warning("A primeira fase e invalida.")
		return false
	prepare_new_game(scene_path)
	_merge_retry_progress(retained)
	is_loading = true
	var player := get_tree().get_first_node_in_group("Player") as Player
	if player != null:
		apply_saved_abilities(player)
	var success: bool = await SceneManager.transition_scene(
		scene_path, "", Vector2.ZERO, "up", Callable(self, "setup_player")
	)
	is_loading = false
	return success


# Mantem compatibilidade com o sistema antigo
func creat_new_game_saver() -> void:
	if not SceneManager.is_valid_scene(DEFAULT_LEVEL):
		return
	prepare_new_game(DEFAULT_LEVEL)
	write_save_data()


# SAVE GAME
func save_game() -> void:
	if is_loading or SceneManager.is_transitioning:
		return
	var player := get_tree().get_first_node_in_group("Player") as Player
	if player == null:
		push_warning("Nao foi possivel salvar: jogador nao encontrado.")
		return
	if player.hp <= 0.0 or player.progression_test_mode:
		return
	var scene_path: String = SceneManager.get_current_scene_path()
	if not SceneManager.is_valid_scene(scene_path):
		push_error("Nao foi possivel salvar: cena invalida.")
		return
	var scene_uid: String = SceneManager.get_scene_uid(scene_path)
	if scene_uid not in discovered_areas:
		discovered_areas.append(scene_uid)
	save_data = {
		"scene_path": scene_path,
		"scene_uid": scene_uid,
		"x": player.global_position.x,
		"y": player.global_position.y,
		"hp": player.hp,
		"max_hp": player.max_hp,
		"heal_charges": player.heal_charges,
		"max_heal_charges": player.max_heal_charges,
		"essence_hits": player.essence_hits,
		"dash": player.dash,
		"dash_upgrade": player.dash_upgrade,
		"double_jump": player.double_jump,
		"double_jump_upgrade": player.double_jump_upgrade,
		"upgrade_levels": player.upgrade_levels.duplicate(),
		"progression_version": 1,
		"map_version": 69,
		"morph_roll": player.morph_roll,
		"discovered_areas": discovered_areas,
		"persistent_data": persistent_data
	}
	if write_save_data():
		has_active_checkpoint = true
		print("Jogo salvo com sucesso!")
		print("Cena salva: ", scene_path)


func write_save_data() -> bool:
	var save_file := FileAccess.open(get_file_name(), FileAccess.WRITE)
	if save_file == null:
		push_error("Nao foi possivel abrir o arquivo de save.")
		return false
	save_file.store_line(JSON.stringify(save_data))
	save_file.flush()
	var result: Error = save_file.get_error()
	save_file.close()
	if result != OK:
		push_error("Erro ao gravar o save.")
		return false
	return true


# READ SAVE FILE
func read_save_data() -> Dictionary:
	if not FileAccess.file_exists(get_file_name()):
		return {}
	var save_file := FileAccess.open(get_file_name(), FileAccess.READ)
	if save_file == null:
		return {}
	var loaded_data: Variant = JSON.parse_string(save_file.get_as_text())
	save_file.close()
	if not (loaded_data is Dictionary):
		return {}
	var data: Dictionary = loaded_data
	var scene_path: String = SceneManager.resolve_scene_path(str(data.get("scene_path", "")))
	if scene_path.is_empty():
		scene_path = SceneManager.resolve_scene_path(str(data.get("scene_uid", "")))
	if scene_path.is_empty():
		return {}
	data["scene_path"] = scene_path
	# V69 uses native tile geometry. Earlier region checkpoints are not valid coordinates.
	if int(data.get("map_version", 0)) < 69 and scene_path.begins_with("res://levels/01_terras_abandonadas/"):
		data["scene_path"] = LEGACY_REGION_ENTRY
		data["scene_uid"] = SceneManager.get_scene_uid(LEGACY_REGION_ENTRY)
		data["x"] = 60.0
		data["y"] = 230.0
		data["map_version"] = 69
	return data


func has_valid_save() -> bool:
	return not read_save_data().is_empty()


# LOAD GAME
func load_game(retained: Dictionary = {}) -> bool:
	if is_loading or SceneManager.is_transitioning:
		return false
	var loaded_data: Dictionary = read_save_data()
	if loaded_data.is_empty():
		push_warning("O arquivo de save nao existe ou esta invalido.")
		return false
	is_loading = true
	save_data = loaded_data
	persistent_data = save_data.get("persistent_data", {})
	discovered_areas = save_data.get("discovered_areas", [])
	_merge_retry_progress(retained)
	var scene_path: String = save_data.get("scene_path", "")
	var player := get_tree().get_first_node_in_group("Player") as Player
	if player != null:
		apply_saved_abilities(player)
	var success: bool = await SceneManager.transition_scene(
		scene_path, "", Vector2.ZERO, "up", Callable(self, "setup_player")
	)
	is_loading = false
	if success:
		has_active_checkpoint = true
		print("Jogo carregado com sucesso!")
		print("Cena carregada: ", scene_path)
	return success


# SETUP PLAYER
func setup_player() -> bool:
	var player: Player = null
	for i in range(120):
		player = get_tree().get_first_node_in_group("Player") as Player
		if player != null:
			break
		await get_tree().process_frame
	if player == null:
		push_error("Nao foi possivel restaurar o jogador.")
		return false
	player.cancel_heal()
	# Loading campaign stats must never inherit debug abilities.
	if not player.progression_test_mode:
		player.unlock_all_abilities_for_testing = false
		player.test_upgraded_dash = false
	player.apply_progression(read_progression(save_data))
	player.hp = clampf(float(save_data.get("hp", player.max_hp)), 0.0, player.max_hp)
	player.heal_charges = clampi(int(save_data.get("heal_charges", player.max_heal_charges)), 0, player.max_heal_charges)
	player.essence_hits = 0 if player.heal_charges == player.max_heal_charges else clampi(int(save_data.get("essence_hits", 0)), 0, maxi(0, player.hits_per_heal - 1))
	apply_saved_abilities(player)
	player.velocity = Vector2.ZERO
	player.global_position = Vector2(
		float(save_data.get("x", 60)), float(save_data.get("y", 230))
	)
	player.respawn_grace_remaining = 1.2
	return true


func apply_saved_abilities(player: Player) -> void:
	player.dash = save_data.get("dash", false)
	# Saves anteriores nao possuem este campo: inicia bloqueado.
	player.dash_upgrade = save_data.get("dash_upgrade", false)
	player.double_jump = save_data.get("double_jump", false)
	player.double_jump_upgrade = bool(save_data.get("double_jump_upgrade", false)) and player.double_jump
	player.morph_roll = save_data.get("morph_roll", false)


func get_file_name() -> String:
	return "user://" + ("narrative_lab_" if narrative_lab_mode else "") + SLOTS[current_slot] + ".sav"


# Saves da V59: converte vida e capacidade antiga para os novos niveis.
# Dano, velocidade e eficiencia de cura ainda nao tinham progressao persistida.
func read_progression(data: Dictionary) -> Dictionary:
	var saved: Variant = data.get("upgrade_levels", null)
	if saved is Dictionary:
		return saved
	return {
		"health": clampi(floori((float(data.get("max_hp", 10)) - 10.0) / 5.0), 0, 3),
		"damage": 0, "speed": 0, "healing": 0,
		"flasks": clampi(int(data.get("max_heal_charges", 1)) - 1, 0, 2)
	}


# V67: retain only permanent progression on retry. Position, switches, and enemies
# still follow the checkpoint. A fresh New Game never inherits a previous run.
func capture_retry_progress(player: Player) -> Dictionary:
	if not is_instance_valid(player) or player.progression_test_mode:
		return {}
	var collected: Dictionary = {}
	for key in persistent_data:
		if (str(key).begins_with("upgrade:") or str(key).begins_with("guardian:") or str(key).begins_with("memory:") or str(key).begins_with("remembrance:")) and bool(persistent_data[key]):
			collected[key] = true
	return {"dash": player.dash, "dash_upgrade": player.dash_upgrade,
		"double_jump": player.double_jump, "double_jump_upgrade": player.double_jump_upgrade,
		"morph_roll": player.morph_roll, "upgrade_levels": player.upgrade_levels.duplicate(true),
		"collected": collected, "discovered_areas": discovered_areas.duplicate()}

func _merge_retry_progress(retained: Dictionary) -> void:
	if retained.is_empty():
		return
	for area in retained.get("discovered_areas", []):
		if area not in discovered_areas:
			discovered_areas.append(area)
	save_data["discovered_areas"] = discovered_areas
	for key in ["dash", "dash_upgrade", "double_jump", "double_jump_upgrade", "morph_roll"]:
		save_data[key] = bool(save_data.get(key, false)) or bool(retained.get(key, false))
	var levels: Dictionary = read_progression(save_data).duplicate(true)
	var current: Dictionary = retained.get("upgrade_levels", {})
	for key in current:
		levels[key] = maxi(int(levels.get(key, 0)), int(current[key]))
	save_data["upgrade_levels"] = levels
	var collected: Dictionary = retained.get("collected", {})
	for key in collected:
		persistent_data[key] = true
	save_data["persistent_data"] = persistent_data
	# Retry restores the new maximum, including any upgrades acquired after the save.
	save_data["hp"] = 10.0 + 5.0 * clampi(int(levels.get("health", 0)), 0, 3)
	save_data["heal_charges"] = 1 + clampi(int(levels.get("flasks", 0)), 0, 2)
	save_data["essence_hits"] = 0
