extends "res://lonja.gd"
# Panel de la ciudad propia: fundación, edificios, vecinos y almacén.

const City = preload("res://ciudad.gd")
enum { FOUND, BUILD, MANAGE, SHOP }
var tab := BUILD
var plot := -1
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
var tries := 0

func setup(scene) -> void:
	build(scene,false)
	for i in 3:
		tabs.append(world.button(self,Rect2(0,0,92,40),["Edificios","Gestión","Mercado"][i],open.bind(i+1)))
		tabs[i].add_theme_font_size_override("font_size",15)
	for i in City.BUILDINGS.size():
		var card := {
			"frame":world.sheet(self),
			"icon":Look.picture(self,Look.HALL+i),"name":left(16,Look.TEXT),"info":left(12,Look.SOFT),"cost":left(12,Look.PRICE),
			"act":world.button(self,Rect2(0,0,92,42),"",construct.bind(i))}
		card.act.add_theme_font_size_override("font_size",14)
		cards.append(card)
	for i in Trade.GOODS.size():
		wares.append(ware(deal.bind(i,true),deal.bind(i,false),i))
	lots = lot_buttons()
	summary = world.label(self,Rect2(0,0,0,26),"",15)
	stock = world.label(self,Rect2(0,0,0,26),"",15)
	for i in 3:
		crews.append({"name":left(16,Look.TEXT),"info":left(13,Look.SOFT),
			"less":world.button(self,Rect2(0,0,54,44),"−",staff.bind(i,-1)),
			"more":world.button(self,Rect2(0,0,54,44),"+",staff.bind(i,1))})
	for i in Trade.GOODS.size():
		var b: Button = world.button(self,Rect2(0,0,0,0),"",take.bind(i))
		b.add_theme_font_size_override("font_size",14)
		b.icon = Look.icon(i)
		b.expand_icon = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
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
	hide()

func section() -> int:
	return -1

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

func arrange() -> void:
	var wide: bool = not world.portrait
	size = Vector2(520,330) if tab==FOUND and wide else Vector2(464,360) if tab==FOUND else Vector2(780,420) if wide else Vector2(464,770)
	position = (world.view_size-size)/2
	var w := size.x
	if tab==FOUND:
		place(details,Rect2(16,52,w-32,112))
		place(field,Rect2(20,170,w-190,48))
		place(other,Rect2(w-160,170,140,48))
		place(main,Rect2(20,size.y-68,w-40,52))
		return
	for i in cards.size():
		var at := Vector2(10+i%2*384,56+int(i/2)*90) if wide else Vector2(8,92+i*83)
		var span := 376.0 if wide else w-16
		var tall := 84.0 if wide else 78.0
		place(cards[i].frame,Rect2(at,Vector2(span,tall)))
		place(cards[i].icon,Rect2(at+Vector2(6,(tall-58)/2),Vector2(58,58)))
		place(cards[i].name,Rect2(at+Vector2(70,4),Vector2(span-176,24)))
		place(cards[i].info,Rect2(at+Vector2(70,28),Vector2(span-176,20)))
		place(cards[i].cost,Rect2(at+Vector2(70,tall-28),Vector2(span-78,20)))
		place(cards[i].act,Rect2(at+Vector2(span-104,6),Vector2(96,44)))
		put_ware(wares[i],Vector2(8+i%2*386,54+int(i/2)*74) if wide else Vector2(8,92+i*74),Vector2(378 if wide else w-16,70))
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
	if tab==FOUND:
		draw_plot()
		return
	var c = city()
	c.advance(Time.get_unix_time_from_system())
	crown("%s   ·   %d oro" % [c.title,world.game.gold],tab-1)
	if tab==BUILD:
		draw_buildings(c)
	elif tab==MANAGE:
		draw_work(c)
	else:
		draw_shop(c)

func draw_plot() -> void:
	var row: Array = City.PLOTS[plot]
	var level: int = world.game.rpg.level
	crown(row[0])
	for b in tabs:
		b.hide()
	details.text = "Funda aquí tu propia ciudad.\nProducción extra: +%d %%   ·   Monstruos cercanos: nivel %d\nNecesitas nivel %d (tienes %d) y %d de oro (tienes %d).\nSolo puedes fundar una ciudad." % [row[4],world.combat.tier(row[1]),row[2],level,row[3],world.game.gold]
	main.text = "Fundar   ·   %d oro" % row[3]
	main.disabled = not city().can_found(world.game,plot)
	for node in [details,field,other,main]:
		node.show()

func effect(c, i: int) -> String:
	var n: int = c.levels[i]
	match i:
		City.HALL: return "Almacén de %d. Limita los demás" % (60*n)
		City.HOUSES: return "Hasta %d habitantes" % c.ROOMS[n]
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
			card.cost.add_theme_color_override("font_color",Look.PRICE)
			card.act.text = "Completo"
			continue
		var parts := PackedStringArray(["%d oro" % c.gold_cost(i)])
		var list: Dictionary = c.goods_cost(i)
		for item in list:
			parts.append("%d %s" % [list[item],Trade.GOODS[item]])
		card.cost.text = problem if problem.begins_with("Mejora") else " · ".join(parts)
		card.cost.add_theme_color_override("font_color",Look.PRICE if problem.is_empty() else Look.BAD)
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
	put_lots(lots,Vector2(8,356 if not world.portrait else 694))
	summary.show()
	place(summary,Rect2(202,356 if not world.portrait else 694,size.x-210,50))
	summary.text = "Mochila %d/%d   ·   Almacén %d/%d\nCon la mochila llena, lo comprado va al almacén." % [world.game.cargo(),world.game.capacity(),int(c.stored()+0.0001),c.room()]
	var open_shop: bool = c.levels[City.MARKET]>0
	for i in wares.size():
		for part in wares[i].values():
			part.show()
		wares[i].qty.text = "Mochila %d" % world.game.bag[i]
		wares[i].trend.text = "Almacén %d" % c.units(i)
		wares[i].trend.add_theme_color_override("font_color",Look.SOFT)
		wares[i].frame.add_theme_stylebox_override("panel",Look.sheet(Color("fbe7a4"),Color("d99a2b")) if c.made_here(i) else Look.sheet())
		wares[i].buy.text = "Comprar\n%d oro" % c.cost(world.game,i) if open_shop else "Construye\nel mercado"
		wares[i].sell.text = "Vender\n%d oro" % c.value(world.game,i) if open_shop else "—"
		wares[i].buy.disabled = not c.can_trade(world.game,i,true)
		wares[i].sell.disabled = not c.can_trade(world.game,i,false)

func deal(i: int, buy: bool) -> void:
	city().advance(Time.get_unix_time_from_system())
	var done := 0
	while done<world.lot and city().trade(world.game,i,buy):
		done += 1
	if done>0:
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
