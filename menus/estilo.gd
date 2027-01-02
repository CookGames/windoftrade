extends RefCounted
# Aspecto común de los menús: marcos, colores, tipografía e iconos.

const Patch = preload("res://menus/parche.gd")
const SHEET := preload("res://menus/iconos.png")
const FRAME := preload("res://menus/marco.png")
const WOOD := preload("res://menus/madera.png")
const RED := preload("res://menus/rojo.png")
const HEADLINE := preload("res://menus/titulo.ttf")
const BODY := preload("res://menus/letra.tres")
const CELL := 128
const COLUMNS := 8
# Orden de iconos.png. Los ocho primeros son los productos.
enum { WHEAT, TIMBER, CLOTH, SALT, IRON, HONEY, WINE, FISH, COINS, BAG, HERO, BOARD, WAGON, CUP, CHART, OPTIONS,
	HALL, HOUSES, FARM, SAWMILL, MINE, MARKET, TAVERN, WALL, CHEST, CLERK, PORTER, STEW, BOOK, BOOTS, FORGE, MUG }
# Tinta sobre pergamino.
const TEXT := Color("4a2c17")
const SOFT := Color("80603f")
const PRICE := Color("9a4d09")
const GOOD := Color("3b7020")
const BAD := Color("b2301f")
const CREAM := Color("fff3d4")
static var icons := {}

static func icon(id: int) -> AtlasTexture:
	if not icons.has(id):
		var texture := AtlasTexture.new()
		texture.atlas = SHEET
		texture.region = Rect2(Vector2(id%COLUMNS,int(id/float(COLUMNS)))*CELL,Vector2.ONE*CELL)
		icons[id] = texture
	return icons[id]

static func patch(texture: Texture2D, tint := Color.WHITE, spread := 0.0, edge := 26.0) -> StyleBox:
	var style := Patch.new()
	style.texture = texture
	style.tint = tint
	style.spread = spread
	style.edge = edge
	return style

# Ventana: el marco de madera queda por fuera del contenido.
static func window() -> StyleBox:
	return patch(FRAME,Color.WHITE,9.0,30.0)

static func sheet(color := Color("f7e2b6"), border := Color("d9b67f")) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(7)
	return style

const WOODS := {"normal":Color("d9c3ae"),"hover":Color("f2e2d0"),"pressed":Color("a58f7c"),"disabled":Color("a8a39d",0.8)}
const REDS := {"normal":Color("f0e0dc"),"hover":Color.WHITE,"pressed":Color("b89a94"),"disabled":Color("999999",0.5)}

static func dress(button: Button, tints := WOODS, texture: Texture2D = WOOD, edge := 26.0) -> void:
	for state in tints:
		button.add_theme_stylebox_override(state,patch(texture,tints[state],0.0,edge))
	button.add_theme_font_override("font",HEADLINE)
	for state in ["font_color","font_hover_color","font_pressed_color"]:
		button.add_theme_color_override(state,CREAM)
	button.add_theme_color_override("font_disabled_color",Color("dccbae"))
	button.add_theme_color_override("font_outline_color",Color("4a2c17"))
	button.add_theme_constant_override("outline_size",4)

# Pestaña elegida: de pergamino.
static func mark(button: Button, active: bool) -> void:
	for state in WOODS:
		button.add_theme_stylebox_override(state,patch(FRAME if active else WOOD,Color.WHITE if active else WOODS[state]))
	for state in ["font_color","font_hover_color","font_pressed_color"]:
		button.add_theme_color_override(state,TEXT if active else CREAM)
	button.add_theme_constant_override("outline_size",0 if active else 4)

static func picture(parent: Node, id := -1) -> TextureRect:
	var node := TextureRect.new()
	parent.add_child(node)
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if id>=0:
		node.texture = icon(id)
	return node

# Aviso rojo con un número, en la esquina de un botón.
static func badge(button: Button) -> Label:
	var node := Label.new()
	button.add_child(node)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("c8342b")
	style.border_color = CREAM
	style.set_border_width_all(1)
	style.set_corner_radius_all(9)
	node.add_theme_stylebox_override("normal",style)
	node.add_theme_font_size_override("font_size",11)
	node.add_theme_color_override("font_color",Color.WHITE)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.size = Vector2(18,18)
	node.hide()
	return node
