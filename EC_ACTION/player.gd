extends CharacterBody3D
signal health_changed(value: int)
signal ammo_changed(current: int, reserve: int)
signal died
var health:=100
var ammo:=30
var reserve:=120
var camera: Camera3D
var ray: RayCast3D
var move_touch:=Vector2.ZERO
var firing:=false
var cooldown:=false
var reloading:=false
var pitch:=0.0
var gravity:float=ProjectSettings.get_setting("physics/3d/default_gravity")
func _ready():
 var c=CollisionShape3D.new()
 var s=CapsuleShape3D.new()
 s.radius=0.34
 s.height=1.8
 c.shape=s
 add_child(c)
 var pivot=Node3D.new()
 pivot.position.y=0.62
 add_child(pivot)
 camera=Camera3D.new()
 camera.current=true
 camera.fov=82
 pivot.add_child(camera)
 ray=RayCast3D.new()
 ray.target_position=Vector3(0,0,-85)
 ray.enabled=true
 camera.add_child(ray)
 health_changed.emit(health)
 ammo_changed.emit(ammo,reserve)
func _input(e):
 if e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
  _look(e.relative)
 elif e is InputEventScreenDrag and e.position.x>get_viewport().get_visible_rect().size.x*0.38:
  _look(e.relative)
 elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
  Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
 elif e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
  Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
func _look(v):
 rotate_y(-v.x*0.0024)
 pitch=clamp(pitch-v.y*0.0024,-1.28,1.28)
 camera.rotation.x=pitch
func _physics_process(delta):
 if not is_on_floor(): velocity.y-=gravity*delta
 var keys=Vector2(Input.get_action_strength("move_right")-Input.get_action_strength("move_left"),Input.get_action_strength("move_back")-Input.get_action_strength("move_forward"))
 var axes=move_touch if move_touch.length()>0.08 else keys
 var d=(transform.basis*Vector3(axes.x,0,axes.y)).normalized()
 velocity.x=d.x*5.2 if d.length()>0.01 else move_toward(velocity.x,0,30*delta)
 velocity.z=d.z*5.2 if d.length()>0.01 else move_toward(velocity.z,0,30*delta)
 if Input.is_action_just_pressed("jump"): jump()
 move_and_slide()
 if (firing or Input.is_action_pressed("fire")) and not cooldown: shoot()
 if Input.is_action_just_pressed("reload"): reload_weapon()
func set_move(v): move_touch=v.limit_length(1)
func set_firing(v): firing=v
func jump():
 if is_on_floor(): velocity.y=4.7
func shoot():
 if ammo<=0 or reloading: return
 cooldown=true
 ammo-=1
 ammo_changed.emit(ammo,reserve)
 ray.force_raycast_update()
 if ray.is_colliding():
  var hit=ray.get_collider()
  if hit and hit.has_method("take_damage"): hit.take_damage(34)
 await get_tree().create_timer(0.115).timeout
 cooldown=false
func reload_weapon():
 if reloading or ammo>=30 or reserve<=0: return
 reloading=true
 await get_tree().create_timer(1.35).timeout
 var n=min(30-ammo,reserve)
 ammo+=n
 reserve-=n
 ammo_changed.emit(ammo,reserve)
 reloading=false
func take_damage(n):
 health=max(0,health-n)
 health_changed.emit(health)
 if health==0: died.emit()
