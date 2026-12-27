import bpy, math, os
from mathutils import Vector

# EC CINEMATIC STUDIO — procedural animatic builder.
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "output"))
FRAMES = os.path.join(ROOT, "frames")
os.makedirs(FRAMES, exist_ok=True)

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
for datablocks in (bpy.data.materials, bpy.data.cameras, bpy.data.lights):
    pass

scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items.keys() else "BLENDER_EEVEE"
scene.render.resolution_x = 1280
scene.render.resolution_y = 720
scene.render.resolution_percentage = int(os.environ.get("EC_RESOLUTION_PERCENT", "65"))
scene.render.fps = 24
scene.frame_start = 1
scene.frame_end = 6 * 48
scene.render.image_settings.file_format = "PNG"
scene.render.film_transparent = False
scene.view_settings.view_transform = "Standard"
look_options = scene.view_settings.bl_rna.properties["look"].enum_items.keys()
preferred_looks = ("AgX", "Medium High Contrast", "Medium Contrast", "None")
scene.view_settings.look = next((look for look in preferred_looks if look in look_options), look_options[0])

def mat(name, color, metallic=0.0, rough=0.6, emission=0.0):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    m.use_nodes = True
    bs = m.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value = (*color, 1)
    bs.inputs["Metallic"].default_value = metallic
    bs.inputs["Roughness"].default_value = rough
    if emission:
        bs.inputs["Emission Color"].default_value = (*color, 1)
        bs.inputs["Emission Strength"].default_value = emission
    return m

steel = mat("Gunmetal", (0.045,0.065,0.085), .72, .32)
concrete = mat("Weathered Concrete", (.16,.19,.21), .15, .88)
cyan = mat("Reactor Cyan", (.02,.55,.9), .2, .25, 4)
red = mat("Alert Red", (.8,.015,.025), .1, .3, 2)
sand = mat("Desert", (.34,.24,.13), 0, .95)
black = mat("Armor", (.018,.026,.032), .55, .42)
white = mat("Text White", (.85,.92,1), 0, .5, .8)

def cube(name, loc, scale, material, bevel=.08):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o=bpy.context.object; o.name=name; o.dimensions=scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(material)
    if bevel:
        mod=o.modifiers.new("Edge highlights","BEVEL"); mod.width=bevel; mod.segments=2
        o.modifiers.new("Weighted normals","WEIGHTED_NORMAL")
    return o

def sphere(name, loc, radius, material):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, radius=radius, location=loc)
    o=bpy.context.object; o.name=name; o.data.materials.append(material)
    bpy.ops.object.shade_smooth()
    return o

# Ground and a monumental, stylized abandoned outpost.
cube("Ground",(0,0,-.45),(90,90,.8),sand,0)
for i in range(12):
    x=(i%4-1.5)*5.5; y=(i//4-1)*7
    cube("Ruined tower",(x,y,2.3),(2.7,2.4,5+((i*7)%4)),concrete,.16)
    for z in (1.0,2.5,4.0):
        cube("Window",(x,y-1.22,z),(.55,.05,.22),red if i%3==0 else steel,.02)
# Station corridor.
for y in range(-10,12,4):
    cube("Corridor wall L",(-5,y,2),(0.45,4,4),steel,.08)
    cube("Corridor wall R",(5,y,2),(0.45,4,4),steel,.08)
    cube("Ceiling beam",(0,y,4.1),(10,0.35,.3),steel,.04)
    cube("Emergency strip",(0,y-1.3,3.88),(3,.06,.05),red,.01)
# Reactor chamber.
for i in range(3):
    bpy.ops.mesh.primitive_torus_add(major_radius=2.2+i*.5, minor_radius=.055, major_segments=64, minor_segments=8, location=(0,9,2.5))
    bpy.context.object.data.materials.append(cyan)
reactor=sphere("ORION core",(0,9,2.5),1.05,cyan)
# Character silhouettes (stylized placeholders; replace with rigged licensed/owned models).
for idx, x in enumerate((-1.5,0,1.5)):
    body=cube(["Captain Cruz","Lieutenant Reyes","Sergeant Vega"][idx],(x,-5,1.0),(.72,.48,1.65),black,.16)
    sphere("Helmet",(x,-5,2.0),.38,steel)
    cube("Chest armor",(x,-5.27,1.35),(.78,.12,.55),steel,.06)
    cube("Shoulder light",(x,-5.34,1.5),(.12,.04,.12),cyan,.02)
# Drone silhouettes.
for idx in range(4):
    d=sphere("Security drone",(idx*1.5-2.25,2,2.1),.42,steel)
    sphere("Drone sensor",(idx*1.5-2.25,1.62,2.1),.12,red)

# Camera and key/fill/rim lighting.
bpy.ops.object.camera_add(location=(0,-18,7))
cam=bpy.context.object; cam.name="Cinematic Camera"; scene.camera=cam
cam.data.lens=42
def point(obj, target):
    obj.rotation_euler=(Vector(target)-obj.location).to_track_quat("-Z","Y").to_euler()
def camera_key(frame, loc, target, lens):
    cam.location=loc; point(cam,target); cam.data.lens=lens
    cam.keyframe_insert(data_path="location",frame=frame)
    cam.keyframe_insert(data_path="rotation_euler",frame=frame)
    cam.data.keyframe_insert(data_path="lens",frame=frame)
def light(name, loc, color, energy, size):
    bpy.ops.object.light_add(type="AREA", location=loc)
    l=bpy.context.object; l.name=name; l.data.energy=energy; l.data.color=color; l.data.shape="DISK"; l.data.size=size
    point(l,(0,0,1))
    return l
light("Cold moon key",(0,-4,15),(.34,.58,1),1800,12)
light("Warm horizon",(12,8,9),(1,.42,.16),2200,10)
light("Reactor rim",(0,11,7),(.02,.35,1),1200,5)
world=bpy.data.worlds.new("EC Night Sky") if not bpy.data.worlds else bpy.data.worlds[0]
scene.world=world; world.use_nodes=True
world.node_tree.nodes["Background"].inputs[0].default_value=(.008,.014,.028,1)
world.node_tree.nodes["Background"].inputs[1].default_value=.22

# Six distinct shot setups, with deliberate camera moves.
shots=[
 (1, (0,-25,12),(0,0,1),38),       # ruined city establishing
 (49,(0,-12,5),(0,0,1.8),48),      # squad arrival
 (97,(0,-13,3),(0,1,2),55),        # corridor threat
 (145,(0,2,6),(0,9,2.5),42),       # reactor reveal
 (193,(7,-2,4),(0,4,1.5),52),     # final defense
 (241,(0,-22,9),(0,0,1),35),      # dawn / orbital tease
]
for start,loc,target,lens in shots:
    camera_key(start,loc,target,lens)
    camera_key(start+47,(loc[0]+1.2,loc[1]+1.0,loc[2]+.25),target,lens+2)

# Atmospheric animated particles as small emissive debris.
for i in range(70):
    x=((i*37)%29)-14; y=((i*19)%37)-18; z=((i*13)%11)*.38+.3
    p=sphere("Dust particle",(x,y,z),.025,white)
    p.keyframe_insert(data_path="location",frame=1)
    p.location.z += .8
    p.keyframe_insert(data_path="location",frame=288)

# Subtle camera DOF and compositor glow.
scene.use_nodes=True
nodes=scene.node_tree.nodes; nodes.clear()
rl=nodes.new("CompositorNodeRLayers"); glare=nodes.new("CompositorNodeGlare")
glare.glare_type="FOG_GLOW"; glare.threshold=1.8; glare.quality="MEDIUM"
comp=nodes.new("CompositorNodeComposite")
scene.node_tree.links.new(rl.outputs["Image"],glare.inputs["Image"])
scene.node_tree.links.new(glare.outputs["Image"],comp.inputs["Image"])

# Save scene and render frame sequence.
blend_path=os.path.join(ROOT,"EC_ACTION_animatic.blend")
bpy.ops.wm.save_as_mainfile(filepath=blend_path)
for frame in range(scene.frame_start, scene.frame_end+1):
    scene.frame_set(frame)
    scene.render.filepath=os.path.join(FRAMES, "shot_")
    bpy.context.scene.render.filepath=os.path.join(FRAMES, "shot_")
    scene.render.image_settings.file_format="PNG"
    scene.render.filepath=os.path.join(FRAMES, "shot_%04d.png" % frame)
    bpy.ops.render.render(write_still=True)
print("EC_CINEMATIC_RENDER_COMPLETE", blend_path, FRAMES)
