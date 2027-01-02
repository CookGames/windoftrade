extends Panel
# Panel del personaje: atributos, equipo, tienda de piezas y taberna.

const Gear = preload("res://equipo.gd")
const Trade = preload("res://comercio.gd")
const TABS := ["Atributos","Equipo","Tienda","Taberna"]
enum { STATS, GEAR, SHOP, TAVERN }
const ROWS := 4
const Town = preload("res://ciudadanos.gd")
# Casillas del inventario y de los huecos del personaje.
const CELL := 54.0
const COLUMNS := 5
const LINES := 3
# Columna y fila de cada hueco alrededor de la miniatura.
const PLACES := [Vector2(1,0),Vector2(0,0),Vector2(0,1),Vector2(0,3),Vector2(1,1),Vector2(1,2),Vector2(0,2),Vector2(1,3),Vector2(1,4)]
var world
var tab := STATS
# Hueco elegido, que filtra el inventario, o -1. Pieza elegida del inventario, o -1.
var slot := -1
var chosen := -1
var page := 0
var wide := true
var title: Label
var tabs := []
var slots := []
var cells := []
var rows := []
var summary: Label
var footer: Label
var totals: Label
var detail: Label
var perks: Label
var change: Label
var wear_button: Button
var sell_button: Button
var figure
var previous: Button
var following: Button
var sell_loot: Button
var logout: Button
var back: Button
var news: Button
var looks: Button
var sound: Button
var content: Control
# Posiciones del inventario que muestran las casillas.
var shown := []

func setup(scene) -> void:
	world = scene
	size = Vector2(464,522)
	add_theme_stylebox_override("panel",world.box(world.INK,8))
	# El contenido va en un nodo propio para colocar las pestañas arriba o a la izquierda.
	content = Control.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(content)
	title = world.label(self,Rect2(0,4,464,32),"",20,world.GOLD)
	for i in TABS.size():
		tabs.append(world.button(self,Rect2(10+i*112,40,108,42),TABS[i],open.bind(i)))
	summary = world.label(content,Rect2(8,86,448,46),"",15)
	figure = preload("res://muestra.gd").new()
	add_child(figure)
	for i in Gear.SLOTS.size():
		slots.append(cell(pick.bind(i)))
	for i in COLUMNS*LINES:
		cells.append(cell(choose.bind(i)))
	totals = world.label(self,Rect2(0,0,280,50),"",14)
	detail = world.label(self,Rect2(0,0,312,24),"",16)
	perks = world.label(self,Rect2(0,0,312,22),"",14)
	change = world.label(self,Rect2(0,0,312,22),"",13,world.MUTED)
	wear_button = world.button(self,Rect2(0,0,152,46),"Equipar",put_on)
	sell_button = world.button(self,Rect2(0,0,152,46),"Vender",sell_piece)
	for i in 5:
		var name_label: Label = world.label(content,Rect2(14,0,260,24),"",16)
		var info: Label = world.label(content,Rect2(14,0,260,22),"",13,world.MUTED)
		for l in [name_label,info]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			l.clip_text = true
		var main: Button = world.button(content,Rect2(0,0,0,0),"",act.bind(i))
		main.add_theme_font_size_override("font_size",15)
		var picture := TextureRect.new()
		content.add_child(picture)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.size = Vector2(46,46)
		rows.append({"name":name_label,"info":info,"main":main,"icon":picture})
	previous = world.button(self,Rect2(10,402,72,44),"<",turn.bind(-1))
	following = world.button(self,Rect2(382,402,72,44),">",turn.bind(1))
	footer = world.label(self,Rect2(86,402,292,44),"",15)
	sell_loot = world.button(content,Rect2(10,402,444,44),"",sell_drops)
	back = world.button(self,Rect2(10,462,218,50),"Volver al valle",world.close)
	logout = world.button(self,Rect2(236,462,218,50),"Guardado local",world.leave_account)
	logout.add_theme_font_size_override("font_size",14)
	news = world.button(self,Rect2(0,0,0,0),"Novedades",world.open_news)
	news.add_theme_font_size_override("font_size",14)
	news.visible = OS.has_feature("web")
	looks = world.button(self,Rect2(0,0,0,0),"",world.ambience.choose)
	looks.add_theme_font_size_override("font_size",13)
	sound = world.button(self,Rect2(0,0,0,0),"",world.audio.choose)
	sound.add_theme_font_size_override("font_size",13)
	hide()

func cell(action: Callable) -> Button:
	var b: Button = world.button(self,Rect2(0,0,CELL,CELL),"",action)
	b.expand_icon = true
	b.add_theme_font_size_override("font_size",10)
	b.add_theme_color_override("font_color",world.MUTED)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b

# En horizontal las pestañas pasan a la izquierda y el panel cabe en pantallas bajas.
func arrange(landscape: bool) -> void:
	wide = landscape
	var gear := tab==GEAR
	var side := 158.0
	size = Vector2(780 if gear else 464+side,412) if wide else Vector2(464,776 if gear else 522)
	position = (world.view_size-size)/2
	title.size.x = size.x-(side if wide else 110.0)
	var doll := Vector2(side+14,42) if wide else Vector2(92,88)
	var bag := Vector2(side+306,42) if wide else Vector2(76,404)
	var lines := LINES if wide else 2
	for i in slots.size():
		slots[i].position = doll+Vector2(PLACES[i].x*222,PLACES[i].y*(CELL+5))
	figure.position = doll+Vector2(CELL+2,0)
	figure.size = Vector2(164,290 if wide else 236)
	totals.position = doll+Vector2(0,304)
	totals.size = Vector2(276,50)
	if not wide:
		# En vertical falta alto: los totales van bajo la columna izquierda.
		totals.position = doll+Vector2(CELL,240)
		totals.size = Vector2(168,56)
		totals.add_theme_font_size_override("font_size",12)
	for i in cells.size():
		cells[i].position = bag+Vector2(i%COLUMNS,int(i/COLUMNS))*(CELL+8)
	var y := bag.y+lines*(CELL+8)
	detail.position = Vector2(bag.x-4,y+46)
	perks.position = Vector2(bag.x-4,y+70)
	change.position = Vector2(bag.x-4,y+92)
	wear_button.position = Vector2(bag.x-3,y+118)
	sell_button.position = Vector2(bag.x+157,y+118)
	if gear:
		previous.position = Vector2(bag.x,y)
		following.position = Vector2(bag.x+238,y)
		footer.position = Vector2(bag.x+66,y)
		footer.size = Vector2(170,40)
	else:
		var low := 306.0 if tab==SHOP else 358.0
		previous.position = Vector2(10+(side if wide else 0.0),low+(0.0 if wide else 44.0))
		following.position = Vector2(390+(side if wide else 0.0),low+(0.0 if wide else 44.0))
		footer.position = Vector2(86+(side if wide else 0.0),low+(0.0 if wide else 44.0))
		footer.size = Vector2(292,40)
	for b in [previous,following]:
		b.size = Vector2(64,40)
	content.position = Vector2(side,-44) if wide else Vector2.ZERO
	title.position = Vector2(side if wide else 0.0,4)
	for i in tabs.size():
		tabs[i].position = Vector2(10,10+i*54) if wide else Vector2(10+i*112,40)
		tabs[i].size = Vector2(side-10,48) if wide else Vector2(108,42)
	news.position = Vector2(10,236) if wide else Vector2(356,4)
	news.size = Vector2(side-10,50) if wide else Vector2(98,32)
	looks.position = Vector2(10,180) if wide else Vector2(234,40)
	looks.size = Vector2(side-10,50) if wide else Vector2(106,42)
	sound.position = Vector2(10,122) if wide else Vector2(346,40)
	sound.size = Vector2(side-10,50) if wide else Vector2(106,42)
	sound.visible = tab==STATS
	sound.text = "Sonido:\n"+world.audio.NAMES[world.audio.mode]
	looks.visible = tab==STATS
	looks.text = "Gráficos:\n%s" % ("altos" if world.ambience.high else "bajos")
	var bottom := size.y-60
	back.position = Vector2(10,352) if wide else Vector2(10,bottom)
	back.size = Vector2(side-10,50) if wide else Vector2(218,50)
	logout.position = Vector2(10,294) if wide else Vector2(236,bottom)
	logout.size = Vector2(side-10,50) if wide else Vector2(218,50)
	logout.add_theme_font_size_override("font_size",13 if wide else 14)

func open(which: int) -> void:
	tab = which
	page = 0
	slot = -1
	chosen = -1
	world.refresh()

# Tocar un hueco muestra su pieza y filtra el inventario. Tocarlo otra vez quita el filtro.
func pick(which: int) -> void:
	slot = -1 if slot==which and chosen<0 else which
	chosen = -1
	page = 0
	update()

func choose(i: int) -> void:
	if i<shown.size():
		chosen = shown[i]
		update()

func turn(step: int) -> void:
	page += step
	chosen = -1
	update()

func place_row(i: int, y: float, picture := false) -> void:
	var row: Dictionary = rows[i]
	var left := 66.0 if picture else 14.0
	row.icon.visible = picture
	row.icon.position = Vector2(13,y)
	row.name.position = Vector2(left,y)
	row.info.position = Vector2(left,y+23)
	row.name.size.x = 318-left
	row.info.size.x = 318-left
	row.main.position = Vector2(324,y+1)
	row.main.size = Vector2(130,44)
	row.name.add_theme_color_override("font_color",world.PAPER)
	for part in ["name","info","main"]:
		row[part].show()

func update() -> void:
	var a = world.game.rpg
	var town: int = world.game.town()
	# La tienda y la taberna se abren hablando con su encargado.
	var host := Town.near(world.game.pos)
	if (tab==SHOP and host!=Town.SHOPKEEPER) or (tab==TAVERN and host!=Town.INNKEEPER):
		tab = STATS
	arrange(wide)
	title.text = ["Personaje","Equipo","Tienda","Taberna"][tab]
	if tab in [SHOP,TAVERN]:
		title.text += " de %s   ·   %d oro" % [Trade.TOWNS[town],world.game.gold]
	for i in tabs.size():
		tabs[i].visible = i<SHOP or i==tab
		if wide:
			tabs[i].position.y = 10+mini(i,2)*54
		for state in ["normal","hover"]:
			tabs[i].add_theme_stylebox_override(state,world.box(Color("c07a2c") if i==tab else Color("30655b")))
	summary.visible = tab!=GEAR
	for node in slots+cells+[figure,totals,detail,perks,change,wear_button,sell_button]:
		node.visible = tab==GEAR
	previous.visible = tab in [GEAR,SHOP]
	following.visible = previous.visible
	footer.visible = tab!=TAVERN
	sell_loot.visible = tab==SHOP
	for row in rows:
		for part in row.values():
			part.hide()
	var account: bool = world.cloud!=null and not str(world.cloud.user()).is_empty()
	logout.disabled = not account
	news.text = "Novedades" if world.new_version.is_empty() else "Actualizar a\n"+world.new_version
	logout.text = "Cerrar sesión\n"+str(world.cloud.status()) if account else "Guardado local"
	match tab:
		STATS: draw_stats(a)
		GEAR: draw_gear(a,town)
		SHOP: draw_shop(a,town)
		TAVERN: draw_tavern(a)

func draw_stats(a) -> void:
	summary.text = "Nivel %d   ·   EXP %d/%d   ·   Vida %d/%d   ·   Bajas %d\nATQ %d  ·  DEF %d  ·  Crítico %d%%  ·  Vel. +%d%%  ·  Suerte %d" % [a.level,a.xp,a.required(),a.hp,a.max_hp(),a.kills,a.power(),a.defense(),a.crit(),a.speed(),a.luck()]
	for i in 5:
		place_row(i,140+i*52)
		rows[i].name.text = "%s   %d" % [a.STATS[i],a.stats[i]]
		rows[i].info.text = a.STAT_HELP[i]
		rows[i].main.text = "Mejorar"
		rows[i].main.disabled = a.points()<=0
	footer.text = "Puntos disponibles: %d" % a.points() if a.points()>0 else "Cada nivel da %d puntos" % a.POINTS_PER_LEVEL

func frame(b: Button, id: int, picked: bool, empty := "") -> void:
	b.icon = Gear.icon(id) if id>=0 else null
	b.text = empty if id<0 else ""
	for state in ["normal","hover","pressed","disabled"]:
		var style: StyleBoxFlat = world.box(Color("3f6b60") if picked else Color("22383b"),6)
		style.set_border_width_all(3 if picked else 2)
		style.border_color = Gear.color(id) if id>=0 else Color("41595a")
		style.set_content_margin_all(3)
		b.add_theme_stylebox_override(state,style)

func draw_gear(a, town: int) -> void:
	figure.show_gear(a.equipped)
	shown.clear()
	for i in a.gear.size():
		if slot<0 or Gear.accepts(slot,a.gear[i]):
			shown.append(i)
	shown.sort_custom(func(x,y): return Gear.rarity(a.gear[x])*1000-a.gear[x]>Gear.rarity(a.gear[y])*1000-a.gear[y])
	var room := COLUMNS*(LINES if wide else 2)
	var pages := maxi(1,ceili(shown.size()/float(room)))
	page = clampi(page,0,pages-1)
	shown = shown.slice(page*room,(page+1)*room)
	if chosen>=a.gear.size():
		chosen = -1
	for i in slots.size():
		frame(slots[i],a.equipped[i],i==slot,"Pantalón" if i==6 else Gear.SLOTS[i])
	for i in cells.size():
		cells[i].visible = i<room
		frame(cells[i],a.gear[shown[i]] if i<shown.size() else -1,i<shown.size() and shown[i]==chosen)
		cells[i].disabled = i>=shown.size()
	totals.text = "ATQ %d  ·  DEF %d  ·  Vida %d\nCrít. %d%%  ·  Vel. +%d%%  ·  Suerte %d" % [a.power(),a.defense(),a.max_hp(),a.crit(),a.speed(),a.luck()]
	footer.text = "%d/%d   ·   Huecos %d/%d" % [page+1,pages,a.gear.size(),a.room()]
	previous.disabled = page==0
	following.disabled = page>=pages-1
	var id := -1
	if chosen>=0:
		id = a.gear[chosen]
	elif slot>=0:
		id = a.equipped[slot]
	wear_button.visible = id>=0
	sell_button.visible = chosen>=0
	detail.add_theme_color_override("font_color",Gear.color(id) if id>=0 else world.MUTED)
	if id<0:
		detail.text = "Hueco vacío: %s" % Gear.SLOTS[slot] if slot>=0 else "Toca una pieza o un hueco"
		perks.text = ""
		change.text = "Sin piezas guardadas para este hueco." if slot>=0 and shown.is_empty() else ""
		return
	detail.text = "%s · %s" % [Gear.title(id),Gear.RARITY[Gear.rarity(id)]]
	perks.text = Gear.describe(id)
	if chosen<0:
		change.text = "Equipado"
		wear_button.text = "Quitar"
		wear_button.disabled = a.full()
		return
	wear_button.text = "Equipar"
	wear_button.disabled = false
	sell_button.text = "Vender  +%d" % Gear.sale(id)
	# Solo el tendero compra equipo.
	sell_button.disabled = Town.near(world.game.pos)!=Town.SHOPKEEPER
	var current: int = a.equipped[a.slot_for(id,slot)]
	var parts := PackedStringArray()
	for stat in Gear.STATS.size():
		var diff: int = Gear.bonus(id,stat)-Gear.bonus(current,stat)
		if diff!=0:
			parts.append("%+d %s" % [diff,Gear.STATS[stat]])
	change.text = "Cambio: "+("  ".join(parts) if not parts.is_empty() else "ninguno")

func put_on() -> void:
	var a = world.game.rpg
	if chosen>=0:
		a.equip(chosen,slot)
	elif slot>=0:
		a.unequip(slot)
	chosen = -1
	changed()

func sell_piece() -> void:
	if world.game.rpg.sell_gear(world.game,chosen):
		chosen = -1
		changed()

func changed() -> void:
	world.urgent = true
	world.combat.dress()
	world.refresh()

func draw_shop(a, town: int) -> void:
	summary.text = "Las épicas y legendarias solo las sueltan los enemigos.\n"+("Botín: "+a.carried() if a.price()>0 else "Cada ciudad vende piezas distintas.")
	var stock := Gear.stock(town)
	var pages := ceili(stock.size()/float(ROWS))
	page = clampi(page,0,pages-1)
	for i in ROWS:
		var id: int = stock[page*ROWS+i]
		place_row(i,138+i*52,true)
		rows[i].icon.texture = Gear.icon(id)
		rows[i].name.text = Gear.title(id)
		rows[i].name.add_theme_color_override("font_color",Gear.color(id))
		rows[i].info.text = Gear.describe(id)
		rows[i].main.text = "%d oro" % Gear.cost(id)
		rows[i].main.disabled = not a.can_buy_gear(world.game,id)
	footer.text = "Página %d/%d" % [page+1,pages]
	previous.disabled = page==0
	following.disabled = page>=pages-1
	sell_loot.text = "Vender botín de caza   ·   %d oro" % a.price()
	sell_loot.disabled = a.price()==0

func draw_tavern(a) -> void:
	summary.text = "Mejoras permanentes.\nCarga %d   ·   Huecos de equipo %d" % [world.game.capacity(),a.room()]
	for i in 5:
		place_row(i,140+i*52)
		var cost: int = a.tavern_cost(i)
		rows[i].name.text = "%s   %d/%d" % [a.TAVERN[i],a.tavern[i],a.TAVERN_COST[i].size()]
		rows[i].info.text = a.TAVERN_HELP[i]
		rows[i].main.text = "Completo" if cost<0 else "%d oro" % cost
		rows[i].main.disabled = not a.can_improve_tavern(world.game,i)

func act(row: int) -> void:
	var game = world.game
	var a = game.rpg
	match tab:
		STATS:
			a.improve(row)
		SHOP:
			a.buy_gear(game,Gear.stock(game.town())[page*ROWS+row])
		TAVERN:
			a.improve_tavern(game,row)
	changed()

func sell_drops() -> void:
	world.game.rpg.sell(world.game)
	world.urgent = true
	world.refresh()
