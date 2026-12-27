extends CharacterBody3D
signal health_changed(value)
signal ammo_changed(value, reserve)
signal died
var health=100
var ammo=30
var reserve=120
var camera: Camera3D
var ray: RayCast3D
var firing=false
var cooldown=false
var gravity: float=ProjectSettings.get_setting("physics/3d/default_gravity")
func _ready():
 var c=CollisionShape3D.new(); var s=CapsuleShape3D.new(); s.radius=0.35; s.height=1.8; c.shape=s; add_child(c)
 var pivot=Node3D.new(); pivot.position.y=0.6; add_child(pivot)
 camera=Camera3D.new(); camera.current=true; camera.fov=78; pivot.add_child(camera)
 ray=RayCast3D.new(); ray.target_position=Vector3(0,0,-75); camera.add_child(ray)
 health_changed.emit(health); ammo_changed.emit(ammo,reserve)
func _unhandled_input(e):
 if e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
  rotate_y(-e.relative.x*0.002); camera.rotate_x(-e.relative.y*0.002); camera.rotation.x=clamp(camera.rotation.x,-1.3,1.3)
 if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT: Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
 if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
func _physics_process(delta):
 if not is_on_floor(): velocity.y-=gravity*delta
 var v=Vector2(Input.get_action_strength("right")-Input.get_action_strength("left"),Input.get_action_strength("back")-Input.get_action_strength("forward"))
 var d=(transform.basis*Vector3(v.x,0,v.y)).normalized()
 velocity.x=d.x*5.0; velocity.z=d.z*5.0
 move_and_slide()
 if (Input.is_action_pressed("fire") or firing) and not cooldown: shoot()
 if Input.is_action_just_pressed("reload"): reload_gun()
func set_firing(v): firing=v
func shoot():
 if ammo<=0: return
 cooldown=true; ammo-=1; ammo_changed.emit(ammo,reserve); ray.force_raycast_update()
 if ray.is_colliding() and ray.get_collider().has_method("take_damage"): ray.get_collider().take_damage(34)
 await get_tree().create_timer(0.13).timeout; cooldown=false
func reload_gun():
 if ammo>=30 or reserve<=0: return
 await get_tree().create_timer(1.3).timeout
 var n=min(30-ammo,reserve); ammo+=n; reserve-=n; ammo_changed.emit(ammo,reserve)
func take_damage(n):
 health=max(0,health-n); health_changed.emit(health)
 if health==0: died.emit()
