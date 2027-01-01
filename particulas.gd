extends Node3D
# Partículas calculadas en la tarjeta gráfica y marcas temporales en el suelo.

const Grain = preload("res://ruido.gd")
const Trade = preload("res://comercio.gd")
const SMOKES := 3
const FIRES := 3
const BURSTS := 6
const MARKS := 10
var world
var air: GPUParticles3D
var leaves: GPUParticles3D
var dust: GPUParticles3D
var wake: GPUParticles3D
var smokes := []
var fires := []
var bursts := []
var marks := []
# Chimeneas y fuegos del mapa.
var vents := []
var flames := []
var next_burst := 0
var next_mark := 0
var high := true
var last := Vector2.ZERO

static func dot() -> GradientTexture2D:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0,0.35,1.0])
	ramp.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0.65),Color(1,1,1,0)])
	var picture := GradientTexture2D.new()
	picture.gradient = ramp
	picture.width = 32
	picture.height = 32
	picture.fill = GradientTexture2D.FILL_RADIAL
	picture.fill_from = Vector2(0.5,0.5)
	picture.fill_to = Vector2(0.5,0.0)
	return picture

func emitter(amount: int, life: float, size: float, color: Color, additive := false, flat := false) -> GPUParticles3D:
	var node := GPUParticles3D.new()
	node.amount = amount
	node.lifetime = life
	node.local_coords = false
	node.emitting = false
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.layers = 2
	node.visibility_aabb = AABB(Vector3(-20,-5,-20),Vector3(40,20,40))
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE*size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.disable_receive_shadows = true
	if flat:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		quad.size.y *= 0.55
	else:
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.albedo_texture = dot()
	if additive:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	quad.material = mat
	node.draw_pass_1 = quad
	var law := ParticleProcessMaterial.new()
	law.color = color
	law.gravity = Vector3.ZERO
	# Aparecen y desaparecen poco a poco.
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0,0.2,0.65,1.0])
	ramp.colors = PackedColorArray([Color(1,1,1,0),Color.WHITE,Color(1,1,1,0.7),Color(1,1,1,0)])
	var curve := GradientTexture1D.new()
	curve.gradient = ramp
	law.color_ramp = curve
	node.process_material = law
	add_child(node)
	return node

func widen(law: ParticleProcessMaterial, from: float, to: float) -> void:
	var curve := Curve.new()
	curve.max_value = maxf(from,to)
	curve.add_point(Vector2(0,from))
	curve.add_point(Vector2(1,to))
	law.scale_curve = CurveTexture.new()
	law.scale_curve.curve = curve

func setup(scene) -> void:
	world = scene
	# Polvo dorado en el aire.
	air = emitter(46,6.0,0.11,Color(1,0.9,0.6,0.75),true)
	air.process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	air.process_material.emission_box_extents = Vector3(12,2.6,10)
	air.process_material.gravity = Vector3(0.05,0.02,0.03)
	air.process_material.initial_velocity_max = 0.25
	air.process_material.spread = 180
	air.preprocess = 4
	# Hojas que caen en el bosque.
	leaves = emitter(22,6.5,0.24,Color("b98a35"),false,true)
	leaves.process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	leaves.process_material.emission_box_extents = Vector3(12,1,10)
	leaves.process_material.gravity = Vector3(0.12,-0.13,0.05)
	leaves.process_material.initial_velocity_min = 0.3
	leaves.process_material.initial_velocity_max = 0.7
	leaves.process_material.direction = Vector3(0.7,-0.6,0.3)
	leaves.process_material.particle_flag_rotate_y = true
	leaves.process_material.angular_velocity_min = -130
	leaves.process_material.angular_velocity_max = 130
	leaves.process_material.angle_max = 360
	leaves.process_material.hue_variation_min = -0.08
	leaves.process_material.hue_variation_max = 0.1
	dust = emitter(16,0.75,0.5,Color(0.86,0.72,0.52,0.42))
	dust.process_material.direction = Vector3.UP
	dust.process_material.spread = 60
	dust.process_material.initial_velocity_min = 0.2
	dust.process_material.initial_velocity_max = 0.7
	widen(dust.process_material,0.35,1.1)
	wake = emitter(40,1.5,0.7,Color(0.9,0.98,1.0,0.6))
	wake.process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	wake.process_material.emission_box_extents = Vector3(2.2,0.05,1.1)
	wake.process_material.direction = Vector3.UP
	wake.process_material.spread = 70
	wake.process_material.initial_velocity_max = 0.9
	wake.process_material.gravity = Vector3(0,-0.9,0)
	widen(wake.process_material,0.4,1.3)
	for i in SMOKES:
		var smoke := emitter(18,4.2,1.0,Color(0.83,0.83,0.85,0.34))
		smoke.process_material.direction = Vector3(0.25,1,0.1)
		smoke.process_material.spread = 9
		smoke.process_material.initial_velocity_min = 0.6
		smoke.process_material.initial_velocity_max = 0.95
		smoke.process_material.gravity = Vector3(0.14,0.02,0.06)
		widen(smoke.process_material,0.4,1.9)
		smokes.append(smoke)
	for i in FIRES:
		var fire := emitter(18,1.5,0.1,Color(1.0,0.62,0.2),true)
		fire.process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		fire.process_material.emission_sphere_radius = 0.3
		fire.process_material.direction = Vector3.UP
		fire.process_material.spread = 22
		fire.process_material.initial_velocity_min = 0.7
		fire.process_material.initial_velocity_max = 1.7
		fire.process_material.gravity = Vector3(0.2,0.5,0.1)
		fires.append(fire)
	for i in BURSTS:
		var burst := emitter(20,0.6,0.17,Color.WHITE,true)
		burst.one_shot = true
		burst.explosiveness = 0.95
		burst.process_material.direction = Vector3.UP
		burst.process_material.spread = 85
		burst.process_material.initial_velocity_min = 1.8
		burst.process_material.initial_velocity_max = 4.2
		burst.process_material.gravity = Vector3(0,-8,0)
		widen(burst.process_material,1.0,0.25)
		bursts.append(burst)
	var shader: Shader = preload("res://pbr/calco.gdshader")
	for i in MARKS:
		var mark := MeshInstance3D.new()
		mark.mesh = PlaneMesh.new()
		mark.mesh.size = Vector2.ONE*2.3
		mark.material_override = ShaderMaterial.new()
		mark.material_override.shader = shader
		mark.material_override.set_shader_parameter("noise",Grain.texture())
		mark.material_override.set_shader_parameter("own",Color(0.1,0.07,0.06,1.0))
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.hide()
		add_child(mark)
		marks.append([mark,0.0])

func switch(value: bool) -> void:
	high = value
	if not high:
		for node in [air,leaves,dust,wake]+smokes+fires:
			node.emitting = false
			node.hide()
	else:
		for node in [air,leaves,dust,wake]+smokes+fires:
			node.show()

func nearest(list: Array, here: Vector2, emitters: Array) -> void:
	var close := list.filter(func(p): return Vector2(p.x,p.z).distance_squared_to(here)<750)
	close.sort_custom(func(a,b): return Vector2(a.x,a.z).distance_squared_to(here)<Vector2(b.x,b.z).distance_squared_to(here))
	for i in emitters.size():
		emitters[i].emitting = i<close.size()
		if i<close.size():
			emitters[i].position = close[i]

func place(here: Vector2, wooded: bool) -> void:
	nearest(vents,here,smokes)
	nearest(flames,here,fires)
	leaves.emitting = wooded

func burst(p: Vector2, color: Color, height := 0.9) -> void:
	var node: GPUParticles3D = bursts[next_burst]
	next_burst = (next_burst+1)%BURSTS
	node.position = Vector3(p.x,height,p.y)
	node.process_material.color = color
	node.restart()

func mark(p: Vector2, size := 1.0) -> void:
	var item: Array = marks[next_mark]
	next_mark = (next_mark+1)%MARKS
	item[1] = 25.0
	item[0].position = Vector3(p.x,0.065,p.y)
	item[0].scale = Vector3.ONE*size
	item[0].show()

func _process(delta: float) -> void:
	for item in marks:
		if item[1]>0:
			item[1] -= delta
			item[0].material_override.set_shader_parameter("fade",clampf(item[1]/8.0,0,1))
			if item[1]<=0:
				item[0].hide()
	if not high:
		return
	var here: Vector2 = world.game.pos
	var voyage: bool = world.sailing>0
	air.position = world.hero.position+Vector3(0,2.6,0)
	leaves.position = world.hero.position+Vector3(0,5.0,0)
	air.emitting = not voyage
	dust.emitting = not voyage and here.distance_to(last)>delta*1.5 and here.distance_to(last)<1.0
	dust.position = Vector3(here.x,0.12,here.y)
	last = here
	wake.emitting = voyage
	wake.position = world.hero.position+Vector3(0,-0.3,0)
