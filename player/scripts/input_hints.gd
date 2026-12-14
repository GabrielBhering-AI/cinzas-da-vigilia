@icon( "res://general/icons/input_hints.svg" )
class_name InputHints extends Node2D

const HINT_MAP : Dictionary = {
	"keyboard" : {
		"interact" : 15,
		"attack" : 10,
		"jump" : 9,
		"dash" : 11,
		"up" : 13
	},
	"playstation" : {
		"interact" : 0,
		"attack" : 2,
		"jump" : 1,
		"dash" : 3,
		"up" : 4
	},
	"xbox" : {
		"interact" : 8,
		"attack" : 7,
		"jump" : 5,
		"dash" : 6,
		"up" : 4
	}
}

var controller_type : String = "keyboard"

@onready var sprite_2d: Sprite2D = $Sprite2D



func _ready() -> void:
	visible = false
	Input.joy_connection_changed.connect(_device_changed)
	Preferences.dismissed.connect(refresh_hint)
	Messages.input_hint_changed.connect( _on_hint_changed )
	pass


func _input( event : InputEvent ) -> void:
	if event is InputEventMouseButton or event is InputEventKey:
		controller_type = "keyboard"
	elif event is InputEventJoypadButton:
		get_controller_type( event.device )
	if visible: refresh_hint()
	pass



func get_controller_type( device_id : int ) -> void:
	var n : String = Input.get_joy_name( device_id ).to_lower()
	
	if "xbox" in n:
		controller_type = "xbox"
	elif "playstation" in n or "ps" in n or "dualsense" in n:
		controller_type = "playstation"
	elif "nintendo" in n or "switch" in n:
		#controller_type = "nintendo"
		controller_type = "xbox"
	else:
		controller_type = "unknown"
	
	# Keep listening when switching between gamepad and keyboard.
	pass



var active_hint := ""
func _device_changed(_id: int, connected: bool) -> void:
	if not connected:
		controller_type="keyboard"
		refresh_hint()

func refresh_hint() -> void:
	sprite_2d.visible=not (controller_type=="keyboard" and active_hint=="interact" and Preferences.custom.has("action"))
	sprite_2d.frame=HINT_MAP[controller_type].get(active_hint,0)
	queue_redraw()

func _draw() -> void:
	if sprite_2d.visible:return
	var font=preload("res://general/fonts/alagard.ttf")
	var text=str(Preferences.key_name("action"))
	var w=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x+8
	var at=sprite_2d.position
	draw_rect(Rect2(at-Vector2(w*.5,7),Vector2(w,14)),Color("160f16ea"))
	draw_string(font,at+Vector2(-w*.5,4),text,HORIZONTAL_ALIGNMENT_CENTER,w,10,Color("ffe4b4"))

func _on_hint_changed( hint : String ) -> void:
	active_hint=hint
	if hint == "":
		visible = false
	else:
		visible = true 
		sprite_2d.frame = HINT_MAP[ controller_type ].get( hint, "0" )
	
	pass
