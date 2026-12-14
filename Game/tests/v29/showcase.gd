extends Node
## Isolated preview of the actual player in the original Lich King room.
var p: Player
var label: Label
var failures := 0
var passed := 0
func wait(t: float) -> void:
	await get_tree().create_timer(t).timeout
func action(name: String, pressed: bool) -> void:
	var e := InputEventAction.new()
	e.action = name
	e.pressed = pressed
	Input.parse_input_event(e)
func check(ok: bool, name: String) -> void:
	if ok:
		passed += 1
		print("PASS ",name)
	else:
		failures += 1
		push_error("FAIL "+name)
func mark(name: String) -> void:
	label.text = name
	print("V29 ",name)
func _ready() -> void:
	var level = load("res://lich_king_test.tscn").instantiate()
	add_child(level)
	await wait(1.2)
	p = get_tree().get_first_node_in_group("Player") as Player
	var boss = level.get_node_or_null("LichKing")
	if boss != null:
		boss.set_physics_process(false)
		boss.set_process(false)
		boss.global_position = Vector2(475,304)
	p.global_position = Vector2(205,304)
	p.velocity = Vector2.ZERO
	p.unlock_all_abilities_for_testing = true
	p.dash_upgrade = false
	p.test_upgraded_dash = false
	var canvas := CanvasLayer.new()
	canvas.layer = 30
	add_child(canvas)
	var bar := ColorRect.new()
	bar.color = Color(0.055,0.025,0.025,0.85)
	canvas.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -25
	label = Label.new()
	bar.add_child(label)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.add_theme_font_size_override("font_size",12)
	label.add_theme_color_override("font_color", Color("f5d69f"))
	mark("CINZAS DA VIGILIA / PROTAGONISTA ORIGINAL")
	await wait(.6)
	check(p.sprite.hframes == 16 and p.sprite.vframes == 5,"original atlas layout retained with appended poses")
	check(p.animation_player.get_animation("attack").length == .3 and p.animation_player.get_animation("attack_2").length == .3,"original attacks retained")
	p.hp = 11
	p.heal_charges = 6
	mark("CURA / FRASCO DE CINZAS")
	action("heal",true)
	await wait(.12)
	action("heal",false)
	check(p.current_state == p.heal_state and p.heal_casting,"heal state entered")
	check(p.animation_player.assigned_animation == &"heal","new flask animation playing")
	await wait(1.15)
	check(p.hp == 16 and p.heal_charges == 5,"heals five HP, spends one flask")
	mark("DASH NORMAL")
	action("right",true)
	await wait(.1)
	action("dash",true)
	await wait(.075)
	check(p.current_state == p.dash_state and not p.dash_invulnerable,"normal dash state, no invulnerability")
	action("dash",false)
	action("right",false)
	await wait(.8)
	check(p.current_state != p.dash_state,"dash ends")
	mark("SALTO DUPLO")
	action("jump",true)
	await wait(.27)
	action("jump",false)
	await wait(.08)
	action("jump",true)
	await wait(.08)
	check(p.air_jump_used and p.animation_player.assigned_animation == &"double_jump","double jump and dedicated animation triggered")
	await wait(.5)
	action("jump",false)
	await wait(.8)
	mark("DASH SOMBRIO")
	p.test_upgraded_dash = true
	action("left",true)
	await wait(.1)
	action("dash",true)
	await wait(.075)
	check(p.current_state == p.dash_state and p.dash_invulnerable,"upgraded dash invulnerability active")
	action("dash",false)
	action("left",false)
	await wait(.8)
	check(not p.dash_invulnerable and p.current_state != p.dash_state,"dash shadow invulnerability restored")
	mark("ROLAMENTO E ATAQUES / ORIGINAIS")
	action("attack",true)
	await wait(.10)
	action("attack",false)
	await wait(.65)
	check(p.animation_player.has_animation("morph_roll"),"original morph animation present")
	await wait(.5)
	print("RESULT V29 ",passed," passed / ",failures," failed")
	get_tree().quit(0 if failures == 0 else 1)
