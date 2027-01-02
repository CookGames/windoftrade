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
const Look = preload("res://menus/estilo.gd")
# Secciones de los menús: nombre e icono. El orden es el de las pestañas.
enum { SHOP, TAVERN, HERO, GEAR, JOBS, CARAVAN, GOALS, MAP, OPTIONS }
const SECTIONS := [["Tienda",Look.FORGE],["Taberna",Look.MUG],["Personaje",Look.HERO],["Equipo",Look.CHEST],["Encargos",Look.BOARD],["Caravana",Look.WAGON],["Logros",Look.CUP],["Mapa",Look.CHART],["Ajustes",Look.OPTIONS]]
# Unidades por toque en los mercados.
const LOTS := [1,5,99]
var lot := 1
# Accesos directos de arriba: [botón, aviso, sección].
var shortcuts := []


@onready var hero = $Mercader
@onready var cam: Camera3D = $Camera3D
@onready var hud: CanvasLayer = $Interfaz
var game := Trade.new()
var market := preload("res://lonja.gd").new()
var victory: Panel
var hint: Label
var money: Label
var cargo: Label
var rows := []
var last_town := -2
var combat := preload("res://combate.gd").new()
var attack_button: Button
var player_button: Button
var health: ProgressBar
var level_label: Label
var life_label: Label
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
var route_map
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

# Dentro de una ventana se escribe con tinta; sobre el mundo, en claro.
func on_paper(node: Node) -> bool:
	while node is Control:
		if node.has_meta("papel"):
			return true
		node = node.get_parent()
	return false

func sheet(parent: Node) -> Panel:
	var node := Panel.new()
	parent.add_child(node)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_stylebox_override("panel",Look.sheet())
	return node

func label(parent: Node, rect: Rect2, value: String, size_px := 16, color := Color.TRANSPARENT) -> Label:
	if color.a==0:
		color = Look.TEXT if on_paper(parent) else PAPER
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
	Look.dress(node)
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
	var purse := panel(hud,Rect2(13,72,250,38))
	purse.add_theme_stylebox_override("panel",Look.patch(Look.WOOD,Color("d9c3ae")))
	money = label(purse,Rect2(38,0,84,38),"",17,GOLD)
	cargo = label(purse,Rect2(150,0,74,38),"",16)
	for i in 2:
		Look.picture(purse,[Look.COINS,Look.BAG][i]).set_deferred("size",Vector2(28,28))
		purse.get_child(-1).position = Vector2([10,124][i],5)
		for node in [[money,cargo][i]]:
			node.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			node.add_theme_font_override("font",Look.HEADLINE)
			node.add_theme_color_override("font_outline_color",Look.TEXT)
			node.add_theme_constant_override("outline_size",4)
	for id in [GEAR,JOBS,MAP,OPTIONS]:
		var b := button(hud,Rect2(0,12,52,52),"",show_map if id==MAP else open_section.bind(id))
		b.icon = Look.icon(SECTIONS[id][1])
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.tooltip_text = SECTIONS[id][0]
		shortcuts.append([b,Look.badge(b),id])
		if id==MAP:
			toggle = b
	update_button = button(hud,Rect2(0,65,142,44),"¡Actualizar!",open_news)
	Look.mark(update_button,true)
	mission = button(hud,Rect2(13,116,250,38),"",mission_tap)
	mission.add_theme_font_size_override("font_size",14)
	mission.clip_text = true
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
	hud.add_child(market)
	market.setup(self)
	# Después de los botones, para desplegarse por encima.
	hud.add_child(pack)
	pack.setup(self,purse)
	victory = panel(hud,Rect2(245,182,470,176))
	victory.set_meta("papel",true)
	victory.add_theme_stylebox_override("panel",Look.window())
	label(victory,Rect2(0,22,470,55),"¡Has reunido 500 de oro!",25,Look.PRICE)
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
	player_button = button(hud,Rect2(13,10,250,56),"",open_profile)
	player_button.add_theme_font_size_override("font_size",15)
	var face := Look.picture(player_button,Look.HERO)
	face.position = Vector2(6,5)
	face.size = Vector2(46,46)
	level_label = label(player_button,Rect2(58,5,118,24),"",17)
	life_label = label(player_button,Rect2(150,5,90,24),"",14,PAPER)
	for node in [level_label,life_label]:
		node.add_theme_font_override("font",Look.HEADLINE)
		node.add_theme_color_override("font_outline_color",Look.TEXT)
		node.add_theme_constant_override("outline_size",4)
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	life_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	shortcuts.append([player_button,Look.badge(player_button),HERO])
	health = ProgressBar.new()
	player_button.add_child(health)
	health.mouse_filter = Control.MOUSE_FILTER_IGNORE
	health.position = Vector2(58,33)
	health.show_percentage = false
	health.add_theme_stylebox_override("fill",box(Color("e5533d"),5))
	health.add_theme_stylebox_override("background",box(Color("4a2c17"),5))
	health.size = Vector2(182,13)
	attack_button = button(hud,Rect2(0,0,100,100),"",combat.attack)
	attack_button.button_down.connect(begin_attack)
	attack_button.button_up.connect(combat.cancel)
	attack_button.expand_icon = true
	attack_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for state in ["normal","hover","pressed"]:
		var style := box(Color("9e3928") if state=="normal" else Color("c55b33"),50)
		style.set_border_width_all(5)
		style.border_color = Color("7a4a25")
		style.set_content_margin_all(18)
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
	level_label.text = "Nivel %d" % stats.level
	life_label.text = "%d/%d" % [stats.hp,stats.max_hp()]
	attack_button.icon = Gear.icon(maxi(0,stats.equipped[0]))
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

func windows() -> Array:
	return [profile,market,town_panel,home_panel,board_panel,route_map]

# Abre una sección general y cierra lo que hubiera.
func open_section(id: int) -> void:
	if sailing>0 or victory.visible:
		return
	stop()
	for node in windows():
		node.hide()
	match id:
		MAP: route_map.show()
		JOBS,GOALS,CARAVAN:
			board_panel.open([JOBS,GOALS,CARAVAN].find(id))
		_:
			profile.show()
			profile.open([HERO,GEAR,SHOP,TAVERN,OPTIONS].find(id))
	refresh()

# La tienda y la taberna solo aparecen junto a su encargado.
func section_open(id: int) -> bool:
	return nearby()==(npcs.SHOPKEEPER if id==SHOP else npcs.INNKEEPER) if id in [SHOP,TAVERN] else true

# Avisos pendientes de una sección.
func section_badge(id: int) -> int:
	match id:
		HERO: return game.rpg.points()
		GOALS: return game.goals.pending()
		JOBS: return game.jobs.active.filter(func(job): return game.jobs.ready(game,job)).size()
		OPTIONS: return int(not new_version.is_empty())
	return 0

# Abre la ficha por una pestaña, o la cierra si ya estaba abierta.
func open_profile(tab := 0) -> void:
	if profile.visible:
		close()
	else:
		open_section([HERO,GEAR,SHOP,TAVERN,OPTIONS][tab])

func continue_game() -> void:
	game.milestone = true
	refresh()

func build_map() -> void:
	route_map = preload("res://atlas.gd").new()
	hud.add_child(route_map)
	route_map.setup(self)
	chart = route_map.chart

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
	for i in 4:
		var wide := 44.0 if portrait else 52.0
		shortcuts[i][0].size = Vector2(wide,wide)
		shortcuts[i][0].position = Vector2(size.x-13-inset-(4-i)*(wide+4)+4,12)
	for row in shortcuts:
		row[1].position = Vector2(row[0].size.x-15,-4)
	update_button.position = Vector2(size.x-155-inset,72)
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
	route_map.arrange()
	region.position = Vector2((size.x-244)/2,173 if portrait else 14)
	census.position = region.position+Vector2(0,30)
	hint.position = Vector2((size.x-430)/2,size.y-252 if portrait else size.y-165)
	message.position = Vector2((size.x-438)/2,size.y-252 if portrait else size.y-165)
	victory.position = (size-victory.size)/2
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
	if route_map.visible:
		close()
	else:
		open_section(MAP)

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
		game.trends.advance(Time.get_unix_time_from_system(),Trade.MAIN)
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
		# Tocar fuera de la ventana la cierra.
		var tap: bool = event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.device!=InputEvent.DEVICE_ID_EMULATION)
		if tap and event.pressed and not must_turn:
			for node in windows():
				if node.visible and not node.get_global_rect().grow(10).has_point(event.position):
					close()
					break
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

func refresh() -> void:
	dirty = true
	money.get_parent().visible = not route_map.visible and not profile.visible and not market.visible and not town_panel.visible and not home_panel.visible and not board_panel.visible
	hero.position = Vector3(game.pos.x,0.06,game.pos.y)
	camera()
	money.text = str(game.gold)
	cargo.text = "%d/%d" % [game.cargo(),game.capacity()]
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
	for row in shortcuts:
		row[0].visible = not paused()
		var count := section_badge(row[2])+(section_badge(GOALS) if row[2]==JOBS else 0)
		row[1].visible = count>0
		row[1].text = str(count)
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
	if route_map.visible:
		route_map.update()
	host = nearby()
	action.visible = not paused() and host>=0
	if host>=0:
		action.text = "Hablar con el alcalde" if host==MAYOR else "Ver parcela" if host==LAND else ("Entrar en tu casa" if game.home.owned() else "Ver casa en venta") if host==HOUSE else "Ver los encargos" if host==BOARD else npcs.CALLS[host]
	region.visible = not paused()
	census.visible = region.visible
	show_region()
	update_button.visible = not paused() and not new_version.is_empty()
	mission.visible = not paused()
	show_mission()
	hint.visible = not paused()
	if message.text.is_empty():
		hint.text = "Izquierda para andar   ·   Mantén la espada para atacar" if DisplayServer.is_touchscreen_available() or portrait else "WASD   ·   Espacio para atacar   ·   M mapa"
		feedback = 5
	if not storage_warning.is_empty():
		hint.text = storage_warning
		feedback = -1
	if not market.visible:
		return
	market.update()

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
	var done := 0
	while done<lot and game.trade(item,buy):
		done += 1
	urgent = done>0 or urgent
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
