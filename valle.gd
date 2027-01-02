extends Node3D
const Trade = preload("res://comercio.gd")
const Roads = preload("res://caminos.gd")
const Gear = preload("res://equipo.gd")
const INK := Color("16282c")
const OFF_ROAD := 4.0
const SAFE := Color("b9f0a8")
const DANGER := Color("ff9a7d")
const GOLD := Color("ffd584")
const PAPER := Color("fff3d4")
const MUTED := Color("bbd2c8")


@onready var hero = $Mercader
@onready var cam: Camera3D = $Camera3D
@onready var hud: CanvasLayer = $Interfaz
var game := Trade.new()
var market: Panel
var victory: Panel
var hint: Label
var money: Label
var cargo: Label
var heading: Label
var passage: Button
var note: Label
var rows := []
var last_town := -2
var combat := preload("res://combate.gd").new()
var attack_button: Button
var player_button: Button
var health: ProgressBar
var profile: Panel
var npcs := preload("res://ciudadanos.gd").new()
const City = preload("res://ciudad.gd")
# Además de los personajes de los pueblos, el alcalde y las parcelas libres.
enum { MAYOR = 3, LAND, HOUSE, BOARD }
var quarter := preload("res://barrio.gd").new()
var town_panel := preload("res://gobierno.gd").new()
var climate := preload("res://clima.gd").new()
var urban := preload("res://urbes.gd").new()
var pack := preload("res://alforja.gd").new()
var audio := preload("res://sonido.gd").new()
var board_panel := preload("res://tablon.gd").new()
var goal_check := 0.0
var wagon := preload("res://carreta.gd").new()
# Encargos que se podían llevar en la última comprobación, y de qué partida.
var job_room := 0
var job_source = null
var home_panel := preload("res://vivienda.gd").new()
var people := preload("res://gente.gd").new()
var home_check := 0.0
var city_check := 0.0
var ambience := preload("res://ambiente.gd").new()
# Con quién se puede hablar ahora, o -1.
var host := -1
var view_size := Vector2(960,540)
var next_page: Button
var page := 0
# Productos del mercado abierto. No cambia al vender, para que los botones no se muevan.
var stall: Array[int] = []
# Último suceso anunciado.
var announced := -1
var checkpoint := 0
var autosave := true
var save_interval := 0.0
var dirty := false
# Pide enviar el cambio a la nube sin esperar al siguiente envío periódico.
var urgent := false
var cloud
var logout: Button
var storage_warning := ""
var message: Label

var portrait := false
# Pantallas táctiles en horizontal: interfaz más grande.
var touch_screen := DisplayServer.is_touchscreen_available()
# La página muestra el aviso de girar el móvil y el juego espera.
var must_turn := false
var new_version := ""
var update_button: Button
var page_check := 0.0
var inset := 0.0
var in_danger := false
var warning_wait := 0.0
var action: Button
var route_map: Panel
var mission: Button
var toggle: Button
var region: Label
var census: Label
var marker: MeshInstance3D
var grid := AStarGrid2D.new()
var path := PackedVector2Array()
var zoom := 11.5
var stick := Vector2.ZERO
var press := Vector2.INF
var moving_touch := false
const NO_TOUCH := -(1<<40)
var touch_id := NO_TOUCH
var touch_check := 0.0
var chart: Control
var map_title: Label
var map_help: Label
var map_tools := []
var sailing := 0.0
var sailing_to_island := true
var feedback := 0.0

func box(color: Color, radius := 5) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	return style

func panel(parent: Node, rect: Rect2, color := INK, radius := 5) -> Panel:
	var node := Panel.new()
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size
	node.add_theme_stylebox_override("panel", box(color,radius))
	return node

func label(parent: Node, rect: Rect2, value: String, size_px := 16, color := PAPER) -> Label:
	var node := Label.new()
	parent.add_child(node)
	node.text = value
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.add_theme_font_size_override("font_size",size_px)
	node.add_theme_color_override("font_color",color)
	node.position = rect.position
	node.size = rect.size
	return node

func button(parent: Node, rect: Rect2, value: String, action: Callable) -> Button:
	var node := Button.new()
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size
	node.text = value
	node.focus_mode = Control.FOCUS_NONE
	node.add_theme_stylebox_override("normal",box(Color("30655b")))
	node.add_theme_stylebox_override("hover",box(Color("448374")))
	node.add_theme_stylebox_override("pressed",box(Color("234842")))
	node.add_theme_stylebox_override("disabled",box(Color("263a3c")))
	node.add_theme_color_override("font_color",PAPER)
	node.pressed.connect(func(): audio.play("boton"))
	node.pressed.connect(action)
	return node


func _ready() -> void:
	Roads.setup()
	$Mapa.build(game)
	add_child(audio)
	audio.setup(self)
	add_child(ambience)
	ambience.setup(self)
	ambience.spots = $Mapa.lamps.filter(func(l): return l[1]>0)
	ambience.particles.flames = $Mapa.flames
	add_child(climate)
	climate.setup(self)
	prepare_grid()
	marker = MeshInstance3D.new()
	marker.mesh = TorusMesh.new()
	marker.mesh.inner_radius = 0.31
	marker.mesh.outer_radius = 0.43
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = GOLD
	marker.material_override = mat
	add_child(marker)
	marker.hide()
	region = label(hud,Rect2(0,14,244,34),"",21,PAPER)
	region.add_theme_color_override("font_outline_color",INK)
	region.add_theme_constant_override("outline_size",6)
	census = label(hud,Rect2(0,44,244,20),"",13,PAPER)
	census.add_theme_color_override("font_outline_color",INK)
	census.add_theme_constant_override("outline_size",5)
	var purse := panel(hud,Rect2(13,13,257,44),Color("16282ce8"),11)
	money = label(purse,Rect2(0,0,122,44),"",17,GOLD)
	cargo = label(purse,Rect2(119,0,120,44),"",15)
	toggle = button(hud,Rect2(0,13,114,45),"Mapa  M",show_map)
	update_button = button(hud,Rect2(0,65,142,44),"¡Actualizar!",open_news)
	update_button.add_theme_stylebox_override("normal",box(Color("b06f22")))
	mission = button(hud,Rect2(13,65,257,44),"",mission_tap)
	action = button(hud,Rect2(0,0,236,55),"",talk)
	hint = label(hud,Rect2(0,0,430,45),"",16)
	hint.add_theme_color_override("font_outline_color",INK)
	hint.add_theme_constant_override("outline_size",5)
	add_child(npcs)
	npcs.setup(self)
	add_child(quarter)
	add_child(urban)
	add_child(wagon)
	wagon.setup(self)
	hud.add_child(town_panel)
	town_panel.setup(self)
	hud.add_child(home_panel)
	home_panel.setup(self)
	hud.add_child(board_panel)
	board_panel.setup(self)
	add_child(combat)
	combat.setup(self)
	if autosave:
		load_progress()
	settle()
	add_child(people)
	people.setup(self)
	build_rpg()
	build_map()
	build_market()
	# Después de los botones, para desplegarse por encima.
	hud.add_child(pack)
	pack.setup(self,purse)
	victory = panel(hud,Rect2(245,182,470,176))
	label(victory,Rect2(0,22,470,55),"¡Has reunido 500 de oro!",25,GOLD)
	button(victory,Rect2(25,99,200,50),"Seguir explorando",continue_game)
	button(victory,Rect2(245,99,200,50),"Nueva partida",restart)
	get_window().size_changed.connect(resize)
	resize()

# Terreno transitable para los viajes automáticos.
func prepare_grid() -> void:
	var land := Rect2i(Trade.LAND).grow(1)
	var isle := Rect2i(Rect2(Trade.POINTS[4],Vector2.ZERO).grow(Trade.ISLE+1))
	grid.region = land.merge(isle)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	grid.fill_solid_region(grid.region)
	# Abre cada fila entre los cortes de la costa.
	var coast: PackedVector2Array = Trade.coast()
	var rows := {}
	for i in coast.size():
		var a := coast[i]
		var b := coast[(i+1)%coast.size()]
		for z in range(ceili(minf(a.y,b.y)),ceili(maxf(a.y,b.y))):
			if not rows.has(z):
				rows[z] = []
			rows[z].append(lerpf(a.x,b.x,(z-a.y)/(b.y-a.y)))
	for z in rows:
		rows[z].sort()
		for i in range(0,rows[z].size()-1,2):
			var from := ceili(rows[z][i])
			var to := floori(rows[z][i+1])
			while from<to and Trade.inland(Vector2(from,z))<0:
				from += 1
			while to>from and Trade.inland(Vector2(to,z))<0:
				to -= 1
			grid.fill_solid_region(Rect2i(from,z,to-from+1,1),false)
	for z in range(isle.position.y,isle.end.y):
		for x in range(isle.position.x,isle.end.x):
			if Vector2(x,z).distance_to(Trade.POINTS[4])<Trade.ISLE:
				grid.set_point_solid(Vector2i(x,z),false)
	for cell in game.obstacles:
		if grid.is_in_boundsv(cell):
			grid.set_point_solid(cell)
	# Se prefieren los caminos, que son seguros.
	grid.fill_weight_scale_region(grid.region,OFF_ROAD)
	for line in Roads.lines:
		for p in line:
			grid.fill_weight_scale_region(Rect2i(Vector2i(p.round())-Vector2i(2,2),Vector2i(5,5)),1.0)
	for spot in Trade.POINTS:
		grid.fill_weight_scale_region(Rect2i(Rect2(spot,Vector2.ZERO).grow(16)),1.0)

# Coloca la ciudad del jugador y hace preferibles sus calles.
func settle() -> void:
	quarter.setup(self)
	urban.setup(self)
	quarter.free_player()
	if game.city.founded():
		grid.fill_weight_scale_region(Rect2i(Rect2(game.city.center(),Vector2.ZERO).grow(16)),1.0)

const SAVE := "user://windoftrade.save"
const OLD_SAVE := "user://valle-06.save"
const TRADE_FIELDS := ["gold","bag","pos","island","delivered","milestone"]
const HERO_FIELDS := ["level","xp","hp","stats","equipped","gear","tavern","loot","kills","earned"]
# Formato 4: pueblos recolocados. Las posiciones anteriores ya no sirven.
# Formato 5: nueve huecos de equipo.
# Formato 6: ciudad propia.
# Formato 7: casa con taller.
# Formato 8: mozo de carga.
# Formato 9: encargos y logros.
# Formato 10: hasta ocho encargos a la vez.
# Formato 11: fama global aparte de la de cada pueblo.
# Formato 12: población.
# Formato 13: caravana.
const FORMAT := 13

func snapshot() -> Dictionary:
	var data := {"format":FORMAT,"checkpoint":checkpoint,"chests":[],"camps":[]}
	for field in TRADE_FIELDS:
		data[field] = game.get(field)
	for field in HERO_FIELDS:
		data[field] = game.rpg.get(field)
	for chest in $Mapa.discoveries:
		data.chests.append(chest.visible)
	for enemy in combat.camps:
		data.camps.append(enemy.sleep)
	data.city = game.city.data()
	data.home = game.home.data()
	data.jobs = game.jobs.data()
	data.goals = game.goals.data()
	data.towns = game.towns.data()
	data.caravan = game.caravan.data()
	data.market = game.trends.data()
	return data.duplicate(true)

func save_progress() -> void:
	save_interval = 0
	if not storage_warning.is_empty():
		return
	if cloud!=null:
		cloud.write(encode_progress(),urgent)
		dirty = false
		urgent = false
		return
	var file := FileAccess.open(SAVE,FileAccess.WRITE)
	if file:
		file.store_var(snapshot())
		file.close()
		dirty = false
		urgent = false

func load_progress() -> void:
	# get_interface devuelve un objeto aunque windSave sea null.
	if OS.has_feature("web") and JavaScriptBridge.eval("!!window.windSave",true):
		cloud = JavaScriptBridge.get_interface("windSave")
	if cloud!=null:
		var saved: String = cloud.read()
		if not saved.is_empty():
			if not decode_progress(saved):
				storage_warning = "Partida incompatible. Guardado detenido."
			return
		if FileAccess.file_exists(SAVE) or FileAccess.file_exists(OLD_SAVE):
			var owner := FileAccess.open("user://cuenta-vinculada",FileAccess.READ)
			if owner:
				return
			var claim := FileAccess.open("user://cuenta-vinculada",FileAccess.WRITE)
			if claim:
				claim.store_string(cloud.user())
				claim.close()
			else:
				return
	var source := SAVE if FileAccess.file_exists(SAVE) else OLD_SAVE
	if not FileAccess.file_exists(source):
		return
	read_file(source)

func read_file(source: String) -> void:
	var file := FileAccess.open(source,FileAccess.READ)
	if not file:
		return
	var data = file.get_var(false)
	file.close()
	if data is Dictionary and number(data.get("format")) and data.format>FORMAT:
		storage_warning = "Partida de una versión más reciente. Guardado detenido."
	elif not data is Dictionary or not restore(data):
		# Antes de empezar de cero se aparta el archivo ilegible, para no escribir encima.
		if DirAccess.copy_absolute(source,source+".copia")!=OK:
			storage_warning = "Partida ilegible. Guardado detenido."

func encode_progress() -> String:
	var data := snapshot()
	data.pos = [game.pos.x,game.pos.y]
	return JSON.stringify(data)

func decode_progress(raw: String) -> bool:
	var data = JSON.parse_string(raw)
	if not data is Dictionary or data.get("format") not in [1.0,2.0,3.0,4.0,5.0,6.0,7.0,8.0,9.0,10.0,11.0,12.0,13.0] or not data.get("pos") is Array:
		return false
	if data.pos.size()!=2 or not data.pos.all(number):
		return false
	data.pos = Vector2(data.pos[0],data.pos[1])
	return restore(data)

func number(value) -> bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT]

# Convierte una lista a enteros. Devuelve una lista vacía si algún valor no es válido.
func integers(value, minimum := 0) -> Array[int]:
	var list: Array[int] = []
	if not value is Array:
		return list
	for n in value:
		if not number(n) or n<minimum:
			return [] as Array[int]
		list.append(int(n))
	return list

# Las partidas de la versión 0.6 tenían dos ranuras con mejoras consecutivas.
func migrate(data: Dictionary) -> bool:
	var owned := integers(data.get("owned"))
	var used := integers(data.get("equipped"))
	if owned.size()!=2 or used.size()!=2:
		return false
	var line := [[0,5,11],[40,45,51]]
	var equipped: Array[int] = [0,-1,40,-1,-1]
	var gear: Array[int] = []
	for i in 2:
		if owned[i]>2 or used[i]>owned[i]:
			return false
		equipped[i*2] = line[i][used[i]]
		for step in range(1,owned[i]+1):
			if step!=used[i]:
				gear.append(line[i][step])
	data.equipped = equipped
	data.gear = gear
	data.stats = [0,0,0,0,0]
	data.tavern = [0,0,0,0,0]
	data.erase("owned")
	return true

func restore(source: Dictionary) -> bool:
	var data := source.duplicate(true)
	if data.has("owned") and not migrate(data):
		return false
	if not data.has_all(TRADE_FIELDS+HERO_FIELDS+["checkpoint","chests","camps"]):
		return false
	for field in ["gold","checkpoint","level","xp","hp","kills","earned","delivered"]:
		if not number(data[field]) or data[field]<0:
			return false
		data[field] = int(data[field])
	if not data.pos is Vector2 or not data.island is bool or not data.milestone is bool or data.level<1 or data.hp<1:
		return false
	if not data.chests is Array or not data.camps is Array or data.checkpoint>=Trade.POINTS.size():
		return false
	if not data.chests.all(func(v): return v is bool) or not data.camps.all(number):
		return false
	if not data.gear is Array:
		return false
	var hero_data = game.rpg
	var pieces: int = data.gear.size()
	for field in ["bag","loot","stats","tavern","equipped","gear"]:
		data[field] = integers(data[field],-1 if field=="equipped" else 0)
	if data.gear.size()!=pieces or data.gear.any(func(id): return id>=Gear.ITEMS.size()):
		return false
	for pair in [["bag",Trade.GOODS.size()],["loot",hero_data.LOOT.size()]]:
		if data[pair[0]].is_empty() or data[pair[0]].size()>pair[1]:
			return false
		while data[pair[0]].size()<pair[1]:
			data[pair[0]].append(0)
	# Las partidas anteriores tenían cinco huecos.
	while data.equipped.size()>=5 and data.equipped.size()<Gear.SLOTS.size():
		data.equipped.append(-1)
	if data.equipped.size()!=Gear.SLOTS.size() or data.stats.size()!=5 or data.tavern.size()!=5:
		return false
	for i in Gear.SLOTS.size():
		if data.equipped[i]>=0 and not Gear.accepts(i,data.equipped[i]):
			return false
	for i in 5:
		if data.tavern[i]>hero_data.TAVERN_COST[i].size():
			return false
	var city := City.new()
	if not city.restore(data.get("city",{})):
		return false
	var home := preload("res://casa.gd").new()
	if not home.restore(data.get("home",{}),Trade.POINTS.size()):
		return false
	var jobs := preload("res://encargos.gd").new()
	var goals := preload("res://metas.gd").new()
	var towns := preload("res://poblacion.gd").new()
	var caravan := preload("res://caravana.gd").new()
	if not caravan.restore(data.get("caravan",{})):
		return false
	if not jobs.restore(data.get("jobs",{}),game) or not goals.restore(data.get("goals",{})) or not towns.restore(data.get("towns",{})):
		return false
	game.city = city
	game.home = home
	game.jobs = jobs
	game.goals = goals
	game.towns = towns
	game.caravan = caravan
	game.trends.restore(data.get("market"))
	for field in TRADE_FIELDS:
		game.set(field,data[field])
	for field in HERO_FIELDS:
		game.rpg.set(field,data[field])
	if game.rpg.points()<0:
		game.rpg.stats.fill(0)
	game.rpg.hp = mini(game.rpg.hp,game.rpg.max_hp())
	checkpoint = data.checkpoint
	var moved: bool = not number(data.get("format")) or data.format<4
	if moved and checkpoint==4:
		# El pasaje ha subido: nadie debe quedarse atrapado en la isla.
		checkpoint = 3
	if moved or not game.clear(game.pos):
		game.pos = Trade.POINTS[checkpoint]
		game.island = checkpoint==4
	for i in mini(data.chests.size(),$Mapa.discoveries.size()):
		$Mapa.discoveries[i].visible = data.chests[i]
	for i in 0 if moved else mini(data.camps.size(),combat.camps.size()):
		combat.camps[i].sleep = data.camps[i]
	combat.dress()
	if quarter.world:
		settle()
	return true

func build_rpg() -> void:
	player_button = button(hud,Rect2(13,116,257,55),"",open_profile)
	player_button.add_theme_font_size_override("font_size",15)
	player_button.add_theme_stylebox_override("normal",box(INK,9))
	health = ProgressBar.new()
	player_button.add_child(health)
	health.mouse_filter = Control.MOUSE_FILTER_IGNORE
	health.position = Vector2(12,40)
	health.show_percentage = false
	health.add_theme_stylebox_override("fill",box(Color("f07855"),3))
	health.add_theme_stylebox_override("background",box(Color("572e2a"),3))
	health.size = Vector2(233,7)
	attack_button = button(hud,Rect2(0,0,100,100),"ATACAR",combat.attack)
	attack_button.button_down.connect(begin_attack)
	attack_button.button_up.connect(combat.cancel)
	attack_button.add_theme_color_override("font_color",PAPER)
	for state in ["normal","hover","pressed"]:
		var style := box(Color("9e3928") if state=="normal" else Color("c55b33"),50)
		style.set_border_width_all(3)
		style.border_color = GOLD
		attack_button.add_theme_stylebox_override(state,style)
	message = label(hud,Rect2(0,0,438,44),"",18,GOLD)
	message.add_theme_color_override("font_outline_color",INK)
	message.add_theme_constant_override("outline_size",6)
	profile = preload("res://ficha.gd").new()
	hud.add_child(profile)
	profile.setup(self)

func leave_account() -> void:
	if cloud!=null:
		save_progress()
		cloud.logout()

func begin_attack() -> void:
	combat.held = true
	combat.attack()

func update_player() -> void:
	var stats = game.rpg
	health.max_value = stats.max_hp()
	health.value = stats.hp
	player_button.text = "Nv. %d  ·  Vida %d/%d  ·  %s" % [stats.level,stats.hp,stats.max_hp(),"+%d puntos" % stats.points() if stats.points()>0 else "Equipo"]
	attack_button.modulate = Color("ffc19c") if combat.cooldown>0.15 else Color.WHITE

func notify_player(text: String) -> void:
	hint.text = ""
	message.text = text
	feedback = 2.6

func rescue() -> void:
	stop()
	var lost := int(game.gold/10)
	if checkpoint==4:
		# Sin el pasaje de vuelta no se podría salir de la isla.
		lost = clampi(game.gold-Trade.FARE,0,lost)
	game.gold -= lost
	game.pos = Trade.POINTS[checkpoint]
	game.island = checkpoint==4
	game.rpg.hp = game.rpg.max_hp()
	urgent = true
	refresh()
	audio.play("derrota")
	notify_player("Rescate en %s   ·   −%d oro" % [Trade.TOWNS[checkpoint],lost])

func open_profile(tab := 0) -> void:
	if sailing>0 or victory.visible:
		return
	stop()
	route_map.hide()
	market.hide()
	town_panel.hide()
	home_panel.hide()
	board_panel.hide()
	profile.tab = tab
	profile.page = 0
	profile.visible = not profile.visible
	refresh()

func flip_page() -> void:
	page = (page+1)%pages()
	refresh()

func pages() -> int:
	return maxi(1,ceili(stall.size()/4.0))

func continue_game() -> void:
	game.milestone = true
	refresh()

func build_map() -> void:
	route_map = panel(hud,Rect2(0,0,470,490))
	map_title = label(route_map,Rect2(0,4,470,38),"Mapamundi",22,GOLD)
	chart = preload("res://mapamundi.gd").new()
	route_map.add_child(chart)
	chart.position = Vector2(8,44)
	chart.setup(self)
	map_help = label(route_map,Rect2(0,0,464,28),"Arrastra para moverte   ·   Toca un punto para ir",14,MUTED)
	map_tools = [
		button(route_map,Rect2(0,0,58,48),"−",chart.magnify.bind(1/1.4)),
		button(route_map,Rect2(0,0,58,48),"+",chart.magnify.bind(1.4)),
		button(route_map,Rect2(0,0,104,48),"Ver todo",chart.magnify.bind(0.01)),
		button(route_map,Rect2(0,0,180,48),"Volver al valle",close)
	]
	route_map.hide()

# El mapa ocupa casi toda la pantalla.
func fit_map(area: Vector2) -> void:
	route_map.size = area-Vector2(8+inset*2,16)
	route_map.position = Vector2(4+inset,8)
	var inner := route_map.size
	map_title.size.x = inner.x if portrait else 190.0
	map_help.position = Vector2(0,inner.y-84) if portrait else Vector2(190,10)
	map_help.size.x = inner.x if portrait else 380.0
	map_help.visible = portrait or inner.x>=940
	chart.size = inner-Vector2(16,132 if portrait else 52)
	var x := 8.0 if portrait else inner.x-4*6-58*2-104-140
	for tool in map_tools:
		tool.position = Vector2(x,inner.y-54 if portrait else 4.0)
		tool.size.y = 48 if portrait else 36
		x += tool.size.x+8
	var back: Button = map_tools[3]
	back.size.x = inner.x-8-back.position.x

func resize() -> void:
	var window := get_window()
	portrait = window.size.x < window.size.y
	var base := Vector2i(480,800) if portrait else Vector2i(800,450) if touch_screen else Vector2i(960,540)
	if window.content_scale_size != base:
		window.content_scale_size = base
	var factor := minf(float(window.size.x)/base.x,float(window.size.y)/base.y)
	if factor <= 0:
		return

	var size := Vector2(window.size)/factor
	inset = 0
	if OS.has_feature("web"):
		must_turn = str(JavaScriptBridge.eval("window.windState?.()||'0'",true)).begins_with("1")
		inset = float(JavaScriptBridge.eval("window.windInset?.()||0",true))/factor
	if must_turn:
		stop()
	# Con muesca, los controles se apartan de los dos lados.
	for node in [money.get_parent(),mission,player_button]:
		node.position.x = 13+inset
	toggle.position.x = size.x-128-inset
	update_button.position = Vector2(toggle.position.x-28,65)
	pack.update()
	town_panel.update()
	home_panel.update()
	board_panel.update()
	action.size = Vector2(203,56) if portrait else Vector2(236,55)
	action.position = size-Vector2(219,192) if portrait else size-Vector2(367,99)
	attack_button.position = size-Vector2(119,123)
	for node in [action,attack_button]:
		node.position.x -= inset
	view_size = size
	profile.arrange(not portrait)
	region.position = Vector2((size.x-244)/2,173 if portrait else 14)
	census.position = region.position+Vector2(0,30)
	hint.position = Vector2((size.x-430)/2,size.y-252 if portrait else size.y-165)
	message.position = Vector2((size.x-438)/2,size.y-252 if portrait else size.y-165)
	fit_map(size)
	victory.position = (size-victory.size)/2
	market.size = Vector2(472,600) if portrait else Vector2(730,416)
	market.position = (size-market.size)/2
	heading.size.x = market.size.x
	heading.size.x -= 127
	heading.add_theme_font_size_override("font_size",19 if portrait else 23)
	next_page.position.x = market.size.x-126
	note.position.x = 8
	for i in 4:
		market.get_child(i+1).visible = not portrait
		var y := 62+103*i
		var row = rows[i]
		row.name.position = Vector2(0,y) if portrait else Vector2(12,95+48*i)
		row.price.position = Vector2(100,y) if portrait else Vector2(124,95+48*i)
		row.qty.position = Vector2(174,y) if portrait else Vector2(206,95+48*i)
		row.trend.position = Vector2(246,y) if portrait else Vector2(502,95+48*i)
		for j in 2:
			var b: Button = row.sell if j else row.buy
			b.position = Vector2(13+j*227,y+37) if portrait else Vector2(288+110*j,95+48*i)
			b.size = Vector2(218,56) if portrait else Vector2(100,36)
	note.position.y = 473 if portrait else 289
	note.size.x = market.size.x-16
	passage.position = Vector2(8,526) if portrait else Vector2(40,345)
	passage.size = Vector2(234,60) if portrait else Vector2(322,42)
	market.get_child(-1).position = Vector2(249,526) if portrait else Vector2(477,345)
	market.get_child(-1).size.y = 60 if portrait else 42
	refresh()

func camera() -> void:
	var focus: Vector3 = hero.position+Vector3.UP
	cam.position = focus+Vector3(18,25,27)
	cam.look_at(focus)
	cam.size = zoom*(1.4 if portrait else 1.0)
	var behind := false
	for step in range(1,7):
		var cell := game.cell(game.pos + Vector2(0.55,0.83)*step)
		if game.obstacles.has(cell):
			behind = true
			break
	hero.rig.get_node("Silueta").visible = behind

func paused() -> bool:
	return market.visible or victory.visible or route_map.visible or profile.visible or town_panel.visible or home_panel.visible or board_panel.visible or sailing>0 or must_turn

func stop() -> void:
	combat.cancel()
	stop_walk()

func stop_walk() -> void:
	path.clear()
	marker.hide()
	stick = Vector2.ZERO
	press = Vector2.INF
	touch_id = NO_TOUCH

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(marker):
		stop()
		if autosave and is_node_ready():
			urgent = true
			save_progress()

func show_map() -> void:
	if sailing>0 or victory.visible:
		return
	stop()
	profile.hide()
	market.hide()
	town_panel.hide()
	home_panel.hide()
	board_panel.hide()
	route_map.visible = not route_map.visible
	refresh()

func travel(i: int) -> void:
	close()
	if (i==4)!=game.island:
		i = 4 if game.island else 3
	# El viaje termina junto al comerciante.
	if game.town()==i and nearby()==npcs.MERCHANT:
		open_market()
	else:
		go(npcs.spot(i,npcs.MERCHANT)+npcs.FRONT)

# Camina hasta el alcalde de la ciudad propia o hasta el cartel de una parcela.
func visit_plot(i: int) -> void:
	close()
	var front: Vector2 = quarter.MAYOR+npcs.FRONT if game.city.plot==i else Vector2(0,1)
	if game.island:
		notify_player("Cruza en barco desde el puerto")
	elif nearby()>=MAYOR and City.plot_at(game.pos)==i:
		talk()
	else:
		go(City.PLOTS[i][1]+front)

func hunt(target: Vector2) -> void:
	close()
	if game.clear(target):
		go(target)
	else:
		notify_player("Cruza en barco desde el puerto")

func go(target: Vector2) -> void:
	stop()
	if not game.clear(target):
		return
	path = grid.get_point_path(game.cell(game.pos),game.cell(target))
	if not path.is_empty():
		path.append(target)
		marker.position = Vector3(target.x,0.12,target.y)
		marker.show()

# Con quién o con qué se puede interactuar ahora, o -1.
func nearby() -> int:
	var who: int = npcs.near(game.pos)
	if who>=0:
		return who
	if game.town()>=0 and game.home.town in [-1,game.town()] and game.pos.distance_to(Trade.POINTS[game.town()]+game.home.DOOR)<npcs.NEAR:
		return HOUSE
	if game.town()>=0 and game.pos.distance_to(Trade.POINTS[game.town()]+game.jobs.BOARD)<2.8:
		return BOARD
	if game.city.founded():
		return MAYOR if game.pos.distance_to(game.city.center()+quarter.MAYOR)<npcs.NEAR else -1
	return LAND if City.plot_at(game.pos,4.5)>=0 else -1

func talk() -> void:
	if paused():
		return
	match nearby():
		npcs.MERCHANT: open_market()
		npcs.INNKEEPER: open_profile(3)
		npcs.SHOPKEEPER: open_profile(2)
		MAYOR: open_city()
		LAND: open_city()
		HOUSE: open_home()
		BOARD: open_board()

func open_board(which := 0) -> void:
	stop()
	board_panel.open(which)

func open_home() -> void:
	stop()
	home_panel.open(game.town())
	refresh()

func open_city() -> void:
	stop()
	if game.city.founded():
		town_panel.tab = town_panel.BUILD
		town_panel.show()
	else:
		town_panel.show_plot(City.plot_at(game.pos))
	refresh()

# Tocar a un personaje abre su menú o acerca al jugador.
func approach(screen: Vector2) -> bool:
	var place := game.town()
	if place<0:
		return approach_plot(screen)
	for who in npcs.SPOTS.size():
		var p: Vector2 = npcs.spot(place,who)
		var on_screen := cam.unproject_position(Vector3(p.x,1.1,p.y))
		if on_screen.distance_to(screen)<46:
			if nearby()==who:
				talk()
			else:
				go(p+npcs.FRONT)
			return true
	if game.home.town in [-1,place]:
		var door: Vector2 = Trade.POINTS[place]+game.home.DOOR
		if cam.unproject_position(Vector3(door.x,1.1,door.y-1)).distance_to(screen)<40:
			if nearby()==HOUSE:
				talk()
			else:
				go(door+Vector2(0,0.6))
			return true
	var notice: Vector2 = Trade.POINTS[place]+game.jobs.BOARD
	if cam.unproject_position(Vector3(notice.x,1.5,notice.y)).distance_to(screen)<40:
		if nearby()==BOARD:
			talk()
		else:
			go(Trade.POINTS[place]+game.jobs.FRONT)
		return true
	return false

func approach_plot(screen: Vector2) -> bool:
	var which: int = City.plot_at(game.pos)
	if which<0 or (game.city.founded() and game.city.plot!=which):
		return false
	var p: Vector2 = City.PLOTS[which][1]+(quarter.MAYOR if game.city.founded() else Vector2(0,-1))
	if cam.unproject_position(Vector3(p.x,1.1,p.y)).distance_to(screen)>=46:
		return false
	visit_plot(which)
	return true

func open_market() -> void:
	if game.town()>=0 and not paused():
		stop()
		page = 0
		game.trends.advance(Time.get_unix_time_from_system(),Trade.MAIN)
		stall = game.stall(game.town())
		market.show()
		refresh()

# Encargo del gremio listo para entregar.
func guild_ready() -> bool:
	if game.delivered>=Trade.JOBS.size():
		return false
	var job: Array = Trade.JOBS[game.delivered]
	return game.town()==job[0] and game.bag[job[1]]>=job[2]

# El botón muestra lo más urgente: cobrar, el reloj de un envío, el encargo en curso o el del gremio.
func show_mission() -> void:
	var jobs = game.jobs
	for job in jobs.active:
		if jobs.ready(game,job):
			mission.text = "Cobrar encargo   +%d" % job.gold
			return
	if guild_ready():
		mission.text = "Entregar al gremio"
		return
	for job in jobs.active:
		if job.kind==jobs.EXPRESS:
			mission.text = "%s   ·   %s" % [Trade.TOWNS[job.goal],jobs.clock(job.left)]
			return
	if game.goals.pending()>0:
		mission.text = "¡Logro conseguido!"
		return
	if not jobs.active.is_empty():
		var job: Dictionary = jobs.active[0]
		mission.text = jobs.describe(game,job)+("   %d/%d" % [job.done,job.amount] if job.kind==jobs.HUNT else "")
	elif game.delivered<Trade.JOBS.size():
		var job: Array = Trade.JOBS[game.delivered]
		mission.text = "%d %s  a  %s" % [job[2],Trade.GOODS[job[1]],Trade.TOWNS[job[0]]]
	else:
		mission.text = "Encargos y logros"

func mission_tap() -> void:
	if paused():
		return
	for i in game.jobs.active.size():
		if game.jobs.ready(game,game.jobs.active[i]):
			follow(i)
			return
	if guild_ready():
		contract()
	else:
		open_board(1 if game.goals.pending()>0 else 0)

# Cobra un encargo o lleva hasta donde se completa.
func follow(index: int) -> void:
	var job: Dictionary = game.jobs.active[index]
	if game.jobs.ready(game,job):
		var done: Dictionary = game.jobs.finish(game,index)
		urgent = true
		combat.dress()
		refresh()
		audio.play("logro")
		notify_player("Encargo completado   +%d de oro%s" % [done.gold,"   ·   "+Gear.title(done.prize) if done.has("prize") else ""])
		return
	close()
	if job.kind==game.jobs.HUNT and job.done<job.amount:
		var nearest := {}
		for camp in combat.camps:
			if camp.kind==job.what and camp.sleep<=0 and game.clear(camp.base) and (nearest.is_empty() or camp.base.distance_squared_to(game.pos)<nearest.base.distance_squared_to(game.pos)):
				nearest = camp
		if nearest.is_empty():
			notify_player("No hay %s cerca: espera a que reaparezcan" % game.jobs.PLURALS[job.what])
		else:
			hunt(nearest.base)
	elif (job.goal==4)!=game.island:
		travel(job.goal)
	else:
		go(Trade.POINTS[job.goal]+game.jobs.FRONT)

# Apunta una presa en los encargos de caza. Devuelve el texto que se añade al aviso.
func hunted(kind: int) -> String:
	if kind in game.jobs.BOSSES:
		game.goals.count("bosses")
	var job: Dictionary = game.jobs.killed(kind)
	if job.is_empty():
		return ""
	show_mission()
	return "   ·   Encargo %d/%d" % [job.done,job.amount]

# Levanta la etapa nueva de un pueblo. Si está a la vista, los vecinos vuelven a repartirse.
func raise_town(place: int) -> void:
	if urban.raise(place) and game.pos.distance_to(Trade.POINTS[place])<60:
		stop_walk()
		quarter.free_player()
		people.reset()

# Reloj de los envíos urgentes: solo corre mientras se juega.
func run_jobs(delta: float) -> void:
	for job in game.jobs.tick(delta):
		urgent = true
		notify_player("El paquete a %s ha llegado tarde" % Trade.TOWNS[job.goal])
	for i in range(game.jobs.active.size()-1,-1,-1):
		if game.jobs.active[i].kind==game.jobs.EXPRESS and game.jobs.ready(game,game.jobs.active[i]):
			follow(i)
	goal_check += delta
	if goal_check<0.5:
		return
	goal_check = 0
	if job_source!=game.jobs:
		job_source = game.jobs
		job_room = game.jobs.limit()
	elif game.jobs.limit()>job_room and message.text.is_empty():
		job_room = game.jobs.limit()
		notify_player("Tu fama global crece: ya puedes llevar %d encargos" % job_room)
		feedback = 5
	if not game.towns.news.is_empty() and message.text.is_empty():
		var place: int = game.towns.news.pop_front()
		raise_town(place)
		urgent = true
		audio.play("logro")
		notify_player("%s crece: ya es %s" % [Trade.TOWNS[place],["una aldea","un pueblo","una villa","una ciudad","una gran ciudad"][game.towns.stage(place)]])
		feedback = 5
		show_mission()
		return
	if game.city.founded() and game.city.stage()>quarter.city_stage and message.text.is_empty():
		quarter.rebuild()
		urgent = true
		audio.play("logro")
		notify_player("%s crece: ya es %s" % [game.city.title,["una aldea","un pueblo","una villa","una ciudad","una gran ciudad"][game.city.stage()]])
		feedback = 5
		show_mission()
		return
	var fresh: Array = game.goals.check(game)
	if not fresh.is_empty():
		dirty = true
		audio.play("logro")
		notify_player("Logro: %s. Cobra tu premio" % game.goals.LIST[fresh[0]][0])
		feedback = 5
	show_mission()

func contract() -> void:
	if paused() or game.delivered>=Trade.JOBS.size():
		return
	var payment := game.deliver()
	if payment>0:
		urgent = true
		refresh()
		audio.play("logro")
		notify_player("Entrega completada   +%d de oro" % payment)
	else:
		var job: Array = Trade.JOBS[game.delivered]
		if game.bag[job[1]]>=job[2]:
			travel(job[0])
		else:
			notify_player("Consigue %d de %s. Prima de %d de oro." % [job[2],Trade.GOODS[job[1]],job[3]])

# Si el navegador ya no ve dedos en la pantalla, suelta los controles táctiles.
func release_lost_touches(delta: float) -> void:
	if touch_id==NO_TOUCH and combat.finger==NO_TOUCH:
		touch_check = 0
		return
	touch_check += delta
	if touch_check<0.15 or not OS.has_feature("web"):
		return
	touch_check = 0
	if JavaScriptBridge.eval("window.windTouches===0",true):
		stop()

func _unhandled_input(event: InputEvent) -> void:
	if paused():
		return
	if event is InputEventScreenTouch:
		if event.pressed and touch_id==NO_TOUCH and event.position.x < get_viewport().get_visible_rect().size.x*0.5:
			stop_walk()
			touch_id = event.index
			press = event.position
		elif event.pressed and touch_id==NO_TOUCH:
			approach(event.position)
		return
	if event.device==InputEvent.DEVICE_ID_EMULATION or touch_id!=NO_TOUCH:
		return
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP or event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
			zoom = clampf(zoom + (-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1),7,24)
		elif event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
			stop()
			press = event.position
			moving_touch = false

func _input(event: InputEvent) -> void:
	if not paused() and event is InputEventScreenTouch:
		if event.pressed and attack_button.get_global_rect().has_point(event.position):
			combat.finger = event.index
			combat.held = true
			combat.attack()
			get_viewport().set_input_as_handled()
			return
		if event.index==combat.finger and not event.pressed:
			combat.cancel()
			get_viewport().set_input_as_handled()
			return
	if press==Vector2.INF or paused():
		return
	if touch_id!=NO_TOUCH:
		if event is InputEventScreenDrag and event.index==touch_id:
			var offset: Vector2 = event.position-press
			stick = offset.normalized()*clampf((offset.length()-8.0)/52.0,0.0,1.0)
		elif event is InputEventScreenTouch and event.index==touch_id and (not event.pressed or event.canceled):
			stop_walk()
		return
	if event.device==InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseMotion:
		var offset: Vector2 = event.position-press
		if offset.length()>10:
			moving_touch = true
		if moving_touch:
			stick = (offset/53).limit_length()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		if not moving_touch and not approach(event.position):
			var ray := cam.project_ray_origin(event.position)
			var point: Vector3 = Plane(Vector3.UP,0).intersects_ray(ray,cam.project_ray_normal(event.position))
			go(Vector2(point.x,point.z))
		press = Vector2.INF
		stick = Vector2.ZERO

func build_market() -> void:
	market = panel(hud,Rect2(115,63,730,416))
	market.hide()
	heading = label(market,Rect2(0,10,730,41),"",23,GOLD)
	for i in 4:
		label(market,Rect2([12,124,206,502][i],55,[112,82,82,220][i],30),
			["Producto","Comp./Vend.","Carga","Precio de venta"][i],14,MUTED)
	for i in 4:
		var y := 95+i*48
		var item := label(market,Rect2(12,y,112,36),Trade.GOODS[i])
		var trend := label(market,Rect2(502,y,220,36),"",16,GOLD)
		rows.append({
			"name": item, "trend": trend,
			"price": label(market,Rect2(124,y,82,36),""),
			"qty": label(market,Rect2(206,y,82,36),""),
			"buy": button(market,Rect2(288,y,100,36),"Comprar",exchange.bind(i,true)),
			"sell": button(market,Rect2(398,y,100,36),"Vender",exchange.bind(i,false))
		})
	next_page = button(market,Rect2(0,8,117,46),"",flip_page)
	note = label(market,Rect2(0,289,300,42),"",14,MUTED)
	passage = button(market,Rect2(40,345,322,42),"",sail)
	button(market,Rect2(477,345,211,42),"Continuar a pie",close)


func refresh() -> void:
	dirty = true
	money.get_parent().visible = not route_map.visible and not profile.visible and not market.visible and not town_panel.visible and not home_panel.visible and not board_panel.visible
	hero.position = Vector3(game.pos.x,0.06,game.pos.y)
	camera()
	money.text = "%d oro" % game.gold
	cargo.text = "Carga %d / %d" % [game.cargo(),game.capacity()]
	pack.update()
	victory.visible = game.gold>=Trade.GOAL and not game.milestone and sailing<=0
	if victory.visible:
		profile.hide()
		market.hide()
		town_panel.hide()
		home_panel.hide()
		board_panel.hide()
		stop()
	last_town = game.town()
	if last_town>=0:
		checkpoint = last_town
		game.goals.visit(last_town)
	attack_button.visible = not paused()
	player_button.visible = not paused()
	message.visible = not paused()
	update_player()
	if profile.visible:
		profile.update()
	if town_panel.visible:
		town_panel.update()
	if home_panel.visible:
		home_panel.update()
	if board_panel.visible:
		board_panel.update()
	host = nearby()
	action.visible = not paused() and host>=0
	if host>=0:
		action.text = "Hablar con el alcalde" if host==MAYOR else "Ver parcela" if host==LAND else ("Entrar en tu casa" if game.home.owned() else "Ver casa en venta") if host==HOUSE else "Ver los encargos" if host==BOARD else npcs.CALLS[host]
	region.visible = not paused()
	census.visible = region.visible
	show_region()
	toggle.visible = not paused()
	update_button.visible = not paused() and not new_version.is_empty()
	mission.visible = not paused()
	show_mission()
	hint.visible = not paused()
	if message.text.is_empty():
		hint.text = "Izquierda para andar   ·   Mantén ATACAR" if DisplayServer.is_touchscreen_available() or portrait else "WASD   ·   Espacio para atacar   ·   M mapa"
		feedback = 5
	if not storage_warning.is_empty():
		hint.text = storage_warning
		feedback = -1
	if not market.visible:
		return
	heading.text = "%s   ·   %d oro   ·   %d/%d" % [Trade.TOWNS[last_town],game.gold,game.cargo(),game.capacity()]
	next_page.visible = pages()>1
	next_page.text = "Más   %d/%d" % [page+1,pages()]
	for i in rows.size():
		var used := page*4+i<stall.size()
		for part in rows[i].values():
			part.visible = used
		if not used:
			continue
		var index := stall[page*4+i]
		var change: float = game.trends.factor(last_town,index,Trade.MAIN)
		rows[i].name.text = Trade.GOODS[index]
		rows[i].trend.text = "Alto" if change>1.05 else "Muy bajo" if change<0.7 else "Bajo" if change<0.95 else "Normal"
		rows[i].trend.add_theme_color_override("font_color",SAFE if change>1.05 else DANGER if change<0.95 else MUTED)
		rows[i].price.text = "%s / %d" % [str(game.cost(last_town,index)),game.value(last_town,index)]
		rows[i].qty.text = ("x " if portrait else "") + str(game.bag[index])
		rows[i].buy.disabled = not game.allowed(index,true)
		rows[i].sell.disabled = not game.allowed(index,false)
	passage.visible = last_town in [3,4]
	passage.disabled = not game.can_sail()
	passage.text = "Barco a %s   ·   %d de oro" % [Trade.TOWNS[3 if game.island else 4],Trade.FARE]
	note.text = "Reserva %d de oro para volver." % Trade.FARE if passage.visible else "%s produce %s. Lo demás viene de lejos y sale caro." % [Trade.TOWNS[last_town],Trade.GOODS[Trade.MAIN[last_town]].to_lower()]
	var rumor := gossip()
	var event: Dictionary = game.trends.event
	if not event.is_empty() and event.place==last_town:
		note.text += "\n%s aquí: vender da fama (%d). Quedan %d min." % ["Feria" if event.kind==game.trends.FAIR else "Escasez de "+Trade.GOODS[event.item].to_lower(),game.jobs.fame[last_town],game.trends.minutes_left()]
	elif not rumor.is_empty():
		note.text += "\n%s. Quedan %d min." % [rumor,game.trends.minutes_left()]
	elif game.trends.raining:
		note.text += "\nLlueve: trigo, sal y pescado se pagan más donde no los producen."

# Suceso que sube los precios en algún pueblo, o vacío.
func gossip() -> String:
	var event: Dictionary = game.trends.event
	if event.is_empty():
		return ""
	if event.kind==game.trends.FAIR:
		return "Feria en %s: pagan más por lo de fuera" % Trade.TOWNS[event.place]
	return "Escasez de %s en %s" % [Trade.GOODS[event.item].to_lower(),Trade.TOWNS[event.place]]

# Los precios no se mueven mientras el mercado está abierto.
func update_prices() -> void:
	if market.visible:
		return
	game.trends.advance(Time.get_unix_time_from_system(),Trade.MAIN)
	var event: Dictionary = game.trends.event
	if not paused() and not event.is_empty() and event.slot!=announced and message.text.is_empty():
		announced = event.slot
		notify_player(gossip())
		feedback = 5


# Producción del taller y clientes del mostrador.
func update_home() -> void:
	# Con el mercado abierto los precios no se mueven: los clientes esperan.
	if not game.home.owned() or market.visible:
		return
	var now := Time.get_unix_time_from_system()
	if now-game.home.stamp>game.home.PACE*3:
		var before: int = game.home.till
		var amount: int = game.home.catch_up(game,now)
		dirty = true
		if amount>0:
			notify_player("Tu mostrador ha vendido %d por %d de oro" % [amount,game.home.till-before])
			feedback = 5
	else:
		game.home.liven(game)
		var arrivals: int = game.home.advance(now)
		if arrivals>0 and (paused() or not people.send_customer()):
			game.home.serve(game)
			dirty = true
	quarter.show_wares()
	if home_panel.visible:
		home_panel.update()

# Viajes de la caravana. Con el mercado abierto espera, para no mover los precios.
func run_caravan() -> void:
	if not game.caravan.going() or market.visible:
		return
	var done: Dictionary = game.caravan.advance(game,Time.get_unix_time_from_system())
	if done.trips>0:
		dirty = true
		if done.trips==1:
			people.say(wagon.place(),"Vende %d de %s" % [done.units,Trade.GOODS[done.item].to_lower()])
		if message.text.is_empty():
			notify_player("Tu caravana llega a %s   %+d oro" % [Trade.TOWNS[done.place],done.gain] if done.trips==1 else "Tu caravana ha hecho %d viajes   %+d oro" % [done.trips,done.gain])
			feedback = 5
	if board_panel.visible and board_panel.tab==board_panel.CARAVAN:
		board_panel.update()

# Un vecino ha llegado al mostrador.
func serve_customer(at: Vector2) -> void:
	var before: int = game.home.till
	sold(game.home.serve(game),game.home.till-before,at)

func sold(amount: int, payment: int, at: Vector2) -> void:
	if amount<=0:
		return
	dirty = true
	quarter.show_wares()
	people.say(at,"+%d oro" % payment)

# Consulta a la página si el juego debe esperar y si hay una versión nueva.
func check_page(delta: float) -> void:
	page_check += delta
	if page_check<0.25 or not OS.has_feature("web"):
		return
	page_check = 0
	page_state(str(JavaScriptBridge.eval("window.windState?.()||'0'",true)))

func page_state(state: String) -> void:
	var wait := state.begins_with("1")
	var version := state.substr(1)
	if wait==must_turn and version==new_version:
		return
	must_turn = wait
	new_version = version
	if wait:
		stop()
	refresh()

# El historial y la actualización se muestran en la página.
func open_news() -> void:
	if not OS.has_feature("web"):
		return
	urgent = true
	if autosave:
		save_progress()
	JavaScriptBridge.eval("window.windNews?.()",true)

func show_region() -> void:
	var place := game.town()
	var danger: bool = place<0 and combat.wilderness(game.pos)
	var home: bool = game.city.holds(game.pos)
	region.text = Trade.TOWNS[place] if place>=0 else game.city.title if home else "Peligro · Nivel %d" % combat.tier(game.pos) if danger else "Camino seguro"
	region.add_theme_color_override("font_color",PAPER if place>=0 or home else DANGER if danger else SAFE)
	census.text = game.towns.describe(game.towns.people[place]) if place>=0 else game.city.Census.describe(game.city.folk) if home else ""
	if danger and not in_danger and warning_wait<=0 and not paused():
		warning_wait = 30
		notify_player("Has salido del camino. ¡Cuidado con los monstruos!")
	in_danger = danger

func restart() -> void:
	var previous := game.obstacles
	game = Trade.new()
	game.obstacles = previous
	$Mapa.model = game
	checkpoint = 0
	settle()
	people.reset()
	combat.reset()
	message.text = ""
	urgent = true
	for chest in $Mapa.discoveries:
		chest.show()
	refresh()
	if autosave:
		save_progress()

func close() -> void:
	profile.hide()
	market.hide()
	town_panel.hide()
	home_panel.hide()
	board_panel.hide()
	route_map.hide()
	refresh()

func exchange(item: int, buy: bool) -> void:
	game.trade(stall[item+page*4],buy)
	urgent = true
	refresh()

func sail() -> void:
	if game.sail():
		urgent = true
		sailing_to_island = game.island
		$Mapa.steer(sailing_to_island)
		sailing = 4.0
		hero.hide()
		close()
		voyage(0)

func voyage(delta: float) -> void:
	sailing = maxf(0,sailing-delta)
	var t := 1.0-sailing/4
	var x: float = Trade.POINTS[3].x+lerpf(46,64,t if sailing_to_island else 1-t)
	$Mapa.hull.position.x = x
	hero.position = Vector3(x,0,Trade.POINTS[4].y)
	camera()
	if sailing<=0:
		hero.show()
		refresh()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo() or victory.visible or sailing>0 or must_turn:
		return
	match event.keycode:
		KEY_ESCAPE: close()
		KEY_M: show_map()
		KEY_I: open_profile()
		KEY_C:
			if not paused(): pack.toggle()
		KEY_SPACE:
			if not paused(): combat.attack()
		KEY_E:
			if market.visible or town_panel.visible or home_panel.visible or board_panel.visible: close()
			else: talk()

func _physics_process(delta: float) -> void:
	if autosave:
		save_interval += delta
		if dirty and (urgent or save_interval>=2.0):
			save_progress()
	check_page(delta)
	home_check += delta
	if home_check>=1:
		home_check = 0
		update_prices()
		update_home()
		run_caravan()
	city_check += delta
	if city_check>=5:
		city_check = 0
		game.city.advance(Time.get_unix_time_from_system())
		if town_panel.visible and town_panel.tab==town_panel.MANAGE:
			town_panel.update()
	if must_turn:
		return
	if sailing>0:
		voyage(delta)
		return
	if paused():
		hero.pose(delta,Vector2.ZERO)
		return
	release_lost_touches(delta)
	run_jobs(delta)
	feedback -= delta
	if feedback<0 and feedback+delta>=0:
		hint.text = ""
		message.text = ""
	var dir := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	dir.x += int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A))
	dir.y += int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))
	if stick!=Vector2.ZERO:
		dir = stick
	if dir!=Vector2.ZERO:
		path.clear()
		marker.hide()
		dir = dir.rotated(-atan2(18,27))
	elif not path.is_empty():
		while not path.is_empty() and game.pos.distance_to(path[0])<0.12:
			path.remove_at(0)
		if path.is_empty():
			marker.hide()
		else:
			dir = game.pos.direction_to(path[0])
	var start := game.pos
	game.walk(dir,delta)
	var velocity := (game.pos-start)/delta
	if start!=game.pos:
		dirty = true
	if velocity.length()<0.01 and not path.is_empty():
		stop_walk()
	hero.position = Vector3(game.pos.x,0.06,game.pos.y)
	hero.pose(delta,velocity)
	camera()
	combat.tick(delta)
	update_player()
	warning_wait -= delta
	show_region()
	for chest in $Mapa.discoveries:
		if chest.visible and hero.position.distance_squared_to(chest.position)<2.25:
			chest.hide()
			game.gold += 25
			urgent = true
			refresh()
			notify_player("Alijo encontrado   +25 de oro")
	if game.town()!=last_town or nearby()!=host:
		if game.town()>=0 and last_town<0 and game.rpg.level<4:
			notify_player("Acércate al comerciante, al tabernero o al tendero")
		refresh()
