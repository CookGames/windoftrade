extends Node2D

const Trade = preload("res://comercio.gd")
const FRAMES := [preload("res://art/quieto.png"), preload("res://art/paso.png")]
const INK := Color("16282c")
const GOLD := Color("ffd584")
const PAPER := Color("fff3d4")
const MUTED := Color("bbd2c8")

@onready var hero: Sprite2D = $Mercader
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
var step := 0.0
var destination := Vector2.INF
var portrait := false
var bar: Panel
var foot: Panel
var action: Button
var routes: Panel
var tags := []
var sides := []
var banner: Label
var inventory: Label
var width := 960.0
var height := 540.0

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
	for i in Trade.TOWNS.size():
		var tag := button($Mapa,Rect2(Trade.POINTS[i]*2-Vector2(60,106),Vector2(120,36)),Trade.TOWNS[i],travel.bind(i))
		tag.add_theme_stylebox_override("normal",box(INK))
		tags.append(tag)
	for i in 2:
		sides.append(panel(hud,Rect2(),INK,0))
	bar = panel(hud,Rect2(0,0,960,46),INK,0)
	banner = label(hud,Rect2(0,0,480,48),"WIND OF TRADE",26,GOLD)
	inventory = label(hud,Rect2(0,800,480,48),"",16,MUTED)
	label(bar,Rect2(14,0,214,46),"WIND OF TRADE",21,GOLD)
	money = label(bar,Rect2(354,0,252,46),"",18,GOLD)
	cargo = label(bar,Rect2(713,0,235,46),"",17)
	foot = panel(hud,Rect2(0,480,960,60),INK,0)
	hint = label(foot,Rect2(0,0,630,60),"")
	action = button(foot,Rect2(635,5,310,50),"Mercado",open_market)
	routes = panel(hud,Rect2(0,0,480,150),INK,0)
	for i in 5:
		button(routes,Rect2(9+i%3*155,12+floori(i/3.0)*62,148,55),Trade.TOWNS[i],travel.bind(i))
	build_market()
	victory = panel(hud,Rect2(245,182,470,176))
	label(victory,Rect2(0,22,470,55),"¡Has reunido 500 de oro!",25,GOLD)
	button(victory,Rect2(135,99,200,42),"Nueva partida",restart)
	get_window().size_changed.connect(resize)
	resize()

func resize() -> void:
	var window := get_window()
	portrait = window.size.x < window.size.y
	var base := Vector2i(480,800) if portrait else Vector2i(960,540)
	if window.content_scale_size != base:
		window.content_scale_size = base
	var factor := minf(float(window.size.x)/base.x,float(window.size.y)/base.y)
	if factor <= 0:
		return
	width = window.size.x/factor
	height = window.size.y/factor
	hud.offset = Vector2((width-base.x)/2,(height-base.y)/2)
	for i in 2:
		sides[i].position = Vector2(-hud.offset.x if i == 0 else base.x,-hud.offset.y)
		sides[i].size = Vector2(hud.offset.x,height)
	banner.visible = portrait and hud.offset.y >= 48
	inventory.visible = banner.visible
	banner.position.y = -hud.offset.y/2-18
	inventory.position.y = 800+hud.offset.y/2-28
	bar.size = Vector2(base.x,64 if portrait else 46)
	bar.get_child(0).visible = not portrait
	money.position = Vector2(0,9) if portrait else Vector2(354,0)
	cargo.position = Vector2(240,9) if portrait else Vector2(713,0)
	foot.position = Vector2(0,680 if portrait else 480)
	foot.size = Vector2(base.x,120 if portrait else 60)
	hint.size = Vector2(480,50) if portrait else Vector2(630,60)
	action.position = Vector2(20,54) if portrait else Vector2(635,5)
	action.size = Vector2(440,60) if portrait else Vector2(310,50)
	routes.position = Vector2(0,545)
	victory.position = Vector2(base)/2-Vector2(235,88)
	market.position = Vector2(4,75) if portrait else Vector2(115,59)
	market.size = Vector2(472,600) if portrait else Vector2(730,416)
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
	position = hud.offset + (Vector2(clampf(240-game.pos.x*2,-480,0),38) if portrait else Vector2.ZERO)
	for tag in tags:
		var x: float = tag.position.x + position.x - hud.offset.x
		tag.visible = (not portrait or (x>=0 and x<=360)) and not market.visible and not victory.visible

func travel(i: int) -> void:
	if market.visible or victory.visible:
		return
	if (i == 4) != game.island:
		i = 4 if game.island else 3
	if game.town() == i:
		open_market()
	else:
		destination = Trade.POINTS[i]

func open_market() -> void:
	if game.town() >= 0 and not victory.visible:
		destination = Vector2.INF
		market.show()
		refresh()

func _unhandled_input(event: InputEvent) -> void:
	if market.visible or victory.visible:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var target: Vector2 = (event.position-position)/2
		for i in Trade.POINTS.size():
			if (target-Trade.POINTS[i]+Vector2(0,15)).length() < 25:
				travel(i)
				return
		if game.on_land(target):
			destination = target.clamp(Vector2(8,39),Vector2(472,238))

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
	camera()
	hero.position = game.pos*2
	money.text = "Oro   %d / %d" % [game.gold,Trade.GOAL]
	cargo.text = "Carga   %d / %d" % [game.cargo(),Trade.CAPACITY]
	inventory.text = "Trigo %d    ·    Madera %d    ·    Tela %d    ·    Sal %d" % game.bag
	victory.visible = game.gold >= Trade.GOAL
	routes.visible = portrait and not market.visible and not victory.visible
	camera()
	action.visible = not market.visible and not victory.visible
	if market.visible or victory.visible:
		destination = Vector2.INF
	last_town = game.town()
	if victory.visible:
		market.hide()
		hint.text = "Expedición completada"
		return
	if not market.visible:
		hint.text = "Toca un pueblo para caminar hasta él" if portrait else "Toca el mapa o usa WASD para caminar   ·   E abre el mercado"
		action.text = "Mercado de " + Trade.TOWNS[last_town] if last_town>=0 else "Fuera del mercado"
		action.disabled = last_town < 0
		return
	hint.text = "Compra abajo y vende en el destino indicado" if portrait else "Esc   ·   Salir del mercado"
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
	game = Trade.new()
	hero.flip_h = false
	refresh()

func close() -> void:
	market.hide()
	refresh()

func exchange(item: int, buy: bool) -> void:
	game.trade(item,buy)
	refresh()

func sail() -> void:
	if game.sail():
		close()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo() or victory.visible:
		return
	if event.keycode == KEY_ESCAPE:
		close()
	elif event.keycode == KEY_E and game.town() >= 0:
		market.visible = not market.visible
		refresh()

func _physics_process(delta: float) -> void:
	if market.visible or victory.visible:
		hero.texture = FRAMES[0]
		return
	var dir := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	dir.x += int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A))
	dir.y += int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))
	if dir != Vector2.ZERO:
		destination = Vector2.INF
	elif destination != Vector2.INF:
		if game.pos.distance_to(destination)<1:
			destination = Vector2.INF
		else:
			dir = game.pos.direction_to(destination)
	game.walk(dir,delta)
	game.pos.y = minf(game.pos.y,238)
	hero.position = game.pos*2
	camera()
	if dir.x != 0:
		hero.flip_h = dir.x < 0
	step = step + delta if dir != Vector2.ZERO else 0.0
	hero.texture = FRAMES[int(step*8)%2]
	if game.town() != last_town:
		refresh()
