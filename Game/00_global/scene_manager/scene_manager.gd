extends CanvasLayer

signal load_scene_started
signal new_scene_ready(target_name: String, offset: Vector2)
signal load_scene_finished
signal scene_entered(uid: String)

@onready var fade: Control = $Fade

var current_scene_uid: String = ""
var current_scene_path: String = ""

var is_transitioning: bool = false


func _ready() -> void:

	process_mode = Node.PROCESS_MODE_ALWAYS

	fade.visible = false

	await get_tree().process_frame

	update_current_scene()

	load_scene_finished.emit()


# =====================================
# CURRENT SCENE
# =====================================

func update_current_scene() -> void:

	var scene := get_tree().current_scene

	if scene == null:
		return

	current_scene_path = scene.scene_file_path

	current_scene_uid = get_scene_uid(
		current_scene_path
	)


func get_scene_uid(path: String) -> String:

	if path.is_empty():
		return ""

	if path.begins_with("uid://"):
		return path

	var uid: int = ResourceLoader.get_resource_uid(path)

	if uid == ResourceUID.INVALID_ID:
		return path

	return ResourceUID.id_to_text(uid)


func get_current_scene_path() -> String:

	var scene := get_tree().current_scene

	if scene == null:
		return ""

	return scene.scene_file_path


# =====================================
# SCENE VALIDATION
# =====================================

func resolve_scene_path(scene_path: String) -> String:

	var path: String = scene_path.strip_edges()

	if path.is_empty():
		return ""

	# Converte UID em caminho real
	if path.begins_with("uid://"):

		var uid: int = ResourceUID.text_to_id(path)

		if not ResourceUID.has_id(uid):
			return ""

		path = ResourceUID.get_id_path(uid)

	if not path.begins_with("res://"):
		return ""

	if path.get_extension().to_lower() not in [
		"tscn",
		"scn"
	]:
		return ""

	if not ResourceLoader.exists(path, "PackedScene"):
		return ""

	return path


func is_valid_scene(scene_path: String) -> bool:

	return not resolve_scene_path(scene_path).is_empty()


# =====================================
# SCENE TRANSITION
# =====================================

func transition_scene(
	new_scene: String,
	target_area: String,
	player_offset: Vector2,
	dir: String,
	before_reveal: Callable = Callable()
) -> bool:

	if is_transitioning:
		return false

	# Valida a cena antes de pausar o jogo
	var valid_path: String = resolve_scene_path(new_scene)

	if valid_path.is_empty():

		push_warning(
			"Cena invalida: " + new_scene
		)

		return false

	var packed_scene := (
		ResourceLoader.load(valid_path) as PackedScene
	)

	if packed_scene == null:

		push_error(
			"Nao foi possivel carregar: " + valid_path
		)

		return false

	is_transitioning = true

	var previous_pause: bool = get_tree().paused

	get_tree().paused = true

	var fade_pos: Vector2 = get_fade_pos(dir)

	fade.visible = true

	load_scene_started.emit()

	# Escurece a tela
	await fade_screen(fade_pos, Vector2.ZERO)

	# Troca a cena
	var result: Error = (
		get_tree().change_scene_to_packed(packed_scene)
	)

	# Evita ficar preso na tela escura
	if result != OK:

		push_error(
			"Erro ao trocar de cena: " + str(result)
		)

		await fade_screen(Vector2.ZERO, -fade_pos)

		fade.visible = false

		get_tree().paused = previous_pause

		is_transitioning = false

		load_scene_finished.emit()

		return false

	# Aguarda a nova cena entrar na arvore
	await get_tree().scene_changed

	update_current_scene()

	scene_entered.emit(current_scene_uid)

	new_scene_ready.emit(
		target_area,
		player_offset
	)

	# Permite restaurar o Player antes de revelar a sala
	var setup_success: bool = true

	if before_reveal.is_valid():

		setup_success = await before_reveal.call()

	# Prepare world inscriptions behind the opaque transition.
	Memories.prepare_room(get_tree().current_scene)
	await get_tree().process_frame

	# Revela a nova sala
	await fade_screen(Vector2.ZERO, -fade_pos)

	fade.visible = false

	get_tree().paused = false

	is_transitioning = false

	load_scene_finished.emit()

	return setup_success


# =====================================
# FADE
# =====================================

func fade_screen(
	from: Vector2,
	to: Vector2
) -> Signal:

	fade.position = from

	var tween: Tween = create_tween()

	tween.set_pause_mode(
		Tween.TWEEN_PAUSE_PROCESS
	)

	tween.tween_property(
		fade,
		"position",
		to,
		0.2
	)

	return tween.finished


func get_fade_pos(dir: String) -> Vector2:

	var pos: Vector2 = Vector2(
		480 * 2,
		270 * 2
	)

	match dir:

		"left":
			pos *= Vector2(-1, 0)

		"right":
			pos *= Vector2(1, 0)

		"up":
			pos *= Vector2(0, -1)

		"down":
			pos *= Vector2(0, 1)

	return pos
