extends Node3D
# Monstruos con esqueleto. Seis vienen de modelos CC0 (ver monstruos/README.md);
# los demás se construyen aquí: tubos de anillos repartidos entre huesos.

const Grain = preload("res://ruido.gd")
const MODELS := {0:"lobo",1:"bandido",4:"esqueleto",5:"ogro",10:"espectro",12:"dragon"}
const DYING := 1.5
static var shared := {}
var kind := 0
var rig: Skeleton3D
var anim: AnimationPlayer
var tag: Label3D
var rest := []
var legs := []
var arms := []
var spine := []
var tail := []
var head := -1
var phase := 0.0
var dying := 0.0
var surface: SurfaceTool
var heading := 0.0

func setup(type: int) -> void:
	kind = type
	phase = randf()*TAU
	if MODELS.has(kind):
		load_model()
	else:
		build()

func load_model() -> void:
	var scene: Node3D = load("res://monstruos/%s.scn" % MODELS[kind]).instantiate()
	add_child(scene)
	rig = scene.find_children("*","Skeleton3D",true,false)[0]
	anim = scene.find_children("*","AnimationPlayer",true,false)[0]
	anim.playback_default_blend_time = 0.18
	if kind==0:
		scene.rotation.y = -PI/2
		scene.scale = Vector3.ONE*1.2
	elif kind==12:
		# Los ojos tienen su propio esqueleto: se sujetan a la cabeza.
		var grip := BoneAttachment3D.new()
		rig.add_child(grip)
		grip.bone_name = "Head"
		rig.reset_bone_poses()
		var eyes: Node3D = scene.find_child("Eyes",true,false).get_parent()
		var joint := rig.global_transform*rig.get_bone_global_pose(rig.find_bone("Head"))
		var offset := joint.affine_inverse()*eyes.global_transform
		eyes.reparent(grip,false)
		eyes.transform = offset
	for mesh in scene.find_children("*","MeshInstance3D",true,false):
		for i in mesh.mesh.get_surface_count():
			var key := "%d_%s_%d" % [kind,mesh.name,i]
			if not shared.has(key):
				var source = mesh.get_active_material(i)
				var mat: StandardMaterial3D = source.duplicate() if source is StandardMaterial3D else StandardMaterial3D.new()
				mat.metallic = 0.0
				mat.roughness = 0.8
				if kind==0:
					mat.albedo_color = Color("6d6872")
				elif kind==5:
					mat.albedo_color = Color("dcecb0")
				elif kind==10:
					mat.albedo_color = Color("8fd8f2")
					mat.emission_enabled = true
					mat.emission = Color("2b7fa8")
					mat.emission_energy_multiplier = 0.5
				elif kind==12 and mesh.name!=&"Eyes":
					mat.albedo_color = [Color("b5303f"),Color("f0b45a"),Color("7c1f2e"),Color("e9dcc0")][i%4]
					mat.roughness = 0.5
				shared[key] = mat
			mesh.set_surface_override_material(i,shared[key])
	anim.play("idle")
	anim.seek(randf())

func bone(joint: Vector3, parent := -1) -> int:
	var id := rig.get_bone_count()
	rig.add_bone("h%d" % id)
	rig.set_bone_parent(id,parent)
	rest.append(joint)
	rig.set_bone_rest(id,Transform3D(Basis.IDENTITY,joint-(rest[parent] if parent>=0 else Vector3.ZERO)))
	rig.reset_bone_pose(id)
	return id

# Anillo: [centro, radio a lo ancho, radio a lo alto, hueso, otro hueso, mezcla].
func tube(color: String, rings: Array, sides := 10, belly := "") -> void:
	if surface==null:
		return
	var loops := []
	var away := 0.0
	for j in rings.size():
		var ring: Array = rings[j]
		var t: Vector3 = (rings[mini(j+1,rings.size()-1)][0]-rings[maxi(j-1,0)][0]).normalized()
		var side := Vector3.RIGHT if absf(t.x)<0.8 else Vector3.BACK
		var up := t.cross(side).normalized()
		side = up.cross(t)
		if j>0:
			away += ring[0].distance_to(rings[j-1][0])
		var loop := []
		for i in sides+1:
			var a := TAU*i/sides
			var out: Vector3 = side*cos(a)*ring[1]+up*sin(a)*ring[2]
			var tone := Color(color)
			if belly!="":
				tone = tone.lerp(Color(belly),smoothstep(0.25,0.8,-out.normalized().y))
			loop.append([ring[0]+out,Vector2(float(i)/sides*2.0,away*1.6),tone,ring])
		loops.append(loop)
	for j in rings.size()-1:
		for i in sides:
			for c in [loops[j][i],loops[j+1][i+1],loops[j][i+1],loops[j][i],loops[j+1][i],loops[j+1][i+1]]:
				corner(c)
	for end in [0,rings.size()-1]:
		var middle := [rings[end][0],Vector2.ZERO,loops[end][0][2],rings[end]]
		for i in sides:
			corner(middle)
			corner(loops[end][i if end==0 else i+1])
			corner(loops[end][i+1 if end==0 else i])

func corner(c: Array) -> void:
	var ring: Array = c[3]
	var mix: float = ring[5] if ring.size()>5 else 0.0
	surface.set_color(c[2])
	surface.set_uv(c[1])
	surface.set_bones(PackedInt32Array([ring[3],ring[4] if ring.size()>4 else 0,0,0]))
	surface.set_weights(PackedFloat32Array([1.0-mix,mix,0,0]))
	surface.add_vertex(c[0])

# Bulto redondeado: ojos, cabezas, rocas y abdómenes.
func lump(color: String, center: Vector3, size: Vector3, joint: int, sides := 8, belly := "") -> void:
	var rings := []
	for i in 6:
		var a := -PI/2+PI*(i+0.15)/5.3
		rings.append([center+Vector3(0,0,sin(a)*size.z),cos(a)*size.x,cos(a)*size.y,joint])
	tube(color,rings,sides,belly)

func spike(color: String, from: Vector3, to: Vector3, width: float, joint: int, sides := 6) -> void:
	tube(color,[[from,width,width,joint],[from.lerp(to,0.5),width*0.72,width*0.72,joint],[to,0.008,0.008,joint]],sides)

func build() -> void:
	rig = Skeleton3D.new()
	add_child(rig)
	var ready_made := shared.has(kind)
	if not ready_made:
		surface = SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_smooth_group(-1 if kind==11 else 0)
	match kind:
		2: quadruped({"y":0.74,"back":-0.62,"front":0.5,"wide":0.4,"high":0.42,"leg":0.11,"coat":"6b4630","belly":"8d6446","dark":"33241f","snout":"c98b78","skull":0.3,"reach":0.6})
		3: spider()
		6: snake()
		7: goblin()
		8: scorpion()
		9: quadruped({"y":1.0,"back":-0.8,"front":0.62,"wide":0.56,"high":0.58,"leg":0.19,"coat":"6a4529","belly":"84603c","dark":"4d3220","snout":"c9a27a","skull":0.4,"reach":0.62})
		11: golem()
	if not ready_made:
		surface.generate_normals()
		surface.generate_tangents()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.normal_enabled = true
		mat.normal_texture = Grain.relief({2:"pelo",9:"pelo",11:"roca"}.get(kind,"escamas"))
		mat.normal_scale = {2:0.9,9:0.9,7:0.25}.get(kind,0.7)
		mat.roughness = {3:0.45,6:0.4,8:0.35}.get(kind,0.85)
		surface.set_material(mat)
		shared[kind] = surface.commit()
		surface = null
	var body := MeshInstance3D.new()
	rig.add_child(body)
	body.skeleton = NodePath("..")
	body.mesh = shared[kind]
	body.skin = rig.create_skin_from_rest_transforms()

# Jabalí y oso.
func quadruped(s: Dictionary) -> void:
	var y: float = s.y
	var w: float = s.wide
	var h: float = s.high
	var hips := bone(Vector3(0,y,s.back*0.6))
	var chest := bone(Vector3(0,y,s.front*0.4),hips)
	head = bone(Vector3(0,y+h*0.35,s.front+0.05),chest)
	spine = [chest]
	tail = [bone(Vector3(0,y+h*0.3,s.back-h*0.4),hips)]
	tube(s.coat,[[Vector3(0,y+0.05,s.back-h*0.55),w*0.3,h*0.3,hips],[Vector3(0,y+0.02,s.back-h*0.3),w*0.78,h*0.78,hips],[Vector3(0,y,s.back*0.5),w*0.96,h*0.95,hips,chest,0.15],
		[Vector3(0,y+0.02,0),w,h,hips,chest,0.5],[Vector3(0,y+h*0.16,s.front*0.6),w*1.02,h*1.1,chest],[Vector3(0,y+h*0.25,s.front+0.08),w*0.72,h*0.82,chest,head,0.5],[Vector3(0,y+h*0.3,s.front+0.25),w*0.5,h*0.55,head]],12,s.belly)
	var k: float = s.skull
	var c := Vector3(0,y+h*0.42,s.front+0.28)
	tube(s.coat,[[c-Vector3(0,0,k*0.5),k*0.7,k*0.7,head],[c,k,k*0.95,head],[c+Vector3(0,-0.02,k*0.7),k*0.82,k*0.78,head],[c+Vector3(0,-k*0.25,k*1.15),k*0.5,k*0.48,head],[c+Vector3(0,-k*0.34,s.reach+k*0.35),k*0.42,k*0.4,head]],10,s.belly)
	lump(s.snout,c+Vector3(0,-k*0.32,s.reach+k*0.36),Vector3(k*0.42,k*0.36,0.07),head)
	tube(s.dark,[[Vector3(0,y+h*0.3,s.back-h*0.45),0.06,0.06,tail[0]],[Vector3(0,y+h*0.05,s.back-h*0.75),0.045,0.045,tail[0]],[Vector3(0,y-h*0.25,s.back-h*0.8),0.03,0.03,tail[0]]],6)
	for side in [-1,1]:
		lump(s.dark,c+Vector3(side*k*0.68,k*0.86,-k*0.05),Vector3(k*0.3,k*0.34,k*0.16),head)
		lump("fff0c0" if kind==2 else "1a100c",c+Vector3(side*k*0.5,k*0.3,k*0.88),Vector3(0.045,0.05,0.04),head,6)
		if kind==2:
			spike("fff3d2",c+Vector3(side*k*0.45,-k*0.5,s.reach),c+Vector3(side*k*0.85,k*0.35,s.reach+0.14),0.055,head)
		for front in [0,1]:
			var z: float = s.front*0.72 if front else s.back*0.85
			var x: float = side*w*0.66
			var parent: int = chest if front else hips
			var upper := bone(Vector3(x,y-h*0.2,z),parent)
			var lower := bone(Vector3(x,y*0.45,z+0.02),upper)
			var r: float = s.leg
			tube(s.coat,[[Vector3(x,y+h*0.1,z),r*1.3,r*1.6,upper],[Vector3(x,y-h*0.5,z),r*1.25,r*1.4,upper],[Vector3(x,y*0.45,z+0.02),r,r,upper,lower,0.5],[Vector3(x,0.14,z),r*0.85,r*0.85,lower]],8)
			tube(s.dark,[[Vector3(x,0.17,z),r*0.95,r*0.95,lower],[Vector3(x,0.07,z+0.05),r*1.15,r*1.4,lower],[Vector3(x,0.0,z+0.05),r*1.1,r*1.35,lower]],8)
			legs.append([upper,lower,PI*(int(side>0)^front),Vector3.RIGHT])
	if kind==2:
		for i in 9:
			var z: float = lerpf(s.front+0.15,s.back,i/8.0)
			spike(s.dark,Vector3(0,y+h*0.85,z),Vector3(0,y+h*1.42-absf(i-3)*0.02,z-0.16),0.06,chest if i<5 else hips,5)

func crawler(root: int, side: int, z: float, span: float, lift: float, thick: float, color: String, turn: float, beat: float) -> void:
	var a := Vector3(side*0.2,0.5*lift+0.15,z*0.5)
	var way := Vector3(side*cos(turn),0,sin(turn))
	var knee := a+way*span*0.48+Vector3.UP*0.42*lift
	var foot := a+way*span
	foot.y = 0.0
	var upper := bone(a,root)
	var lower := bone(knee,upper)
	tube(color,[[a,thick*1.2,thick*1.2,upper],[a.lerp(knee,0.5),thick,thick,upper],[knee,thick*1.15,thick*1.15,upper,lower,0.5],[knee.lerp(foot,0.5),thick*0.7,thick*0.7,lower],[foot,0.012,0.012,lower]],6)
	legs.append([upper,lower,beat,Vector3.UP])

func spider() -> void:
	var root := bone(Vector3(0,0.6,0))
	head = bone(Vector3(0,0.6,0.2),root)
	tail = [bone(Vector3(0,0.68,-0.12),root)]
	lump("3b2a4d",Vector3(0,0.82,-0.6),Vector3(0.5,0.46,0.6),tail[0],12,"241833")
	for i in 3:
		lump("d35cff",Vector3(0,1.2-i*0.035-absf(i-1)*0.03,-0.38-i*0.24),Vector3(0.17-i*0.03,0.08,0.1),tail[0])
	lump("53396b",Vector3(0,0.62,0.18),Vector3(0.33,0.27,0.42),root,10)
	lump("53396b",Vector3(0,0.6,0.52),Vector3(0.24,0.22,0.24),head,10)
	for side in [-1,1]:
		lump("ff3e4e",Vector3(side*0.1,0.72,0.7),Vector3(0.07,0.07,0.06),head,6)
		lump("ff3e4e",Vector3(side*0.19,0.67,0.62),Vector3(0.045,0.045,0.04),head,6)
		spike("efe3ff",Vector3(side*0.09,0.5,0.7),Vector3(side*0.05,0.24,0.78),0.05,head)
		for i in 4:
			crawler(root,side,0.3-i*0.16,1.15,1.15,0.06,"2a1d38",0.85-i*0.56,PI*((i+int(side>0))%2))

func scorpion() -> void:
	var root := bone(Vector3(0,0.4,0))
	head = bone(Vector3(0,0.42,0.45),root)
	tube("9a4a24",[[Vector3(0,0.42,-0.72),0.16,0.12,root],[Vector3(0,0.44,-0.45),0.32,0.19,root],[Vector3(0,0.46,0),0.42,0.23,root],[Vector3(0,0.45,0.4),0.38,0.21,root],[Vector3(0,0.42,0.7),0.24,0.14,head]],12,"d08a55")
	for i in 4:
		tube("b75d2e",[[Vector3(0,0.47,0.34-i*0.24),0.42-i*0.045,0.25-i*0.018,root],[Vector3(0,0.47,0.24-i*0.24),0.43-i*0.045,0.26-i*0.018,root]],12)
	var path := [Vector3(0,0.46,-0.68),Vector3(0,0.66,-0.98),Vector3(0,1.0,-1.1),Vector3(0,1.34,-0.98),Vector3(0,1.52,-0.68),Vector3(0,1.5,-0.4)]
	var last := root
	for i in 5:
		last = bone(path[i],last)
		tail.append(last)
		lump("9a4a24" if i%2 else "b75d2e",path[i].lerp(path[i+1],0.5),Vector3(0.15,0.17,0.17),last)
	lump("7a3517",path[5],Vector3(0.14,0.14,0.16),last)
	spike("2b1a1a",path[5]+Vector3(0,0,0.08),path[5]+Vector3(0,-0.26,0.34),0.07,last)
	for side in [-1,1]:
		lump("fff04d",Vector3(side*0.09,0.56,0.7),Vector3(0.045,0.045,0.04),head,6)
		var arm := bone(Vector3(side*0.26,0.42,0.5),root)
		var claw := bone(Vector3(side*0.62,0.44,0.86),arm)
		tube("b75d2e",[[Vector3(side*0.24,0.42,0.48),0.07,0.07,arm],[Vector3(side*0.5,0.5,0.62),0.09,0.09,arm],[Vector3(side*0.62,0.44,0.88),0.08,0.08,arm,claw,0.5]],7)
		lump("c96b35",Vector3(side*0.62,0.44,1.06),Vector3(0.17,0.13,0.22),claw)
		spike("7a3517",Vector3(side*0.7,0.44,1.2),Vector3(side*0.58,0.44,1.52),0.075,claw)
		spike("7a3517",Vector3(side*0.53,0.44,1.2),Vector3(side*0.5,0.44,1.46),0.055,claw)
		arms.append([arm,claw,side])
		for i in 3:
			crawler(root,side,0.2-i*0.3,0.85,0.75,0.05,"6b3018",0.45-i*0.5,PI*((i+int(side>0))%2))

func snake() -> void:
	var joints := []
	var last := -1
	for i in 9:
		last = bone(Vector3(0,0.17,0.35-i*0.28),last)
		joints.append(last)
	tail = joints
	var neck := bone(Vector3(0,0.2,0.38),joints[0])
	head = bone(Vector3(0,0.86,0.5),neck)
	spine = [neck]
	var rings := []
	for i in 10:
		var j := mini(i,8)
		rings.append([Vector3(0,0.17-i*0.006,0.4-i*0.28),0.17-i*0.0155,0.16-i*0.0145,joints[j],joints[maxi(j-1,0)],0.5])
	tube("5f9e3d",rings,10,"d6dc8a")
	for i in 7:
		lump("3f7230",Vector3(0,0.27-i*0.013,0.2-i*0.28),Vector3(0.11-i*0.01,0.06,0.09),joints[i])
	tube("5f9e3d",[[Vector3(0,0.1,0.3),0.15,0.14,joints[0]],[Vector3(0,0.3,0.42),0.16,0.14,neck],[Vector3(0,0.56,0.42),0.24,0.1,neck],[Vector3(0,0.76,0.44),0.3,0.09,neck,head,0.3],[Vector3(0,0.95,0.48),0.14,0.12,head]],10)
	tube("5f9e3d",[[Vector3(0,0.97,0.4),0.1,0.08,head],[Vector3(0,0.99,0.54),0.18,0.13,head],[Vector3(0,0.96,0.76),0.14,0.1,head],[Vector3(0,0.93,0.94),0.07,0.05,head]],10,"d6dc8a")
	tube("e0333f",[[Vector3(0,0.9,0.92),0.02,0.008,head],[Vector3(0,0.87,1.16),0.018,0.008,head]],4)
	for side in [-1,1]:
		lump("ffd83d",Vector3(side*0.12,1.05,0.68),Vector3(0.045,0.05,0.05),head,6)

# Patas y brazos de los que andan erguidos.
func limb(color: String, a: Vector3, b: Vector3, c: Vector3, r: float, parent: int) -> Array:
	var upper := bone(a,parent)
	var lower := bone(b,upper)
	tube(color,[[a+(a-b)*0.12,r*0.9,r*0.9,upper],[a.lerp(b,0.4),r*1.1,r*1.1,upper],[b,r*0.9,r*0.9,upper,lower,0.5],[b.lerp(c,0.5),r,r,lower],[c,r*0.75,r*0.75,lower]],8)
	return [upper,lower]

func goblin() -> void:
	var hips := bone(Vector3(0,0.62,0))
	var chest := bone(Vector3(0,0.85,0),hips)
	head = bone(Vector3(0,1.2,0.05),chest)
	spine = [chest]
	tube("8a3b2e",[[Vector3(0,0.5,0),0.25,0.2,hips],[Vector3(0,0.68,0),0.2,0.17,hips],[Vector3(0,0.95,0.01),0.24,0.18,chest],[Vector3(0,1.14,0.02),0.13,0.12,chest]],10)
	tube("3d2a22",[[Vector3(0,0.64,0),0.225,0.19,hips],[Vector3(0,0.71,0),0.215,0.185,hips]],10)
	tube("78c455",[[Vector3(0,1.14,0.05),0.13,0.14,head],[Vector3(0,1.27,0.07),0.24,0.23,head],[Vector3(0,1.45,0.05),0.25,0.23,head],[Vector3(0,1.6,0.02),0.14,0.14,head]],12)
	tube("5c2a20",[[Vector3(0,1.47,0.03),0.262,0.245,head],[Vector3(0,1.6,0),0.2,0.19,head],[Vector3(0,1.78,-0.12),0.09,0.09,head],[Vector3(0,1.82,-0.3),0.02,0.02,head]],10)
	spike("62ad43",Vector3(0,1.33,0.26),Vector3(0,1.25,0.5),0.065,head)
	for side in [-1,1]:
		lump("ffe14d",Vector3(side*0.1,1.4,0.26),Vector3(0.055,0.06,0.04),head,6)
		tube("78c455",[[Vector3(side*0.2,1.38,0.03),0.05,0.1,head],[Vector3(side*0.38,1.45,0),0.04,0.09,head],[Vector3(side*0.6,1.56,-0.05),0.008,0.008,head]],6)
		var leg := limb("78c455",Vector3(side*0.12,0.55,0),Vector3(side*0.13,0.3,0.03),Vector3(side*0.13,0.06,0),0.075,hips)
		tube("3d2a22",[[Vector3(side*0.13,0.16,0),0.09,0.09,leg[1]],[Vector3(side*0.13,0.06,0.06),0.1,0.15,leg[1]],[Vector3(side*0.13,0,0.06),0.1,0.15,leg[1]]],8)
		legs.append([leg[0],leg[1],PI*int(side>0),Vector3.RIGHT])
		var arm := limb("78c455",Vector3(side*0.27,1.04,0),Vector3(side*0.36,0.8,0),Vector3(side*0.37,0.56,0.06),0.06,chest)
		lump("62ad43",Vector3(side*0.37,0.52,0.08),Vector3(0.08,0.08,0.08),arm[1])
		if side>0:
			tube("73412b",[[Vector3(0.37,0.5,0.02),0.03,0.03,arm[1]],[Vector3(0.37,0.52,0.2),0.03,0.03,arm[1]]],6)
			tube("c9d2d8",[[Vector3(0.37,0.52,0.19),0.02,0.06,arm[1]],[Vector3(0.37,0.54,0.45),0.018,0.055,arm[1]],[Vector3(0.37,0.58,0.64),0.004,0.006,arm[1]]],4)
		arms.append([arm[0],arm[1],side])

func golem() -> void:
	var hips := bone(Vector3(0,1.1,0))
	var chest := bone(Vector3(0,1.5,0),hips)
	head = bone(Vector3(0,2.55,0.1),chest)
	spine = [chest]
	lump("666a70",Vector3(0,1.2,0),Vector3(0.6,0.42,0.45),hips,7)
	lump("7e8288",Vector3(0,2.05,0),Vector3(1.0,0.78,0.66),chest,8)
	lump("8f9399",Vector3(0.42,2.5,-0.1),Vector3(0.5,0.4,0.5),chest,6)
	lump("747980",Vector3(-0.5,2.42,-0.05),Vector3(0.52,0.42,0.5),chest,7)
	lump("8f9399",Vector3(0,2.88,0.16),Vector3(0.4,0.36,0.4),head,7)
	lump("7e8288",Vector3(0,2.7,0.36),Vector3(0.3,0.16,0.22),head,6)
	lump("ffb52e",Vector3(0,2.1,0.56),Vector3(0.24,0.24,0.14),chest,6)
	lump("6f9a4a",Vector3(-0.5,2.74,0.02),Vector3(0.44,0.16,0.42),chest,8)
	lump("6f9a4a",Vector3(0.05,3.16,0.08),Vector3(0.28,0.1,0.26),head,7)
	for side in [-1,1]:
		lump("ffd24a",Vector3(side*0.16,2.94,0.5),Vector3(0.08,0.06,0.06),head,6)
		var x: float = side*1.12
		var upper := bone(Vector3(side*0.9,2.35,0),chest)
		var lower := bone(Vector3(x,1.6,0.05),upper)
		lump("74787e",Vector3(x,2.0,0.05),Vector3(0.34,0.5,0.34),upper,6)
		lump("666a70",Vector3(x+side*0.03,1.42,0.1),Vector3(0.27,0.3,0.28),lower,7)
		lump("8f9399",Vector3(x+side*0.06,0.95,0.18),Vector3(0.43,0.42,0.44),lower,7)
		arms.append([upper,lower,side])
		var thigh := bone(Vector3(side*0.36,1.05,0),hips)
		var shin := bone(Vector3(side*0.4,0.55,0.03),thigh)
		lump("74787e",Vector3(side*0.38,0.84,0.02),Vector3(0.28,0.34,0.3),thigh,6)
		lump("666a70",Vector3(side*0.4,0.3,0.06),Vector3(0.33,0.32,0.38),shin,7)
		legs.append([thigh,shin,PI*int(side>0),Vector3.RIGHT])

# attack: de 0 a 1 mientras dura el golpe.
func pose(delta: float, moving: bool, direction: Vector2, attack: float) -> void:
	if direction!=Vector2.ZERO:
		heading = lerp_angle(heading,atan2(direction.x,direction.y),1-exp(-delta*12))
	rotation.y = heading
	if anim:
		var wanted := "walk" if moving and anim.has_animation("walk") else "idle"
		if attack>0 and anim.has_animation("attack"):
			wanted = "attack"
		if anim.current_animation!=wanted and not (anim.current_animation=="attack" and anim.is_playing()):
			anim.play(wanted,-1,{"attack":1.9,"walk":1.5 if kind==0 else 0.85}.get(wanted,1.0))
		return
	phase += delta*(9.0 if moving else 1.8)
	var stride := 1.0 if moving else 0.0
	var breath := sin(phase if not moving else phase*0.5)
	for leg in legs:
		var t: float = phase+leg[2]
		if leg[3]==Vector3.UP:
			var side := signf(rest[leg[1]].x)
			turn(leg[0],Vector3(0,sin(t)*0.34*stride,side*maxf(0,cos(t))*0.3*stride))
			turn(leg[1],Vector3(0,0,-side*maxf(0,cos(t))*0.2*stride+side*0.02*breath))
		else:
			turn(leg[0],Vector3(sin(t)*0.55*stride,0,0))
			turn(leg[1],Vector3(maxf(0,cos(t))*0.7*stride,0,0))
	for id in spine:
		turn(id,Vector3(0.03*breath+attack*0.25,0.05*sin(phase)*stride,0))
	if head>=0:
		turn(head,Vector3(0.05*breath-attack*0.4,0.08*sin(phase*0.5),0))
	for i in tail.size():
		if kind==6:
			turn(tail[i],Vector3(0,cos(phase*0.8-i*0.95)*(0.42 if moving else 0.26),0))
		elif kind==8:
			turn(tail[i],Vector3(0.03*breath+attack*0.24,0.05*sin(phase*0.6+i*0.5),0))
		else:
			turn(tail[i],Vector3(0.05*breath,0.3*sin(phase*0.9) if kind!=3 else 0.06*sin(phase),0))
	for arm in arms:
		var t: float = phase+(0.0 if arm[2]>0 else PI)
		if kind==8:
			turn(arm[0],Vector3(0,arm[2]*(0.12*breath-attack*0.5),0))
			turn(arm[1],Vector3(0,-arm[2]*attack*0.5,0))
		else:
			turn(arm[0],Vector3(sin(t)*0.45*stride-attack*1.9*(1.0 if arm[2]>0 or kind==11 else 0.3),0,arm[2]*0.05*breath))
			turn(arm[1],Vector3(-0.25-0.15*stride,0,0))

func turn(id: int, angles: Vector3) -> void:
	rig.set_bone_pose_rotation(id,Quaternion.from_euler(angles))

func die() -> void:
	dying = DYING
	if tag:
		tag.hide()
	if anim and anim.has_animation("death"):
		anim.play("death",0.08,1.4)

func revive() -> void:
	dying = 0
	rotation = Vector3(0,heading,0)
	scale = Vector3.ONE
	if tag:
		tag.show()
	show()
	if anim:
		anim.play("idle")

func _process(delta: float) -> void:
	if dying<=0:
		return
	dying -= delta
	if not anim or not anim.has_animation("death"):
		rotation.z = lerpf(0,PI/2,ease(clampf((DYING-dying)*2.2,0,1),2.0))
	if dying<0.45:
		position.y -= delta*1.3
		scale = Vector3.ONE*maxf(0.05,dying/0.45)
	if dying<=0:
		hide()
