@tool
extends Area2D
## V62: instance this scene and select one independent attribute in the Inspector.
@export_enum("health", "damage", "speed", "healing", "flasks") var stat_kind: String = "health":
	set(value):
		stat_kind = value
		queue_redraw()
@export var pickup_id: String = ""
## 0 = infer from campaign folder 01_, 02_, 03_; test rooms stay unrestricted.
@export_range(0, 3, 1) var campaign_region: int = 0
@export var acquire_sound: AudioStream
const NAMES := {"health": "Vitalidade", "damage": "Afiação", "speed": "Agilidade", "healing": "Essência", "flasks": "Frasco"}
const COLORS := {"health": Color("d56369"), "damage": Color("d8ae72"), "speed": Color("a9c9e0"), "healing": Color("8fbda0"), "flasks": Color("e5aa58")}
const UPGRADE_UI := preload("res://collectibles/progression/stat_upgrade_ui.tscn")
var collected := false
var clock := 0.0

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	body_entered.connect(_on_body_entered)
	if _already_collected():
		queue_free()

func _storage_key() -> String:
	if not pickup_id.strip_edges().is_empty():
		return "upgrade:" + pickup_id
	var scene := get_tree().current_scene
	if is_instance_valid(scene):
		return "upgrade:" + scene.scene_file_path + ":" + str(scene.get_path_to(self))
	return "upgrade:" + str(get_path())

func _region_number() -> int:
	if campaign_region > 0:
		return campaign_region
	var ancestor: Node = self
	while ancestor != null:
		var path := ancestor.scene_file_path
		if path.begins_with("res://levels/"):
			var folder := path.trim_prefix("res://levels/").get_slice("/", 0)
			for number in range(1, 4):
				if folder.begins_with("%02d_" % number):
					return number
		ancestor = ancestor.get_parent()
	return 0

func _region_key() -> String:
	return "upgrade:region_%d:%s" % [_region_number(), stat_kind]

func _already_collected() -> bool:
	if bool(SaveManager.persistent_data.get(_storage_key(), false)):
		return true
	var region := _region_number()
	if region == 0:
		return false
	if stat_kind == "flasks" and region == 2:
		return true
	if bool(SaveManager.persistent_data.get(_region_key(), false)):
		return true
	# Legacy saves: don't grant a second upgrade in region 1 for removed pickups.
	if region == 1:
		var old_ids := {"health": ["v62_health_01", "r1_santuario_vitalidade"], "damage": ["v62_damage_01", "v62_damage_02", "r1_cripta_afiacao"], "speed": ["v62_speed_01", "r1_ponte_agilidade"], "healing": ["v62_healing_01", "r1_torre_essencia"], "flasks": ["v62_flasks_01", "r1_torre_frasco"]}
		for old_id in old_ids.get(stat_kind, []):
			if bool(SaveManager.persistent_data.get("upgrade:" + str(old_id), false)):
				return true
	return false

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()
	if Engine.is_editor_hint() or collected or SaveManager.is_loading or SceneManager.is_transitioning:
		return
	var p := get_tree().get_first_node_in_group("Player") as Player
	if is_instance_valid(p) and not p.progression_test_mode and _already_collected():
		queue_free()
		return
	for body in get_overlapping_bodies():
		_on_body_entered(body)
		if collected:
			break

func _on_body_entered(body: Node2D) -> void:
	if Engine.is_editor_hint() or collected or SaveManager.is_loading or SceneManager.is_transitioning:
		return
	var p := body as Player
	if p == null or p.hp <= 0.0:
		return
	if not p.progression_test_mode and _already_collected():
		queue_free()
		return
	if not p.upgrade_stat(stat_kind):
		return
	collected = true
	if not p.progression_test_mode:
		SaveManager.persistent_data[_storage_key()] = true
		if _region_number() > 0:
			SaveManager.persistent_data[_region_key()] = true
	set_deferred("monitoring", false)
	if acquire_sound != null:
		AudioManager.play_world(acquire_sound, global_position)
	_show_ui(p)
	queue_free()

func _show_ui(p: Player) -> void:
	var ui: Node = p.get_node_or_null("StatUpgradeUI")
	if ui == null:
		ui = get_tree().get_first_node_in_group("StatUpgradeUI")
	if ui == null:
		ui = UPGRADE_UI.instantiate()
		ui.name = "StatUpgradeUI"
		p.add_child(ui)
	if ui.has_method("show_upgrade"):
		ui.call_deferred("show_upgrade", stat_kind, int(p.upgrade_levels.get(stat_kind, 0)))

func _draw() -> void:
	var tint: Color = COLORS.get(stat_kind, Color.WHITE)
	var at := Vector2(0.0, sin(clock * 2.5) * 3.0)
	for i in range(4):
		draw_circle(at, 15.0 + i * 4.0, Color(tint, 0.055))
	var diamond := PackedVector2Array([at + Vector2(0,-13), at + Vector2(10,0), at + Vector2(0,13), at + Vector2(-10,0)])
	draw_colored_polygon(diamond, tint.darkened(0.48))
	draw_polyline(PackedVector2Array([diamond[0],diamond[1],diamond[2],diamond[3],diamond[0]]), tint, 1.5, true)
	match stat_kind:
		"health":
			draw_line(at + Vector2(-5,0), at + Vector2(5,0), Color.WHITE, 2)
			draw_line(at + Vector2(0,-5), at + Vector2(0,5), Color.WHITE, 2)
		"damage":
			draw_line(at + Vector2(-4,5), at + Vector2(4,-5), Color.WHITE, 2)
			draw_line(at + Vector2(-5,1), at + Vector2(0,6), Color.WHITE, 1.5)
		"speed":
			draw_polyline(PackedVector2Array([at+Vector2(-5,-5),at+Vector2(1,0),at+Vector2(-5,5)]),Color.WHITE,1.5,true)
			draw_polyline(PackedVector2Array([at+Vector2(0,-5),at+Vector2(6,0),at+Vector2(0,5)]),Color.WHITE,1.5,true)
		"healing":
			draw_circle(at, 4, Color.WHITE)
		"flasks":
			draw_rect(Rect2(at+Vector2(-3,-6),Vector2(6,3)),Color.WHITE)
			draw_circle(at+Vector2(0,2),5,Color.WHITE)
	var font := ThemeDB.fallback_font
	var text: String = NAMES.get(stat_kind, "Melhoria")
	var text_width := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x
	draw_string(font,at+Vector2(-text_width*0.5,-24),text,HORIZONTAL_ALIGNMENT_LEFT,-1,10,tint)
