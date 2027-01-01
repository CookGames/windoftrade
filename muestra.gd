extends SubViewportContainer
# Miniatura del personaje para el panel de equipo. Se gira arrastrándola.

const Merchant = preload("res://mercader.gd")
const Vestidor = preload("res://vestidor.gd")
var view := SubViewport.new()
var actor
var look := Vestidor.new()

func _ready() -> void:
	stretch = true
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_2X
	view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(view)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dce6ff")
	env.ambient_light_energy = 0.7
	var cam := Camera3D.new()
	cam.environment = env
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.3
	view.add_child(cam)
	cam.look_at_from_position(Vector3(0,2.2,6),Vector3(0,1.12,0))
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7,-0.5,0)
	sun.light_energy = 1.1
	view.add_child(sun)
	var floor_disc := MeshInstance3D.new()
	floor_disc.mesh = CylinderMesh.new()
	floor_disc.mesh.top_radius = 0.72
	floor_disc.mesh.bottom_radius = 0.78
	floor_disc.mesh.height = 0.1
	floor_disc.position.y = -0.06
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("3d5f58")
	floor_disc.material_override = mat
	view.add_child(floor_disc)
	actor = Merchant.new()
	actor.extras = false
	view.add_child(actor)
	actor.heading = 0.3
	look.setup(actor)

func show_gear(equipped: Array) -> void:
	look.wear(equipped)
	# El arma en alto, para que se vea entera de frente.
	for blade in look.parts[0][0].get_children():
		blade.rotation = Vector3(-1.05,0.75,0)

func _process(delta: float) -> void:
	if is_visible_in_tree():
		actor.pose(delta,Vector2.ZERO)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
		actor.heading += event.relative.x*0.02
		accept_event()
