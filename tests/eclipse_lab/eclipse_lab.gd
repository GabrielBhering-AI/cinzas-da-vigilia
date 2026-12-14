extends Node2D
## Development-only scene: does not alter campaign scenes or write saves.
const A = "res://levels/02_dominio_do_eclipse/art/"
const B = "res://tests/eclipse_lab/art/"
const D = "res://environment/salao_trono_carmesim/decoracoes/"
const GATE = preload("res://levels/02_dominio_do_eclipse/morph_gate.gd")
const HAZARD = preload("res://levels/02_dominio_do_eclipse/aqueduct_spikes.gd")
const FLAME = preload("res://levels/02_dominio_do_eclipse/forge_ambient.gd")
const NAMES = ["Arcadas abertas", "Naves de pedra", "Nicho da cinza", "Colunata violeta", "Ruínas escalonadas", "Catedral em penumbra", "Vitrais carmesins", "Pórtico do eclipse", "Colunata da vigília", "Santuário de basalto", "Raízes nas ruínas", "Claustro em chamas", "Trono distante", "Galeria das relíquias", "Último pórtico"]
const ROLLS = ["Saltos de precisão", "Dentes alternados", "Espinhos retráteis", "Comportas rítmicas", "Poços de precisão", "Dupla cadência", "Fossos alternados", "Provação do Eclipse"]
var mode := 0
var variant := 0
var build: Node2D
var player: Player
var caption: Label
var time := 0.0
var hazards: Array[Dictionary] = []
var gates: Array[Dictionary] = []
var capturing := false
var floor_backup: PackedByteArray
var fill_backup: PackedByteArray
@onready var floor_layer: TileMapLayer = $LevelTileMaps/TileMapLayer_Piso
@onready var fill_layer: TileMapLayer = $LevelTileMaps/TileMapLayer_Preenchimento
func allows_test_room_retry() -> bool:
 return true
func _ready() -> void:
 floor_backup = floor_layer.tile_map_data
 fill_backup = fill_layer.tile_map_data
 var canvas := CanvasLayer.new()
 canvas.layer = 90
 add_child(canvas)
 caption = Label.new()
 caption.position = Vector2(8,239)
 caption.size = Vector2(464,28)
 caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 caption.add_theme_font_override("font", preload("res://general/fonts/alagard.ttf"))
 caption.add_theme_font_size_override("font_size", 9)
 caption.add_theme_color_override("font_color", Color("f3d5a5"))
 caption.add_theme_color_override("font_outline_color",Color("170e1b"))
 caption.add_theme_constant_override("outline_size", 3)
 canvas.add_child(caption)
 call_deferred("init_player")
func init_player() -> void:
 for i in range(60):
  player = get_tree().get_first_node_in_group("Player") as Player
  if is_instance_valid(player): break
  await get_tree().process_frame
 if not is_instance_valid(player): return
 player.progression_test_mode=true
 player.morph_roll = true
 player.double_jump = true
 player.dash = true
 player.dash_upgrade = true
 var cam := player.get_node("Camera2D") as Camera2D
 cam.limit_left=0; cam.limit_top=0; cam.limit_right=768; cam.limit_bottom=384
 cam.zoom=Vector2.ONE; cam.enabled=true; cam.make_current()
 show_design(int(get_tree().root.get_meta("cv_lab_mode",0)),int(get_tree().root.get_meta("cv_lab_variant",0)))
func _exit_tree() -> void:
 if is_instance_valid(player): player.progression_test_mode=false
func _input(event: InputEvent) -> void:
 if not event is InputEventKey or not event.pressed or event.echo: return
 match event.physical_keycode:
  KEY_F8: show_design(1-mode,0)
  KEY_F10: show_design(mode,variant+1)
  KEY_F11: show_design(mode,variant-1)
  KEY_F6: show_design(mode,variant)
  _: return
 get_viewport().set_input_as_handled()
func show_design(m: int, index: int) -> void:
 mode=m; variant=posmod(index,NAMES.size() if m==0 else ROLLS.size())
 get_tree().root.set_meta("cv_lab_mode",mode);get_tree().root.set_meta("cv_lab_variant",variant)
 if is_instance_valid(build):
  remove_child(build); build.queue_free()
 build=Node2D.new(); build.name="Variante";add_child(build)
 hazards.clear();gates.clear();time=0.0
 floor_layer.tile_map_data=floor_backup;fill_layer.tile_map_data=fill_backup
 if mode==0: architecture(variant)
 else: challenge(variant)
 caption.text = "%s %02d / %02d  •  %s\nF8 estilo  •  F10 próximo  •  F11 anterior  •  F6 reiniciar" % ["ARQUITETURA" if mode==0 else "MORPH ROLL",variant+1,NAMES.size() if mode==0 else ROLLS.size(),NAMES[variant] if mode==0 else ROLLS[variant]]
 if is_instance_valid(player):
  player.reset_after_death()
  player.morph_roll=true;player.double_jump=true;player.dash=true;player.dash_upgrade=true
  player.global_position=Vector2(384 if mode==0 else 150,261)
  player.velocity=Vector2.ZERO
  player.respawn_grace_remaining=0.0
  (player.get_node("Camera2D") as Camera2D).reset_smoothing()
func sprite(path:String, p:Vector2, sc:Vector2=Vector2.ONE, z:int=-6, tint:Color=Color.WHITE) -> Sprite2D:
 var n:=Sprite2D.new();n.texture=load(path);n.centered=false;n.position=p;n.scale=sc;n.z_index=z;n.modulate=tint;n.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST;build.add_child(n);return n
func patch(path:String,r:Rect2,z:int=-8,tint:Color=Color.WHITE) -> TextureRect:
 var n:=TextureRect.new(); n.texture=load(path); n.position=r.position;n.size=r.size;n.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;n.stretch_mode=TextureRect.STRETCH_TILE;n.mouse_filter=Control.MOUSE_FILTER_IGNORE;n.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST;n.z_index=z;n.modulate=tint;build.add_child(n);return n
func arch(x:float, floor_y:float=262.0, kind:int=0, sc:float=1.0) -> void:
 var paths=["arch_stone_168_168.png","arch_veins_168_168.png","arch_inferno_168_168.png"]
 sprite(A+paths[kind],Vector2(x,floor_y-168*sc),Vector2(sc,sc),-5)
func bay(x:float,style:int,glass:String="",kind:int=0,sc:float=1.0) -> void:
 var top:=262-168*sc
 sprite(B+"back%d.png"%style,Vector2(x,top),Vector2(sc,sc),-10)
 if not glass.is_empty(): sprite(D+"vitral_"+glass+".png",Vector2(x+50*sc,top+28*sc),Vector2(.48*sc,.39*sc),-8,Color(.83,.77,.85))
 arch(x,262,kind,sc)
func column(x:float,theme:String="blood",height:float=206.0) -> void:
 sprite(D+"coluna_"+theme+".png",Vector2(x,262-height),Vector2(.46,height/565.0),-4)
func banner(x:float,y:float,theme:String="") -> void:
 if theme.is_empty():sprite(A+"aqueduct_banner.png",Vector2(x,y),Vector2.ONE,-3)
 else:sprite(D+"bandeira_"+theme+".png",Vector2(x,y),Vector2(.38,.38),-3)
func flame(x:float,theme:String="blood") -> void:
 sprite(D+"braseiro_"+theme+".png",Vector2(x-22,207),Vector2(.5,.5),-2)
 var fx:=Node2D.new();fx.set_script(FLAME);fx.position=Vector2(x,207);fx.z_index=-1;build.add_child(fx)
func pointed(x:float,w:float,theme:String,back:bool=false) -> void:
 if back: patch(B+"wall2.png",Rect2(x,62,w,200),-12)
 column(x,theme,200);column(x+w-39,theme,200)
 sprite(D+"arco_"+theme+".png",Vector2(x+12,62),Vector2((w-24)/211.0,.65),-6)
func architecture(v:int) -> void:
 match v:
  0:
   for x in [128,306,484]:arch(x);banner(x+10,129)
  1:
   for x in [140,306,472]:bay(x,0)
   flame(296);flame(462)
  2:
   arch(122,262,0,.92);bay(297,3,"blood",1,1.18);arch(522,262,0,.92)
   flame(280);flame(494)
  3:
   for x in [145,306,467]:
    pointed(x,144,"violeta");banner(x+53,78,"violeta")
  4:
   arch(145,262,0,.83);arch(305,262,1,1.17);arch(504,262,0,.83)
   patch(B+"wall1.png",Rect2(115,245,540,17),-7)
   patch(B+"trim.png",Rect2(115,245,540,6),-6)
  5:
   pointed(145,235,"violeta",true);pointed(380,235,"violeta",true)
   for x in [239,474]:sprite(D+"vitral_violeta.png",Vector2(x,102),Vector2(.5,.43),-8)
   flame(385,"violeta")
  6:
   for x in [130,306,482]:bay(x,1,"blood",0)
   banner(290,110,"blood");banner(466,110,"blood")
  7:
   pointed(245,278,"blood");bay(118,3,"",0,.8);bay(535,3,"",0,.8)
   banner(335,91,"blood");flame(260);flame(508)
  8:
   for x in [125,260,395,530]:column(x,"blood",185)
   patch(B+"trim.png",Rect2(115,70,470,13),-4)
   for x in [190,325,460]:banner(x,83)
  9:
   for x in [140,306,472]:bay(x,2,"",0)
   pointed(280,208,"violeta");flame(266,"violeta");flame(502,"violeta")
  10:
   for x in [132,306,480]:
    bay(x,4,"",2);sprite(A+"corrupt_root.png",Vector2(x+5,212),Vector2(1.1,1.1),-3)
   flame(296);flame(472)
  11:
   pointed(125,174,"blood",true);pointed(299,174,"blood",true);pointed(473,174,"blood",true)
   for x in [212,386,560]:flame(x)
  12:
   pointed(212,344,"violeta",true)
   sprite(D+"trono_violeta.png",Vector2(350,134),Vector2(.56,.52),-7,Color(.76,.65,.85))
   arch(110,262,0,.85);arch(534,262,0,.85)
  13:
   for x in [130,306,482]:
    bay(x,5,"",1);banner(x+55,124,"blood")
   for x in [130,306,482]:sprite(A+"aqueduct_lantern.png",Vector2(x+110,135),Vector2.ONE,-2)
  14:
   bay(126,1,"blood",1,.94);bay(486,2,"violeta",0,.94)
   pointed(272,220,"violeta");flame(260);flame(508,"violeta")
func solid(r:Rect2, texture:String="", z:int=-2) -> StaticBody2D:
 var body:=StaticBody2D.new(); body.position=r.get_center();body.collision_layer=1;body.collision_mask=0;build.add_child(body)
 var shape:=RectangleShape2D.new();shape.size=r.size;var c:=CollisionShape2D.new();c.shape=shape;body.add_child(c)
 if not texture.is_empty():
  var n:=TextureRect.new();n.texture=load(texture);n.position=-r.size/2;n.size=r.size;n.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;n.stretch_mode=TextureRect.STRETCH_TILE;n.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST;n.mouse_filter=Control.MOUSE_FILTER_IGNORE;n.z_index=z;body.add_child(n)
 return body
func gate(x:float) -> void:
 var b:=StaticBody2D.new();b.position=Vector2(x,241);b.collision_layer=1;b.collision_mask=0;b.set_script(GATE)
 var c:=CollisionShape2D.new();c.name="CollisionShape2D";var sh:=RectangleShape2D.new();sh.size=Vector2(4,42);c.shape=sh;b.add_child(c);build.add_child(b)
func spike(x:float,ceil:bool=false, moving:bool=false,phase:float=0.0) -> void:
 var a:=Area2D.new();a.position=Vector2(x,220 if ceil else 262);a.collision_layer=0;a.collision_mask=16;a.monitorable=false;a.set_script(HAZARD);a.set("damage",1.0);build.add_child(a)
 var art:=Sprite2D.new();art.texture=load(A+"roll_vaults/espinho_esfera.png");art.centered=false;art.position=Vector2(-8,0 if ceil else -12);art.flip_v=ceil;art.z_index=3;art.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST;a.add_child(art)
 var c:=CollisionShape2D.new();var sh:=RectangleShape2D.new();sh.size=Vector2(12,9);c.shape=sh;c.position=Vector2(0,4.5 if ceil else -4.5);a.add_child(c)
 if moving: hazards.append({"node":a,"base":a.position.y,"phase":phase,"ceil":ceil,"shape":c})
func shutter(x:float,phase:float) -> void:
 var b:=solid(Rect2(x-6,178,12,40),B+"wall5.png",1)
 var cap:=Sprite2D.new();cap.texture=load(B+"trim.png");cap.centered=false;cap.position=Vector2(-8,12);cap.z_index=2;b.add_child(cap)
 gates.append({"node":b,"phase":phase,"base":b.position.y})
func pit(x:int) -> void:
 # Remove the original collision and fill cells from the actual TileMapLayers.
 var col:=int(x/32)
 for cell in floor_layer.get_used_cells():
  if cell.x==col:floor_layer.erase_cell(cell)
 for cell in fill_layer.get_used_cells():
  if cell.x==col:fill_layer.erase_cell(cell)
 solid(Rect2(x,304,32,80),B+"wall3.png",0)
 patch(B+"trim.png",Rect2(x,304,32,13),1)
 var a:=Area2D.new();a.position=Vector2(x+16,304);a.collision_layer=0;a.collision_mask=16;a.monitorable=false;a.set_script(HAZARD);a.set("damage",2.0);build.add_child(a)
 var art:=Sprite2D.new();art.texture=load(A+"inferno_spike_native.png");art.centered=false;art.position=Vector2(-16,-25);art.z_index=3;a.add_child(art)
 var shape:=RectangleShape2D.new();shape.size=Vector2(28,21);var c:=CollisionShape2D.new();c.shape=shape;c.position=Vector2(0,-10.5);a.add_child(c)
func challenge(v:int) -> void:
 # Clearance is never above 42px. Sphere diameter 24, standing capsule 46.
 # Solid ceiling extends above the jumpable area, so players cannot go over it.
 var mat:=B+"wall%d.png"%([0,1,2,3,5,0,4,3][v])
 solid(Rect2(192,-160,384,380),mat,-8)
 # An architectural cornice, rather than individual unsupported blocks.
 patch(B+"trim.png",Rect2(192,207,384,13),-1)
 # Real morph gates at both openings also reject crouched human.
 gate(194);gate(574)
 arch(122,262,0,.70);arch(546,262,0,.70)
 match v:
  0:
   for x in [192,320,448]:
    sprite(A+"arch_stone_168_168.png",Vector2(x,70),Vector2(.87,.82),-6)
   for x in [260,350,440,520]:spike(x)
  1:
   for x in [200,328,456]:
    sprite(D+"coluna_blood.png",Vector2(x,-6),Vector2(.37,.38),-5)
    sprite(D+"arco_blood.png",Vector2(x+14,47),Vector2(.54,.57),-6)
   for x in [248,348,448]:spike(x)
   for x in [298,398,498]:spike(x,true)
  2:
   for x in [204,332,460]:
    sprite(B+"back2.png",Vector2(x,58),Vector2(.72,.88),-7)
    sprite(D+"vitral_violeta.png",Vector2(x+38,96),Vector2(.33,.28),-6)
    sprite(A+"arch_stone_168_168.png",Vector2(x,58),Vector2(.72,.88),-5)
   for i in range(5):spike(248+i*68,false,true,i*.33)
  3:
   for x in [260,338,416,494]:
    patch(B+"wall5.png",Rect2(x-13,80,26,127),-5)
    sprite(A+"chain.png",Vector2(x-3,115),Vector2.ONE,-4)
   for i in range(4):shutter(260+i*78,i*.35)
  4:
   for x in [192,320,448]:
    sprite(A+"arch_stone_168_168.png",Vector2(x,75),Vector2(.87,.79),-5)
   pit(288);pit(416)
   spike(370);spike(516)
  5:
   for x in [204,332,460]:
    sprite(A+"arch_veins_168_168.png",Vector2(x,58),Vector2(.76,.88),-5)
    sprite(D+"bandeira_blood.png",Vector2(x+37,99),Vector2(.31,.31),-4)
   for i in range(4):
    spike(246+i*86,false,true,i*.42);spike(287+i*86,true,true,i*.42+.5)
  6:
   for x in [200,328,456]:
    sprite(D+"arco_violeta.png",Vector2(x,78),Vector2(.55,.77),-5)
    sprite(D+"coluna_violeta.png",Vector2(x,-8),Vector2(.38,.38),-4)
    sprite(A+"corrupt_root.png",Vector2(x+17,175),Vector2.ONE,-3)
   pit(320);pit(448)
   for i in range(3):spike(270+i*112,true,true,i*.43)
  7:
   for x in [192,320,448]:
    sprite(A+"arch_inferno_168_168.png",Vector2(x,66),Vector2(.87,.84),-5)
   spike(250);shutter(306,.0);spike(364,false,true,.45);spike(415,true);shutter(470,.65);spike(530)
 # Continuous paving respects the actual pits; it is not a floating sprite bridge.
 for x in range(192,576,32):
  if (v==4 and x in [288,416]) or (v==6 and x in [320,448]):continue
  patch(B+"trim.png",Rect2(x,262,32,13),2)
func _physics_process(delta:float) -> void:
 time+=delta
 if mode==1 and is_instance_valid(player):
  if player.position.y>390 and player.hp>0: player.die()
  if player.position.x>600 and player.hp>0:
   caption.text="%s  •  Travessia concluída!\nF10 próximo  •  F11 anterior  •  F6 reiniciar"%ROLLS[variant]
 for h in hazards:
  var q:float=fposmod(time*.55+float(h.phase),1.0)
  var amount:=smoothstep(0.12,0.27,q)*(1.0-smoothstep(.68,.83,q))
  var a:Area2D=h.node;a.position.y=float(h.base)+(-1.0 if h.ceil else 1.0)*12*(1-amount)
  h.shape.set_deferred("disabled",amount<.22)
 for g in gates:
  var q:float=fposmod(time*.45+float(g.phase),1.0)
  var down:=smoothstep(.18,.34,q)*(1.0-smoothstep(.60,.78,q))
  var b:StaticBody2D=g.node;b.position.y=float(g.base)+down*43
