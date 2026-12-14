extends Node2D
@onready var info: Label = $Info/Stats
var player: Player
var snapshot: Dictionary = {}

func _ready() -> void:
	for i in range(120):
		await get_tree().process_frame
		player = get_tree().get_first_node_in_group("Player") as Player
		if is_instance_valid(player):
			break
	if not is_instance_valid(player):
		return
	snapshot = {"levels":player.upgrade_levels.duplicate(), "hp":player.hp, "charges":player.heal_charges, "essence":player.essence_hits, "dash":player.dash, "jump":player.double_jump, "dash_upgrade":player.dash_upgrade, "jump_upgrade":player.double_jump_upgrade, "morph":player.morph_roll}
	player.progression_test_mode = true
	player.apply_progression({}, true)
	player.dash = false
	player.double_jump = false
	player.dash_upgrade = false
	player.double_jump_upgrade = false
	player.morph_roll = false

func _process(_delta: float) -> void:
	if not is_instance_valid(player):
		return
	info.text = "LABORATÓRIO V60\nHP: %.0f / %.0f  |  Frascos: %d / %d\nDano: %.2f  |  Ataque: %.2f s\nCura: %.0f  |  Essência: %d / %d\nA/D: mover  •  K: dano de teste\nF: curar  •  X: atacar\nBoneco de treino no fim da sala" % [player.hp,player.max_hp,player.heal_charges,player.max_heal_charges,player.attack_area.damage,player.attack_duration,player.heal_amount,player.essence_hits,player.hits_per_heal]

func _exit_tree() -> void:
	if not is_instance_valid(player) or player.is_queued_for_deletion() or snapshot.is_empty():
		return
	player.progression_test_mode = false
	player.apply_progression(snapshot["levels"])
	player.hp = clampf(float(snapshot["hp"]), 0.0, player.max_hp)
	player.heal_charges = clampi(int(snapshot["charges"]),0,player.max_heal_charges)
	player.essence_hits = 0 if player.heal_charges == player.max_heal_charges else int(snapshot["essence"])
	player.dash = bool(snapshot["dash"])
	player.double_jump = bool(snapshot["jump"])
	player.dash_upgrade = bool(snapshot["dash_upgrade"])
	player.double_jump_upgrade = bool(snapshot["jump_upgrade"])
	player.morph_roll = bool(snapshot["morph"])
