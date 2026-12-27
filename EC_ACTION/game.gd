extends Node3D
const PLAYER=preload("res://player.gd")
const ENEMY=preload("res://enemy.gd")
var p: CharacterBody3D
var wave=0
var alive=0
var points=0
var ui: CanvasLayer
var labels={}
var banner: Label
func _ready():
 var env=WorldEnvironment.new(); var e=Environment.new(); e.background_mode=Environment.BG_COLOR; e.background_color=Color(0.02,0.03,0.045); e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color=Color(0.6,0.65,0.72); e.ambient_light_energy=0.7; env.environment=e; add_child(env)
 var sun=DirectionalLight3D.new(); sun.rotation_degrees=Vector3(-48,-25,0); add_child(sun)
 var floor=StaticBody3D.new(); var fm=MeshInstance3D.new(); var plane=PlaneMesh.new(); plane.size=Vector2(48,48); fm.mesh=plane; floor.add_child(fm); var fc=CollisionShape3D.new(); var fs=BoxShape3D.new(); fs.size=Vector3(48,0.2,48); fc.shape=fs; fc.position.y=-0.1; floor.add_child(fc); add_child(floor)
 for pos in [Vector3(5,1,-5),Vector3(-6,1,-7),Vector3(7,1,6),Vector3(-7,1,5)]:
  var b=StaticBody3D.new(); b.position=pos; var m=MeshInstance3D.new(); var box=BoxMesh.new(); box.size=Vector3(3,2,2); m.mesh=box; b.add_child(m); var c=CollisionShape3D.new(); var sh=BoxShape3D.new(); sh.size=box.size; c.shape=sh; b.add_child(c); add_child(b)
 p=CharacterBody3D.new(); p.set_script(PLAYER); p.position=Vector3(0,1,9); add_child(p); p.health_changed.connect(func(n): labels.health.text="SALUD "+str(n)); p.ammo_changed.connect(func(a,r): labels.ammo.text=str(a)+" / "+str(r)); p.died.connect(_game_over)
 _hud(); _menu()
func _hud():
 ui=CanvasLayer.new(); add_child(ui); var root=Control.new(); root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); ui.add_child(root)
 labels.wave=_label(root,"OLEADA 0",Vector2(22,18),23); labels.score=_label(root,"PUNTOS 0",Vector2(22,50),18); labels.health=_label(root,"SALUD 100",Vector2(22,78),18); labels.ammo=_label(root,"30 / 120",Vector2(-150,-55),22); labels.ammo.anchor_left=1; labels.ammo.anchor_right=1; labels.ammo.anchor_top=1; labels.ammo.anchor_bottom=1
 banner=_label(root,"EC ACTION",Vector2(0,20),18); banner.anchor_left=0.5; banner.anchor_right=0.5; banner.position.x=-70
 var cross=_label(root,"+",Vector2(0,0),34); cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER); cross.position=Vector2(-8,-22)
 var shoot=Button.new(); shoot.text="DISPARAR"; shoot.custom_minimum_size=Vector2(130,72); shoot.anchor_left=1; shoot.anchor_right=1; shoot.anchor_top=1; shoot.anchor_bottom=1; shoot.position=Vector2(-150,-105); root.add_child(shoot); shoot.button_down.connect(func():p.set_firing(true)); shoot.button_up.connect(func():p.set_firing(false))
 _button(root,"RECARGAR",Vector2(-280,-80),Vector2(115,52),p.reload_gun)
func _label(parent,text_value,pos,size):
 var l=Label.new(); l.text=text_value; l.position=pos; l.add_theme_font_size_override("font_size",size); l.add_theme_color_override("font_color",Color(0.9,0.95,1)); parent.add_child(l); return l
func _button(parent,caption,pos,size,callable):
 var b=Button.new(); b.text=caption; b.custom_minimum_size=size; b.anchor_left=1; b.anchor_right=1; b.anchor_top=1; b.anchor_bottom=1; b.position=pos; parent.add_child(b); b.pressed.connect(callable)
func _menu():
 var panel=PanelContainer.new(); panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER); panel.position=Vector2(-180,-90); panel.custom_minimum_size=Vector2(360,180); ui.add_child(panel); var col=VBoxContainer.new(); panel.add_child(col)
 var title=Label.new(); title.text="EC ACTION · SUPERVIVENCIA"; title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; col.add_child(title)
 var start=Button.new(); start.text="JUGAR SIN INTERNET"; col.add_child(start); start.pressed.connect(func():panel.queue_free(); _next_wave())
 var info=Label.new(); info.text="Modo LAN/Internet: pendiente de sincronización multiplayer."; info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; col.add_child(info)
func _next_wave():
 wave+=1; alive=3+wave*2; labels.wave.text="OLEADA "+str(wave); banner.text="¡SOBREVIVE!"
 for i in range(alive):
  var z=CharacterBody3D.new(); z.set_script(ENEMY); var a=TAU*float(i)/float(alive); z.position=Vector3(cos(a)*15,1,sin(a)*15); z.target=p; z.move_speed=1.5+wave*0.07; z.killed.connect(_enemy_down); add_child(z)
func _enemy_down():
 alive-=1; points+=100; labels.score.text="PUNTOS "+str(points)
 if alive<=0: banner.text="OLEADA SUPERADA"; await get_tree().create_timer(2.0).timeout; _next_wave()
func _game_over():
 banner.text="FIN DE PARTIDA · "+str(points)+" PUNTOS"
 var b=Button.new(); b.text="REINICIAR"; b.set_anchors_and_offsets_preset(Control.PRESET_CENTER); b.position=Vector2(-70,100); ui.add_child(b); b.pressed.connect(func():get_tree().reload_current_scene())
