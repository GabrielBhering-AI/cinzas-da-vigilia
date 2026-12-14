extends Control
@export_file("*.tscn") var first_level:String
@onready var menu_panel = $Menu
@onready var new_game_button = $Menu/NewGame
var title_transitioning := false
var menu_intro_started := false
var t := 0.0
var skip_speed := 0.0
var short := false
var layer := preload("res://tile_screen/journeys.gd").new()
var reveal := ShaderMaterial.new()
var buttons:Array

func _ready():
	SaveManager.has_active_checkpoint=false
	short=SaveManager.seen_title
	SaveManager.seen_title=true
	reveal.shader=preload("res://tile_screen/opening.gdshader")
	reveal.set_shader_parameter("style",5 if short else SaveManager.opening)
	$Background.material=reveal
	$Background/LiveEffects.modulate.a=0
	$Embers.modulate.a=0
	menu_panel.hide()
	buttons=menu_panel.get_children()
	for i in range(buttons.size()):
		var b=buttons[i]
		b.disabled=true
		b.modulate.a=0
		b.pressed.connect(_choose.bind(i))
		b.mouse_entered.connect(_hover.bind(b))
		b.focus_entered.connect(_sound)
	add_child(layer)
	layer.hide()
	layer.exit_panel.connect(_back)
	layer.launch.connect(_launch)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	AudioManager.play_music(AudioManager.music_menu)
	AudioManager.music_player.volume_db=-32 if short else -60

func _sound():
	if menu_intro_started: AudioManager.play_ui(AudioManager.ui_hover)
func _hover(b):
	if menu_intro_started and not b.disabled: b.grab_focus()

func _input(e):
	if e is InputEventJoypadButton and e.pressed:
		var pad={JOY_BUTTON_A:"ui_accept",JOY_BUTTON_B:"ui_cancel",JOY_BUTTON_DPAD_UP:"ui_up",JOY_BUTTON_DPAD_DOWN:"ui_down"}
		if not pad.has(e.button_index) or title_transitioning or layer.visible:return
		get_viewport().set_input_as_handled()
		if not menu_intro_started:
			if e.button_index in [JOY_BUTTON_A,JOY_BUTTON_B] and skip_speed==0:skip_speed=(1.-t)/.22
			return
		var selected:=maxi(0,buttons.find(get_viewport().gui_get_focus_owner()))
		match e.button_index:
			JOY_BUTTON_A:_choose(selected)
			JOY_BUTTON_DPAD_UP:buttons[posmod(selected-1,4)].grab_focus()
			JOY_BUTTON_DPAD_DOWN:buttons[posmod(selected+1,4)].grab_focus()
		return
	if Preferences.visible:return
	if menu_intro_started and not title_transitioning and not layer.visible and e.is_action_pressed("action"):
		var target=get_viewport().gui_get_focus_owner()
		if target in buttons:
			get_viewport().set_input_as_handled()
			_choose(buttons.find(target))
		return
	if menu_intro_started or title_transitioning: return
	if e.is_action_pressed("ui_accept") or e.is_action_pressed("action") or e.is_action_pressed("ui_cancel") or (e is InputEventMouseButton and e.button_index==1 and e.pressed):
		if skip_speed==0: skip_speed=(1.0-t)/.22
		get_viewport().set_input_as_handled()

func _process(delta):
	if menu_intro_started or title_transitioning:return
	var duration:=.78 if short else (3.15 if SaveManager.opening==5 else 5.85)
	t=minf(1,t+delta*(skip_speed if skip_speed>0 else 1.0/duration))
	reveal.set_shader_parameter("progress",t)
	$Background/LiveEffects.modulate.a=smoothstep(.49,.78,t)
	$Embers.modulate.a=smoothstep(.14,.52,t)
	AudioManager.music_player.volume_db=linear_to_db(maxf(.001,smoothstep(0,.85,t)))
	if t>.73:
		menu_panel.show()
		for i in range(4):buttons[i].modulate.a=smoothstep(.73+i*.045,.865+i*.045,t)
	if t>=1:
		$Background.material=null
		for b in buttons:b.disabled=false
		new_game_button.grab_focus()
		menu_intro_started=true

var last:=0
func _choose(i):
	if title_transitioning or not menu_intro_started or layer.visible:return
	last=i
	title_transitioning=true
	AudioManager.play_ui(AudioManager.ui_confirm)
	for b in buttons:b.disabled=true
	await create_tween().tween_property(menu_panel,"modulate:a",0.,.18).finished
	menu_panel.hide()
	if i==3:
		AudioManager.stop_music()
		await get_tree().create_timer(.12).timeout
		get_tree().quit()
		return
	if i==1:
		Preferences.dismissed.connect(_back,CONNECT_ONE_SHOT)
		Preferences.open()
	else:
		layer.open(i)
	title_transitioning=false

func _back():
	title_transitioning=true
	if layer.visible: await create_tween().tween_property(layer,"modulate:a",0.,.18).finished
	layer.hide()
	menu_panel.show()
	for b in buttons:b.disabled=false
	buttons[last].grab_focus()
	await create_tween().tween_property(menu_panel,"modulate:a",1.,.19).finished
	title_transitioning=false

func _launch(i,empty):
	if title_transitioning or SceneManager.is_transitioning:return
	var live:=SaveManager.inspect_slot(i)
	if live.bad or live.data.is_empty()!=empty:
		layer.refresh()
		layer.locked=false
		layer.notice="Confira a jornada."
		return
	SaveManager.select_slot(i)
	title_transitioning=true
	await create_tween().tween_property(layer,"modulate:a",0.,.2).finished
	layer.hide()
	var ok:=false
	if empty:
		await Memories.play_intro()
		ok=await SaveManager.start_new_game(first_level)
	else:
		ok=await SaveManager.load_game()
	if not ok and is_inside_tree():
		Memories.dismiss_intro()
		title_transitioning=false
		layer.open(0)
		layer.notice="Não foi possível abrir a jornada."

