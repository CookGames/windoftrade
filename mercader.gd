extends Node3D
# El modelo se construye en la postura de reposo. Cada anillo admite
# una transición entre dos huesos para deformar los codos y las rodillas.
var rig := Skeleton3D.new()
var body := MeshInstance3D.new()
# Sombrero del protagonista, aparte para poder cambiarlo por un casco.
var hat: MeshInstance3D
# Viajeros y bandidos iguales comparten malla: construirla es lo más costoso.
static var shared := {}
var cached := false
var surface := SurfaceTool.new()
var phase := 0.0
var pace := 0.0
var rest := []
var heading := 0.32
var traveler := false
# Silueta visible a través de los obstáculos; solo la necesita el jugador.
var extras := true
# El canal alfa indica cuánto cubre el tinte a los colores originales.
var tint := Color(0,0,0,0)

func bone(title: String, parent: int, joint: Vector3) -> int:
	var id := rig.get_bone_count()
	rig.add_bone(title)
	rig.set_bone_parent(id,parent)
	var origin := joint
	if parent >= 0:
		origin -= rest[parent]
	rest.append(joint)
	rig.set_bone_rest(id,Transform3D(Basis.IDENTITY,origin))
	rig.reset_bone_pose(id)
	return id

func vertex(p: Vector3, n: Vector3, a: int, b: int, blend: float) -> void:
	surface.set_normal(n)
	surface.set_bones(PackedInt32Array([a,b,0,0]))
	surface.set_weights(PackedFloat32Array([1.0-blend,blend,0,0]))
	surface.add_vertex(p)

func form(joint: int, color: String, base: Vector3, rings: Array, sides := 10, other := 0) -> void:
	if cached:
		return
	surface.set_color(Color(color).lerp(Color(tint,1),tint.a))
	var loops := []
	var weights := []
	for ring in rings:
		var points := []
		for i in sides:
			var a := TAU*(i+0.5)/sides
			points.append(base+Vector3(sin(a)*ring[1],ring[0],cos(a)*ring[2]))
		loops.append(points)
		weights.append(ring[3] if ring.size()>3 else 0.0)
	for j in loops.size():
		var ring: Array = loops[j]
		for i in sides:
			var k := (i+1)%sides
			if j==0 or j==loops.size()-1:
				var n := Vector3.DOWN if j==0 else Vector3.UP
				for l in ([0,i,k] if j==0 else [0,k,i]):
					vertex(ring[l],n,joint,other,weights[j])
			if j==0:
				continue
			var prev: Array = loops[j-1]
			var normal: Vector3 = (prev[k]-prev[i]).cross(ring[i]-prev[i]).normalized()
			for index in [0,2,1,1,2,3]:
				var row := j-1+int(index/2)
				vertex(loops[row][i if index%2==0 else k],normal,joint,other,weights[row])

func band(joint: int, color: String, x: float,y: float,z: float, w: float,h: float,d: float,sides := 10) -> void:
	form(joint,color,Vector3(x,y,z),[[-h/2,w,d],[h/2,w,d]],sides)

func brim() -> void:
	band(2,"693323",0,1.887,0,0.406,0.055,0.405,14)
	form(2,"ac5527",Vector3.ZERO,[[1.91,0.283,0.28],[2.04,0.229,0.231],[2.095,0.133,0.146]],12)
	band(2,"ffc451",0,1.941,0,0.28,0.048,0.28,12)

func _ready() -> void:
	rig.name = "Skeleton3D"
	add_child(rig)
	rig.add_child(body)
	body.name = "Mercader"
	body.skeleton = NodePath("..")
	var key := [traveler,tint]
	cached = shared.has(key)
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	bone("Cadera",-1,Vector3(0,0.87,0))
	bone("Pecho",0,Vector3(0,1.08,0))
	bone("Cabeza",1,Vector3(0,1.53,0))
	for side in [-1,1]:
		var suffix := "_I" if side<0 else "_D"
		var leg := bone("Muslo"+suffix,0,Vector3(side*0.13,0.88,0))
		bone("Rodilla"+suffix,leg,Vector3(side*0.13,0.47,0))
		bone("Pie"+suffix,leg+1,Vector3(side*0.13,0.13,0))
		var arm := bone("Brazo"+suffix,1,Vector3(side*0.325,1.39,0))
		bone("Codo"+suffix,arm,Vector3(side*0.34,1.09,0))
		bone("Mano"+suffix,arm+1,Vector3(side*0.34,0.84,0))
		var x: float = side*0.13
		form(leg,"383344",Vector3(x,0,0),[[0.24,0.092,0.1,1],[0.42,0.1,0.105,1],[0.47,0.096,0.11,0.5],[0.53,0.105,0.12],[0.85,0.14,0.145],[0.94,0.105,0.12]],8,leg+1)
		band(leg+1,"623929",x,0.24,0,0.108,0.30,0.12)
		band(leg+1,"a86638",x,0.37,0,0.12,0.06,0.136)
		band(leg+2,"342431",x,0.05,0.046,0.124,0.074,0.193)
		band(leg+2,"75402e",x,0.119,0.046,0.12,0.095,0.18)
		x = side*0.34
		form(arm,"fff0c4",Vector3(x,0,0),[[0.91,0.078,0.083,1],[1.04,0.092,0.088,1],[1.09,0.098,0.099,0.52],[1.14,0.114,0.11],[1.33,0.138,0.134],[1.43,0.112,0.115],[1.465,0.04,0.04]],8,arm+1)
		band(arm+1,"79432b",x,0.94,0,0.101,0.16,0.102)
		band(arm+1,"ffbc48",x,1.005,0,0.104,0.03,0.106)
		band(arm+2,"e69561",x,0.805,0.015,0.086,0.146,0.086)
	form(0,"8a3c35" if traveler else "186479",Vector3.ZERO,[[0.75,0.323,0.224],[0.97,0.24,0.156],[1.07,0.24,0.16,0.48],[1.29,0.302,0.196,1],[1.414,0.3,0.164,1],[1.49,0.14,0.128,1]],12,1)
	band(0,"eb9d32",0,0.78,0,0.324,0.045,0.226)
	band(0,"552e23",0,1.0,0,0.268,0.11,0.189)
	band(0,"ffd360",0,1.0,0.188,0.092,0.09,0.025,4)
	band(1,"a42b26",0,1.47,0,0.25,0.14,0.225)
	band(1,"ee482a",0,1.527,0,0.24,0.067,0.228)
	form(2,"f8b379",Vector3.ZERO,[[1.54,0.125,0.135],[1.61,0.217,0.216],[1.8,0.224,0.229],[1.93,0.18,0.184]])
	band(2,"603127",0,1.753,-0.085,0.236,0.27,0.196)
	for s in [-1,1]:
		band(2,"47292b",s*0.089,1.725,0.21,0.027,0.064,0.023,6)
		band(2,"e69964",s*0.222,1.7,-0.003,0.036,0.102,0.055)
	band(2,"d88254",0,1.662,0.222,0.038,0.048,0.039,6)
	if traveler:
		brim()
	band(1,"874224",0,1.248,-0.258,0.28,0.445,0.176,8)
	band(1,"c98240",0,1.35,-0.277,0.287,0.135,0.182,8)
	band(1,"ffc55c",0,1.265,-0.447,0.052,0.094,0.027,4)
	for s in [-1,1]:
		band(1,"693628",s*0.162,1.296,0.145,0.047,0.349,0.046,6)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.9
	if not cached:
		surface.set_material(mat)
		shared[key] = surface.commit()
	body.mesh = shared[key]
	cached = false
	body.skin = rig.create_skin_from_rest_transforms()
	if not traveler:
		surface = SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		brim()
		surface.set_material(mat)
		hat = MeshInstance3D.new()
		rig.add_child(hat)
		hat.skeleton = NodePath("..")
		hat.mesh = surface.commit()
		hat.skin = body.skin
	if not traveler and extras:
		var outline := MeshInstance3D.new()
		rig.add_child(outline)
		outline.skeleton = NodePath("..")
		outline.mesh = body.mesh
		outline.skin = body.skin
		outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ghost := StandardMaterial3D.new()
		ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ghost.no_depth_test = true
		ghost.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ghost.albedo_color = Color(1,0.81,0.36,0.31)
		outline.material_override = ghost
		outline.name = "Silueta"
		outline.hide()
	rotation.y = heading

func pose(delta: float, velocity: Vector2) -> void:
	var speed := velocity.length()
	pace = move_toward(pace,minf(speed/3.5,1.0),delta*7)
	if speed > 0.01:
		heading = lerp_angle(heading,atan2(velocity.x,velocity.y),1-exp(-delta*14))
	rotation.y = heading
	phase += delta*maxf(1.7,speed*2.35)
	rig.set_bone_pose_position(0,rest[0]+Vector3(0,0.044*pace*absf(sin(phase)),0))
	rig.set_bone_pose_rotation(1,Quaternion.from_euler(Vector3(0.13*pace+0.026*sin(phase),0.19*sin(phase)*pace,0)))
	rig.set_bone_pose_rotation(2,Quaternion(Vector3.UP,-0.10*sin(phase)))
	for side in 2:
		var id := 3+side*6
		var cycle := phase+PI*side
		var swing := sin(cycle)*pace
		var bend := maxf(0,cos(cycle))*pace
		rig.set_bone_pose_rotation(id,Quaternion(Vector3.RIGHT,-0.69*swing-0.31*bend))
		rig.set_bone_pose_rotation(id+1,Quaternion(Vector3.RIGHT,0.07+1.09*bend))
		rig.set_bone_pose_rotation(id+2,Quaternion(Vector3.RIGHT,0.25*swing-0.45*bend))
		rig.set_bone_pose_rotation(id+3,Quaternion(Vector3.RIGHT,0.61*swing))
		rig.set_bone_pose_rotation(id+4,Quaternion(Vector3.RIGHT,-0.24-0.62*pace))
