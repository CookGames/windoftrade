extends Node3D
const Trade = preload("res://comercio.gd")
const Roads = preload("res://caminos.gd")
const Town = preload("res://ciudadanos.gd")
const Plots = preload("res://ciudad.gd")
const Grain = preload("res://ruido.gd")
const WOOD := "73412b"
const TIMBER := "aa6535"
const ROAD := "e7b879"
const GRASS := "8eaf50"
# Tejado, pared y toldo según el producto del pueblo.
const ROOFS := ["b64728","56703f","8b3941","3f8fa6","4d525c","c98a2b","7b3048","335565"]
const WALLS := ["ffdfa1",TIMBER,"f3d9c4","fff7ea","aaa59e","f6cf7c","e5c3a8","dfe8e6"]
var batches := {}
# Faroles y fuegos para el resplandor: [posición, tamaño del halo].
var lamps := []
# Chimeneas que echan humo y fuegos con ascuas.
var vents := []
var flames := []
static var surfaces := {}
# Textura, metros que cubre, detalle, color medio, relieve y factor de rugosidad.
const MATERIALS := [
	["grass_ground",4.8,0.8,Color(0.4,0.42,0.28),0.8,0.95],
	["dirt_floor",3.9,0.75,Color(0.76,0.68,0.58),0.9,0.95],
	["clay_roof_tiles",3.0,0.55,Color(0.36,0.2,0.14),0.9,0.72],
	["brown_planks_05",2.2,0.8,Color(0.6,0.58,0.53),1.0,0.72],
	["white_plaster_02",2.5,0.9,Color(0.54,0.52,0.48),0.8,0.95],
	["castle_wall_slates",2.6,0.7,Color(0.54,0.49,0.4),0.9,1.15],
	["cobblestone_floor_04",3.4,0.62,Color(0.54,0.49,0.38),0.9,0.85],
	["rock_face",7.0,1.5,Color(0.38,0.27,0.19),2.2,1.0],
	["bark_brown_02",1.5,0.9,Color(0.37,0.34,0.25),1.6,1.0],
	["coast_sand_01",5.0,0.8,Color(0.51,0.45,0.36),1.0,1.0],
	["rough_linen",1.1,0.8,Color(0.57,0.67,0.8),0.8,1.1]
]
# Cuánto varía cada material con el ruido.
const VARIETY := [0.3,0.24,0.14,0.14,0.1,0.14,0.2,0.16,0.14,0.16,0.06]
# Colores de las piezas de piedra, de las rocas y de las que dan luz.
const STONES := ["908073","aaa59e","b6b0a6","94908a","bdab90","c9bda4","d3c3a6","b6a387","c4b295","a8967b","7b6f6a","a87558","73504a","54494a","b8ad9b","9a9082","6b5f5c"]
const ROCKS := ["858678","6d7077","7b7e84","85888e","4a4447","8a5a44"]
const SHINING := {"ffd479":2.2,"ffba49":1.25,"ff8a2b":2.6}
const COBBLE := "c6a67c"
const SAND := ["f4cb85","efcb81"]
const LEAVES := ["235841","347646","568f48","608737","92b339"]
const CLOTH := 11
const EMITTER := 12
const FOLIAGE := 13
# Capa que la cámara espejo del agua no dibuja.
const UNSEEN := 2

func finish(id: int) -> ShaderMaterial:
	if not surfaces.has(id):
		var mat := ShaderMaterial.new()
		if id==EMITTER:
			mat.shader = preload("res://pbr/luz.gdshader")
			surfaces[id] = mat
			return mat
		if id==FOLIAGE:
			mat.shader = preload("res://pbr/follaje.gdshader")
			mat.set_shader_parameter("noise",Grain.texture())
			surfaces[id] = mat
			return mat
		var data: Array = MATERIALS[id-1]
		mat.shader = preload("res://pbr/surface.gdshader")
		for layer in [["diffuse","Diffuse"],["relief","nor_gl"],["rough","Rough"]]:
			mat.set_shader_parameter(layer[0],load("res://pbr/%s_%s.webp" % [data[0],layer[1]]))
		mat.set_shader_parameter("span",data[1])
		mat.set_shader_parameter("strength",data[2])
		mat.set_shader_parameter("average",Vector3(data[3].r,data[3].g,data[3].b))
		mat.set_shader_parameter("depth",data[4])
		mat.set_shader_parameter("polish",data[5])
		mat.set_shader_parameter("roofing",id==3)
		mat.set_shader_parameter("noise",Grain.texture())
		mat.set_shader_parameter("variety",VARIETY[id-1])
		surfaces[id] = mat
	return surfaces[id]
var rng := RandomNumberGenerator.new()
var model
var blades := []
var hull: Node3D
var water: ShaderMaterial
# Solo con gráficos altos: hierba y calcomanías de los sectores.
var lush := true
var ship: Node3D
var clock := 0.0
var thickness := FastNoiseLite.new()
var discoveries := []
const CACHE := [Vector2(-50,45),Vector2(-141,-129),Vector2(55,86),Vector2(30,-60),Vector2(-90,-172),Vector2(325,-63)]

func put(kind: int, p: Vector3, size: Vector3, color: String, rot := Vector3.ZERO, cover := 0) -> void:
	var layer := cover
	if cover>0:
		pass
	elif color==GRASS:
		layer = 1
	elif color==ROAD:
		layer = 2
	elif color in ROOFS and kind==0 and size.x>4:
		layer = 3
	elif color==WOOD and kind==2:
		layer = 9
	elif color in [TIMBER,WOOD] and kind in [0,2]:
		layer = 4
	elif color in SAND:
		layer = 10
	elif color in LEAVES and kind in [1,3]:
		layer = FOLIAGE
	elif color in WALLS or color in ["edc488","e8d2a3"]:
		layer = 5
	elif color in STONES and kind!=3:
		layer = 6
	elif color in ROCKS and kind==3:
		layer = 8
	elif SHINING.has(color):
		layer = EMITTER
		lamps.append([p,2.6 if color=="ffd479" else 0.0])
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

static var stock := []

func meshes() -> Array:
	if stock.is_empty():
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = 1
		stock = [BoxMesh.new(),CylinderMesh.new(),CylinderMesh.new(),SphereMesh.new()]
		stock[1].top_radius = 0
		for i in [1,2]:
			stock[i].height = 1
			stock[i].radial_segments = 8
		stock[3].radial_segments = 8
		stock[3].rings = 4
		for mesh in stock:
			mesh.material = mat
	return stock

func flush(parent: Node3D = self) -> void:
	for key in batches:
		var list: Array = batches[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = meshes()[key.y%4]
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i,list[i][0])
			mm.set_instance_color(i,list[i][1])
		var node := MultiMeshInstance3D.new()
		if key.y>=4:
			node.material_override = finish(int(key.y/4))
		if int(key.y/4) in [1,10]:
			node.layers = UNSEEN
		node.multimesh = mm
		parent.add_child(node)
	batches.clear()

# Superficie plana a partir de triángulos, con la cara hacia arriba.
func surface(points: PackedVector2Array, triangles: PackedInt32Array, y: float, color: String, layer: int) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	tool.set_color(Color(color))
	for p in points:
		tool.add_vertex(Vector3(p.x,y,p.y))
	for i in range(0,triangles.size(),3):
		var a := triangles[i]
		var b := triangles[i+1]
		var c := triangles[i+2]
		var up := (points[b]-points[a]).cross(points[c]-points[a])>0
		for id in [a,b,c] if up else [a,c,b]:
			tool.add_index(id)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	if layer>0:
		node.material_override = finish(layer)
	else:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		mat.roughness = 1
		node.material_override = mat
	# Desde debajo del agua el terreno taparía el reflejo.
	node.layers = UNSEEN
	add_child(node)

func ribbon(line: PackedVector2Array, y: float) -> void:
	var points := PackedVector2Array()
	var triangles := PackedInt32Array()
	for i in line.size():
		var side := line[maxi(i-1,0)].direction_to(line[mini(i+1,line.size()-1)]).orthogonal()
		var wide := 2.6+0.25*sin(i*0.9)
		points.append(line[i]+side*wide)
		points.append(line[i]-side*wide)
		if i>0:
			triangles.append_array([i*2-2,i*2-1,i*2,i*2-1,i*2+1,i*2])
	surface(points,triangles,y,ROAD,2)

func plaza(center: Vector2, radius: float, y: float) -> void:
	var ring := PackedVector2Array()
	for i in 40:
		var angle := TAU*i/40
		ring.append(center+Vector2.from_angle(angle)*(radius+0.7*sin(angle*5+center.x)+0.4*sin(angle*9)))
	surface(ring,Geometry2D.triangulate_polygon(ring),y,COBBLE,7)

func block(p: Vector3, w: float,d: float) -> void:
	for x in range(ceili(p.x-w/2),floori(p.x+w/2)+1):
		for z in range(ceili(p.z-d/2),floori(p.z+d/2)+1):
			model.obstacles[Vector2i(x,z)] = true

func cottage(p: Vector3,roof: String,wall := "ffdfa1") -> void:
	block(p,4.7,3.8)
	box(p+Vector3.UP*1.36,Vector3(4.2,2.7,3.4),wall)
	box(p+Vector3.UP*0.25,Vector3(4.35,0.5,3.53),"908073")
	for s in [-1,1]:
		for t in [-1,1]:
			box(p+Vector3(s*2.08,1.54,t*1.69),Vector3(0.18,2.55,0.18),WOOD)
		for y in [0.56,2.57]:
			box(p+Vector3(0,y,s*1.73),Vector3(4.33,0.15,0.15),WOOD)
			box(p+Vector3(s*2.1,y,0),Vector3(0.14,0.15,3.56),WOOD)
		if s==1:
			for i in 9:
				box(p+Vector3(0,2.78+i*0.16,0),Vector3(4.19,0.17,3.35-i*0.37),wall)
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
	vents.append(p+Vector3(1.38,5.1,-0.52))
	box(p+Vector3(1.38,4.85,-0.52),Vector3(0.69,0.19,0.73),"73504a")
	box(p+Vector3(0,1,1.8),Vector3(1.04,2,0.13),WOOD)
	for i in 5:
		box(p+Vector3(-0.38+i*0.19,1,1.883),Vector3(0.16,1.84,0.06),TIMBER)
	box(p+Vector3(0,0.14,2),Vector3(1.4,0.23,0.69),"bdab90")

# Casa de dos plantas para las ciudades grandes.
func townhouse(p: Vector3, roof: String, wall: String) -> void:
	hall(p,4.2,3.4,4.7,roof,wall)
	box(p+Vector3(0,1.25,0),Vector3(4.28,2.5,3.48),"b6b0a6")
	for s in [-1,1]:
		box(p+Vector3(0,2.55,s*1.76),Vector3(4.4,0.2,0.16),WOOD)
		box(p+Vector3(s*1.42,1.5,1.77),Vector3(0.7,0.8,0.1),WOOD)
		box(p+Vector3(s*1.42,1.5,1.83),Vector3(0.5,0.6,0.05),"ffba49")
	box(p+Vector3(0,3.6,1.74),Vector3(0.9,1.1,0.1),WOOD)
	box(p+Vector3(0,3.6,1.8),Vector3(0.66,0.86,0.05),"ffba49")
	box(p+Vector3(1.3,6.0,-0.5),Vector3(0.56,1.8,0.6),"a87558")
	vents.append(p+Vector3(1.3,7.0,-0.5))

func fountain(p: Vector3, grand: bool) -> void:
	block(p,2.8,2.8)
	drum(p+Vector3.UP*0.3,2.9,0.6,"b6b0a6")
	drum(p+Vector3.UP*0.6,2.5,0.06,"a9dbe0")
	drum(p+Vector3.UP*0.95,0.5,1.5,"c9bda4")
	drum(p+Vector3.UP*1.55,1.4,0.18,"b6b0a6")
	drum(p+Vector3.UP*1.65,1.2,0.06,"d9f0ee")
	if grand:
		drum(p+Vector3.UP*2.3,0.34,1.3,"c9bda4")
		oval(p+Vector3.UP*3.1,0.6,0.6,0.6,"ffd35a")
		for s in [-1,1]:
			for t in [-1,1]:
				box(p+Vector3(s*1.25,1.9,t*1.25),Vector3(0.09,3.8,0.09),WOOD)
				box(p+Vector3(s*1.25+0.4,3.35,t*1.25),Vector3(0.8,0.6,0.05),"a32a33")
	else:
		oval(p+Vector3.UP*1.85,0.4,0.4,0.4,"c9bda4")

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
		put(0,p+Vector3(-1.6+0.4*i,2.49,0),Vector3(0.409,0.12,2.17),col,Vector3(0.25,0,0),CLOTH)
		put(0,p+Vector3(-1.6+0.4*i,2.08,1.04),Vector3(0.4,0.32,0.09),col,Vector3.ZERO,CLOTH)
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

func tree(p: Vector3,h: float,pine: bool) -> void:
	drum(p+Vector3.UP*h*0.24,0.36,h*0.48,WOOD)
	if pine:
		for j in 3:
			cone(p+Vector3.UP*h*(0.47+j*0.17),h*(0.57-0.09*j),h*0.51,["235841","347646","568f48"][j])
	else:
		oval(p+Vector3.UP*h*0.66,h*0.68,h*0.61,h*0.68,"608737")
		oval(p+Vector3(0.47,h*0.79,0),h*0.49,h*0.48,h*0.52,"92b339")

func timber(p: Vector3, count: int) -> void:
	# Pila de troncos.
	for row in 3:
		for i in count-row:
			put(2,p+Vector3((i-(count-row-1)/2.0)*0.72,0.36+row*0.62,0),Vector3(0.7,3.6,0.7),WOOD if (i+row)%2 else TIMBER,Vector3(PI/2,0,0))
	block(p,count*0.72,3.6)

func hall(p: Vector3, w: float, d: float, h: float, roof: String, wall: String) -> void:
	# Edificio grande de trabajo, con portón y vigas.
	block(p,w+0.4,d+0.4)
	box(p+Vector3.UP*h/2,Vector3(w,h,d),wall)
	box(p+Vector3.UP*0.25,Vector3(w+0.16,0.5,d+0.16),"908073")
	for i in 9:
		box(p+Vector3(0,h+(i+0.5)*d*0.0378,0),Vector3(w-0.02,d*0.038,d*(1-(i+0.5)/9.0)),wall)
	for s in [-1,1]:
		box(p+Vector3(0,h+d*0.17+0.1,s*(d/4+0.12)),Vector3(w+0.7,0.24,(d/2+0.5)/cos(0.6)),roof,Vector3(s*0.6,0,0))
		for t in [-1,1]:
			box(p+Vector3(s*(w/2-0.02),h/2,t*(d/2-0.02)),Vector3(0.22,h,0.22),WOOD)
		box(p+Vector3(s*w*0.34,h*0.62,d/2+0.02),Vector3(0.95,0.95,0.1),WOOD)
		box(p+Vector3(s*w*0.34,h*0.62,d/2+0.08),Vector3(0.7,0.7,0.05),"ffba49")
	box(p+Vector3(0,h-0.1,d/2+0.02),Vector3(w,0.18,0.14),WOOD)
	box(p+Vector3(0,1.15,d/2+0.04),Vector3(1.9,2.3,0.12),WOOD)
	for i in 6:
		box(p+Vector3(-0.72+i*0.29,1.1,d/2+0.12),Vector3(0.25,2.1,0.06),TIMBER)

func chimney(p: Vector3, h: float) -> void:
	box(p+Vector3.UP*h/2,Vector3(1.1,h,1.1),"7b6f6a")
	box(p+Vector3.UP*h,Vector3(1.35,0.3,1.35),"54494a")

func glow(p: Vector3, size: Vector3) -> void:
	var fire := prop(self,p,size,"ff8a2b")
	fire.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire.material_override.albedo_color = Color("ff8a2b")*1.4
	fire.material_override.albedo_color.a = 1
	lamps.append([p+Vector3(0,0.2,0.4),2.5+size.length()])
	flames.append(p+Vector3(0,0.1,0.25))

func crate(p: Vector3, size := 0.95) -> void:
	box(p+Vector3.UP*size/2,Vector3.ONE*size,TIMBER)
	for y in [0.08,0.92]:
		box(p+Vector3.UP*size*y,Vector3(size+0.06,0.1,size+0.06),WOOD)
	block(p,size,size)

func cask(p: Vector3, size: float) -> void:
	put(2,p+Vector3.UP*size/2,Vector3(size,size*1.35,size),TIMBER,Vector3(PI/2,0,0))
	for z in [-0.42,0.42]:
		put(2,p+Vector3(0,size/2,z*size),Vector3(size+0.06,0.09,size+0.06),"473633",Vector3(PI/2,0,0))
	block(p,size,size*1.3)

func boat(p: Vector3, tint: String) -> void:
	box(p+Vector3.UP*0.38,Vector3(3.3,0.5,1.3),tint)
	box(p+Vector3.UP*0.66,Vector3(3.5,0.13,1.5),WOOD)
	for s in [-1,1]:
		box(p+Vector3(s*1.75,0.52,0),Vector3(0.7,0.4,0.8),tint,Vector3(0,0,s*0.4))
	for x in [-0.7,0.5]:
		box(p+Vector3(x,0.76,0),Vector3(0.3,0.08,1.2),TIMBER)
	block(p,3.8,1.4)

func drying(p: Vector3, w: float, fish: bool) -> void:
	# Tendedero de pescado o de telas.
	for s in [-1,1]:
		box(p+Vector3(s*w/2,1.1,0),Vector3(0.14,2.2,0.14),WOOD)
	box(p+Vector3.UP*2.1,Vector3(w,0.09,0.09),WOOD)
	if fish:
		for i in int(w/0.45):
			oval(p+Vector3(-w/2+0.35+i*0.45,1.66,0),0.2,0.72,0.12,"9fb6bf" if i%2 else "7b98a8")
	else:
		for i in int(w/1.15):
			box(p+Vector3(-w/2+0.7+i*1.15,1.45,0),Vector3(1.0,1.25,0.05),["c8413f","2f7f9e","e8b23a","7a4a93","4f8f5b"][(i+int(absf(p.z)))%5])
	block(p,w,0.5)

func boulder(p: Vector3, size: float, tint := "858678") -> void:
	oval(p+Vector3.UP*size*0.2,size,size*0.9,size*0.95,tint)
	block(p,size,size)

func grain(p: Vector3) -> void:
	for j in 17:
		box(p+Vector3(4+j*0.6,0.21,10),Vector3(0.4,0.43,8),"d08d2f" if j%2==0 else "dba735")
		for k in 22:
			cone(p+Vector3(4+j*0.6,rng.randf_range(0.48,0.65),6.3+k*0.35),0.19,0.48,"ffd765")

func vines(p: Vector3, columns: int, rows: int) -> void:
	for x in columns:
		for z in rows:
			var q := p+Vector3(x*1.9,0,z*1.7)
			box(q+Vector3.UP*0.65,Vector3(0.75,1.2,1.5),"50743a")
			oval(q+Vector3(0.4,0.93,0.4),0.38,0.56,0.38,"733d75")
			oval(q+Vector3(0.4,0.7,-0.3),0.34,0.5,0.34,"5d2f66")
			block(q,1,1.5)

# Edificios propios de cada pueblo. Ocupan el sureste, el noreste y el oeste.
func trade_quarter(i: int, p: Vector3, roof: String, wall: String) -> void:
	var yard := p+Vector3(13,0,-6)
	match i:
		0: # Trigales: molino, granero, silos y trigal.
			mill(p+Vector3(-10,0,-4))
			hall(yard,7,5,3.4,"8b3941","c8553d")
			for x in [-1.3,1.6]:
				var silo := p+Vector3(20+x,0,-7)
				drum(silo+Vector3.UP*2.3,2.3,4.6,"e8d2a3")
				cone(silo+Vector3.UP*5.3,2.8,1.5,roof)
				block(silo,2.3,2.3)
			grain(p)
		1,10: # Pinar y Robledal: aserradero y madera apilada.
			for s in [-1,1]:
				for t in [-1,1]:
					box(yard+Vector3(s*3.2,1.5,t*2.1),Vector3(0.3,3,0.3),WOOD)
				box(yard+Vector3(0,3.5,s*1.25),Vector3(7.4,0.24,3.2),roof,Vector3(s*0.45,0,0))
			box(yard+Vector3.UP*0.8,Vector3(5,0.3,1.2),TIMBER)
			put(2,yard+Vector3(0.4,1.2,0),Vector3(1.7,0.07,1.7),"c9d2d6",Vector3(PI/2,0,0))
			put(2,yard+Vector3(-1.5,1.2,0),Vector3(0.6,2.6,0.6),WOOD,Vector3(0,0,PI/2))
			block(yard,6.8,4.6)
			timber(p+Vector3(8,0,9),5)
			timber(p+Vector3(13,0,9),5)
			if i==1:
				timber(p+Vector3(10.5,0,15),6)
				for j in 4:
					var stump := p+Vector3(17+j%2*2,0,8+j*2.4)
					drum(stump+Vector3.UP*0.25,0.9,0.5,TIMBER)
					block(stump,0.9,0.9)
			else:
				# Hornos de carbón.
				for j in 3:
					var kiln := p+Vector3(8+j*4.6,0,15.5)
					oval(kiln+Vector3.UP*0.4,3.6,4.2,3.6,"5b4a3f")
					glow(kiln+Vector3(0,0.5,1.75),Vector3(0.7,0.8,0.2))
					block(kiln,3.4,3.4)
				drum(p+Vector3(18,0.5,9),2.4,1,"2f2b2c")
				block(p+Vector3(18,0,9),2.2,2.2)
		2: # Villalba: telar, tendederos y cubas de tinte.
			hall(yard,8,5,3.6,roof,wall)
			for j in 3:
				drying(p+Vector3(11,0,7.5+j*3),8.5,false)
			for j in 4:
				var vat := p+Vector3(18.5,0,6.5+j*2.6)
				drum(vat+Vector3.UP*0.5,1.7,1,TIMBER)
				drum(vat+Vector3.UP*1.01,1.45,0.06,["c8413f","2f7f9e","e8b23a","7a4a93"][j])
				block(vat,1.7,1.7)
		11: # Dehesa: establo, redil con ovejas y balas de heno.
			mill(p+Vector3(-10,0,-4))
			hall(yard,8,5.4,3.6,"8b3941","c8553d")
			for side in 4:
				var along := Vector3(1,0,0) if side<2 else Vector3(0,0,1)
				var middle: Vector3 = p+Vector3(12,0,11.5)+[Vector3(0,0,-5),Vector3(0,0,5),Vector3(-6,0,0),Vector3(6,0,0)][side]
				var long := 12.0 if side<2 else 10.0
				for y in [0.4,0.85]:
					box(middle+Vector3.UP*y,Vector3(0.12,0.13,0.12)+along*long,TIMBER)
				block(middle,0.7+along.x*long,0.7+along.z*long)
			for j in 7:
				var sheep := p+Vector3(8+(j*3.3)-int(j/3)*8.5,0,8.5+int(j/3)*2.7)
				oval(sheep+Vector3.UP*0.68,1.25,0.85,0.85,"f6f1e4")
				oval(sheep+Vector3(0.66,0.85,0),0.42,0.42,0.38,"3b322f")
				for s in [-1,1]:
					for t in [-1,1]:
						box(sheep+Vector3(s*0.32,0.2,t*0.2),Vector3(0.12,0.4,0.12),"3b322f")
			for j in 3:
				put(2,p+Vector3(19.5,0.7,7+j*2),Vector3(1.4,1.5,1.4),"e0b24a",Vector3(0,0,PI/2))
				block(p+Vector3(19.5,0,7+j*2),1.5,1.4)
		3: # Puerto Sol: faro, almacén y muelle.
			var light := p+Vector3(17,0,-15)
			for j in 5:
				drum(light+Vector3.UP*(1+j*1.9),3.4-j*0.35,1.9,"f6f3ea" if j%2==0 else "c8413f")
			glow(light+Vector3.UP*10.5,Vector3(1.2,1.2,1.2))
			cone(light+Vector3.UP*11.9,2.3,1.5,roof)
			block(light,3.4,3.4)
			hall(yard,8,5,3.6,roof,wall)
			drying(p+Vector3(9,0,8),6,true)
			drying(p+Vector3(9,0,11),6,true)
			for j in 7:
				crate(p+Vector3(15+j%3*1.5,0,7+int(j/3)*1.5))
			boat(p+Vector3(16,0,14),"c8413f")
			box(p+Vector3(28,0.064,0),Vector3(24,0.1,3),TIMBER)
		4: # Isla Sal: salinas y montones de sal.
			for x in 3:
				for z in 2:
					var pan := p+Vector3(8+x*4.3,0,8+z*4.3)
					box(pan+Vector3.UP*0.1,Vector3(3.9,0.2,3.9),"e9dcc0")
					box(pan+Vector3.UP*0.17,Vector3(3.3,0.12,3.3),"a9dbe0" if (x+z)%2 else "d9f0ee")
					block(pan,3.9,3.9)
			for j in 4:
				var heap := p+Vector3(10+j*2.5,0,-4.5-j%2*2.2)
				cone(heap+Vector3.UP*0.95,2.5,1.9,"fffdf6")
				block(heap,1.9,1.9)
			box(p+Vector3(-34,0.064,0),Vector3(16,0.1,3),TIMBER)
		5: # Fragua: herrería con chimeneas, horno y yunques.
			hall(yard,8,5.4,3.5,roof,wall)
			chimney(yard+Vector3(-2.5,0,-1.5),7.6)
			chimney(yard+Vector3(2.5,0,-1.5),6.6)
			glow(yard+Vector3(0,0.9,2.9),Vector3(1.5,1.4,0.16))
			var oven := p+Vector3(9,0,9)
			drum(oven+Vector3.UP*1.5,3.4,3,"6b5f5c")
			cone(oven+Vector3.UP*3.6,3.4,1.4,"54494a")
			glow(oven+Vector3(0,0.9,1.6),Vector3(1.1,1.1,0.3))
			block(oven,3.4,3.4)
			for j in 3:
				var anvil := p+Vector3(13+j*2.4,0,7.5)
				drum(anvil+Vector3.UP*0.3,0.7,0.6,WOOD)
				box(anvil+Vector3.UP*0.76,Vector3(1.1,0.32,0.42),"3c4249")
				block(anvil,1,1)
			for j in 6:
				boulder(p+Vector3(8+j*2.1,0,14+j%2*1.8),2.0,"4a4447" if j%2 else "8a5a44")
		12: # Pedregal: bocamina, raíles y vagonetas.
			for j in 9:
				boulder(p+Vector3(9+j%5*2.4,0,15+int(j/5)*2.2),3.6+sin(j)*0.8,"6d7077")
			for j in 3:
				boulder(p+Vector3(11+j*2.2,1.8,16),3.2,"7b7e84")
			box(p+Vector3(13,1.2,13.3),Vector3(2.6,2.4,0.9),"17181b")
			for s in [-1,1]:
				box(p+Vector3(13+s*1.5,1.3,12.9),Vector3(0.35,2.6,0.35),TIMBER)
				box(p+Vector3(13+s*0.5,0.09,8.8),Vector3(0.12,0.1,8),"565b62")
			box(p+Vector3(13,2.7,12.9),Vector3(3.7,0.4,0.4),TIMBER)
			for j in 7:
				box(p+Vector3(13,0.05,5.4+j*1.1),Vector3(1.7,0.07,0.28),WOOD)
			for z in [7.0,10.0]:
				box(p+Vector3(13,0.75,z),Vector3(1.4,0.8,1.7),"565b62")
				oval(p+Vector3(13,1.2,z),1.2,0.6,1.4,"a8603f")
				block(p+Vector3(13,0,z),1.5,1.8)
			hall(yard,7,5,3.2,roof,wall)
			chimney(yard+Vector3(2.2,0,-1.4),6.2)
		8: # Cantera: gradas de piedra, bloques cortados y grúa.
			for j in 3:
				box(p+Vector3(13,0.55+j*1.1,14+j*1.3),Vector3(14-j*2.6,1.1,7.5-j*2.4),["b6a387","c4b295","a8967b"][j])
			block(p+Vector3(13,0,14),14,7.5)
			for j in 6:
				var cut := p+Vector3(8+j*2,0,7.3+j%2*0.8)
				box(cut+Vector3.UP*0.5,Vector3(1.3,1,1.1),"d3c3a6")
				block(cut,1.3,1.1)
			box(p+Vector3(20.5,3,8),Vector3(0.45,6,0.45),WOOD)
			box(p+Vector3(18.4,5.9,8),Vector3(5.6,0.35,0.35),TIMBER)
			box(p+Vector3(16.2,4.6,8),Vector3(0.07,2.4,0.07),"473633")
			box(p+Vector3(16.2,3.1,8),Vector3(1.2,0.9,1),"d3c3a6")
			block(p+Vector3(20.5,0,8),1,1)
			hall(yard,7,5,3.2,roof,"c4b295")
		6: # Colmenar: colmenas, flores y casa de la miel.
			hall(yard,7,5,3.3,roof,wall)
			for j in 15:
				var hive := p+Vector3(6+j%5*3,0,7+int(j/5)*3.6)
				box(hive+Vector3.UP*0.2,Vector3(1.1,0.4,1.1),WOOD)
				for y in 3:
					drum(hive+Vector3.UP*(0.62+y*0.42),1.15-y*0.18,0.42,"efb041" if y%2==0 else "dc962f")
				cone(hive+Vector3.UP*1.9,0.9,0.5,"b97738")
				block(hive,1.1,1.1)
			for j in 50:
				var flower := p+Vector3(rng.randf_range(5,20),0,rng.randf_range(5.5,17))
				cone(flower+Vector3.UP*0.16,0.14,0.34,"568434")
				oval(flower+Vector3.UP*0.38,0.26,0.16,0.26,["d9567c","fff7ce","8f6fd0","ffb63d"][j%4])
		7: # Viñedos: viñas y bodega con toneles.
			hall(yard,8,5.4,3.5,roof,wall)
			vines(p+Vector3(5.5,0,7),8,6)
			for j in 3:
				cask(p+Vector3(-12+j*1.9,0,-4),1.6)
		13: # Olivares: olivos, prensa y tinajas.
			for j in 12:
				var olive := p+Vector3(6.5+j%4*4,0,7+int(j/4)*4.2)
				drum(olive+Vector3.UP*0.8,0.5,1.6,"6e5a48")
				oval(olive+Vector3.UP*2.1,2.7,1.8,2.5,"8a9a62")
				oval(olive+Vector3(0.6,2.6,0.2),1.6,1.2,1.5,"a3b178")
				block(olive,1,1)
			hall(yard,7,5,3.2,roof,wall)
			var press := p+Vector3(-10,0,-4)
			drum(press+Vector3.UP*0.5,3.3,1,"b8ad9b")
			put(2,press+Vector3(0.5,1.5,0),Vector3(1.5,0.7,1.5),"9a9082",Vector3(0,0,PI/2))
			box(press+Vector3(0,1.5,0),Vector3(4.6,0.2,0.2),WOOD)
			block(press,3.3,3.3)
			for j in 4:
				var jar := p+Vector3(18.5,0,-10.5+j*1.3)
				oval(jar+Vector3.UP*0.6,0.95,1.3,0.95,"b8683f")
				drum(jar+Vector3.UP*1.25,0.5,0.22,"8d4b2c")
				block(jar,0.9,0.9)
		9: # Caleta: barcas, redes y muelles de pesca.
			for j in 3:
				boat(p+Vector3(9+j*4.6,0,8+j%2*2.6),["2f7f9e","e8b23a","c8413f"][j])
			for j in 2:
				drying(p+Vector3(9+j*7,0,14),5.5,true)
			hall(yard,7,5,3.2,roof,wall)
			box(p+Vector3(30,0.06,0),Vector3(24,0.1,3),TIMBER)
			for j in 4:
				box(p+Vector3(39,-0.1,2.1+j*1.5),Vector3(3.4,0.8,1.2),WOOD)
		14: # Almadraba: ahumadero, secaderos y anclas.
			hall(yard,9,5.4,3.6,roof,wall)
			chimney(yard+Vector3(-3,0,-1.4),6.4)
			chimney(yard+Vector3(3,0,-1.4),6.4)
			for j in 4:
				drying(p+Vector3(12,0,7+j*2.6),11,true)
			for j in 2:
				var anchor := p+Vector3(-12+j*2.4,0,-4)
				box(anchor+Vector3.UP*1.1,Vector3(0.24,2.2,0.24),"3c4249")
				box(anchor+Vector3.UP*1.8,Vector3(1.1,0.2,0.2),"3c4249")
				box(anchor+Vector3.UP*0.2,Vector3(1.6,0.3,0.24),"3c4249")
				block(anchor,1.4,0.8)
			box(p+Vector3(0,0.06,32),Vector3(3,0.1,24),TIMBER)

func dome_hat(p: Vector3) -> void:
	oval(p+Vector3.UP*0.08,0.42,0.36,0.42,"8e98a0")
	drum(p+Vector3.UP*0.04,0.5,0.06,"5f686f")

func town(i: int) -> void:
	var origin: Vector2 = Trade.POINTS[i]
	var p := Vector3(origin.x,0,origin.y)
	var main: int = Trade.MAIN[i]
	var roof: String = ROOFS[main]
	var wall: String = WALLS[main]
	plaza(origin,17.5,0.05)
	cottage(p+Vector3(-5,0,-5),roof,wall)
	cottage(p+Vector3(5,0,-6),ROOFS[(main+2)%8],wall)
	tavern(p+Vector3(5,0,-6))
	# Barrio de viviendas: cada pueblo ocupa unos solares distintos.
	var lots := [Vector3(-7,0,6),Vector3(-6,0,-13),Vector3(6,0,-14),Vector3(-14,0,-11),Vector3(14,0,-14),Vector3(-14,0,7),Vector3(-7,0,13),Vector3(-14,0,14)]
	for j in lots.size():
		# El solar 6 queda libre para el mostrador de la casa en venta.
		if j==6 or (j>0 and (i+j)%4==0) or (i==3 and j==4):
			continue
		cottage(p+lots[j],roof if j%3 else ROOFS[(main+3)%8],wall if j%2==0 else "ffdfa1")
	stall(p+Vector3(-3.65,0,1.7),roof)
	for j in 6:
		var a := p+Vector3(3.8+j,0,4)
		box(a+Vector3.UP*0.52,Vector3(0.15,1,0.15),WOOD)
		for y in [0.36,0.8]:
			box(a+Vector3.UP*y,Vector3(1,0.13,0.12),TIMBER)
		block(a,1,0.7)
	for s in [-1,1]:
		for z in [-11,11]:
			var lamp := p+Vector3(s*3.4,0,z)
			box(lamp+Vector3.UP*1.3,Vector3(0.16,2.6,0.16),WOOD)
			box(lamp+Vector3.UP*2.7,Vector3(0.42,0.5,0.42),"ffd479")
			block(lamp,0.6,0.6)
	# Tablón de encargos, sobre la valla.
	var panel := p+Vector3(6.5,0,4.12)
	for s in [-1,1]:
		box(panel+Vector3(s*0.95,1.05,0),Vector3(0.14,2.1,0.14),WOOD)
	box(panel+Vector3(0,1.5,0),Vector3(1.9,1.1,0.1),TIMBER)
	box(panel+Vector3(0,2.15,0),Vector3(2.2,0.14,0.34),roof)
	for j in 5:
		box(panel+Vector3(-0.66+j%3*0.64,1.72-int(j/3)*0.5,0.07),Vector3(0.42,0.38,0.03),"fff7e3" if j%2 else "f4e4bd",Vector3(0,0,0.06*(j%3-1)))
	# Mostrador del tendero y sitio que ocupan los tres personajes.
	var desk := p+Vector3(13.2,0,-2.6)
	box(desk+Vector3.UP*0.45,Vector3(1.7,0.9,0.7),TIMBER)
	box(desk+Vector3.UP*0.94,Vector3(1.85,0.1,0.85),WOOD)
	box(desk+Vector3(-0.45,1.02,0),Vector3(0.1,0.05,0.6),"c6d2da",Vector3(0,0.5,0))
	dome_hat(desk+Vector3(0.1,1,0))
	box(desk+Vector3(0.6,1.13,0),Vector3(0.34,0.3,0.4),"8b3941")
	block(desk,1.7,0.8)
	for spot in Town.SPOTS:
		model.obstacles[Vector2i((origin+spot).round())] = true
	trade_quarter(i,p,roof,wall)

var woods := PackedVector2Array()
# Árboles y rocas de cada sector. Se dibujan solo cerca del jugador.
var wild := {}
var grown := {}
const SECTOR := 32
const SIGHT := 42.0

# La proa mira hacia la isla o hacia el puerto.
func steer(to_island: bool) -> void:
	ship.rotation.y = PI/2 if to_island else -PI/2

func build(state) -> void:
	model = state
	rng.seed = 123456
	thickness.seed = 5
	thickness.frequency = 0.045
	var middle := Trade.LAND.get_center()
	var sea := MeshInstance3D.new()
	sea.mesh = PlaneMesh.new()
	sea.mesh.size = Vector2(1700,1700)
	sea.position = Vector3(middle.x,-0.43,middle.y)
	sea.material_override = ShaderMaterial.new()
	sea.material_override.shader = preload("res://pbr/agua.gdshader")
	sea.material_override.set_shader_parameter("noise",Grain.texture())
	sea.layers = UNSEEN
	water = sea.material_override
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	var sand: PackedVector2Array = Trade.coast(2.6)
	surface(sand,Geometry2D.triangulate_polygon(sand),-0.1,"f4cb85",10)
	var land: PackedVector2Array = Trade.coast(0.4)
	surface(land,Geometry2D.triangulate_polygon(land),0,GRASS,1)
	var isle: Vector2 = Trade.POINTS[4]
	drum(Vector3(isle.x,-0.65,isle.y),Trade.ISLE*2+6,1.28,"efcb81")
	drum(Vector3(isle.x,-0.49,isle.y),Trade.ISLE*2+3,1,GRASS)
	for i in Roads.lines.size():
		var line: PackedVector2Array = Roads.lines[i]
		ribbon(line,0.014+i*0.0015)
		for j in line.size()-1:
			var side := line[j].direction_to(line[j+1]).orthogonal()
			for k in 2:
				var spot := line[j].lerp(line[j+1],rng.randf())+side*rng.randf_range(-2.4,2.4)
				oval(Vector3(spot.x,0.05,spot.y),rng.randf_range(0.12,0.53),0.023,0.24,"d49f62")
	for i in Trade.POINTS.size():
		town(i)
	for i in 23000:
		var p := Vector2(rng.randf_range(Trade.LAND.position.x,Trade.LAND.end.x),rng.randf_range(Trade.LAND.position.y,Trade.LAND.end.y))
		var grove := sin(p.x*0.13)+cos(p.y*0.15)>0.0
		if (not grove and i%8!=0) or Trade.inland(p)<3:
			continue
		if clearance(p)<=10 or CACHE.any(func(location): return p.distance_to(location)<2.5):
			continue
		var key := Vector2i((p/SECTOR).floor())
		if not wild.has(key):
			wild[key] = []
		var point := Vector3(p.x,0,p.y)
		if grove:
			wild[key].append([point,rng.randf_range(3.5,6.9),rng.randf()<0.64])
			woods.append(p)
			block(point,1.1,1.1)
		else:
			wild[key].append([point,0.0,false])
			block(point,2.2,2)
	hull = Node3D.new()
	add_child(hull)
	hull.position = Vector3(Trade.POINTS[3].x+46,0,Trade.POINTS[3].y)
	ship = preload("res://barco/velero.glb").instantiate()
	hull.add_child(ship)
	ship.position.y = -1.0
	ship.scale = Vector3.ONE*0.9
	steer(true)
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
	flush()

# Espacio libre hasta los caminos y los pueblos.
func clearance(p: Vector2) -> float:
	var free := Roads.distance(p)
	for spot in Trade.POINTS:
		free = minf(free,p.distance_to(spot)-20)
	for row in Plots.PLOTS:
		free = minf(free,p.distance_to(row[1])-Plots.CLEARING+10)
	return free

# Dibuja los sectores cercanos, uno por fotograma, y retira los lejanos.
func grow_wild() -> void:
	var here: Vector2 = model.pos
	var first := Vector2i(((here-Vector2.ONE*SIGHT)/SECTOR).floor())
	var last := Vector2i(((here+Vector2.ONE*SIGHT)/SECTOR).floor())
	var arriving := not grown.has(Vector2i((here/SECTOR).floor()))
	for key in grown.keys():
		if key.x<first.x-1 or key.y<first.y-1 or key.x>last.x+1 or key.y>last.y+1:
			grown[key].queue_free()
			grown.erase(key)
	for x in range(first.x,last.x+1):
		for z in range(first.y,last.y+1):
			var key := Vector2i(x,z)
			if not grown.has(key):
				grow(key)
				if not arriving:
					return

func grow(key: Vector2i) -> void:
	var sector := Node3D.new()
	add_child(sector)
	grown[key] = sector
	rng.seed = hash(key)
	var decals := []
	for item in wild.get(key,[]):
		if item[1]>0:
			tree(item[0],item[1],item[2])
		else:
			oval(item[0],1.8,1.7,1.6,"858678")
	for i in 90:
		var spot := (Vector2(key)+Vector2(rng.randf(),rng.randf()))*SECTOR
		if Trade.inland(spot)<1:
			continue
		var free := clearance(spot)
		var p := Vector3(spot.x,0,spot.y)
		if free<1.8:
			if free<0.6 and i%3==0:
				# Caminos y plazas: tierra, musgo, charcos y grietas.
				var paved := Roads.distance(spot)>2.4
				var type: int = [2,0,1,3,0][i%5] if paved else [2,0,0,4,0][i%5]
				decals.append([p,rng.randf_range(1.6,3.6),type])
			continue
		if i%7==0:
			var grove := sin(spot.x*0.13)+cos(spot.y*0.15)>0.0
			decals.append([p,rng.randf_range(2.5,5.0),4 if grove else 0 if i%2 else 1])
		put(2,p,Vector3(1.18,0.02,0.87),"86a74a" if i%2 else "7c9c42")
		if i%2==0:
			cone(p+Vector3.UP*0.13,0.18,0.27,"568434")
			cone(p+Vector3(0.14,0.09,0),0.13,0.23,"62923b")
			if i%6==0:
				oval(p+Vector3.UP*0.26,0.16,0.12,0.16,"ffdb69" if i%4 else "fff7ce")
	flush(sector)
	paint(sector,decals)
	sow(sector,key)

const INKS := ["8a6840","66753f","6b6c62","3d342c","a8692c"]

# Calcomanías: planos pegados al suelo cuya forma sale del ruido.
func paint(sector: Node3D, decals: Array) -> void:
	if decals.is_empty():
		return
	if not surfaces.has("calco"):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://pbr/calco.gdshader")
		mat.set_shader_parameter("noise",Grain.texture())
		surfaces["calco"] = mat
		surfaces["plano"] = PlaneMesh.new()
		surfaces["plano"].size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = surfaces["plano"]
	mm.instance_count = decals.size()
	for i in decals.size():
		var item: Array = decals[i]
		mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,rng.randf()*TAU)*Basis.from_scale(Vector3(item[1],1,item[1]*rng.randf_range(0.6,1.0))),item[0]+Vector3.UP*(0.056+i*0.0003)))
		mm.set_instance_color(i,Color(Color(INKS[item[2]]),item[2]/5.0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = surfaces["calco"]
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.layers = UNSEEN
	node.add_to_group("detalle")
	node.visible = lush
	sector.add_child(node)

# Hierba instanciada: el ruido decide dónde crece espesa y dónde clarea.
const TUFTS := 460
const PATCH := 4.0
const BLADES := ["7f9c43","93ad4c","6c8f3c","a5b457"]

static func tuft() -> ArrayMesh:
	if not surfaces.has("mata"):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_normal(Vector3.UP)
		for i in 5:
			var way := Vector3(sin(i*2.5),0,cos(i*2.5))
			var base := way*0.09
			var wide := way.cross(Vector3.UP)*0.045
			tool.set_uv(Vector2(0,0))
			tool.add_vertex(base-wide)
			tool.set_uv(Vector2(1,0))
			tool.add_vertex(base+wide)
			tool.set_uv(Vector2(0.5,1))
			tool.add_vertex(base+way*0.16+Vector3.UP*(0.4+0.06*(i%3)))
		surfaces["mata"] = tool.commit()
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://pbr/hierba.gdshader")
		mat.set_shader_parameter("noise",Grain.texture())
		surfaces["hierba"] = mat
	return surfaces["mata"]

func sow(sector: Node3D, key: Vector2i) -> void:
	var mesh := tuft()
	var cells := int(SECTOR/PATCH)
	var open := []
	var corner := Vector2(key)*SECTOR
	for x in cells:
		for z in cells:
			var middle := corner+Vector2(x+0.5,z+0.5)*PATCH
			if Trade.inland(middle)>4 and clearance(middle)>3.2:
				open.append(middle)
	if open.is_empty():
		return
	var list := []
	for i in int(TUFTS*open.size()/float(cells*cells)):
		var spot: Vector2 = open[rng.randi()%open.size()]+Vector2(rng.randf()-0.5,rng.randf()-0.5)*PATCH
		var thick := thickness.get_noise_2dv(spot)
		if thick<-0.12:
			continue
		var size := rng.randf_range(0.7,1.25)*(1.0+thick*0.7)
		list.append([Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(size*1.25,size,size*1.25)),Vector3(spot.x,0,spot.y)),Color(BLADES[i%4])])
	if list.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i,list[i][0])
		mm.set_instance_color(i,list[i][1])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = surfaces["hierba"]
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.layers = UNSEEN
	node.add_to_group("detalle")
	node.visible = lush
	sector.add_child(node)

func detail(value: bool) -> void:
	lush = value
	for node in get_tree().get_nodes_in_group("detalle"):
		node.visible = value

func _process(delta: float) -> void:
	if surfaces.has("hierba"):
		surfaces["hierba"].set_shader_parameter("hero",Vector3(model.pos.x,0,model.pos.y))
	clock += delta
	grow_wild()
	for chest in discoveries:
		chest.get_child(-1).rotation.y = clock*2
		chest.get_child(-1).position.y = 1.6+0.12*sin(clock*3)
	for rotor in blades:
		rotor.rotation.z = clock*0.63
	if hull:
		hull.rotation.x = sin(clock*2)*0.07
		hull.position.y = sin(clock*2)*0.09

