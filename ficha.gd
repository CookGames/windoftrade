extends "res://ventana.gd"
# Personaje: atributos, equipo, tienda de piezas, taberna y ajustes.

const Gear = preload("res://equipo.gd")
const Trade = preload("res://comercio.gd")
enum { STATS, GEAR, SHOP, TAVERN, OPTIONS }
const ROWS := 8
const Town = preload("res://ciudadanos.gd")
# Casillas del inventario y de los huecos del personaje.
const CELL := 54.0
const COLUMNS := 7
const LINES := 3
# Columna y fila de cada hueco alrededor de la miniatura.
const PLACES := [Vector2(1,0),Vector2(0,0),Vector2(0,1),Vector2(0,3),Vector2(1,1),Vector2(1,2),Vector2(0,2),Vector2(1,3),Vector2(1,4)]
# Piezas que ilustran los atributos e iconos de las mejoras de la taberna.
const STAT_ART := [5,-1,45,-1,225]
const TAVERN_ART := [Look.BAG,Look.CHEST,Look.STEW,Look.BOOK,Look.BOOTS]
var tab := STATS
# Hueco elegido, que filtra el inventario, o -1. Pieza elegida del inventario, o -1.
var slot := -1
var chosen := -1
var page := 0
var wide := true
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
var news: Button
var looks: Button
var sound: Button
# Posiciones del inventario que muestran las casillas.
var shown := []

func setup(scene) -> void:
	build(scene,true)
	summary = world.label(self,Rect2(),"",15)
	figure = preload("res://muestra.gd").new()
	add_child(figure)
	for i in Gear.SLOTS.size():
		slots.append(cell(pick.bind(i)))
	for i in COLUMNS*LINES:
		cells.append(cell(choose.bind(i)))
	totals = world.label(self,Rect2(),"",14)
	detail = world.label(self,Rect2(),"",17)
	detail.add_theme_font_override("font",Look.HEADLINE)
	perks = world.label(self,Rect2(),"",14)
	change = world.label(self,Rect2(),"",13,Look.SOFT)
	wear_button = world.button(self,Rect2(),"Equipar",put_on)
	sell_button = world.button(self,Rect2(),"Vender",sell_piece)
	for i in ROWS:
		var row := {"frame":world.sheet(self),"icon":Look.picture(self),"name":world.label(self,Rect2(),"",16),
			"info":world.label(self,Rect2(),"",13,Look.SOFT),"main":world.button(self,Rect2(),"",act.bind(i))}
		row.name.add_theme_font_override("font",Look.HEADLINE)
		for l in [row.name,row.info]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			l.clip_text = true
		row.main.add_theme_font_size_override("font_size",15)
		rows.append(row)
	previous = world.button(self,Rect2(),"«",turn.bind(-1))
	following = world.button(self,Rect2(),"»",turn.bind(1))
	footer = world.label(self,Rect2(),"",15)
	sell_loot = world.button(self,Rect2(),"",sell_drops)
	sound = world.button(self,Rect2(),"",world.audio.choose)
	looks = world.button(self,Rect2(),"",world.ambience.choose)
	news = world.button(self,Rect2(),"Novedades",world.open_news)
	logout = world.button(self,Rect2(),"Guardado local",world.leave_account)
	hide()

func section() -> int:
	return [world.HERO,world.GEAR,world.SHOP,world.TAVERN,world.OPTIONS][tab]

func cell(action: Callable) -> Button:
	var b: Button = world.button(self,Rect2(0,0,CELL,CELL),"",action)
	b.expand_icon = true
	b.add_theme_font_override("font",Look.BODY)
	b.add_theme_font_size_override("font_size",10)
	b.add_theme_constant_override("outline_size",0)
	for state in ["font_color","font_hover_color","font_pressed_color","font_disabled_color"]:
		b.add_theme_color_override(state,Look.SOFT)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b

func arrange(landscape: bool) -> void:
	wide = landscape
	size = Vector2(780,420) if wide else Vector2(464,776)
	position = (world.view_size-size)/2
	var w := size.x
	# Equipo: el personaje con sus huecos y, al lado, el inventario.
	var doll := Vector2(14,56) if wide else Vector2(94,94)
	var bag := Vector2(334,58) if wide else Vector2(17,458)
	var lines := LINES if wide else 2
	for i in slots.size():
		slots[i].position = doll+Vector2(PLACES[i].x*226,PLACES[i].y*(CELL+5))
	place(totals,Rect2(doll+Vector2(0,304),Vector2(282,50)))
	for i in cells.size():
		cells[i].position = bag+Vector2(i%COLUMNS,int(i/float(COLUMNS)))*(CELL+8)
	var y := bag.y+lines*(CELL+8)
	var half := 426.0
	place(previous,Rect2(bag.x,y,64,40))
	place(following,Rect2(bag.x+half-60,y,64,40))
	place(footer,Rect2(bag.x+68,y,half-132,40))
	place(detail,Rect2(bag.x,y+44,half,26))
	place(perks,Rect2(bag.x,y+70,half,20))
	place(change,Rect2(bag.x,y+90,half,20))
	place(wear_button,Rect2(bag.x,y+114,half/2-4,48))
	place(sell_button,Rect2(bag.x+half/2+4,y+114,half/2-4,48))
	place(figure,Rect2(doll+Vector2(CELL+2,0),Vector2(168,292)))
	if tab==STATS:
		place(figure,Rect2(28,54,210,262) if wide else Rect2(127,92,210,230))
		place(summary,Rect2(10,312,246,100) if wide else Rect2(8,322,w-16,76))
		for i in 5:
			place_row(i,Vector2(266,56+i*71) if wide else Vector2(8,404+i*71),Vector2(506 if wide else w-16,65))
	elif tab in [SHOP,TAVERN]:
		place(summary,Rect2(10,50,w-20,40) if wide else Rect2(8,92,w-16,42))
		for i in ROWS:
			place_row(i,Vector2(8+i%2*386,94+int(i/2.0)*68) if wide else Vector2(8,140+i*68),Vector2(378 if wide else w-16,62))
		place(sell_loot,Rect2(w/2-210,368,420,46) if wide else Rect2(8,710,w-16,54))
	for i in 4:
		place([sound,looks,news,logout][i],Rect2(30+i%2*366,90+int(i/2.0)*110,354,86) if wide else Rect2(20,120+i*110,w-40,90))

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

func place_row(i: int, at: Vector2, span: Vector2) -> void:
	var row: Dictionary = rows[i]
	place(row.frame,Rect2(at,span))
	place(row.icon,Rect2(at+Vector2(7,(span.y-48)/2),Vector2(48,48)))
	place(row.name,Rect2(at+Vector2(64,span.y/2-25),Vector2(span.x-180,26)))
	place(row.info,Rect2(at+Vector2(64,span.y/2+1),Vector2(span.x-180,20)))
	place(row.main,Rect2(at+Vector2(span.x-112,(span.y-48)/2),Vector2(104,48)))

func show_row(i: int) -> void:
	for part in rows[i].values():
		part.show()
	rows[i].name.add_theme_color_override("font_color",Look.TEXT)

func update() -> void:
	var a = world.game.rpg
	var town: int = world.game.town()
	# La tienda y la taberna se abren hablando con su encargado.
	var host := Town.near(world.game.pos)
	if (tab==SHOP and host!=Town.SHOPKEEPER) or (tab==TAVERN and host!=Town.INNKEEPER):
		tab = STATS
	arrange(wide)
	for node in get_children():
		node.hide()
	var text: String = ["Personaje","Equipo","Tienda","Taberna","Ajustes"][tab]
	if tab in [SHOP,TAVERN]:
		text += " de %s   ·   %d oro" % [Trade.TOWNS[town],world.game.gold]
	crown(text)
	match tab:
		STATS: draw_stats(a)
		GEAR: draw_gear(a,town)
		SHOP: draw_shop(a,town)
		TAVERN: draw_tavern(a)
		OPTIONS: draw_options()

func draw_options() -> void:
	sound.text = "Sonido\n"+world.audio.NAMES[world.audio.mode]
	looks.text = "Gráficos\n%s" % ("Altos" if world.ambience.high else "Bajos, para que vaya más fluido")
	var account: bool = world.cloud!=null and not str(world.cloud.user()).is_empty()
	logout.disabled = not account
	logout.text = "Cerrar sesión\n"+str(world.cloud.status()) if account else "Partida guardada\nen este dispositivo"
	news.text = "Novedades" if world.new_version.is_empty() else "Actualizar a la\n"+world.new_version
	for b in [sound,looks,logout]:
		b.show()
	news.visible = OS.has_feature("web")

func draw_stats(a) -> void:
	figure.show()
	figure.show_gear(a.equipped)
	summary.show()
	summary.text = "Nivel %d   ·   Experiencia %d/%d\nVida %d/%d   ·   Bajas %d\nAtaque %d   ·   Defensa %d\n%s" % [a.level,a.xp,a.required(),a.hp,a.max_hp(),a.kills,a.power(),a.defense(),"Te quedan %d puntos" % a.points() if a.points()>0 else "Cada nivel da %d puntos" % a.POINTS_PER_LEVEL]
	for i in 5:
		show_row(i)
		rows[i].icon.texture = Gear.icon(STAT_ART[i]) if STAT_ART[i]>=0 else Look.icon(Look.STEW if i==1 else Look.BOOTS)
		rows[i].name.text = "%s   %d" % [a.STATS[i],a.stats[i]]
		rows[i].info.text = a.STAT_HELP[i]
		rows[i].main.text = "Mejorar"
		rows[i].main.disabled = a.points()<=0

func frame(b: Button, id: int, picked: bool, empty := "") -> void:
	b.icon = Gear.icon(id) if id>=0 else null
	b.text = empty if id<0 else ""
	for state in ["normal","hover","pressed","disabled"]:
		var style: StyleBoxFlat = Look.sheet(Color("fff6d8") if picked else Color("e6cb98") if id>=0 else Color("eed9ae"),Gear.color(id).darkened(0.25) if id>=0 else Color("d3b27c"))
		style.set_border_width_all(4 if picked else 3 if id>=0 else 2)
		style.set_content_margin_all(4)
		b.add_theme_stylebox_override(state,style)

func draw_gear(a, town: int) -> void:
	for node in slots+cells+[figure,totals,detail,perks,change,previous,following,footer]:
		node.show()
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
	detail.add_theme_color_override("font_color",Gear.ink(id) if id>=0 else Look.SOFT)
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
	summary.show()
	summary.text = "Las piezas épicas y legendarias solo las sueltan los enemigos.\n"+("Botín: "+a.carried() if a.price()>0 else "Cada ciudad vende piezas distintas.")
	var stock := Gear.stock(town)
	for i in stock.size():
		var id: int = stock[i]
		show_row(i)
		rows[i].icon.texture = Gear.icon(id)
		rows[i].name.text = Gear.title(id)
		rows[i].name.add_theme_color_override("font_color",Gear.ink(id))
		rows[i].info.text = Gear.describe(id)
		rows[i].main.text = "%d oro" % Gear.cost(id)
		rows[i].main.disabled = not a.can_buy_gear(world.game,id)
	sell_loot.show()
	sell_loot.text = "Vender botín de caza   ·   %d oro" % a.price()
	sell_loot.disabled = a.price()==0

func draw_tavern(a) -> void:
	summary.show()
	summary.text = "Mejoras permanentes.\nCarga %d   ·   Huecos de equipo %d" % [world.game.capacity(),a.room()]
	for i in 5:
		show_row(i)
		var cost: int = a.tavern_cost(i)
		rows[i].icon.texture = Look.icon(TAVERN_ART[i])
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
			a.buy_gear(game,Gear.stock(game.town())[row])
		TAVERN:
			a.improve_tavern(game,row)
	changed()

func sell_drops() -> void:
	world.game.rpg.sell(world.game)
	world.urgent = true
	world.refresh()
