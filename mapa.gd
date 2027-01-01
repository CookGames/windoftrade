extends Node3D
const Trade = preload("res://comercio.gd")
const WOOD := "73412b"
const TIMBER := "aa6535"
const ROAD := "e7b879"
const GRASS := "8eaf50"
const ROOFS := ["b64728","335565","8b3941","297372","ce6337"]
const LINKS := [[0,1],[0,2],[1,3],[2,3],[5,1],[6,0],[5,6],[6,7],[7,8],[0,8],[8,9],[2,9],
	[10,5],[11,6],[12,7],[10,11],[11,12],[7,13],[8,14],[13,14]]
var batches := {}
var surfaces := {}
const MATERIALS := [
	["grass_ground",4.8,1.08,0.4],
	["dirt_floor",3.9,1.32,0.44],
	["clay_roof_tiles",3.0,1.72,0.19],
	["oak_wood_planks",2.5,1.6,0.51],
	["white_plaster_02",2.5,1.75,0.53]
]

func finish(id: int) -> ShaderMaterial:
	if not surfaces.has(id):
		var data: Array = MATERIALS[id-1]
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://pbr/surface.gdshader")
		for layer in [["diffuse","Diffuse"],["relief","nor_gl"],["rough","Rough"]]:
			mat.set_shader_parameter(layer[0],load("res://pbr/%s_%s.webp" % [data[0],layer[1]]))
		mat.set_shader_parameter("span",data[1])
		mat.set_shader_parameter("strength",data[2])
		mat.set_shader_parameter("midpoint",data[3])
		mat.set_shader_parameter("roofing",id==3)
		surfaces[id] = mat
	return surfaces[id]
var rng := RandomNumberGenerator.new()
var model
var blades := []
var hull: Node3D
var clock := 0.0
var travelers := []
var discoveries := []
const CACHE := [Vector2(-45,36),Vector2(-67,-82),Vector2(62,40),Vector2(-10,-30),Vector2(-32,-107),Vector2(150,-78)]

func put(kind: int, p: Vector3, size: Vector3, color: String, rot := Vector3.ZERO) -> void:
	var layer := 0
	if color==GRASS:
		layer = 1
	elif color==ROAD:
		layer = 2
	elif color in ROOFS and kind==0 and size.x>4:
		layer = 3
	elif color in [TIMBER,WOOD] and kind==0:
		layer = 4
	elif color in ["ffdfa1","edc488","e8d2a3"]:
		layer = 5
	var key := Vector3i(floori(p.x/24),kind+layer*4,floori(p.z/24))
	if not batches.has(key):
		batches[key] = []
	batches[key].append([Transform3D(Basis.from_euler(rot)*Basis.from_scale(size),p),Color(color)])

func box(p: Vector3, size: Vector3, color: String, rot := Vector3.ZERO) -> void:
	put(0,p,size,color,rot)

func cone(p: Vector3, w: float,h: float,color: String) -> void:
	put(1,p,Vector3(w,h,w),color)

func drum(p: Vector3,w: float,h: float,color: String) -> void:
	put(2,p,Vector3(w,h,w),color)

func oval(p: Vector3,w: float,h: float,d: float,color: String) -> void:
	put(3,p,Vector3(w,h,d),color)

func flush() -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1
	var meshes := [BoxMesh.new(),CylinderMesh.new(),CylinderMesh.new(),SphereMesh.new()]
	meshes[1].top_radius = 0
	for i in [1,2]:
		meshes[i].height = 1
		meshes[i].radial_segments = 8
	meshes[3].radial_segments = 8
	meshes[3].rings = 4
	for mesh in meshes:
		mesh.material = mat
	for key in batches:
		var list: Array = batches[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = meshes[key.y%4]
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i,list[i][0])
			mm.set_instance_color(i,list[i][1])
		var node := MultiMeshInstance3D.new()
		if key.y>=4:
			node.material_override = finish(int(key.y/4))
		node.multimesh = mm
		add_child(node)
	batches.clear()

func block(p: Vector3, w: float,d: float) -> void:
	for x in range(ceili(p.x-w/2),floori(p.x+w/2)+1):
		for z in range(ceili(p.z-d/2),floori(p.z+d/2)+1):
			model.obstacles[Vector2i(x,z)] = true

func cottage(p: Vector3,roof: String) -> void:
	block(p,4.7,3.8)
	box(p+Vector3.UP*1.36,Vector3(4.2,2.7,3.4),"ffdfa1")
	box(p+Vector3.UP*0.25,Vector3(4.35,0.5,3.53),"908073")
	for s in [-1,1]:
		for t in [-1,1]:
			box(p+Vector3(s*2.08,1.54,t*1.69),Vector3(0.18,2.55,0.18),WOOD)
		for y in [0.56,2.57]:
			box(p+Vector3(0,y,s*1.73),Vector3(4.33,0.15,0.15),WOOD)
			box(p+Vector3(s*2.1,y,0),Vector3(0.14,0.15,3.56),WOOD)
		if s==1:
			for i in 9:
				box(p+Vector3(0,2.78+i*0.16,0),Vector3(4.19,0.17,3.35-i*0.37),"edc488")
		box(p+Vector3(0,3.37,1.04*s),Vector3(4.83,0.24,2.84),roof,Vector3(s*0.71,0,0))
		for j in 6:
			box(p+Vector3(0,2.54+j*0.31,s*(2.14-j*0.36)),Vector3(4.93,0.13,0.18),roof)
		box(p+Vector3(s*1.34,1.6,1.79),Vector3(0.84,1,0.11),WOOD)
		for j in [-1,1]:
			box(p+Vector3(s*1.34+j*0.17,1.61,1.857),Vector3(0.25,0.78,0.05),"426171")
		box(p+Vector3(s*1.34,1.11,1.91),Vector3(1,0.1,0.31),TIMBER)
		box(p+Vector3(s*2.15,1.64,0),Vector3(0.08,1.05,0.97),WOOD)
		box(p+Vector3(s*2.21,1.64,0),Vector3(0.08,0.83,0.72),"ffba49")
	box(p+Vector3(1.38,4,-0.52),Vector3(0.56,1.64,0.6),"a87558")
	box(p+Vector3(1.38,4.85,-0.52),Vector3(0.69,0.19,0.73),"73504a")
	box(p+Vector3(0,1,1.8),Vector3(1.04,2,0.13),WOOD)
	for i in 5:
		box(p+Vector3(-0.38+i*0.19,1,1.883),Vector3(0.16,1.84,0.06),TIMBER)
	box(p+Vector3(0,0.14,2),Vector3(1.4,0.23,0.69),"bdab90")

func tavern(p: Vector3) -> void:
	box(p+Vector3(0,2.72,2.5),Vector3(2.5,0.66,0.12),WOOD)
	box(p+Vector3(0,2.72,2.57),Vector3(2.32,0.5,0.04),"ffcf70")
	var sign := Label3D.new()
	sign.text = "TABERNA"
	sign.font_size = 64
	sign.pixel_size = 0.0068
	sign.outline_size = 0
	sign.modulate = Color("54291d")
	sign.position = p+Vector3(0,2.72,2.61)
	add_child(sign)
	for s in [-1,1]:
		var barrel := p+Vector3(s*1.6,0,2.35)
		block(barrel,0.8,0.8)
		drum(barrel+Vector3.UP*0.42,0.66,0.84,TIMBER)
		for y in [0.18,0.66]:
			drum(barrel+Vector3.UP*y,0.7,0.06,"473633")
		drum(barrel+Vector3.UP*0.95,0.2,0.24,"ffcf70")
		oval(barrel+Vector3.UP*1.09,0.24,0.12,0.24,"fff7e3")

func stall(p: Vector3, tint: String) -> void:
	block(p,3.6,1.8)
	for s in [-1,1]:
		box(p+Vector3(s*1.55,1.27,0),Vector3(0.14,2.6,0.14),WOOD)
	for i in 9:
		var col: String = tint if i%2==0 else "ffedbe"
		box(p+Vector3(-1.6+0.4*i,2.49,0),Vector3(0.409,0.12,2.17),col,Vector3(0.25,0,0))
		box(p+Vector3(-1.6+0.4*i,2.08,1.04),Vector3(0.4,0.32,0.09),col)
	box(p+Vector3.UP*0.49,Vector3(3.1,0.91,1.18),TIMBER)
	for i in 3:
		box(p+Vector3(i-1,1,0),Vector3(0.94,0.18,1.03),WOOD)
		for j in 9:
			oval(p+Vector3(i-1.28+0.28*(j%3),1.16,-0.29+0.28*floori(j/3.0)),0.29,0.29,0.29,["e74321","f5b52a","89bc38"][i])
	for s in [-1,1]:
		var barrel := p+Vector3(2*s,0,0.36)
		drum(barrel+Vector3.UP*0.51,0.77,1,TIMBER)
		for y in [0.19,0.78,1.02]:
			drum(barrel+Vector3.UP*y,0.8,0.07,"473633")

func prop(parent: Node3D,p: Vector3,size: Vector3,color: String) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = BoxMesh.new()
	item.mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	item.material_override = mat
	parent.add_child(item)
	item.position = p
	return item

func mill(p: Vector3) -> void:
	block(p,4,4)
	drum(p+Vector3.UP*3,3.75,6,"e8d2a3")
	cone(p+Vector3.UP*7,4.7,2.65,"8c382a")
	var rotor := Node3D.new()
	add_child(rotor)
	rotor.position = p+Vector3(0,5,2.5)
	blades.append(rotor)
	for i in 4:
		var arm := Node3D.new()
		rotor.add_child(arm)
		arm.rotation.z = PI*i/2
		prop(arm,Vector3(0,1.98,0),Vector3(0.15,4,0.18),WOOD)
		prop(arm,Vector3(0.42,2.63,0),Vector3(0.74,2.54,0.11),"fff4ce")
		for j in 4:
			prop(arm,Vector3(0.4,1.39+j*0.84,0.07),Vector3(0.84,0.067,0.06),TIMBER)

func tree(p: Vector3,h: float) -> void:
	block(p,1.1,1.1)
	drum(p+Vector3.UP*h*0.24,0.36,h*0.48,WOOD)
	if rng.randf()<0.64:
		for j in 3:
			cone(p+Vector3.UP*h*(0.47+j*0.17),h*(0.57-0.09*j),h*0.51,["235841","347646","568f48"][j])
	else:
		oval(p+Vector3.UP*h*0.66,h*0.68,h*0.61,h*0.68,"608737")
		oval(p+Vector3(0.47,h*0.79,0),h*0.49,h*0.48,h*0.52,"92b339")

func build(state) -> void:
	model = state
	rng.seed = 123456
	box(Vector3(-100,-1.23,70),Vector3(1300,1.6,1300),"328da5")
	box(Vector3(-137,-0.54,87.5),Vector3(458,1.08,457),GRASS)
	box(Vector3(-137,-0.56,87.5),Vector3(461,0.85,460),"f4cb85")
	drum(Vector3(148,-0.65,-92),51,1.28,"efcb81")
	drum(Vector3(148,-0.49,-92),48,1,GRASS)
	for i in 2300:
		var x := rng.randf_range(92.4,182)
		var z := rng.randf_range(-146,322)
		box(Vector3(x,-0.42,z),Vector3(rng.randf_range(0.4,2.6),0.025,0.09),"76c7cc")
	for link in LINKS:
		var a: Vector2 = Trade.POINTS[link[0]]
		var b: Vector2 = Trade.POINTS[link[1]]
		var mid := a.lerp(b,0.5)
		var size := (b-a).abs()
		box(Vector3(mid.x,0.014+link[1]*0.001,mid.y),Vector3(size.x+5,0.025,size.y+5),ROAD)
		for j in 180:
			var spot := a.lerp(b,rng.randf())+a.direction_to(b).orthogonal()*rng.randf_range(-2.4,2.4)
			oval(Vector3(spot.x,0.031,spot.y),rng.randf_range(0.12,0.53),0.023,0.24,"d49f62")
	for i in Trade.POINTS.size():
		var origin: Vector2 = Trade.POINTS[i]
		var p := Vector3(origin.x,0,origin.y)
		drum(p+Vector3.UP*0.016,12,0.043,ROAD)
		cottage(p+Vector3(-5,0,-5),ROOFS[i%5])
		cottage(p+Vector3(5,0,-6),ROOFS[(i+2)%5])
		tavern(p+Vector3(5,0,-6))
		cottage(p+Vector3(-7,0,6),ROOFS[(i+1)%5])
		stall(p+Vector3(-3.65,0,1.7),ROOFS[i%5])
		if i in [5,8,12]:
			for j in 17:
				var rock := p+Vector3(6+j%5,0,4+floori(j/5.0))
				oval(rock,1.4,1.1+sin(j)*0.55,1.3,"6d7077" if i!=8 else "b6a387")
				block(rock,1.4,1.4)
		if i in [6,7,13]:
			for j in 12:
				var field := p+Vector3(5+(j%4)*1.6,0,6+floori(j/4.0)*1.6)
				if i==6:
					drum(field+Vector3.UP*0.43,0.95,0.88,"efb041")
					cone(field+Vector3.UP*1.08,1.1,0.58,"b97738")
				else:
					box(field+Vector3.UP*0.65,Vector3(0.75,1.2,1.6),"50743a")
					oval(field+Vector3(0.4,0.93,0.4),0.38,0.56,0.38,"733d75")
				block(field,1,1)
		if i==9:
			box(p+Vector3(11,0.06,0),Vector3(24,0.1,3),TIMBER)
			for j in 4:
				box(p+Vector3(18,0.24,2.1+j*1.5),Vector3(3.4,0.8,1.2),WOOD)
		if i in [1,4,10]:
			for j in 9:
				tree(p+Vector3(10+j%3*2.7,0,5+floori(j/3.0)*2.5),4.4+j%4)
		if i in [2,3,14]:
			var tower := p+Vector3(9,0,-6)
			block(tower,3,3)
			drum(tower+Vector3.UP*3.1,3.3,6.2,"c0af91")
			for y in [2,4,6]:
				drum(tower+Vector3.UP*y,3.56,0.23,"726c69")
			cone(tower+Vector3.UP*7.7,4.2,3.1,ROOFS[i%5])
		for j in 6:
			var a := p+Vector3(3.8+j,0,4)
			box(a+Vector3.UP*0.52,Vector3(0.15,1,0.15),WOOD)
			for y in [0.36,0.8]:
				box(a+Vector3.UP*y,Vector3(1,0.13,0.12),TIMBER)
			block(a,1,0.7)
		if i in [0,2,11]:
			mill(p+Vector3(-10,0,-4))
			for j in 17:
				box(p+Vector3(4+j*0.48,0.21,7),Vector3(0.33,0.43,5.6),"d08d2f" if j%2==0 else "dba735")
				for k in 20:
					var ear := p+Vector3(4+j*0.48,rng.randf_range(0.48,0.65),4.4+k*0.269)
					cone(ear,0.19,0.48,"ffd765")
		if i in [3,4]:
			box(p+Vector3(11 if i==3 else -15,0.064,0),Vector3(22 if i==3 else 30,0.1,3),TIMBER)
	for i in 8600:
		var p := Vector2(rng.randf_range(-364,90),rng.randf_range(-139,314))
		if CACHE.any(func(location): return p.distance_to(location)<2.5):
			continue
		var gap := clearance(p)
		if gap<3:
			continue
		var point := Vector3(p.x,0,p.y)
		if gap>10 and sin(p.x*0.13)+cos(p.y*0.15)>0.0:
			tree(point,rng.randf_range(3.5,6.9))
		elif gap>11 and i%8==0:
			oval(point,1.8,1.7,1.6,"858678")
			block(point,2.2,2)
	for i in 25000:
		var x := rng.randf_range(-365,91)
		var z := rng.randf_range(-140,315)
		if clearance(Vector2(x,z))>1.8:
			var p := Vector3(x,0,z)
			oval(p,1.18,0.027,0.87,"98b74d" if i%2 else "82a346")
			if i%2==0:
				cone(p+Vector3.UP*0.13,0.18,0.27,"568434")
				cone(p+Vector3(0.14,0.09,0),0.13,0.23,"62923b")
				if i%6==0:
					oval(p+Vector3.UP*0.26,0.16,0.12,0.16,"ffdb69" if i%4 else "fff7ce")
	for i in 180:
		var a := TAU*i/180
		var p := Vector3(-137+cos(a)*360,0,87+sin(a)*360)
		if p.x<98:
			cone(p,34,rng.randf_range(25,63),"657c64")
	hull = Node3D.new()
	add_child(hull)
	hull.position = Vector3(99,0,-92)
	prop(hull,Vector3.ZERO,Vector3(5,1.2,2.3),WOOD)
	prop(hull,Vector3.UP*0.6,Vector3(5.3,0.19,2.5),TIMBER)
	prop(hull,Vector3.UP*3,Vector3(0.16,6,0.16),WOOD)
	prop(hull,Vector3(0.1,3.5,0),Vector3(3.3,3.5,0.08),"ffe4ae")
	prop(hull,Vector3(0.65,5.8,0),Vector3(1.25,0.56,0.11),"c34027")
	for location in CACHE:
		var chest := Node3D.new()
		add_child(chest)
		chest.position = Vector3(location.x,0,location.y)
		prop(chest,Vector3.UP*0.41,Vector3(1.3,0.8,0.82),WOOD)
		prop(chest,Vector3.UP*0.79,Vector3(1.35,0.25,0.86),TIMBER)
		for x in [-0.46,0.46]:
			prop(chest,Vector3(x,0.48,0),Vector3(0.13,0.93,0.9),"fabe37")
		prop(chest,Vector3(0,0.64,0.44),Vector3(0.21,0.24,0.09),"ffd674")
		var gem := prop(chest,Vector3.UP*1.6,Vector3.ONE*0.32,"ffdb49")
		gem.rotation.z = PI/4
		discoveries.append(chest)
	for pair in LINKS:
		var walker := preload("res://mercader.gd").new()
		walker.traveler = true
		walker.scale = Vector3.ONE*0.89
		add_child(walker)
		travelers.append(walker)
	flush()

static func clearance(p: Vector2) -> float:
	return minf(absf(fposmod(p.x+121,130)-65),absf(fposmod(p.y+32,120)-60))

func _process(delta: float) -> void:
	clock += delta
	for i in travelers.size():
		var a: Vector2 = Trade.POINTS[LINKS[i][0]]
		var b: Vector2 = Trade.POINTS[LINKS[i][1]]
		var t := fposmod(clock*2.1+5+i*29,a.distance_to(b)*2)
		var going := t<a.distance_to(b)
		var direction := a.direction_to(b)
		var location := a+direction*pingpong(t,a.distance_to(b))+direction.orthogonal()*0.55
		var actor = travelers[i]
		actor.position = Vector3(location.x,0.05,location.y)
		actor.visible = location.distance_squared_to(model.pos)<1600
		if actor.visible:
			actor.pose(delta,direction*(2.1 if going else -2.1))
	for chest in discoveries:
		chest.get_child(-1).rotation.y = clock*2
		chest.get_child(-1).position.y = 1.6+0.12*sin(clock*3)
	for rotor in blades:
		rotor.rotation.z = clock*0.63
	if hull:
		hull.rotation.x = sin(clock*2)*0.07
		hull.position.y = sin(clock*2)*0.09

