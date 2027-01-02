extends SceneTree
# Genera menus/iconos.png: productos, edificios y secciones de los menús. Ejecútalo en
# modo gráfico: --script Tests/objetos.gd -- CARPETA
# CARPETA contiene los paquetes CC0 kenney_food-kit y kenney_survival-kit descomprimidos.

const SIZE := 128
const COLUMNS := 8
const FOOD := "kenney_food-kit/Models/GLB format/"
const WILD := "kenney_survival-kit/Models/GLB format/"
# El orden es el de las constantes de menus/estilo.gd.
const LIST := ["trigo",WILD+"resource-planks",WILD+"bedroll-packed","sal","hierro",FOOD+"honey",FOOD+"wine-red",FOOD+"fish",
	"monedas",FOOD+"bag","heroe",WILD+"signpost","carro","copa","mapa","ajustes",
	"ayuntamiento","casas","granja","serreria","mina","mercado","taberna","muralla",
	WILD+"chest","vendedor","mozo",FOOD+"pot-stew","libro","botas",WILD+"workbench-anvil",FOOD+"mug"]

class Brush extends "res://barrio.gd":
	func block(_p: Vector3, _w: float, _d: float) -> void:
		pass
	func _process(_delta: float) -> void:
		pass

var brush
var view := SubViewport.new()
var cam := Camera3D.new()

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	view.size = Vector2i(SIZE,SIZE)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_8X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e8ecff")
	env.ambient_light_energy = 0.8
	cam.environment = env
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.85,-0.5,0)
	sun.light_energy = 1.15
	view.add_child(sun)
	var sheet := Image.create(SIZE*COLUMNS,SIZE*ceili(LIST.size()/float(COLUMNS)),false,Image.FORMAT_RGBA8)
	for i in LIST.size():
		var node: Node3D
		if LIST[i].contains("/"):
			var file := GLTFDocument.new()
			var state := GLTFState.new()
			if file.append_from_file(folder.path_join(LIST[i]+".glb"),state)!=OK:
				push_error("Falta "+LIST[i])
				continue
			node = file.generate_scene(state)
			view.add_child(node)
		else:
			brush = Brush.new()
			brush.rng.seed = 7
			node = brush
			view.add_child(node)
			call(LIST[i])
			brush.flush()
		await process_frame
		aim(node,LIST[i])
		for n in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var image := view.get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(image,Rect2i(0,0,SIZE,SIZE),Vector2i(i%COLUMNS,int(i/COLUMNS))*SIZE)
		node.queue_free()
		await process_frame
	# Bajo lo transparente, el color de alrededor: sin bordes oscuros al reducir.
	sheet.fix_alpha_edges()
	print("Iconos: ",error_string(sheet.save_png("res://menus/iconos.png")))
	quit()

# Encuadra el objeto entero, visto desde arriba y de lado.
func aim(node: Node3D, title: String) -> void:
	var tilt := Vector3(-0.15,0,0) if title in ["heroe","vendedor","mozo","copa","ajustes"] else Vector3(-0.95,0.5,0) if title=="mapa" else Vector3(-0.5,0.6,0)
	var basis := Basis.from_euler(tilt)
	if title in ["heroe","vendedor","mozo"]:
		cam.size = 1.15
		cam.transform = Transform3D(basis,Vector3(0,1.58 if title!="mozo" else 1.5,0)+basis.z*6)
		return
	var low := Vector2.INF
	var high := -Vector2.INF
	for p in corners(node):
		var q: Vector3 = p*basis
		low = low.min(Vector2(q.x,q.y))
		high = high.max(Vector2(q.x,q.y))
	var middle := (low+high)/2
	cam.size = maxf(high.x-low.x,high.y-low.y)*1.06
	cam.transform = Transform3D(basis,basis*Vector3(middle.x,middle.y,60))
	cam.far = 200

func corners(node: Node) -> Array:
	var list := []
	if node is MultiMeshInstance3D:
		for i in node.multimesh.instance_count:
			for c in 8:
				list.append(node.global_transform*node.multimesh.get_instance_transform(i)*node.multimesh.mesh.get_aabb().get_endpoint(c))
	elif node is MeshInstance3D:
		for c in 8:
			list.append(node.global_transform*node.mesh.get_aabb().get_endpoint(c))
	for child in node.get_children():
		list.append_array(corners(child))
	return list

func trigo() -> void:
	# Gavilla atada.
	for i in 26:
		var angle := i*2.4
		var far := sqrt(i/26.0)*0.42
		var lean := Vector3(sin(angle),0,cos(angle))*far
		for j in 2:
			brush.put(2,lean*(0.55+j*0.5)+Vector3(0,0.35+j*0.55,0),Vector3(0.06,0.62,0.06),"d9a73c",Vector3(lean.z*0.8,0,-lean.x*0.8))
		brush.put(3,lean*1.75+Vector3(0,1.42+0.1*sin(i*3.0),0),Vector3(0.17,0.52,0.17),"ffd765" if i%2 else "f0bd48",Vector3(lean.z*0.9,0,-lean.x*0.9))
	brush.drum(Vector3(0,0.66,0),0.66,0.16,"b6322b")

func sal() -> void:
	# Saco abierto de sal.
	brush.oval(Vector3(0,0.5,0),1.3,1.1,1.1,"c9a578")
	brush.drum(Vector3(0,0.85,0),1.16,0.34,"d8b88c")
	brush.cone(Vector3(0,1.22,0),1.02,0.56,"fffdf6")
	brush.oval(Vector3(0,1.02,0),1.04,0.3,1.04,"f4f1ea")
	for i in 5:
		brush.box(Vector3(0.6+0.16*i,0.07,0.55-0.22*i),Vector3.ONE*0.14,"fffdf6",Vector3(i,i*2,0))

func hierro() -> void:
	for i in 3:
		var at: Vector3 = [Vector3(-0.42,0.17,0),Vector3(0.42,0.17,0),Vector3(0,0.52,0)][i]
		brush.box(at,Vector3(0.72,0.32,1.5),"7f8a99")
		brush.box(at+Vector3(0,0.15,0),Vector3(0.52,0.08,1.28),"b9c4d2")

func monedas() -> void:
	for pile in [[Vector3(-0.5,0,0),5],[Vector3(0.42,0,0.25),3],[Vector3(0.1,0,-0.6),7]]:
		for i in pile[1]:
			brush.put(2,pile[0]+Vector3(0.03*sin(i*2.0),0.08+i*0.15,0.03*cos(i*3.0)),Vector3(0.86,0.12,0.86),"ffc83d" if i%2 else "f0a92a")
		brush.put(2,pile[0]+Vector3(0,0.02+pile[1]*0.15,0),Vector3(0.6,0.05,0.6),"ffe58a")

func actor(tint: Color) -> void:
	var who = preload("res://mercader.gd").new()
	who.extras = false
	if tint.a>0:
		who.tint = tint
	brush.add_child(who)
	who.heading = 0.35
	who.pose(0.01,Vector2.ZERO)

func heroe() -> void:
	actor(Color(0,0,0,0))

func vendedor() -> void:
	actor(Color("4f8f5b",0.5))

func mozo() -> void:
	actor(Color("a8672f",0.6))

func carro() -> void:
	var c = preload("res://caravana.gd").new()
	c.level = 3
	c.cargo = 20
	c.stops = [0,1] as Array[int]
	var w = preload("res://carreta.gd").new()
	w.world = {"game":{"MAIN":preload("res://comercio.gd").MAIN}}
	w.body = Node3D.new()
	brush.add_child(w.body)
	w.cart(Vector3.ZERO,c)
	w.free()

func copa() -> void:
	brush.box(Vector3(0,0.12,0),Vector3(0.9,0.24,0.7),"7a4a2c")
	brush.drum(Vector3(0,0.5,0),0.2,0.6,"e8a02c")
	brush.oval(Vector3(0,1.2,0),1.05,1.2,1.05,"ffc83d")
	brush.drum(Vector3(0,1.5,0),1.12,0.5,"ffc83d")
	brush.drum(Vector3(0,1.77,0),1.24,0.1,"ffe58a")
	for s in [-1,1]:
		for i in 5:
			var angle := -1.1+i*0.55
			brush.box(Vector3(s*(0.55+cos(angle)*0.32),1.32+sin(angle)*0.32,0),Vector3(0.12,0.22,0.14),"e8a02c",Vector3(0,0,s*angle))

func mapa() -> void:
	brush.box(Vector3(0,0,0),Vector3(2.2,0.06,1.6),"f4e0b0")
	for s in [-1,1]:
		brush.put(2,Vector3(s*1.12,0.08,0),Vector3(0.26,1.72,0.26),"dcbf84",Vector3(PI/2,0,0))
	for i in 6:
		brush.box(Vector3(-0.8+i*0.24,0.05,0.42-0.13*i+0.1*sin(i*2.0)),Vector3(0.15,0.04,0.07),"9d5032",Vector3(0,0.4,0))
	for s in [-1,1]:
		brush.box(Vector3(0.68,0.06,-0.36),Vector3(0.46,0.05,0.12),"c8342b",Vector3(0,s*PI/4,0))
	brush.box(Vector3(-0.55,0.04,-0.35),Vector3(0.6,0.03,0.4),"9fc07a")

func ajustes() -> void:
	brush.put(2,Vector3(0,1,0),Vector3(1.3,0.36,1.3),"aab4c0",Vector3(PI/2,0,0))
	for i in 8:
		var angle := TAU*i/8
		brush.box(Vector3(sin(angle)*0.76,1+cos(angle)*0.76,0),Vector3(0.32,0.36,0.36),"8f9aa8",Vector3(0,0,-angle))
	brush.put(2,Vector3(0,1,0.17),Vector3(0.62,0.06,0.62),"5d6875",Vector3(PI/2,0,0))

func ayuntamiento() -> void:
	brush.town_hall(Vector3.ZERO,4)

func casas() -> void:
	brush.cottage(Vector3.ZERO,brush.ROOFS[0],brush.WALLS[0])

func granja() -> void:
	brush.field(Vector3(-1.6,0,-1.5),1)
	brush.put(2,Vector3(2.4,0.6,0.8),Vector3(1.2,1.3,1.2),"e0b24a",Vector3(0,0,PI/2))

func serreria() -> void:
	brush.sawmill(Vector3.ZERO,1)

func mina() -> void:
	brush.pit(Vector3.ZERO,2)

func mercado() -> void:
	brush.stall(Vector3.ZERO,"c8413f")

func taberna() -> void:
	brush.cottage(Vector3.ZERO,"7b3048","e5c3a8")
	brush.tavern(Vector3.ZERO)

func muralla() -> void:
	brush.box(Vector3(0,1.2,0),Vector3(4,2.4,0.9),"b6b0a6")
	for i in 5:
		brush.box(Vector3(-1.6+i*0.8,2.6,0),Vector3(0.42,0.45,0.95),"94908a")
	for s in [-1,1]:
		brush.box(Vector3(s*2.3,1.7,0),Vector3(1.4,3.4,1.4),"94908a")
		brush.cone(Vector3(s*2.3,4.0,0),2.1,1.2,"a32a33")
	brush.box(Vector3(0,0.8,0.46),Vector3(1.1,1.6,0.08),"5d3a26")

func libro() -> void:
	brush.box(Vector3(0,0.1,0),Vector3(1.5,0.1,1.9),"8b2f52")
	brush.box(Vector3(0.04,0.32,0),Vector3(1.38,0.36,1.78),"f7ecd0")
	brush.box(Vector3(0,0.55,0),Vector3(1.5,0.1,1.9),"8b2f52")
	brush.box(Vector3(-0.74,0.32,0),Vector3(0.1,0.5,1.9),"6f2441")
	brush.box(Vector3(0,0.61,0),Vector3(0.7,0.04,0.9),"ffc83d")

func botas() -> void:
	for s in [-1,1]:
		brush.box(Vector3(s*0.42,0.72,-0.2),Vector3(0.52,1.0,0.56),"8a5630")
		brush.box(Vector3(s*0.42,0.26,0.1),Vector3(0.54,0.36,1.14),"9b6a42")
		brush.box(Vector3(s*0.42,0.05,0.1),Vector3(0.6,0.12,1.22),"4a2f20")
		brush.box(Vector3(s*0.42,1.22,-0.2),Vector3(0.62,0.18,0.66),"d8b88c")
