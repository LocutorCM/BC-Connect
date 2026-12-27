# EC ACTION procedural art generator for Blender 3.6+ / 4.x.
# Produces source .blend and FBX assets. Run:
# blender -b -P Tools/Art/generate_ec_action_assets.py -- --output build/ec-action-art
import bpy, math, os, sys, random
from mathutils import Vector
from math import radians

args = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
def arg(name, default):
    return args[args.index(name)+1] if name in args else default
OUT = os.path.abspath(arg("--output", "build/ec-action-art"))
os.makedirs(OUT, exist_ok=True)
random.seed(20261226)

bpy.ops.object.select_all(action="SELECT"); bpy.ops.object.delete(use_global=False)
for datablocks in (bpy.data.materials, bpy.data.meshes, bpy.data.curves, bpy.data.cameras, bpy.data.lights, bpy.data.armatures, bpy.data.actions):
    pass

def make_pbr(name, base, rough=0.8, metallic=0.0, tex=False):
    m=bpy.data.materials.new(name); m.diffuse_color=(*base,1); m.use_nodes=True
    bs=m.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value=(*base,1)
    bs.inputs["Roughness"].default_value=rough
    bs.inputs["Metallic"].default_value=metallic
    if tex:
        size=256
        img=bpy.data.images.new(name+"_BaseColor", width=size, height=size, alpha=False)
        pix=[]
        for y in range(size):
            for x in range(size):
                n=random.uniform(-0.055,0.055)
                # broad concrete streaks and subtle pitting
                streak=0.035*math.sin(y*0.11 + math.sin(x*0.035)*2.0)
                p=max(0.0,min(1.0,1.0+n+streak))
                pix.extend((base[0]*p,base[1]*p,base[2]*p,1.0))
        img.pixels.foreach_set(pix); img.filepath_raw=os.path.join(OUT,name+"_BaseColor.png"); img.file_format="PNG"; img.save()
        node=m.node_tree.nodes.new("ShaderNodeTexImage"); node.image=img
        m.node_tree.links.new(node.outputs["Color"],bs.inputs["Base Color"])
        rough_img=bpy.data.images.new(name+"_Roughness",width=size,height=size,alpha=False)
        rp=[]
        for y in range(size):
            for x in range(size):
                v=max(0.35,min(1.0,rough+random.uniform(-0.12,0.12)))
                rp.extend((v,v,v,1.0))
        rough_img.pixels.foreach_set(rp); rough_img.filepath_raw=os.path.join(OUT,name+"_Roughness.png"); rough_img.file_format="PNG"; rough_img.save()
        rn=m.node_tree.nodes.new("ShaderNodeTexImage"); rn.image=rough_img
        m.node_tree.links.new(rn.outputs["Color"],bs.inputs["Roughness"])
        normal_img=bpy.data.images.new(name+"_Normal",width=size,height=size,alpha=False)
        npix=[]
        for y in range(size):
            for x in range(size):
                nx=0.035*math.cos(x*0.19 + math.sin(y*0.05))
                ny=0.035*math.sin(y*0.17 + math.cos(x*0.04))
                nz=math.sqrt(max(0.0,1.0-nx*nx-ny*ny))
                npix.extend((0.5+nx*0.5,0.5+ny*0.5,0.5+nz*0.5,1.0))
        normal_img.pixels.foreach_set(npix); normal_img.filepath_raw=os.path.join(OUT,name+"_Normal.png"); normal_img.file_format="PNG"; normal_img.save()
        nn=m.node_tree.nodes.new("ShaderNodeTexImage"); nn.image=normal_img
        nm=m.node_tree.nodes.new("ShaderNodeNormalMap")
        m.node_tree.links.new(nn.outputs["Color"],nm.inputs["Color"])
        m.node_tree.links.new(nm.outputs["Normal"],bs.inputs["Normal"])
    return m

concrete=make_pbr("PBR_Weathered_Concrete",(0.31,0.34,0.35),0.92,0.02,True)
asphalt=make_pbr("PBR_Cracked_Asphalt",(0.095,0.115,0.125),0.96,0.0,True)
metal=make_pbr("PBR_Rusted_Metal",(0.19,0.16,0.12),0.68,0.72,True)
paint=make_pbr("PBR_Faded_Military_Paint",(0.19,0.25,0.20),0.78,0.22,True)
fabric=make_pbr("PBR_Tactical_Fabric",(0.095,0.12,0.095),0.94,0.0,True)
skin=make_pbr("PBR_Exposed_Skin",(0.29,0.19,0.14),0.82,0.0,True)
glass=make_pbr("PBR_Dirty_Glass",(0.045,0.09,0.11),0.22,0.55,False)
sand=make_pbr("PBR_Sandbag",(0.38,0.34,0.24),0.98,0.0,True)
rubber=make_pbr("PBR_Rubber",(0.035,0.04,0.04),0.92,0.0,False)
white=make_pbr("PBR_Road_Marking",(0.58,0.57,0.49),0.9,0.0,False)

def apply_mat(obj,mat):
    if obj.type=="MESH": obj.data.materials.append(mat)
    return obj
def bevel(obj, amount=0.08, segments=2):
    mod=obj.modifiers.new("Worn_Edges","BEVEL"); mod.width=amount; mod.segments=segments
def cube(name, loc, scale, mat, rot=0, edge=0.04):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=(0,0,rot))
    o=bpy.context.object; o.name=name; o.dimensions=scale; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    apply_mat(o,mat)
    if edge: bevel(o,min(edge,min(scale)*0.22),2)
    return o
def cyl(name,loc,radius,depth,mat,vertices=12,rot=None):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=loc, rotation=rot or (0,0,0))
    o=bpy.context.object; o.name=name; apply_mat(o,mat); bevel(o,0.025,2); return o
def uv(name,loc,scale,mat,segments=16,rings=8):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, location=loc)
    o=bpy.context.object; o.name=name; o.scale=scale; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); apply_mat(o,mat)
    for p in o.data.polygons: p.use_smooth=True
    return o
def join_export(name, objects, path):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        if o and o.name in bpy.data.objects: o.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    bpy.ops.object.join()
    merged=bpy.context.object; merged.name=name
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, apply_scale_options="FBX_SCALE_ALL", path_mode="COPY", embed_textures=True, add_leaf_bones=False, bake_anim=False)
    return merged

# --- Coastline survival arena: 120m x 120m, central asphalt road and ruined blocks.
env=[]
env.append(cube("Ground_120m",(0,0,-0.45),(120,120,0.9),asphalt,edge=0.0))
# broken road markings
for y in range(-52,58,12):
    env.append(cube("Centerline",(0,y,0.015),(0.22,5.0,0.025),white,edge=0.0))
# concrete sidewalks
for x in (-8.8,8.8):
    env.append(cube("Sidewalk",(x,0,0.05),(2.3,112,0.18),concrete,edge=0.05))
# perimeter blocks and damaged coastal buildings
building_specs=[
    (-25,-24,15,18,12),(-42,5,12,17,17),(-24,32,18,16,10),
    (27,-29,19,18,15),(43,2,13,20,20),(28,35,18,17,13),
    (-50,-42,12,13,8),(52,43,12,14,9)
]
for bi,(x,y,w,d,h) in enumerate(building_specs):
    base=cube("Ruined_Building_%02d"%bi,(x,y,h/2),(w,d,h),concrete,rot=random.uniform(-0.08,0.08),edge=0.12); env.append(base)
    # exposed floors / roof parapets and window recesses
    for floor in range(1,max(2,int(h//3))):
        z=floor*3.0
        env.append(cube("Broken_Floor",(x,y,z),(w+0.15,d+0.15,0.18),metal,edge=0.02))
    for side in (-1,1):
        for k in range(max(2,int(w//3))):
            wx=x+(k-(int(w//3)-1)/2)*2.8
            env.append(cube("Window_Dark_Glass",(wx,y+side*(d/2+0.025),random.uniform(2,h-1)),(1.35,0.06,1.55),glass,edge=0.01))
    # damage scars and roof clutter
    for _ in range(5):
        env.append(cube("Rubble_On_Roof",(x+random.uniform(-w*.4,w*.4),y+random.uniform(-d*.4,d*.4),h+0.35),(random.uniform(.4,1.8),random.uniform(.5,1.6),random.uniform(.3,.8)),concrete,rot=random.random()*3,edge=.04))
# containers and military cover
for x,y,rot in [(-13,-32,0.0),(14,25,0.12),(-18,18,0.0),(19,-12,0.0)]:
    env.append(cube("Shipping_Container",(x,y,1.3),(2.6,10.5,2.6),metal,rot=rot,edge=.08))
    for z in range(0,6):
        env.append(cube("Container_Rib",(x,y-4.7+z*1.85,1.3),(2.72,.075,2.55),paint,rot=rot,edge=.015))
for x,y in [(-5,-18),(5,18),(-5,38),(5,-40)]:
    for n in range(4):
        env.append(cube("Sandbag",(x+random.uniform(-.1,.1),y+n*.55,.35+n*.05),(1.9,.62,.55),sand,edge=.12))
# concrete jersey barriers
for x,y,rot in [(-7,-6,0),(7,7,0),(-6,30,0),(6,-28,0)]:
    env.append(cube("Jersey_Barrier",(x,y,.55),(1.0,5.0,1.1),concrete,rot=rot,edge=.18))
# street lights and poles
for x,y in [(-12,-45),(12,-10),(-12,25),(12,48)]:
    env.append(cyl("Streetlight_Pole",(x,y,4.2),.11,8.4,metal,vertices=10))
    env.append(cube("Streetlight_Arm",(x+1.0,y,8.2),(2.0,.12,.12),metal,edge=.04))
    env.append(uv("Streetlight_Lamp",(x+1.8,y,8.05),(.25,.25,.14),white))
# wrecked vehicle, wheels and body
env.append(cube("Abandoned_Armored_Truck_Body",(3,-3,.95),(2.5,5.3,1.5),paint,rot=.18,edge=.18))
env.append(cube("Truck_Cabin",(3,-4.1,1.9),(2.3,2.0,1.35),metal,rot=.18,edge=.12))
env.append(cube("Truck_Windshield",(3,-5.12,2.0),(1.8,.035,.7),glass,rot=.18,edge=.01))
for x in (1.65,4.35):
    for y in (-4.5,-1.5):
        env.append(cyl("Truck_Tire",(x,y,.58),.52,.24,rubber,vertices=16,rot=(0,radians(90),0)))
# scattered debris / rocks
for i in range(65):
    x=random.uniform(-18,18); y=random.uniform(-52,52)
    if abs(x)<9.5: continue
    o=uv("Concrete_Debris",(x,y,random.uniform(.1,.3)),(random.uniform(.15,.65),random.uniform(.2,.8),random.uniform(.1,.4)),concrete,12,6); env.append(o)
# distant sea wall and water slab
env.append(cube("Coastal_Sea_Wall",(0,57,1.5),(120,1.4,3.0),concrete,edge=.1))
water=make_pbr("PBR_Storm_Sea",(0.035,0.105,0.13),0.24,0.18,False)
env.append(cube("Distant_Water",(0,78,-1.3),(160,42,.3),water,edge=0.0))
# keep named group export
join_export("EC_ACTION_Coastal_Ruins_Environment",env,os.path.join(OUT,"EC_ACTION_Coastal_Ruins_Environment.fbx"))

# --- Enemy character assembled as a rigged stylized realistic military humanoid.
parts=[]
def limb(name,a,b,r1,r2,mat):
    mid=(Vector(a)+Vector(b))*0.5; vec=Vector(b)-Vector(a)
    bpy.ops.mesh.primitive_cone_add(vertices=12, radius1=r1, radius2=r2, depth=vec.length, location=mid)
    o=bpy.context.object; o.name=name; o.rotation_mode="QUATERNION"; o.rotation_quaternion=vec.to_track_quat("Z","Y"); apply_mat(o,mat); bevel(o,.035,2); parts.append(o); return o
parts.append(uv("Enemy_Torso",(0,0,1.42),(.42,.28,.58),fabric))
parts.append(uv("Enemy_Chest_Rig",(0,-.02,1.53),(.46,.30,.30),paint))
parts.append(uv("Enemy_Head",(0,0,2.15),(.23,.22,.29),skin))
parts.append(cube("Enemy_Helmet",(0,0,2.36),(.55,.48,.18),paint,edge=.08))
parts.append(cube("Enemy_Face_Shadow",(0,-.19,2.12),(.28,.045,.09),rubber,edge=.02))
parts.append(cube("Enemy_Backpack",(0,.28,1.55),(.42,.22,.55),fabric,edge=.06))
for side in (-1,1):
    x=side
    parts.append(uv("Shoulder_Pad",(x*.48,0,1.77),(.25,.28,.23),paint))
    limb("Upper_Arm",(x*.46,0,1.7),(x*.62,0,1.28),.16,.13,fabric)
    limb("Forearm",(x*.62,0,1.28),(x*.56,-.02,.98),.13,.11,paint)
    parts.append(uv("Glove",(x*.56,-.03,.91),(.12,.13,.13),rubber))
    limb("Thigh",(x*.19,0,1.0),(x*.21,0,.55),.19,.15,fabric)
    limb("Boot_Leg",(x*.21,0,.55),(x*.21,-.04,.13),.14,.11,paint)
    parts.append(cube("Boot",(x*.21,-.12,.09),(.25,.42,.17),rubber,edge=.05))
# armor plates, straps, pouches
for z in (1.25,1.45,1.65):
    parts.append(cube("Ammo_Pouch",(.28,-.25,z),(.18,.12,.17),metal,edge=.025))
parts.append(cube("Chest_Strap",(-.1,-.285,1.48),(.12,.035,.55),sand,rot=.18,edge=.01))
# join enemy pieces into single mesh
bpy.ops.object.select_all(action="DESELECT")
for o in parts: o.select_set(True)
bpy.context.view_layer.objects.active=parts[0]; bpy.ops.object.join()
enemy=bpy.context.object; enemy.name="EC_ACTION_Enemy_Soldier"
# armature skeleton
arm_data=bpy.data.armatures.new("EC_Enemy_Skeleton"); arm=bpy.data.objects.new("EC_Enemy_Skeleton",arm_data); bpy.context.collection.objects.link(arm)
bpy.context.view_layer.objects.active=arm; arm.select_set(True); enemy.select_set(False)
bpy.ops.object.mode_set(mode="EDIT")
bones=[
("root",(0,0,0),(0,0,1.0),None),
("spine",(0,0,1.0),(0,0,1.75),"root"),
("head",(0,0,1.75),(0,0,2.35),"spine"),
("upper_arm.L",(.35,0,1.72),(.62,0,1.28),"spine"),
("upper_arm.R",(-.35,0,1.72),(-.62,0,1.28),"spine"),
("thigh.L",(.18,0,1.0),(.21,0,.55),"root"),
("thigh.R",(-.18,0,1.0),(-.21,0,.55),"root"),
("calf.L",(.21,0,.55),(.21,-.04,.12),"thigh.L"),
("calf.R",(-.21,0,.55),(-.21,-.04,.12),"thigh.R")
]
for name,head,tail,parent in bones:
    b=arm_data.edit_bones.new(name); b.head=head; b.tail=tail
    if parent: b.parent=arm_data.edit_bones[parent]
bpy.ops.object.mode_set(mode="OBJECT")
# Assign vertices to nearest body-height bone; this is a starter deformation rig.
groups={n:enemy.vertex_groups.new(name=n) for n,_,_,_ in bones}
for v in enemy.data.vertices:
    z=v.co.z
    if z>1.82: group="head"
    elif abs(v.co.x)>.38 and z>1.10: group="upper_arm.L" if v.co.x>0 else "upper_arm.R"
    elif z>1.12: group="spine"
    elif z>.55: group="thigh.L" if v.co.x>0 else "thigh.R"
    elif z>.18: group="calf.L" if v.co.x>0 else "calf.R"
    else: group="root"
    groups[group].add([v.index],1.0,"REPLACE")
enemy.parent=arm
arm_mod=enemy.modifiers.new("Enemy_Armature_Deform","ARMATURE"); arm_mod.object=arm
arm.animation_data_create()
action=bpy.data.actions.new("EC_Enemy_Walk_Loop"); arm.animation_data.action=action
for bone_name,phase in [("thigh.L",0),("thigh.R",math.pi),("upper_arm.L",math.pi),("upper_arm.R",0)]:
    pb=arm.pose.bones.get(bone_name); pb.rotation_mode="XYZ"
    for frame in (1,13,25):
        pb.rotation_euler[0]=math.sin((frame-1)/24*2*math.pi+phase)*(.42 if "thigh" in bone_name else .28)
        pb.keyframe_insert(data_path="rotation_euler",frame=frame,group=bone_name)
action.use_fake_user=True
bpy.ops.object.select_all(action="DESELECT"); arm.select_set(True); enemy.select_set(True); bpy.context.view_layer.objects.active=arm
bpy.ops.export_scene.fbx(filepath=os.path.join(OUT,"EC_ACTION_Enemy_Soldier.fbx"),use_selection=True,object_types={"ARMATURE","MESH"},add_leaf_bones=False,bake_anim=True,bake_anim_use_all_actions=True,path_mode="COPY",embed_textures=True)
# weapon model - detailed modular rifle geometry.
weapon=[]
weapon.append(cube("Rifle_Receiver",(0,0,0),(.22,.72,.20),metal,edge=.055))
weapon.append(cube("Rifle_Handguard",(0,.58,0),(.19,.62,.16),paint,edge=.035))
weapon.append(cyl("Rifle_Barrel",(0,1.15,0),.045,.62,metal,vertices=12,rot=(radians(90),0,0)))
weapon.append(cube("Rifle_Stock",(0,-.57,-.015),(.18,.48,.18),rubber,edge=.04))
weapon.append(cube("Rifle_Grip",(0,-.12,-.23),(.13,.20,.36),fabric,rot=radians(-12),edge=.025))
weapon.append(cube("Rifle_Magazine",(0,.22,-.28),(.15,.22,.43),metal,rot=radians(-5),edge=.025))
weapon.append(cube("Rifle_Optic_Base",(0,.18,.15),(.16,.30,.07),metal,edge=.02))
weapon.append(cyl("Rifle_Optic",(0,.18,.25),.09,.25,glass,vertices=16))
weapon.append(cube("Rifle_Front_Sight",(0,.88,.13),(.045,.08,.15),metal,edge=.01))
# export rifle as separate FBX
join_export("EC_ACTION_Rifle",weapon,os.path.join(OUT,"EC_ACTION_Rifle.fbx"))

# Save a complete art source scene for artists to inspect/edit.
bpy.ops.object.select_all(action="SELECT")
bpy.context.scene.render.engine="BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items.keys() else "BLENDER_EEVEE"
bpy.context.scene.render.resolution_x=1280; bpy.context.scene.render.resolution_y=720; bpy.context.scene.render.resolution_percentage=100
bpy.ops.object.camera_add(location=(68,-86,54))
cam=bpy.context.object; cam.name="EC_ACTION_Art_Preview_Camera"
target=Vector((0,8,5)); cam.rotation_euler=(target-cam.location).to_track_quat("-Z","Y").to_euler()
cam.data.lens=42; bpy.context.scene.camera=cam
bpy.ops.object.light_add(type="SUN",location=(25,-35,55))
sun=bpy.context.object; sun.name="EC_ACTION_Sun"; sun.data.energy=2.2
sun.rotation_euler=(radians(28),radians(-22),radians(-28))
bpy.context.scene.world.color=(0.12,0.16,0.2)
bpy.context.scene.render.image_settings.file_format="PNG"
bpy.context.scene.render.filepath=os.path.join(OUT,"EC_ACTION_Coastal_Ruins_Preview.png")
bpy.ops.render.render(write_still=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,"EC_ACTION_Art_Source.blend"))
print("EC ACTION art generated at",OUT)
