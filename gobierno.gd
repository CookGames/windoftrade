extends Panel
# Panel de la ciudad propia: fundación, edificios, vecinos y almacén.

const City = preload("res://ciudad.gd")
const Trade = preload("res://comercio.gd")
enum { FOUND, BUILD, MANAGE, SHOP }
var world
var tab := BUILD
var plot := -1
var title: Label
var tabs := []
var cards := []
var crews := []
var goods := []
# Mercado de la ciudad: un hueco por producto.
var wares := []
var summary: Label
var stock: Label
var details: Label
var field: LineEdit
var other: Button
var main: Button
var keep: Button
var sell: Button
var back: Button
var tries := 0

func setup(scene) -> void:
	world = scene
	add_theme_stylebox_override("panel",world.box(world.INK,8))
	title = world.label(self,Rect2(0,6,400,34),"",20,world.GOLD)
	for i in 3:
		tabs.append(world.button(self,Rect2(0,0,92,40),["Edificios","Gestión","Mercado"][i],open.bind(i+1)))
		tabs[i].add_theme_font_size_override("font_size",15)
	for i in City.BUILDINGS.size():
		var card := {
			"frame":world.panel(self,Rect2(0,0,0,0),Color("20353a"),6),
			"name":left(16,world.PAPER),"info":left(12,world.MUTED),"cost":left(12,world.GOLD),
			"act":world.button(self,Rect2(0,0,92,42),"",construct.bind(i))}
		card.act.add_theme_font_size_override("font_size",14)
		cards.append(card)
	for i in Trade.GOODS.size():
		var ware := {
			"frame":world.panel(self,Rect2(0,0,0,0),Color("20353a"),6),
			"name":left(16,world.PAPER),"info":left(12,world.MUTED),
			"buy":world.button(self,Rect2(0,0,0,0),"",deal.bind(i,true)),
			"sell":world.button(self,Rect2(0,0,0,0),"",deal.bind(i,false))}
		for b in [ware.buy,ware.sell]:
			b.add_theme_font_size_override("font_size",13)
		wares.append(ware)
	summary = world.label(self,Rect2(0,0,0,26),"",15)
	stock = world.label(self,Rect2(0,0,0,26),"",15)
	for i in 3:
		crews.append({"name":left(16,world.PAPER),"info":left(13,world.MUTED),
			"less":world.button(self,Rect2(0,0,54,44),"−",staff.bind(i,-1)),
			"more":world.button(self,Rect2(0,0,54,44),"+",staff.bind(i,1))})
	for i in Trade.GOODS.size():
		var b: Button = world.button(self,Rect2(0,0,0,0),"",take.bind(i))
		b.add_theme_font_size_override("font_size",14)
		goods.append(b)
	keep = world.button(self,Rect2(0,0,0,46),"Guardar mochila",deposit)
	sell = world.button(self,Rect2(0,0,0,46),"",trade)
	for b in [keep,sell]:
		b.add_theme_font_size_override("font_size",15)
	details = world.label(self,Rect2(0,0,0,110),"",16)
	field = LineEdit.new()
	add_child(field)
	field.max_length = City.LONGEST
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.add_theme_font_size_override("font_size",20)
	field.gui_input.connect(typing)
	field.text_submitted.connect(func(_text): field.release_focus())
	other = world.button(self,Rect2(0,0,0,46),"Otro nombre",suggest)
	main = world.button(self,Rect2(0,0,0,50),"",found)
	back = world.button(self,Rect2(0,0,0,0),"Volver al valle",world.close)
	hide()

func left(size_px: int, color: Color) -> Label:
	var node: Label = world.label(self,Rect2(0,0,0,20),"",size_px,color)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	node.clip_text = true
	return node

func city():
	return world.game.city

func open(which: int) -> void:
	tab = which
	world.refresh()

func show_plot(which: int) -> void:
	plot = which
	tab = FOUND
	tries = which
	field.text = City.NAMES[which]
	show()

func suggest() -> void:
	tries += 1
	field.text = City.NAMES[tries%City.NAMES.size()]

# En el móvil, la página pide el nombre: Godot no abre allí el teclado.
func typing(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and world.touch_screen and OS.has_feature("web"):
		field.accept_event()
		field.release_focus()
		var answer = JavaScriptBridge.eval("window.prompt('Nombre de la ciudad',%s)" % JSON.stringify(field.text),true)
		if answer is String and not City.clean(answer).is_empty():
			field.text = City.clean(answer)

func place(node: Control, rect: Rect2) -> void:
	node.position = rect.position
	node.size = rect.size

func arrange() -> void:
	var wide: bool = not world.portrait
	size = Vector2(520,330) if tab==FOUND and wide else Vector2(464,360) if tab==FOUND else Vector2(780,420) if wide else Vector2(464,770)
	position = (world.view_size-size)/2
	var w := size.x
	if tab==FOUND:
		place(title,Rect2(0,10,w,34))
		place(details,Rect2(16,48,w-32,112))
		place(field,Rect2(20,170,w-190,48))
		place(other,Rect2(w-160,170,140,48))
		place(main,Rect2(20,size.y-68,w-210,52))
		place(back,Rect2(w-180,size.y-68,160,52))
		return
	if wide:
		place(title,Rect2(10,6,w-474,38))
		for i in 3:
			place(tabs[i],Rect2(w-460+i*96,6,92,40))
		place(back,Rect2(w-168,6,158,40))
	else:
		place(title,Rect2(0,6,w,34))
		for i in 3:
			place(tabs[i],Rect2(8+i*98,44,94,40))
		place(back,Rect2(w-156,44,148,40))
	for i in cards.size():
		var at := Vector2(10+i%2*384,56+int(i/2)*90) if wide else Vector2(8,92+i*83)
		var span := 376.0 if wide else w-16
		var tall := 84.0 if wide else 78.0
		place(cards[i].frame,Rect2(at,Vector2(span,tall)))
		place(cards[i].name,Rect2(at+Vector2(10,4),Vector2(span-120,24)))
		place(cards[i].info,Rect2(at+Vector2(10,28),Vector2(span-122,20)))
		place(cards[i].cost,Rect2(at+Vector2(10,50),Vector2(span-122,20)))
		place(cards[i].act,Rect2(at+Vector2(span-106,(tall-44)/2),Vector2(98,44)))
		place(wares[i].frame,Rect2(at,Vector2(span,tall)))
		place(wares[i].name,Rect2(at+Vector2(10,14),Vector2(span-220,24)))
		place(wares[i].info,Rect2(at+Vector2(10,42),Vector2(span-220,20)))
		for j in 2:
			place([wares[i].buy,wares[i].sell][j],Rect2(at+Vector2(span-208+j*102,(tall-48)/2),Vector2(98,48)))
	var half := 376.0 if wide else w-16
	place(summary,Rect2(10,56 if wide else 94,half,28))
	for i in 3:
		var y := (94 if wide else 130)+i*72
		place(crews[i].name,Rect2(18,y,half-140,24))
		place(crews[i].info,Rect2(18,y+24,half-140,20))
		place(crews[i].less,Rect2(half-114,y,54,46))
		place(crews[i].more,Rect2(half-54,y,54,46))
	var corner := Vector2(394,56) if wide else Vector2(8,356)
	place(stock,Rect2(corner,Vector2(half,28)))
	for i in goods.size():
		place(goods[i],Rect2(corner+Vector2(i%2*(half/2+2),36+int(i/2)*50),Vector2(half/2-4,44)))
	place(keep,Rect2(corner+Vector2(0,244),Vector2(half/2-4,50)))
	place(sell,Rect2(corner+Vector2(half/2+2,244),Vector2(half/2-4,50)))
	place(details,Rect2(10,312,half,90) if wide else Rect2(8,664,half,90))

func update() -> void:
	arrange()
	for node in get_children():
		node.hide()
	title.show()
	back.show()
	if tab==FOUND:
		draw_plot()
		return
	var c = city()
	c.advance(Time.get_unix_time_from_system())
	title.text = "%s   ·   %d oro" % [c.title,world.game.gold]
	for i in 3:
		tabs[i].show()
		for state in ["normal","hover"]:
			tabs[i].add_theme_stylebox_override(state,world.box(Color("c07a2c") if i+1==tab else Color("30655b")))
	if tab==BUILD:
		draw_buildings(c)
	elif tab==MANAGE:
		draw_work(c)
	else:
		draw_shop(c)

func draw_plot() -> void:
	var row: Array = City.PLOTS[plot]
	var level: int = world.game.rpg.level
	title.text = row[0]
	details.text = "Funda aquí tu propia ciudad.\nProducción extra: +%d %%   ·   Monstruos cercanos: nivel %d\nNecesitas nivel %d (tienes %d) y %d de oro (tienes %d).\nSolo puedes fundar una ciudad." % [row[4],world.combat.tier(row[1]),row[2],level,row[3],world.game.gold]
	main.text = "Fundar   ·   %d oro" % row[3]
	main.disabled = not city().can_found(world.game,plot)
	for node in [details,field,other,main]:
		node.show()

func effect(c, i: int) -> String:
	var n: int = c.levels[i]
	match i:
		City.HALL: return "Almacén de %d. Limita los demás" % (60*n)
		City.HOUSES: return "Hasta %d habitantes y +3 trabajadores" % c.ROOMS[n]
		City.FARM,City.SAWMILL,City.MINE: return "%d puestos. Produce %s" % [n*2,Trade.GOODS[City.PRODUCTS[City.WORKSHOPS.find(i)]].to_lower()]
		City.MARKET: return "Vende de todo y te paga el %d %%" % (50+8*n) if n>0 else "Compra y vende sin viajar"
		City.TAVERN: return "+%d %% de producción" % (8*n) if n>0 else "+8 % de producción por nivel"
		_: return "Zona segura de %d m. +3 por nivel" % c.refuge()

func draw_buildings(c) -> void:
	for i in cards.size():
		var card: Dictionary = cards[i]
		for part in card.values():
			part.show()
		card.name.text = "%s   %d/%d" % [City.BUILDINGS[i],c.levels[i],City.TOP]
		card.info.text = effect(c,i)
		var problem: String = c.obstacle(world.game,i)
		card.act.disabled = not problem.is_empty()
		if c.levels[i]>=City.TOP:
			card.cost.text = "Nivel máximo"
			card.cost.add_theme_color_override("font_color",world.GOLD)
			card.act.text = "Completo"
			continue
		var parts := PackedStringArray(["%d oro" % c.gold_cost(i)])
		var list: Dictionary = c.goods_cost(i)
		for item in list:
			parts.append("%d %s" % [list[item],Trade.GOODS[item]])
		card.cost.text = problem if problem.begins_with("Mejora") else " · ".join(parts)
		card.cost.add_theme_color_override("font_color",world.GOLD if problem.is_empty() else world.DANGER)
		card.act.text = "Construir" if c.levels[i]==0 else "Mejorar"

func draw_work(c) -> void:
	summary.text = "%d/%d habitantes  ·  %d trabajadores, %d libres" % [int(c.folk),c.ROOMS[c.levels[City.HOUSES]],c.people(),c.idle()]
	summary.show()
	for i in 3:
		for part in crews[i].values():
			part.show()
		var built: bool = c.places(i)>0
		crews[i].name.text = "%s   %d/%d" % [City.BUILDINGS[City.WORKSHOPS[i]],c.workers[i],c.places(i)]
		crews[i].info.text = "%.1f de %s por hora" % [c.output(i),Trade.GOODS[City.PRODUCTS[i]].to_lower()] if built else "Sin construir"
		crews[i].less.disabled = c.workers[i]==0
		crews[i].more.disabled = c.idle()==0 or c.workers[i]>=c.places(i)
	stock.text = "Almacén %d/%d   ·   Mochila %d/%d" % [int(c.stored()+0.0001),c.room(),world.game.cargo(),world.game.capacity()]
	stock.show()
	var space: bool = world.game.cargo()<world.game.capacity()
	for i in goods.size():
		goods[i].show()
		goods[i].text = "%s   %d" % [Trade.GOODS[i],c.units(i)]
		goods[i].disabled = c.units(i)==0 or not space
	keep.disabled = world.game.cargo()==0 or c.stored()+1>c.room()+0.0001
	keep.show()
	sell.text = "Vender todo  +%d" % c.price(world.game) if c.levels[City.MARKET]>0 else "Sin mercado"
	sell.disabled = c.price(world.game)==0
	sell.show()
	details.text = "Toca una mercancía para pasarla a la mochila.\nLa ciudad trabaja también con el juego cerrado,\nhasta 8 horas o hasta llenar el almacén.\nProducir, vender y construir atrae habitantes: cada %d, otro trabajador." % c.HANDS
	details.add_theme_font_size_override("font_size",13)
	details.show()

func draw_shop(c) -> void:
	var open_shop: bool = c.levels[City.MARKET]>0
	for i in wares.size():
		for part in wares[i].values():
			part.show()
		wares[i].name.text = Trade.GOODS[i]
		wares[i].info.text = "Mochila %d · Almacén %d" % [world.game.bag[i],c.units(i)]
		wares[i].buy.text = "Comprar\n%d oro" % c.cost(world.game,i) if open_shop else "Construye\nel mercado"
		wares[i].sell.text = "Vender\n%d oro" % c.value(world.game,i) if open_shop else "—"
		wares[i].buy.disabled = not c.can_trade(world.game,i,true)
		wares[i].sell.disabled = not c.can_trade(world.game,i,false)

func deal(i: int, buy: bool) -> void:
	city().advance(Time.get_unix_time_from_system())
	if city().trade(world.game,i,buy):
		changed()

func changed(rebuild := false) -> void:
	world.urgent = true
	if rebuild:
		world.quarter.rebuild()
	world.refresh()

func found() -> void:
	if not city().found(world.game,plot,field.text,Time.get_unix_time_from_system()):
		return
	tab = BUILD
	world.settle()
	changed()
	world.notify_player("Has fundado "+city().title)

func construct(i: int) -> void:
	city().advance(Time.get_unix_time_from_system())
	if city().construct(world.game,i):
		changed(true)

func staff(i: int, change: int) -> void:
	city().advance(Time.get_unix_time_from_system())
	if city().assign(i,change):
		changed()

func deposit() -> void:
	if city().deposit(world.game)>0:
		changed()

func take(i: int) -> void:
	if city().withdraw(world.game,i)>0:
		changed()

func trade() -> void:
	if city().sell(world.game)>0:
		changed()
