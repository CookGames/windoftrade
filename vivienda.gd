extends "res://ventana.gd"
# Panel de la casa del jugador: compra, taller, almacén, mostrador y vendedor.

const Trade = preload("res://comercio.gd")
var town := -1
var offer: Label
var purchase: Button
var cards := []
var stock: Label
var shelf: Label
var coins: Label
var take_one: Button
var take_all: Button
var show_one: Button
var show_all: Button
var remove: Button
var collect: Button
var leave: Button
var details: Label
var sure := false

func setup(scene) -> void:
	build(scene,false)
	offer = world.label(self,Rect2(),"",16)
	purchase = world.button(self,Rect2(),"",buy)
	for action in [improve,hire,employ]:
		var card := {"frame":world.sheet(self),"icon":Look.picture(self,[Look.FORGE,Look.CLERK,Look.PORTER][cards.size()]),"name":left(16,Look.TEXT),
			"info":left(13,Look.SOFT),"cost":left(13,Look.PRICE),"act":world.button(self,Rect2(),"",action)}
		card.act.add_theme_font_size_override("font_size",14)
		cards.append(card)
	stock = world.label(self,Rect2(),"",16)
	shelf = world.label(self,Rect2(),"",16)
	coins = world.label(self,Rect2(),"",16,Look.PRICE)
	take_one = world.button(self,Rect2(),"Coger 1",take.bind(1))
	take_all = world.button(self,Rect2(),"Coger todo",take.bind(999))
	show_one = world.button(self,Rect2(),"Vender 1",display.bind(1))
	show_all = world.button(self,Rect2(),"Vender todo",display.bind(999))
	remove = world.button(self,Rect2(),"Retirar del mostrador",display.bind(-999))
	collect = world.button(self,Rect2(),"",gather)
	leave = world.button(self,Rect2(),"",quit_house)
	for b in [take_one,take_all,show_one,show_all,remove,collect,leave]:
		b.add_theme_font_size_override("font_size",15)
	details = world.label(self,Rect2(),"",13,Look.SOFT)
	hide()

func left(size_px: int, color: Color) -> Label:
	var node: Label = world.label(self,Rect2(),"",size_px,color)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	node.clip_text = true
	return node

func home():
	return world.game.home

func open(which: int) -> void:
	town = which
	sure = false
	show()

func arrange() -> void:
	var wide: bool = not world.portrait
	var mine: bool = home().owned()
	size = (Vector2(780,420) if wide else Vector2(464,720)) if mine else Vector2(520 if wide else 464,300)
	position = (world.view_size-size)/2
	var w := size.x
	if not mine:
		place(offer,Rect2(16,54,w-32,150))
		place(purchase,Rect2(20,size.y-72,w-40,54))
		return
	var half := 376.0 if wide else w-16
	for i in 3:
		var at := Vector2(8,56+i*94)
		place(cards[i].frame,Rect2(at,Vector2(half,88)))
		place(cards[i].icon,Rect2(at+Vector2(7,15),Vector2(58,58)))
		place(cards[i].name,Rect2(at+Vector2(72,4),Vector2(half-80,26)))
		place(cards[i].info,Rect2(at+Vector2(72,28),Vector2(half-80,22)))
		place(cards[i].cost,Rect2(at+Vector2(72,54),Vector2(half-206,26)))
		place(cards[i].act,Rect2(at+Vector2(half-130,45),Vector2(120,40)))
	var corner := Vector2(396,56) if wide else Vector2(8,342)
	var pair := half/2-4
	place(stock,Rect2(corner,Vector2(half,28)))
	for i in 4:
		place([take_one,take_all,show_one,show_all][i],Rect2(corner+Vector2(i%2*(pair+8),32+int(i/2)*54),Vector2(pair,48)))
	place(shelf,Rect2(corner+Vector2(0,146),Vector2(half,28)))
	place(remove,Rect2(corner+Vector2(0,178),Vector2(pair,48)))
	place(collect,Rect2(corner+Vector2(pair+8,178),Vector2(pair,48)))
	place(coins,Rect2(corner+Vector2(0,230),Vector2(half,26)))
	place(leave,Rect2(396,318,half,46) if wide else Rect2(8,606,half,46))
	place(details,Rect2(8,368,w-16,48) if wide else Rect2(8,656,half,62))

func update() -> void:
	arrange()
	for node in get_children():
		node.hide()
	var h = home()
	var game = world.game
	if not h.owned() and town<0:
		return
	if not h.owned():
		var made: String = Trade.GOODS[Trade.MAIN[town]].to_lower()
		crown("Casa en venta   ·   "+Trade.TOWNS[town])
		offer.text = "Monta aquí %s para producir %s\ny vende en tu propio mostrador.\nTodo sigue con el juego cerrado.\n\nTienes %d de oro. Solo puedes tener una casa." % [h.OFFERS[Trade.MAIN[town]],made,game.gold]
		purchase.text = "Comprar   ·   %d oro" % h.PRICE
		purchase.disabled = not h.can_buy(game,town)
		offer.show()
		purchase.show()
		return
	var goods: String = Trade.GOODS[h.item(game)].to_lower()
	crown("Tu casa en %s   ·   %d oro   ·   Carga %d/%d" % [Trade.TOWNS[h.town],game.gold,game.cargo(),game.capacity()])
	for card in cards:
		for part in card.values():
			part.show()
	draw_workshop(h,game,goods)
	var clerk: Dictionary = cards[1]
	clerk.name.text = "Vendedor: %s" % h.CLERKS[h.town] if h.clerk else "Vendedor"
	clerk.info.text = "Atiende el mostrador y te guarda el oro" if h.clerk else "Sin vendedor no se vende en el mostrador"
	clerk.cost.text = "Contratado" if h.clerk else "Antes necesitas el taller" if h.level==0 else "%d oro" % h.WAGE
	clerk.act.text = "Contratar"
	clerk.act.visible = not h.clerk
	clerk.act.disabled = not h.can_hire(game)
	var porter: Dictionary = cards[2]
	porter.name.text = "Mozo de carga: %s" % h.porter_name(h.town) if h.porter else "Mozo de carga"
	porter.info.text = "Lleva lo fabricado al mostrador" if not h.porter or h.hauling else "Parado: todo se queda en el almacén"
	porter.cost.text = ("Trabajando" if h.hauling else "En descanso") if h.porter else "%d oro" % h.PORTER if h.clerk else "Antes necesitas un vendedor"
	porter.act.text = ("Parar" if h.hauling else "Reanudar") if h.porter else "Contratar"
	porter.act.disabled = not h.porter and not h.can_hire_porter(game)
	stock.text = "Almacén: %d/%d de %s" % [h.units(),h.room(),goods]
	shelf.text = "Mostrador: %d/%d   ·   Se paga a %d" % [h.counter,h.room(),game.value(h.town,h.item(game))]
	coins.text = "Oro guardado: %d" % h.till
	var space: bool = h.units()>0 and game.cargo()<game.capacity()
	take_one.disabled = not space
	take_all.disabled = not space
	var shelf_space: bool = h.units()>0 and h.counter<h.room()
	show_one.disabled = not shelf_space
	show_all.disabled = not shelf_space
	remove.disabled = h.counter==0 or h.store+1>h.room()+0.0001
	collect.text = "Recoger %d de oro" % h.till
	collect.disabled = h.till==0
	leave.text = "¿Seguro? Toca otra vez para vender" if sure else "Vender la casa   ·   +%d oro" % h.refund() if h.empty() else "Vacía el almacén para vender la casa"
	leave.disabled = not h.empty()
	details.text = "«Coger» lo pasa a tu mochila; «Vender», al mostrador. Cada venta baja un poco el precio." + (" " if not world.portrait else "\n") + "Todo sigue con el juego\ncerrado, hasta 8 horas; con un mozo, el taller no se para al llenarse el almacén."
	for node in [stock,shelf,coins,take_one,take_all,show_one,show_all,remove,collect,leave,details]:
		node.show()

func draw_workshop(h, game, goods: String) -> void:
	var card: Dictionary = cards[0]
	card.name.text = "%s de %s   %d/%d" % [h.KINDS[h.item(game)],goods,h.level,h.TOP]
	var next: int = mini(h.level,h.TOP-1)
	card.info.text = "%d por hora · Almacén %d" % [h.RATE[next],h.ROOM[next]] if h.level in [0,h.TOP] else "De %d a %d por hora · Almacén de %d a %d" % [h.RATE[next-1],h.RATE[next],h.ROOM[next-1],h.ROOM[next]]
	if h.level>=h.TOP:
		card.cost.text = "Nivel máximo"
		card.act.hide()
		return
	var parts := PackedStringArray(["%d oro" % h.GOLD[h.level]])
	var list: Dictionary = h.supplies(game)
	for id in list:
		parts.append("%d %s" % [list[id],Trade.GOODS[id].to_lower()])
	var problem: String = h.obstacle(game)
	card.cost.text = " · ".join(parts)
	card.cost.add_theme_color_override("font_color",Look.PRICE if problem.is_empty() else Look.BAD)
	card.act.text = "Montar" if h.level==0 else "Mejorar"
	card.act.disabled = not problem.is_empty()

func changed(rebuild := false) -> void:
	sure = false
	world.urgent = true
	if rebuild:
		world.quarter.rebuild()
		world.people.reset()
	else:
		world.quarter.show_wares()
	world.refresh()

func buy() -> void:
	if home().buy(world.game,town,Time.get_unix_time_from_system()):
		changed(true)

func improve() -> void:
	if home().improve(world.game):
		changed(true)

func hire() -> void:
	if home().hire(world.game):
		changed(true)

func employ() -> void:
	var h = home()
	if h.porter:
		h.hauling = not h.hauling
		h.haul()
		changed()
	elif h.hire_porter(world.game):
		changed(true)

func take(amount: int) -> void:
	if home().take(world.game,amount)>0:
		changed()

func display(amount: int) -> void:
	# Si retiras género, el mozo no debe volver a sacarlo.
	if amount<0:
		home().hauling = false
	if home().display(amount)!=0:
		changed()

func gather() -> void:
	if home().collect(world.game)>0:
		changed()

func quit_house() -> void:
	if not sure:
		sure = true
		update()
		return
	if home().leave(world.game)>0:
		changed(true)
