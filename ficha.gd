extends Panel
# Panel del personaje: atributos, equipo, tienda de piezas y taberna.

const Gear = preload("res://equipo.gd")
const Trade = preload("res://comercio.gd")
const TABS := ["Atributos","Equipo","Tienda","Taberna"]
enum { STATS, GEAR, SHOP, TAVERN }
const ROWS := 4
var world
var tab := STATS
var slot := 0
var page := 0
var title: Label
var tabs := []
var slots := []
var rows := []
var summary: Label
var worn: Label
var footer: Label
var previous: Button
var following: Button
var sell_loot: Button
var logout: Button
var back: Button
var news: Button
var content: Control
# Posiciones del inventario que muestra cada fila de la pestaña Equipo.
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
	for i in Gear.SLOTS.size():
		var b: Button = world.button(content,Rect2(10+i*89.5,88,86,42),Gear.SLOTS[i],pick.bind(i))
		b.add_theme_font_size_override("font_size",14)
		slots.append(b)
	worn = world.label(content,Rect2(8,133,448,44),"",15)
	for i in 5:
		var name_label: Label = world.label(content,Rect2(14,0,260,24),"",16)
		var info: Label = world.label(content,Rect2(14,0,260,22),"",13,world.MUTED)
		for l in [name_label,info]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			l.clip_text = true
		var main: Button = world.button(content,Rect2(0,0,0,0),"",act.bind(i,0))
		var second: Button = world.button(content,Rect2(0,0,0,0),"",act.bind(i,1))
		for b in [main,second]:
			b.add_theme_font_size_override("font_size",15)
		rows.append({"name":name_label,"info":info,"main":main,"second":second})
	previous = world.button(content,Rect2(10,402,72,44),"<",turn.bind(-1))
	following = world.button(content,Rect2(382,402,72,44),">",turn.bind(1))
	footer = world.label(content,Rect2(86,402,292,44),"",15)
	sell_loot = world.button(content,Rect2(10,402,444,44),"",sell_drops)
	back = world.button(self,Rect2(10,462,218,50),"Volver al valle",world.close)
	logout = world.button(self,Rect2(236,462,218,50),"Guardado local",world.leave_account)
	logout.add_theme_font_size_override("font_size",14)
	news = world.button(self,Rect2(0,0,0,0),"Novedades",world.open_news)
	news.add_theme_font_size_override("font_size",14)
	news.visible = OS.has_feature("web")
	hide()

# En horizontal las pestañas pasan a la izquierda y el panel cabe en pantallas bajas.
func arrange(wide: bool) -> void:
	var side := 158.0
	size = Vector2(464+side,412) if wide else Vector2(464,522)
	content.position = Vector2(side,-44) if wide else Vector2.ZERO
	title.position = Vector2(side if wide else 0.0,4)
	for i in tabs.size():
		tabs[i].position = Vector2(10,10+i*54) if wide else Vector2(10+i*112,40)
		tabs[i].size = Vector2(side-10,48) if wide else Vector2(108,42)
	news.position = Vector2(10,236) if wide else Vector2(356,4)
	news.size = Vector2(side-10,50) if wide else Vector2(98,32)
	back.position = Vector2(10,352) if wide else Vector2(10,462)
	back.size = Vector2(side-10,50) if wide else Vector2(218,50)
	logout.position = Vector2(10,294) if wide else Vector2(236,462)
	logout.size = Vector2(side-10,50) if wide else Vector2(218,50)
	logout.add_theme_font_size_override("font_size",13 if wide else 14)

func open(which: int) -> void:
	tab = which
	page = 0
	world.refresh()

func pick(which: int) -> void:
	slot = which
	page = 0
	update()

func turn(step: int) -> void:
	page += step
	update()

func place_row(i: int, y: float, double: bool) -> void:
	var row: Dictionary = rows[i]
	var width := 274.0 if double else 300.0
	row.name.position.y = y
	row.info.position.y = y+23
	row.name.size.x = width
	row.info.size.x = width
	row.main.position = Vector2(292 if double else 324,y+1)
	row.main.size = Vector2(80 if double else 130,44)
	row.second.position = Vector2(376,y+1)
	row.second.size = Vector2(78,44)
	row.name.add_theme_color_override("font_color",world.PAPER)
	row.second.visible = double
	for part in ["name","info","main"]:
		row[part].show()

func update() -> void:
	var a = world.game.rpg
	var town: int = world.game.town()
	if town<0 and tab in [SHOP,TAVERN]:
		tab = STATS
	title.text = ["Personaje","Equipo","Tienda","Taberna"][tab]
	if tab in [SHOP,TAVERN]:
		title.text += " de %s   ·   %d oro" % [Trade.TOWNS[town],world.game.gold]
	for i in tabs.size():
		tabs[i].disabled = town<0 and i in [SHOP,TAVERN]
		for state in ["normal","hover"]:
			tabs[i].add_theme_stylebox_override(state,world.box(Color("c07a2c") if i==tab else Color("30655b")))
	summary.visible = tab!=GEAR
	worn.visible = tab==GEAR
	previous.visible = tab==GEAR
	following.visible = tab==GEAR
	footer.visible = tab in [GEAR,STATS]
	sell_loot.visible = tab==SHOP
	for button in slots:
		button.visible = tab==GEAR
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
		place_row(i,140+i*52,false)
		rows[i].name.text = "%s   %d" % [a.STATS[i],a.stats[i]]
		rows[i].info.text = a.STAT_HELP[i]
		rows[i].main.text = "Mejorar"
		rows[i].main.disabled = a.points()<=0
	footer.text = "Puntos disponibles: %d" % a.points() if a.points()>0 else "Cada nivel da %d puntos" % a.POINTS_PER_LEVEL

func draw_gear(a, town: int) -> void:
	shown.clear()
	for i in a.gear.size():
		if Gear.slot_of(a.gear[i])==slot:
			shown.append(i)
	shown.sort_custom(func(x,y): return a.gear[x]>a.gear[y])
	var pages := maxi(1,ceili(shown.size()/float(ROWS)))
	page = clampi(page,0,pages-1)
	shown = shown.slice(page*ROWS,(page+1)*ROWS)
	for i in slots.size():
		var id: int = a.equipped[i]
		var style: StyleBoxFlat = world.box(Color("30655b") if i==slot else Color("22383b"))
		style.set_border_width_all(2)
		style.border_color = Gear.color(id) if id>=0 else Color("41595a")
		slots[i].add_theme_stylebox_override("normal",style)
	var current: int = a.equipped[slot]
	worn.text = "Puesto: %s (%s)\n%s" % [Gear.title(current),Gear.RARITY[Gear.rarity(current)],Gear.describe(current)] if current>=0 else "Ranura vacía"
	worn.add_theme_color_override("font_color",Gear.color(current) if current>=0 else world.MUTED)
	for i in shown.size():
		var id: int = a.gear[shown[i]]
		show_item(i,184+i*53,id,true)
		rows[i].main.text = "Equipar"
		rows[i].main.disabled = false
		rows[i].second.text = "+%d oro" % Gear.sale(id)
		rows[i].second.disabled = town<0
	if shown.is_empty():
		rows[0].name.show()
		rows[0].name.size.x = 440
		rows[0].name.position.y = 270
		rows[0].name.add_theme_color_override("font_color",world.MUTED)
		rows[0].name.text = "Sin piezas guardadas para esta ranura."
	footer.text = "Página %d/%d   ·   Huecos %d/%d" % [page+1,pages,a.gear.size(),a.room()]
	previous.disabled = page==0
	following.disabled = page>=pages-1

func show_item(i: int, y: float, id: int, double: bool) -> void:
	place_row(i,y,double)
	rows[i].name.text = "%s · %s" % [Gear.title(id),Gear.RARITY[Gear.rarity(id)]]
	rows[i].name.add_theme_color_override("font_color",Gear.color(id))
	rows[i].info.text = Gear.describe(id)

func draw_shop(a, town: int) -> void:
	summary.text = "Las épicas y legendarias solo las sueltan los enemigos.\n"+("Botín: "+a.carried() if a.price()>0 else "Cada pueblo vende piezas distintas.")
	var stock := Gear.stock(town)
	for i in stock.size():
		show_item(i,138+i*52,stock[i],false)
		rows[i].main.text = "%d oro" % Gear.cost(stock[i])
		rows[i].main.disabled = not a.can_buy_gear(world.game,stock[i])
	sell_loot.text = "Vender botín de caza   ·   %d oro" % a.price()
	sell_loot.disabled = a.price()==0

func draw_tavern(a) -> void:
	summary.text = "Mejoras permanentes.\nCarga %d   ·   Huecos de equipo %d" % [world.game.capacity(),a.room()]
	for i in 5:
		place_row(i,140+i*52,false)
		var cost: int = a.tavern_cost(i)
		rows[i].name.text = "%s   %d/%d" % [a.TAVERN[i],a.tavern[i],a.TAVERN_COST[i].size()]
		rows[i].info.text = a.TAVERN_HELP[i]
		rows[i].main.text = "Completo" if cost<0 else "%d oro" % cost
		rows[i].main.disabled = not a.can_improve_tavern(world.game,i)

func act(row: int, which: int) -> void:
	var game = world.game
	var a = game.rpg
	match tab:
		STATS:
			a.improve(row)
		GEAR:
			if row>=shown.size():
				return
			if which==0:
				a.equip(shown[row])
			else:
				a.sell_gear(game,shown[row])
		SHOP:
			a.buy_gear(game,Gear.stock(game.town())[row])
		TAVERN:
			a.improve_tavern(game,row)
	world.urgent = true
	world.combat.dress()
	world.refresh()

func sell_drops() -> void:
	world.game.rpg.sell(world.game)
	world.urgent = true
	world.refresh()
