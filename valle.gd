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
		var tag := panel(hud,Rect2(Trade.POINTS[i]*2-Vector2(56,91),Vector2(112,27)))
		label(tag,Rect2(0,0,112,27),Trade.TOWNS[i],15)
	var bar := panel(hud,Rect2(0,0,960,46),INK,0)
	label(bar,Rect2(14,0,214,46),"WIND OF TRADE",21,GOLD)
	money = label(bar,Rect2(354,0,252,46),"",18,GOLD)
	cargo = label(bar,Rect2(713,0,235,46),"",17)
	var foot := panel(hud,Rect2(0,500,960,40),INK,0)
	hint = label(foot,Rect2(0,0,960,40),"")
	build_market()
	victory = panel(hud,Rect2(245,182,470,176))
	label(victory,Rect2(0,22,470,55),"¡Has reunido 500 de oro!",25,GOLD)
	button(victory,Rect2(135,99,200,42),"Nueva partida",restart)
	refresh()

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
		label(market,Rect2(12,y,112,36),Trade.GOODS[i])
		label(market,Rect2(502,y,220,36),"%s  ·  %d" % [Trade.TOWNS[best],Trade.PRICES[best][i]],16,GOLD)
		rows.append({
			"price": label(market,Rect2(124,y,82,36),""),
			"qty": label(market,Rect2(206,y,82,36),""),
			"buy": button(market,Rect2(288,y,100,36),"Comprar",exchange.bind(i,true)),
			"sell": button(market,Rect2(398,y,100,36),"Vender",exchange.bind(i,false))
		})
	note = label(market,Rect2(0,289,730,39),"",15,MUTED)
	passage = button(market,Rect2(40,345,322,42),"",sail)
	button(market,Rect2(477,345,211,42),"Continuar a pie",close)

func refresh() -> void:
	hero.position = game.pos*2
	money.text = "Oro   %d / %d" % [game.gold,Trade.GOAL]
	cargo.text = "Carga   %d / %d" % [game.cargo(),Trade.CAPACITY]
	victory.visible = game.gold >= Trade.GOAL
	last_town = game.town()
	if victory.visible:
		market.hide()
		hint.text = "Expedición completada"
		return
	if not market.visible:
		hint.text = "WASD o flechas   ·   Caminar       |       " + ("Acércate a una población" if last_town < 0 else "E   ·   Mercado de " + Trade.TOWNS[last_town])
		return
	hint.text = "Esc   ·   Salir del mercado"
	heading.text = "Mercado de " + Trade.TOWNS[last_town]
	for i in rows.size():
		rows[i].price.text = str(Trade.PRICES[last_town][i])
		rows[i].qty.text = str(game.bag[i])
		rows[i].buy.disabled = not game.allowed(i,true)
		rows[i].sell.disabled = not game.allowed(i,false)
	passage.visible = last_town >= 3
	passage.disabled = not game.can_sail()
	passage.text = "Barco a %s   ·   %d de oro" % [Trade.TOWNS[3 if game.island else 4],Trade.FARE]
	note.text = "Se reservan 10 de oro para volver. Necesitas 20 para ir a la isla." if passage.visible else "Compra aquí y lleva la mercancía a otra población para venderla."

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
	game.walk(dir,delta)
	hero.position = game.pos*2
	if dir.x != 0:
		hero.flip_h = dir.x < 0
	step = step + delta if dir != Vector2.ZERO else 0.0
	hero.texture = FRAMES[int(step*8)%2]
	if game.town() != last_town:
		refresh()
