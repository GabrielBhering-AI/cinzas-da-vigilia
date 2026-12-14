extends Node

const SLOTS: Array[String] = ["save_01", "save_02", "save_03","save_04"]
const DEFAULT_LEVEL: String = "res://levels/00_tutorial/00_limiar.tscn"
const LEGACY_REGION_ENTRY: String = "res://levels/01_terras_abandonadas/01_vila.tscn"

var current_slot: int = 0
var narrative_lab_mode := false
var save_data: Dictionary
var discovered_areas: Array = []
var persistent_data: Dictionary
var has_active_checkpoint: bool = false
var is_loading: bool = false
var journey_seconds := 0.0
var partial_time := false
var since_write := 0.0

func _process(delta: float) -> void:
	if is_loading or SceneManager.is_transitioning or get_tree().paused or Memories.mode != "": return
	if save_data.is_empty(): return
	if not WorldMap.rooms.has(SceneManager.get_current_scene_path()): return
	var hero := get_tree().get_first_node_in_group("Player") as Player
	if hero == null or hero.hp <= 0 or hero.progression_test_mode: return
	journey_seconds += delta
	since_write += delta
	if has_active_checkpoint and since_write >= 30.0:
		since_write = 0.0
		write_save_data()

func store_time() -> void:
	if has_active_checkpoint and not is_loading and since_write > 0:
		write_save_data()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: store_time()



# Only the title screen can select the active slot.
const LAST_ALTAR := "res://levels/02_dominio_do_eclipse/16_limiar.tscn"

func select_slot(index: int) -> void:
	if is_loading or SceneManager.is_transitioning: return
	save_data = {}
	persistent_data = {}
	discovered_areas = []
	journey_seconds = 0
	partial_time = false
	since_write = 0
	WorldMap.known.clear()
	current_slot = posmod(index, SLOTS.size())
	has_active_checkpoint = false

# NEW GAME
func prepare_new_game(scene_path: String) -> void:
	has_active_checkpoint = false
	journey_seconds = 0.0
	partial_time = false
	since_write = 0.0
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
		"map_version": 76,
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
	if success: has_active_checkpoint = write_save_data()
	return success


# Mantem compatibilidade com o sistema antigo
func creat_new_game_saver() -> void:
	if not SceneManager.is_valid_scene(DEFAULT_LEVEL):
		return
	prepare_new_game(DEFAULT_LEVEL)
	write_save_data()


# SAVE GAME
func save_game(anchor: Node2D = null) -> bool:
	if is_loading or SceneManager.is_transitioning:
		return false
	var player := get_tree().get_first_node_in_group("Player") as Player
	if player == null:
		push_warning("Nao foi possivel salvar: jogador nao encontrado.")
		return false
	if player.hp <= 0.0 or player.progression_test_mode:
		return false
	if anchor == null and not player.is_on_floor(): return false
	var location := player.global_position if anchor == null else anchor.global_position + Vector2(0,-2)
	var previous := save_data
	var scene_path: String = SceneManager.get_current_scene_path()
	if not SceneManager.is_valid_scene(scene_path):
		push_error("Nao foi possivel salvar: cena invalida.")
		return false
	var scene_uid: String = SceneManager.get_scene_uid(scene_path)
	if scene_uid not in discovered_areas:
		discovered_areas.append(scene_uid)
	save_data = {
		"scene_path": scene_path,
		"scene_uid": scene_uid,
		"x": location.x,
		"y": location.y,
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
		"map_version": 76,
		"morph_roll": player.morph_roll,
		"discovered_areas": discovered_areas,
		"persistent_data": persistent_data
	}
	if write_save_data():
		has_active_checkpoint = true
		print("Jogo salvo com sucesso!")
		print("Cena salva: ", scene_path)


		return true
	save_data = previous
	return false

# Permanent rewards follow the player. Never replace the last sanctuary with the
# current combat position. Before the first sanctuary return to the tutorial.
func persist_progress() -> bool:
	if is_loading or save_data.is_empty(): return false
	var p := get_tree().get_first_node_in_group("Player") as Player
	if not is_instance_valid(p) or p.progression_test_mode: return false
	var state := capture_retry_progress(p)
	_merge_retry_progress(state)
	save_data["max_hp"] = save_data["hp"]
	save_data["max_heal_charges"] = save_data["heal_charges"]
	if write_save_data():
		has_active_checkpoint = true
		return true
	return false

func record_victory() -> bool:
	persistent_data["guardian:ultima_vigilia"] = true
	if save_data.is_empty() or save_data.get("scene_path","") == DEFAULT_LEVEL:
		save_data["scene_path"] = LAST_ALTAR
		save_data["scene_uid"] = SceneManager.get_scene_uid(LAST_ALTAR)
		save_data["x"] = 164
		save_data["y"] = 260
		save_data["map_version"] = 76
	return persist_progress()

func write_save_data() -> bool:
	save_data["journey_seconds"] = journey_seconds
	save_data["partial_time"] = partial_time
	var path := get_file_name()
	var temp := path + ".tmp"
	if _read_file(path).is_empty() and _read_file(path+".bak").is_empty() and not _read_file(temp).is_empty():
		if DirAccess.rename_absolute(temp,path+".bak")!=OK:return false
	var backup := path + ".bak"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null: return false
	file.store_line(JSON.stringify(save_data))
	file.flush()
	var result: Error = file.get_error()
	file.close()
	if result != OK or _read_file(temp).is_empty(): return false
	if FileAccess.file_exists(path):
		if not _read_file(path).is_empty():
			if FileAccess.file_exists(backup) and DirAccess.remove_absolute(backup) != OK: return false
			if DirAccess.rename_absolute(path,backup) != OK: return false
		elif DirAccess.remove_absolute(path) != OK: return false
	# The previous valid file stays readable even if the final rename fails.
	return DirAccess.rename_absolute(temp,path) == OK

func read_save_data() -> Dictionary:
	return inspect_slot(current_slot).data

func _read_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var save_file := FileAccess.open(path, FileAccess.READ)
	if save_file == null: return {}
	var parser := JSON.new()
	var err := parser.parse(save_file.get_as_text())
	save_file.close()
	if err != OK or not (parser.data is Dictionary): return {}
	var data: Dictionary = parser.data
	if not (data.get("persistent_data",{}) is Dictionary) or not (data.get("discovered_areas",[]) is Array): return {}
	if not data.get("upgrade_levels",{}) is Dictionary: return {}
	for key in ["x","y","max_hp","hp","heal_charges","max_heal_charges","essence_hits","map_version","journey_seconds"]:
		var value = data.get(key,0)
		if typeof(value) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(value): return {}
	for level in data.get("upgrade_levels",{}).values():
		if typeof(level) not in [TYPE_INT,TYPE_FLOAT]: return {}
	for key in ["partial_time","dash","dash_upgrade","morph_roll","double_jump","double_jump_upgrade"]:
		if not data.get(key,false) is bool: return {}
	var scene_path: String = SceneManager.resolve_scene_path(str(data.get("scene_path", "")))
	if scene_path.is_empty():
		scene_path = SceneManager.resolve_scene_path(str(data.get("scene_uid", "")))
	if scene_path == "res://levels/epilogue.tscn" or not scene_path.begins_with("res://levels/"):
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
	journey_seconds = float(save_data.get("journey_seconds",0.0))
	partial_time = bool(save_data.get("partial_time",not save_data.has("journey_seconds")))
	since_write = 0.0
	persistent_data = save_data.get("persistent_data", {})
	if bool(save_data.get("dash_upgrade",false)) or bool(persistent_data.get("switch:malgar_eclipse",false)):
		persistent_data["guardian:malgar_eclipse"] = true
	if bool(persistent_data.get("guardian:malgar_eclipse",false)):
		persistent_data["switch:malgar_eclipse"] = true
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
	# Old debug saves could be made below the floor or inside a hazard.
	if int(save_data.get("map_version",0)) < 76:
		var room := get_tree().current_scene
		var safe := room.get_node_or_null("PlayerSpawn") as Node2D
		for node in room.get_children():
			if node is SavePoint:
				safe = node
				break
		if is_instance_valid(safe):
			player.global_position = safe.global_position + Vector2(0,-2)
			save_data["x"] = player.global_position.x
			save_data["y"] = player.global_position.y
			save_data["map_version"] = 76
		if player.hp <= 0: player.hp = player.max_hp
	player.respawn_grace_remaining = 1.6
	return true


func apply_saved_abilities(player: Player) -> void:
	player.dash = save_data.get("dash", false)
	# Saves anteriores nao possuem este campo: inicia bloqueado.
	player.dash_upgrade = save_data.get("dash_upgrade", false)
	player.double_jump = save_data.get("double_jump", false)
	player.double_jump_upgrade = bool(save_data.get("double_jump_upgrade", false)) and player.double_jump
	player.morph_roll = save_data.get("morph_roll", false)


func get_file_name() -> String:
	return slot_path(current_slot)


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


# V67: retain only permanent progression on retry. Position and enemies
# still follow the checkpoint. A fresh New Game never inherits a previous run.
func capture_retry_progress(player: Player) -> Dictionary:
	if not is_instance_valid(player) or player.progression_test_mode:
		return {}
	var collected: Dictionary = {}
	for key in persistent_data:
		if (str(key).begins_with("upgrade:") or str(key).begins_with("guardian:") or str(key).begins_with("memory:") or str(key).begins_with("remembrance:") or str(key).begins_with("switch:") or str(key).begins_with("passage:")) and bool(persistent_data[key]):
			collected[key] = true
	return {"journey_seconds":journey_seconds,"partial_time":partial_time,"dash": player.dash, "dash_upgrade": player.dash_upgrade,
		"double_jump": player.double_jump, "double_jump_upgrade": player.double_jump_upgrade,
		"morph_roll": player.morph_roll, "upgrade_levels": player.upgrade_levels.duplicate(true),
		"collected": collected, "discovered_areas": discovered_areas.duplicate()}

func _merge_retry_progress(retained: Dictionary) -> void:
	if retained.is_empty():
		return
	journey_seconds = maxf(journey_seconds,float(retained.get("journey_seconds",0.0)))
	partial_time = bool(retained.get("partial_time",partial_time))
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

var seen_title := false
var laboratory := false
var opening := 2
var layout_id := 4
var light_id := 2

func slot_path(i:int) -> String:
	var prefix := "review82_" if has_meta("review") else "lab81_" if laboratory else ("narrative_lab_" if narrative_lab_mode else "")
	return "user://" + prefix + SLOTS[i] + ".sav"

func inspect_slot(i:int) -> Dictionary:
	var path := slot_path(i)
	var exists := false
	for suffix in ["",".bak",".tmp"]:
		if not FileAccess.file_exists(path+suffix): continue
		exists = true
		var data := _read_file(path+suffix)
		if data.is_empty(): continue
		var visited := {}
		for key in data.get("discovered_areas",[])+[data.scene_path]:
			var room := str(key)
			if room.begins_with("uid://"): room = SceneManager.resolve_scene_path(room)
			if WorldMap.rooms.has(room): visited[room] = true
		var flags:Dictionary = data.get("persistent_data",{})
		var count := 0
		for j in range(6):
			if flags.get(Memories.remembrance_key(j),false): count += 1
		return {"data":data,"bad":false,"recovered":suffix!="","percent":roundi(100.0*visited.size()/maxi(1,WorldMap.rooms.size())),"count":count,"won":flags.get("guardian:ultima_vigilia",false)}
	return {"data":{},"bad":exists,"won":false}

func erase_slot(i:int) -> bool:
	if i<0 or i>=SLOTS.size() or is_loading or SceneManager.is_transitioning or has_active_checkpoint: return false
	for suffix in [".tmp",".bak",""]:
		var path:String = slot_path(i)+suffix
		if FileAccess.file_exists(path) and DirAccess.remove_absolute(path)!=OK: return false
	if current_slot == i: select_slot(i)
	return true

func duration(data:Dictionary) -> String:
	if not data.has("journey_seconds"): return "Sem registro"
	var t := int(data.journey_seconds)
	return ("Parcial " if data.get("partial_time",false) else "") + "%02d:%02d:%02d" % [t/3600,t/60%60,t%60]

func _unhandled_key_input(event: InputEvent) -> void:
	if not OS.has_feature("editor") or not OS.is_debug_build(): return
	if not event is InputEventKey or event.keycode!=KEY_F10 or not event.pressed or event.echo: return
	if get_node_or_null("Review") or is_loading or SceneManager.is_transitioning: return
	var scene := get_tree().current_scene
	if not scene or not scene.scene_file_path in ["res://tile_screen/title_screen.tscn","res://tests/jornadas/lab.tscn"]: return
	if scene.get("layer") is Control and scene.layer.visible:return
	get_viewport().set_input_as_handled()
	laboratory=true
	select_slot(3)
	set_meta("review",true)
	if await start_new_game(DEFAULT_LEVEL):
		var tool=load("res://tests/jornadas/review.gd").new()
		tool.name="Review"
		add_child(tool)
