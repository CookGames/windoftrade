extends Node3D
# Luz, reflejos, resplandor, rayos de sol y corrección de color.
# La niebla volumétrica y los reflejos en pantalla solo existen en Forward+;
# en la web los rayos y halos se dibujan con mallas.

const Trade = preload("res://comercio.gd")
const CHOICE := "user://graficos.txt"
const LIGHTS := 4
const CELL := 15.0
var world
var env := Environment.new()
var sun: DirectionalLight3D
var rays := MultiMeshInstance3D.new()
var halos := MultiMeshInstance3D.new()
var lights := []
# Puntos de luz del mapa y de la ciudad propia: [posición, tamaño].
var spots := []
var extra := []
var high := true
var forward := false
var glimmer := 1.5
# Sin elección del jugador, la calidad baja sola si el dispositivo no puede.
var automatic := true
var cell := Vector2i(1<<20,0)
var age := 0.0
var frames := 0
var spent := 0.0

func setup(scene) -> void:
	world = scene
	sun = world.get_node("Sol")
	# El modo de compatibilidad ilumina en sRGB: la misma luz necesita otras cifras.
	forward = RenderingServer.get_current_rendering_method()=="forward_plus"
	sun.light_energy = 0.7 if forward else 0.46
	env.ambient_light_energy = 0.28 if forward else 0.41
	glimmer = 1.5 if forward else 0.75
	sun.rotation_degrees = Vector3(-45,-22,0)
	sun.light_color = Color("ffe6c0")
	sun.shadow_opacity = 0.8
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("a4dded")
	var sky := Sky.new()
	var paint := ProceduralSkyMaterial.new()
	paint.sky_top_color = Color("4f93cf")
	paint.sky_horizon_color = Color("f3dcb8")
	paint.ground_horizon_color = Color("e2cfa8")
	paint.ground_bottom_color = Color("7c8a5c")
	sky.sky_material = paint
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("bccdf2")
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.tonemap_white = 2.0
	# Corrección de color: sombras frías, luces cálidas y algo más de contraste.
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.1
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0,0.28,0.72,1.0])
	ramp.colors = PackedColorArray([Color(0.012,0.022,0.045),Color(0.268,0.282,0.3),Color(0.74,0.722,0.69),Color(1.0,0.985,0.945)])
	var curve := GradientTexture1D.new()
	curve.gradient = ramp
	env.adjustment_color_correction = curve
	env.glow_intensity = 1.0
	env.glow_strength = 1.0
	env.glow_bloom = 0.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.glow_hdr_threshold = 0.9
	world.cam.environment = env
	var quad := QuadMesh.new()
	quad.material = ShaderMaterial.new()
	quad.material.shader = preload("res://pbr/haz.gdshader")
	rays.multimesh = batch(quad)
	var disc := QuadMesh.new()
	disc.material = ShaderMaterial.new()
	disc.material.shader = preload("res://pbr/halo.gdshader")
	halos.multimesh = batch(disc)
	for node in [rays,halos]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	for i in LIGHTS:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color("ffb35c")
		lamp.light_energy = 1.5
		lamp.omni_range = 7.5
		lamp.omni_attenuation = 1.2
		lamp.shadow_enabled = false
		lamp.hide()
		add_child(lamp)
		lights.append(lamp)
	var file := FileAccess.open(CHOICE,FileAccess.READ)
	if file:
		automatic = false
		high = file.get_as_text()!="bajos"
	apply()

func batch(mesh: Mesh) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	return mm

func apply() -> void:
	env.glow_enabled = high
	env.ssr_enabled = high and forward
	env.ssao_enabled = high and forward
	env.volumetric_fog_enabled = high and forward
	env.volumetric_fog_density = 0.006
	env.volumetric_fog_albedo = Color("ffe9c4")
	env.volumetric_fog_length = 90.0
	env.volumetric_fog_anisotropy = 0.5
	rays.visible = high
	halos.visible = high
	cell = Vector2i(1<<20,0)

func choose() -> void:
	automatic = false
	high = not high
	var file := FileAccess.open(CHOICE,FileAccess.WRITE)
	if file:
		file.store_string("altos" if high else "bajos")
	apply()
	world.refresh()

func _process(delta: float) -> void:
	measure(delta)
	if not high:
		for lamp in lights:
			lamp.hide()
		return
	var here: Vector2 = world.game.pos
	if world.sailing>0:
		here = Vector2(world.hero.position.x,world.hero.position.z)
	var now := Vector2i((here/CELL).floor())
	if now!=cell:
		cell = now
		place(here)
	var flicker := Time.get_ticks_msec()*0.006
	for i in lights.size():
		lights[i].light_energy = glimmer+0.08*sin(flicker+i*2.1)

# Rayos en puntos fijos del mundo y luces en los faroles más cercanos.
func place(here: Vector2) -> void:
	var beam := -sun.global_basis.z
	var view: Vector3 = Vector3(18,25,27).normalized()
	var side := beam.cross(view).normalized()
	var list := []
	for x in range(cell.x-2,cell.x+3):
		for z in range(cell.y-2,cell.y+3):
			var luck := absi(hash(Vector2i(x,z)))
			if luck%5>1:
				continue
			var spot := Vector2(x+0.2+0.6*(luck/7%100)/100.0,z+0.2+0.6*(luck/911%100)/100.0)*CELL
			if Trade.inland(spot)<4 and spot.distance_to(Trade.POINTS[4])>Trade.ISLE:
				continue
			var wide := 1.5+(luck/13%100)/50.0
			list.append(Transform3D(Basis(side*wide,-beam*19.0,view),Vector3(spot.x,0,spot.y)-beam*8.6))
	rays.multimesh.instance_count = list.size()
	for i in list.size():
		rays.multimesh.set_instance_transform(i,list[i])
	var close := (spots+extra).filter(func(s): return Vector2(s[0].x,s[0].z).distance_squared_to(here)<1600)
	halos.multimesh.instance_count = close.size()
	for i in close.size():
		halos.multimesh.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*close[i][1]),close[i][0]))
	close.sort_custom(func(a,b): return Vector2(a[0].x,a[0].z).distance_squared_to(here)<Vector2(b[0].x,b[0].z).distance_squared_to(here))
	for i in lights.size():
		lights[i].visible = i<close.size()
		if i<close.size():
			lights[i].position = close[i][0]+Vector3(0,0.1,0.5)

# Tras los primeros segundos, mide cinco: por debajo de 26 fotogramas, baja la calidad.
func measure(delta: float) -> void:
	if not automatic or not high or not OS.has_feature("web") or world.must_turn:
		return
	age += delta
	if age<8:
		return
	frames += 1
	spent += delta
	if spent<5:
		return
	if frames/spent<26:
		high = false
		automatic = false
		apply()
		world.refresh()
		world.notify_player("Gráficos reducidos para que vaya fluido")
	frames = 0
	spent = 0
