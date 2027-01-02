extends Node
# Día, noche y lluvia. Salen de la hora real: son iguales para todos y no se guardan.

# Duración de un día del juego, en segundos, y en qué parte empieza cada momento.
const CYCLE := 960.0
const DUSK := 0.58
const NIGHT := 0.68
const DAWN := 0.92
# Cada tramo de cinco minutos puede traer lluvia.
const SPELL := 300.0
const CHANCE := 28
const FADE := 25.0
const SUNSET := Color("ff9a5c")
const MOON := Color("9db4ff")

var world
var sky
# Hora fija para las pruebas; negativa, la real.
var frozen := -1.0
var wait := 0.0
var light := 1.0
var rain := 0.0
var drops: GPUParticles3D
var splashes: GPUParticles3D
var lantern := OmniLight3D.new()
var sun_energy := 0.0
var sun_color := Color.WHITE
var ambient_energy := 0.0
var ambient_color := Color.WHITE
var background := Color.WHITE
var reflection := Color.WHITE
var noted := ""

# De 0, noche cerrada, a 1, pleno día.
static func daylight(now: float) -> float:
	var at := fposmod(now,CYCLE)/CYCLE
	if at<DUSK:
		return 1.0
	if at<NIGHT:
		return 1.0-smoothstep(DUSK,NIGHT,at)
	return smoothstep(DAWN,1.0,at)

static func rainy(spell: int) -> bool:
	return posmod(hash("lluvia%d" % spell),100)<CHANCE

# De 0 a 1. Empieza y termina poco a poco, salvo entre dos tramos seguidos de lluvia.
static func rainfall(now: float) -> float:
	var spell := int(now/SPELL)
	if not rainy(spell):
		return 0.0
	var past := fmod(now,SPELL)
	var start := 1.0 if rainy(spell-1) else clampf(past/FADE,0,1)
	return minf(start,1.0 if rainy(spell+1) else clampf((SPELL-past)/FADE,0,1))

func now() -> float:
	return frozen if frozen>=0 else Time.get_unix_time_from_system()

func setup(scene) -> void:
	world = scene
	sky = world.ambience
	sun_energy = sky.sun.light_energy
	sun_color = sky.sun.light_color
	ambient_energy = sky.env.ambient_light_energy
	ambient_color = sky.env.ambient_light_color
	background = sky.env.background_color
	reflection = sky.mirror_cam.environment.background_color
	var p = sky.particles
	drops = p.emitter(520,0.75,0.06,Color(0.86,0.93,1.0,0.95))
	drops.draw_pass_1.size = Vector2(0.06,1.15)
	drops.draw_pass_1.material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	var law: ParticleProcessMaterial = drops.process_material
	law.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	law.emission_box_extents = Vector3(17,1.5,15)
	law.direction = Vector3(0.06,-1,0)
	law.spread = 1.0
	law.initial_velocity_min = 15.0
	law.initial_velocity_max = 18.0
	splashes = p.emitter(170,0.35,0.42,Color(0.93,0.97,1.0,0.9))
	# Salpicaduras tumbadas en el suelo.
	splashes.draw_pass_1.orientation = PlaneMesh.FACE_Y
	splashes.draw_pass_1.material.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	splashes.process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	splashes.process_material.emission_box_extents = Vector3(14,0.02,12)
	p.widen(splashes.process_material,0.2,1.0)
	# Farol del jugador: de noche se ve por dónde anda.
	lantern.light_color = Color("ffc98a")
	lantern.omni_range = 7.0
	lantern.omni_attenuation = 1.1
	lantern.shadow_enabled = false
	lantern.hide()
	add_child(lantern)
	paint()

func _process(delta: float) -> void:
	var here: Vector3 = world.hero.position
	drops.position = here+Vector3(0,11.5,0)
	splashes.position = here+Vector3(0,0.1,0)
	lantern.position = here+Vector3(0.3,2.0,0.5)
	wait -= delta
	if wait<=0:
		wait = 0.2
		paint()
		tell()

# Aplica la hora y la lluvia a las luces, el cielo, el agua y las partículas.
func paint() -> void:
	var moment := now()
	light = daylight(moment)
	rain = rainfall(moment)
	var dark := 1.0-light
	# Con el mercado abierto los precios no se mueven.
	if not world.market or not world.market.visible:
		world.game.trends.raining = rain>0.5
	# Tono anaranjado a mitad del amanecer y del anochecer.
	var warm := sin(PI*light)*(1.0-rain*0.7)
	sky.sun.light_color = MOON.lerp(sun_color,light).lerp(SUNSET,warm*0.7).lerp(Color("aebfd6"),rain*0.7*light)
	sky.sun.light_energy = sun_energy*lerpf(0.34,1.0,light)*(1.0-0.6*rain)
	sky.sun.shadow_opacity = 0.8*(1.0-0.5*rain)
	var shade := Color("7186cf").lerp(ambient_color,light).lerp(Color("ffc7a8"),warm*0.25).lerp(Color("a3b4cf"),rain*0.6*light)
	sky.env.ambient_light_color = shade
	sky.env.ambient_light_energy = ambient_energy*lerpf(0.72,1.0,light)*(1.0+0.08*rain)
	sky.env.background_color = Color("16264a").lerp(background,light).lerp(Color("8b9aa6")*lerpf(0.35,1.0,light),rain*0.6)
	sky.env.adjustment_saturation = 1.1-0.3*rain
	sky.env.background_energy_multiplier = lerpf(0.3,1.0,light)
	var mirrored: Environment = sky.mirror_cam.environment
	mirrored.background_color = Color("1b3157").lerp(reflection,light)
	mirrored.ambient_light_color = shade
	mirrored.ambient_light_energy = sky.env.ambient_light_energy
	var visible_water := lerpf(0.3,1.0,light)
	world.get_node("Mapa").water.set_shader_parameter("dim",visible_water)
	# Los rayos de sol desaparecen de noche y con lluvia; los faroles brillan más.
	sky.rays.multimesh.mesh.material.set_shader_parameter("force",0.34*light*(1.0-rain))
	sky.halos.multimesh.mesh.material.set_shader_parameter("force",0.62+0.25*dark)
	sky.mist.multimesh.mesh.material.set_shader_parameter("color",Color(0.3,0.37,0.55).lerp(Color(0.93,0.95,0.93),light))
	sky.blaze = 1.0+1.3*dark
	# Polvo dorado de día, luciérnagas de noche.
	sky.particles.air.process_material.color = Color(0.75,1.0,0.35,1.0).lerp(Color(1,0.9,0.6,0.75),light)
	sky.particles.air.visible = sky.high and rain<0.5
	lantern.visible = sky.high and dark>0.2 and world.sailing<=0
	lantern.light_energy = sky.glimmer*0.55*dark
	for node in [drops,splashes]:
		node.emitting = rain>0.02
		node.amount_ratio = maxf(0.05,rain)*(1.0 if sky.high else 0.45)

# Avisa del cambio cuando no hay otro mensaje.
func tell() -> void:
	var state := "Llueve" if rain>0.5 else "Noche" if light<0.5 else "Día"
	if noted.is_empty() or state==noted:
		noted = state
		return
	if world.paused() or not world.message.text.is_empty():
		return
	var text: String = {"Llueve":"Empieza a llover: suben trigo, sal y pescado","Noche":"Cae la noche: más peligro y mejor botín","Día":"Deja de llover" if noted=="Llueve" else "Amanece"}[state]
	if noted=="Llueve" and state=="Noche":
		text = "Deja de llover"
	noted = state
	world.notify_player(text)
	world.feedback = 5
