extends Node3D
const PLAYER=preload("res://player.gd")
const ENEMY=preload("res://enemy.gd")
const JOYSTICK=preload("res://joystick.gd")
var player:CharacterBody3D
var wave:=0
var alive:=0
var score:=0
var finished:=false
var hud:CanvasLayer
var labels={}
var banner:Label
func _ready():
 _world()
 player=CharacterBody3D.new()
 player.set_script(PLAYER)
 player.position=Vector3(0,1,9)
 add_child(player)
 player.health_changed.connect(func(v):labels.health.text="SALUD %03d"%v)
 player.ammo_changed.connect(func(a,r):labels.ammo.text="%02d / %03d"%[a,r])
 player.died.connect(_dead)
 _ui()
 _menu()
func _world():
 var w=WorldEnvironment.new()
 var e=Environment.new()
 e.background_mode=Environment.BG_SKY
 var sky=Sky.new()
 var sm=ProceduralSkyMaterial.new()
 sm.sky_top_color=Color(0.025,0.045,0.075)
 sm.sky_horizon_color=Color(0.24,0.29,0.32)
 sm.ground_bottom_color=Color(0.035,0.04,0.045)
 sm.ground_horizon_color=Color(0.18,0.2,0.21)
 sky.sky_material=sm
 e.sky=sky
 e.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
 e.ambient_light_energy=0.65
 e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 e.fog_enabled=true
 e.fog_light_color=Color(0.28,0.32,0.35)
 e.fog_density=0.012
 w.environment=e
 add_child(w)
 var sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-42,-32,0)
 sun.light_energy=1.25
 sun.shadow_enabled=true
 add_child(sun)
 var floor=StaticBody3D.new()
 var fm=MeshInstance3D.new()
 var plane=PlaneMesh.new()
 plane.size=Vector2(56,56)
 fm.mesh=plane
 var gm=StandardMaterial3D.new()
 gm.albedo_color=Color(0.12,0.14,0.145)
 gm.roughness=1
 fm.material_override=gm
 floor.add_child(fm)
 var fc=CollisionShape3D.new()
 var fs=BoxShape3D.new()
 fs.size=Vector3(56,0.25,56)
 fc.shape=fs
 fc.position.y=-0.13
 floor.add_child(fc)
 add_child(floor)
 for p in [Vector3(5,0,-5),Vector3(-6,0,-7),Vector3(7,0,6),Vector3(-7,0,5),Vector3(0,0,-12),Vector3(12,0,0),Vector3(-12,0,0)]:
  _cover(p)
 for p in [Vector3(-9,5,-10),Vector3(10,5,9)]:
  var lamp=OmniLight3D.new()
  lamp.position=p
  lamp.light_color=Color(0.28,0.62,0.82)
  lamp.light_energy=1.8
  lamp.omni_range=11
  add_child(lamp)
func _cover(p):
 var b=StaticBody3D.new()
 b.position=p+Vector3(0,1,0)
 var m=MeshInstance3D.new()
 var box=BoxMesh.new()
 box.size=Vector3(3.2,2,2.2)
 m.mesh=box
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color(0.19,0.22,0.23)
 mat.metallic=0.28
 mat.roughness=0.82
 m.material_override=mat
 b.add_child(m)
 var c=CollisionShape3D.new()
 var sh=BoxShape3D.new()
 sh.size=box.size
 c.shape=sh
 b.add_child(c)
 add_child(b)
func _ui():
 hud=CanvasLayer.new()
 add_child(hud)
 var root=Control.new()
 root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 hud.add_child(root)
 labels.wave=_label(root,"OLEADA 00",Vector2(22,18),23)
 labels.score=_label(root,"PUNTOS 0000",Vector2(22,50),17)
 labels.health=_label(root,"SALUD 100",Vector2(22,78),17)
 labels.ammo=_label(root,"30 / 120",Vector2(-170,-55),22)
 labels.ammo.anchor_left=1
 labels.ammo.anchor_right=1
 labels.ammo.anchor_top=1
 labels.ammo.anchor_bottom=1
 banner=_label(root,"EC ACTION",Vector2(0,18),18)
 banner.anchor_left=0.5
 banner.anchor_right=0.5
 banner.position.x=-72
 var cross=_label(root,"+",Vector2.ZERO,34)
 cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 cross.position=Vector2(-8,-22)
 var stick=Control.new()
 stick.set_script(JOYSTICK)
 stick.anchor_top=1
 stick.anchor_bottom=1
 stick.position=Vector2(25,-182)
 root.add_child(stick)
 stick.changed.connect(player.set_move)
 _hold(root,"DISPARAR",Vector2(-158,-108),Vector2(138,76),player.set_firing)
 _button(root,"RECARGAR",Vector2(-300,-84),Vector2(120,54),player.reload_weapon)
 _button(root,"SALTAR",Vector2(-164,-198),Vector2(105,54),player.jump)
func _label(parent,t,pos,size):
 var l=Label.new()
 l.text=t
 l.position=pos
 l.add_theme_font_size_override("font_size",size)
 l.add_theme_color_override("font_color",Color(0.88,0.95,1))
 parent.add_child(l)
 return l
func _button(parent,t,pos,sz,cb):
 var b=Button.new()
 b.text=t
 b.custom_minimum_size=sz
 b.anchor_left=1
 b.anchor_right=1
 b.anchor_top=1
 b.anchor_bottom=1
 b.position=pos
 parent.add_child(b)
 b.pressed.connect(cb)
func _hold(parent,t,pos,sz,cb):
 var b=Button.new()
 b.text=t
 b.custom_minimum_size=sz
 b.anchor_left=1
 b.anchor_right=1
 b.anchor_top=1
 b.anchor_bottom=1
 b.position=pos
 parent.add_child(b)
 b.button_down.connect(func():cb.call(true))
 b.button_up.connect(func():cb.call(false))
func _menu():
 var panel=PanelContainer.new()
 panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 panel.position=Vector2(-200,-115)
 panel.custom_minimum_size=Vector2(400,230)
 hud.add_child(panel)
 var col=VBoxContainer.new()
 panel.add_child(col)
 var title=Label.new()
 title.text="EC ACTION"
 title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 title.add_theme_font_size_override("font_size",32)
 col.add_child(title)
 var sub=Label.new()
 sub.text="FPS  •  SUPERVIVENCIA POR OLEADAS"
 sub.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 col.add_child(sub)
 var start=Button.new()
 start.text="JUGAR — MODO SIN INTERNET"
 start.custom_minimum_size.y=48
 col.add_child(start)
 start.pressed.connect(func():panel.queue_free();_wave())
 var msg=Label.new()
 msg.text="Multijugador LAN/Internet: siguiente fase."
 col.add_child(msg)
func _wave():
 if finished:return
 wave+=1
 alive=4+wave*2
 labels.wave.text="OLEADA %02d"%wave
 banner.text="¡SOBREVIVE!"
 for i in range(alive):
  var enemy=CharacterBody3D.new()
  enemy.set_script(ENEMY)
  var a=TAU*float(i)/float(alive)
  enemy.position=Vector3(cos(a)*17,1,sin(a)*17)
  enemy.target=player
  enemy.eliminated.connect(_killed)
  add_child(enemy)
func _killed():
 alive-=1
 score+=100
 labels.score.text="PUNTOS %04d"%score
 if alive<=0 and not finished:
  banner.text="OLEADA COMPLETADA"
  await get_tree().create_timer(2).timeout
  _wave()
func _dead():
 finished=true
 banner.text="FIN DE PARTIDA  •  %d PUNTOS"%score
 var b=Button.new()
 b.text="REINTENTAR"
 b.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 b.position=Vector2(-80,115)
 hud.add_child(b)
 b.pressed.connect(func():get_tree().reload_current_scene())
