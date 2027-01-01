extends SceneTree
# Genera armas/iconos.png a partir de los modelos de atuendo.gd. Ejecútalo en
# modo gráfico al cambiar una pieza: --script Tests/iconos.gd

const Outfit = preload("res://atuendo.gd")
const SIZE := 96
const COLUMNS := 16
const JOINTS := {0:[14],1:[2],2:[1,0,6,12],3:[4,5,10,11],4:[1],5:[13,14,13,14],6:[3,4,9,10,0],7:[14]}
const REST := [Vector3(0,0.87,0),Vector3(0,1.08,0),Vector3(0,1.53,0),Vector3(-0.13,0.88,0),Vector3(-0.13,0.47,0),Vector3(-0.13,0.13,0),
	Vector3(-0.325,1.39,0),Vector3(-0.34,1.09,0),Vector3(-0.34,0.84,0),Vector3(0.13,0.88,0),Vector3(0.13,0.47,0),Vector3(0.13,0.13,0),
	Vector3(0.325,1.39,0),Vector3(0.34,1.09,0),Vector3(0.34,0.84,0)]

func _initialize() -> void:
	run.call_deferred()

func identify(id: int) -> Array:
	if id<100: return [int(id/20),id%20]
	if id<150: return [int((id-100)/10),20+id%10]
	return [5+int((id-150)/30),(id-150)%30]

func run() -> void:
	var sheet := Image.create(SIZE*COLUMNS,SIZE*15,false,Image.FORMAT_RGBA8)
	var view := SubViewport.new()
	view.size = Vector2i(SIZE*COLUMNS,SIZE*15)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dce6ff")
	env.ambient_light_energy = 0.75
	var cam := Camera3D.new()
	cam.environment = env
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 15
	cam.position = Vector3(8,-7.5,20)
	view.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8,-0.6,0)
	sun.light_energy = 1.15
	view.add_child(sun)
	for id in 240:
		var which := identify(id)
		var turn := Node3D.new()
		var nodes := []
		for joint in JOINTS[which[0]]:
			var node := Node3D.new()
			node.position = REST[joint]
			turn.add_child(node)
			nodes.append(node)
		if which[0]==5:
			Outfit.glove(nodes[0],nodes[1],1,which[1])
		else:
			Outfit.dress(which[0],nodes,which[1])
		var basis := Basis.from_euler(Vector3(0.35,-0.5,0))
		if which[0]==0:
			basis = Basis(Vector3.BACK,-0.75)*Basis(Vector3.RIGHT,-PI/2)*Basis(Vector3.BACK,0.25)
		elif which[0]==7:
			basis = Basis.from_euler(Vector3(0.75,-0.35,0))
		turn.transform = Transform3D(basis,Vector3.ZERO)
		var bounds := AABB()
		var first := true
		for item in turn.find_children("*","MeshInstance3D",true,false):
			var place := Transform3D()
			var walk: Node3D = item
			while walk!=turn:
				place = walk.transform*place
				walk = walk.get_parent()
			var part: AABB = Transform3D(basis)*(place*item.get_aabb())
			bounds = part if first else bounds.merge(part)
			first = false
		var k := 0.9/maxf(bounds.size.x,bounds.size.y)
		turn.transform = Transform3D(basis.scaled(Vector3.ONE*k),Vector3(id%COLUMNS+0.5,-int(id/COLUMNS)-0.5,0)-bounds.get_center()*k)
		view.add_child(turn)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	sheet = view.get_texture().get_image()
	print("Iconos: ",sheet.get_size()," ",sheet.save_png("res://armas/iconos.png"))
	quit()
