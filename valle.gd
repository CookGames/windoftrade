extends Node3D
const Trade = preload("res://comercio.gd")
const INK := Color("16282c")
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

var portrait := false
var action: Button
var route_map: Panel
var mission: Button
var toggle: Button
var region: Label
var marker: MeshInstance3D
var grid := AStarGrid2D.new()
var path := PackedVector2Array()
var zoom := 15.0
var stick := Vector2.ZERO
var press := Vector2.INF
var moving_touch := false
var touch_id := -1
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
	node.add_theme_stylebox_override("normal",box(Color("30655b")))
	node.add_theme_stylebox_override("hover",box(Color("448374")))
	node.add_theme_stylebox_override("pressed",box(Color("234842")))
	node.add_theme_stylebox_override("disabled",box(Color("263a3c")))
	node.add_theme_color_override("font_color",PAPER)
	node.pressed.connect(action)
	return node


func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("a4dded")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dce6ff")
	env.ambient_light_energy = 0.47
	cam.environment = env
	$Mapa.build(game)
	grid.region = Rect2i(-102,-86,226,173)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for cell in game.obstacles:
		grid.set_point_solid(cell)
	for x in range(42,75):
		for z in range(-86,87):
			grid.set_point_solid(Vector2i(x,z))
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
	var purse := panel(hud,Rect2(13,13,257,44),Color("16282ce8"),11)
	money = label(purse,Rect2(0,0,131,44),"",17,GOLD)
	cargo = label(purse,Rect2(131,0,126,44),"",16)
	toggle = button(hud,Rect2(0,13,114,45),"Mapa  M",show_map)
	mission = button(hud,Rect2(13,65,257,44),"",contract)
	action = button(hud,Rect2(0,0,224,55),"Mercado",open_market)
	hint = label(hud,Rect2(0,0,430,45),"",16)
	hint.add_theme_color_override("font_outline_color",INK)
	hint.add_theme_constant_override("outline_size",5)
	build_map()
	build_market()
	victory = panel(hud,Rect2(245,182,470,176))
	label(victory,Rect2(0,22,470,55),"¡Has reunido 500 de oro!",25,GOLD)
	button(victory,Rect2(135,99,200,42),"Nueva partida",restart)
	get_window().size_changed.connect(resize)
	resize()

func build_map() -> void:
	route_map = panel(hud,Rect2(0,0,470,490))
	label(route_map,Rect2(0,4,470,42),"Mapamundi",23,GOLD)
	chart = preload("res://mapamundi.gd").new()
	route_map.add_child(chart)
	chart.position = Vector2(10,48)
	chart.size = Vector2(450,348)
	chart.setup(self)
	label(route_map,Rect2(0,397,470,32),"Punto rojo · Tu posición     |     Toca para viajar",15)
	button(route_map,Rect2(119,430,232,48),"Volver al valle",close)
	route_map.hide()

func resize() -> void:
	var window := get_window()
	portrait = window.size.x < window.size.y
	var base := Vector2i(480,800) if portrait else Vector2i(960,540)
	if window.content_scale_size != base:
		window.content_scale_size = base
	var factor := minf(float(window.size.x)/base.x,float(window.size.y)/base.y)
	if factor <= 0:
		return

	var size := Vector2(window.size)/factor
	toggle.position.x = size.x-128
	action.position = size-Vector2(241,74)
	region.position = Vector2((size.x-244)/2,112 if portrait else 14)
	hint.position = Vector2((size.x-430)/2,size.y-131 if portrait else size.y-58)
	route_map.position = (size-route_map.size)/2
	victory.position = (size-victory.size)/2
	market.size = Vector2(472,600) if portrait else Vector2(730,416)
	market.position = (size-market.size)/2
	heading.size.x = market.size.x
	for i in 4:
		market.get_child(i+1).visible = not portrait
		var y := 62+103*i
		var row = rows[i]
		row.name.position = Vector2(0,y) if portrait else Vector2(12,95+48*i)
		row.price.position = Vector2(100,y) if portrait else Vector2(124,95+48*i)
		row.qty.position = Vector2(174,y) if portrait else Vector2(206,95+48*i)
		row.best.position = Vector2(246,y) if portrait else Vector2(502,95+48*i)
		for j in 2:
			var b: Button = row.sell if j else row.buy
			b.position = Vector2(13+j*227,y+37) if portrait else Vector2(288+110*j,95+48*i)
			b.size = Vector2(218,56) if portrait else Vector2(100,36)
	note.position.y = 473 if portrait else 289
	note.size.x = market.size.x
	passage.position = Vector2(8,526) if portrait else Vector2(40,345)
	passage.size = Vector2(234,60) if portrait else Vector2(322,42)
	market.get_child(-1).position = Vector2(249,526) if portrait else Vector2(477,345)
	market.get_child(-1).size.y = 60 if portrait else 42
	refresh()

func camera() -> void:
	var focus: Vector3 = hero.position+Vector3.UP
	cam.position = focus+Vector3(18,25,27)
	cam.look_at(focus)
	cam.size = zoom*(1.34 if portrait else 1.0)
	var behind := false
	for step in range(1,7):
		var cell := game.cell(game.pos + Vector2(0.55,0.83)*step)
		if game.obstacles.has(cell):
			behind = true
			break
	hero.rig.get_node("Silueta").visible = behind

func paused() -> bool:
	return market.visible or victory.visible or route_map.visible or sailing>0

func stop() -> void:
	path.clear()
	marker.hide()
	stick = Vector2.ZERO
	press = Vector2.INF
	touch_id = -1

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(marker):
		stop()

func show_map() -> void:
	if sailing>0 or victory.visible:
		return
	stop()
	market.hide()
	route_map.visible = not route_map.visible
	refresh()

func travel(i: int) -> void:
	close()
	if (i==4)!=game.island:
		i = 4 if game.island else 3
	if game.town()==i:
		open_market()
	else:
		go(Trade.POINTS[i])

func go(target: Vector2) -> void:
	stop()
	if not game.clear(target):
		return
	path = grid.get_point_path(game.cell(game.pos),game.cell(target))
	if not path.is_empty():
		path.append(target)
		marker.position = Vector3(target.x,0.12,target.y)
		marker.show()

func open_market() -> void:
	if game.town()>=0 and not paused():
		stop()
		market.show()
		refresh()

func contract() -> void:
	if paused() or game.delivered>=Trade.JOBS.size():
		return
	var payment := game.deliver()
	if payment>0:
		refresh()
		hint.text = "Entrega completada   +%d de oro" % payment
		feedback = 3
	else:
		var job: Array = Trade.JOBS[game.delivered]
		if game.bag[job[1]]>=job[2]:
			travel(job[0])
		else:
			hint.text = "Consigue %d de %s. Prima de %d de oro." % [job[2],Trade.GOODS[job[1]],job[3]]
			feedback = 3

func _unhandled_input(event: InputEvent) -> void:
	if paused():
		return
	if event is InputEventScreenTouch:
		if event.pressed and touch_id<0 and event.position.x < get_viewport().get_visible_rect().size.x*0.5:
			stop()
			touch_id = event.index
			press = event.position
		return
	if event.device==InputEvent.DEVICE_ID_EMULATION or touch_id>=0:
		return
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP or event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
			zoom = clampf(zoom + (-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1),8,24)
		elif event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
			stop()
			press = event.position
			moving_touch = false

func _input(event: InputEvent) -> void:
	if press==Vector2.INF or paused():
		return
	if touch_id>=0:
		if event is InputEventScreenDrag and event.index==touch_id:
			var offset: Vector2 = event.position-press
			stick = offset.normalized()*clampf((offset.length()-8.0)/52.0,0.0,1.0)
		elif event is InputEventScreenTouch and event.index==touch_id and (not event.pressed or event.canceled):
			stop()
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
		if not moving_touch:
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
			["Producto","Precio","Carga","Mejor venta"][i],14,MUTED)
	for i in Trade.GOODS.size():
		var y := 95+i*48
		var best := 0
		for town in Trade.TOWNS.size():
			if Trade.PRICES[town][i] > Trade.PRICES[best][i]:
				best = town
		var item := label(market,Rect2(12,y,112,36),Trade.GOODS[i])
		var sale := label(market,Rect2(502,y,220,36),"%s  ·  %d" % [Trade.TOWNS[best],Trade.PRICES[best][i]],16,GOLD)
		rows.append({
			"name": item, "best": sale,
			"price": label(market,Rect2(124,y,82,36),""),
			"qty": label(market,Rect2(206,y,82,36),""),
			"buy": button(market,Rect2(288,y,100,36),"Comprar",exchange.bind(i,true)),
			"sell": button(market,Rect2(398,y,100,36),"Vender",exchange.bind(i,false))
		})
	note = label(market,Rect2(0,289,730,39),"",15,MUTED)
	passage = button(market,Rect2(40,345,322,42),"",sail)
	button(market,Rect2(477,345,211,42),"Continuar a pie",close)


func refresh() -> void:
	money.get_parent().visible = not route_map.visible
	hero.position = Vector3(game.pos.x,0.06,game.pos.y)
	camera()
	money.text = "%d / 500 oro" % game.gold
	cargo.text = "Carga %d / %d" % [game.cargo(),Trade.CAPACITY]
	victory.visible = game.gold>=Trade.GOAL and sailing<=0
	if victory.visible:
		market.hide()
		stop()
	last_town = game.town()
	action.visible = not paused() and last_town>=0
	region.visible = not paused()
	region.text = Trade.TOWNS[last_town] if last_town>=0 else "Tierras del valle"
	toggle.visible = not paused()
	mission.visible = not paused() and game.delivered<Trade.JOBS.size()
	if mission.visible:
		var job: Array = Trade.JOBS[game.delivered]
		var ready_to_deliver: bool = last_town==job[0] and game.bag[job[1]]>=job[2]
		mission.text = ("Entregar   " if ready_to_deliver else "")+"%d %s  a  %s" % [job[2],Trade.GOODS[job[1]],Trade.TOWNS[job[0]]]
	hint.visible = not paused()
	hint.text = "Arrastra en la mitad izquierda para caminar" if DisplayServer.is_touchscreen_available() or portrait else "WASD   ·   Clic para caminar   ·   M mapa"
	feedback = 5
	if not market.visible:
		action.text = "Mercado de "+Trade.TOWNS[last_town] if last_town>=0 else ""
		return
	heading.text = "Mercado de " + Trade.TOWNS[last_town]
	for i in rows.size():
		rows[i].price.text = str(Trade.PRICES[last_town][i]) + (" oro" if portrait else "")
		rows[i].qty.text = ("x " if portrait else "") + str(game.bag[i])
		rows[i].buy.disabled = not game.allowed(i,true)
		rows[i].sell.disabled = not game.allowed(i,false)
	passage.visible = last_town >= 3
	passage.disabled = not game.can_sail()
	passage.text = "Barco a %s   ·   %d de oro" % [Trade.TOWNS[3 if game.island else 4],Trade.FARE]
	note.text = "Se reservan 10 de oro para volver. Necesitas 20 para ir a la isla." if passage.visible else "Compra aquí y lleva la mercancía a otra población para venderla."
	if portrait:
		note.text = "Reserva 10 de oro para volver de la isla." if passage.visible else "A la derecha verás el mejor precio de venta."


func restart() -> void:
	var previous := game.obstacles
	game = Trade.new()
	game.obstacles = previous
	$Mapa.model = game
	for chest in $Mapa.discoveries:
		chest.show()
	refresh()

func close() -> void:
	market.hide()
	route_map.hide()
	refresh()

func exchange(item: int, buy: bool) -> void:
	game.trade(item,buy)
	refresh()

func sail() -> void:
	if game.sail():
		sailing_to_island = game.island
		sailing = 4.0
		hero.hide()
		close()
		voyage(0)

func voyage(delta: float) -> void:
	sailing = maxf(0,sailing-delta)
	var t := 1.0-sailing/4
	var x := lerpf(47,69,t if sailing_to_island else 1-t)
	$Mapa.hull.position.x = x
	hero.position = Vector3(x,0,-46)
	camera()
	if sailing<=0:
		hero.show()
		refresh()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo() or victory.visible or sailing>0:
		return
	match event.keycode:
		KEY_ESCAPE: close()
		KEY_M: show_map()
		KEY_E:
			if market.visible: close()
			else: open_market()

func _physics_process(delta: float) -> void:
	if sailing>0:
		voyage(delta)
		return
	if paused():
		hero.pose(delta,Vector2.ZERO)
		return
	feedback -= delta
	if feedback<0 and feedback+delta>=0:
		hint.text = ""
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
	if velocity.length()<0.01 and not path.is_empty():
		stop()
	hero.position = Vector3(game.pos.x,0.06,game.pos.y)
	hero.pose(delta,velocity)
	camera()
	for chest in $Mapa.discoveries:
		if chest.visible and hero.position.distance_squared_to(chest.position)<2.25:
			chest.hide()
			game.gold += 25
			refresh()
			hint.text = "Alijo encontrado   +25 de oro"
			feedback = 3
	if game.town()!=last_town:
		refresh()
