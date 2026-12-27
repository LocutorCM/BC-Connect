extends CharacterBody3D
signal killed
var hp=100
var target: Node3D
var wait=0.0
var gravity: float=ProjectSettings.get_setting("physics/3d/default_gravity")
func _ready():
 var c=CollisionShape3D.new(); var s=CapsuleShape3D.new(); s.radius=0.38; s.height=1.8; c.shape=s; add_child(c)
 var m=MeshInstance3D.new(); var cm=CapsuleMesh.new(); cm.radius=0.38; cm.height=1.8; m.mesh=cm; m.position.y=0.9
 var mat=StandardMaterial3D.new(); mat.albedo_color=Color(0.38,0.12,0.1); m.material_override=mat; add_child(m)
func _physics_process(delta):
 if not is_instance_valid(target): return
 if not is_on_floor(): velocity.y-=gravity*delta
 var v=target.global_position-global_position; v.y=0
 if v.length()>1.4:
  var d=v.normalized(); velocity.x=d.x*1.8; velocity.z=d.z*1.8; look_at(Vector3(target.global_position.x,global_position.y,target.global_position.z))
 else:
  velocity.x=0; velocity.z=0; wait-=delta
  if wait<=0: target.take_damage(9); wait=0.9
 move_and_slide()
func take_damage(n):
 hp-=n
 if hp<=0: killed.emit(); queue_free()
