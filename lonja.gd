extends "res://ventana.gd"
# Mercado de un pueblo: los ocho productos a la vez y cantidad por toque.

const Trade = preload("res://comercio.gd")
var note: Label
var passage: Button
var lots := []

func setup(scene) -> void:
	build(scene,false)
	for i in Trade.GOODS.size():
		world.rows.append(ware(world.exchange.bind(i,true),world.exchange.bind(i,false),i))
	lots = lot_buttons()
	note = world.label(self,Rect2(),"",14,Look.SOFT)
	note.clip_text = true
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	passage = world.button(self,Rect2(),"",world.sail)
	passage.add_theme_font_size_override("font_size",14)
	hide()

# Ficha de un producto con sus dos botones. También la usa el mercado de la ciudad propia.
func ware(buy: Callable, sell: Callable, item: int) -> Dictionary:
	var made := {"frame":world.sheet(self),"icon":Look.picture(self,item),"name":world.label(self,Rect2(),Trade.GOODS[item],17),
		"qty":world.label(self,Rect2(),"",13,Look.SOFT),"trend":world.label(self,Rect2(),"",13),
		"buy":world.button(self,Rect2(),"",buy),"sell":world.button(self,Rect2(),"",sell)}
	made.name.add_theme_font_override("font",Look.HEADLINE)
	for key in ["name","qty","trend"]:
		made[key].horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	for key in ["buy","sell"]:
		made[key].add_theme_font_size_override("font_size",14)
	return made

func put_ware(made: Dictionary, at: Vector2, span: Vector2) -> void:
	place(made.frame,Rect2(at,span))
	place(made.icon,Rect2(at+Vector2(6,(span.y-50)/2),Vector2(50,50)))
	place(made.name,Rect2(at+Vector2(62,span.y/2-29),Vector2(span.x-262,24)))
	place(made.qty,Rect2(at+Vector2(62,span.y/2-7),Vector2(span.x-262,18)))
	place(made.trend,Rect2(at+Vector2(62,span.y/2+9),Vector2(span.x-262,18)))
	for i in 2:
		place([made.buy,made.sell][i],Rect2(at+Vector2(span.x-196+i*97,(span.y-54)/2),Vector2(93,54)))

func lot_buttons() -> Array:
	var list := []
	for amount in world.LOTS:
		list.append(world.button(self,Rect2(),"×%d" % amount if amount<99 else "Máx.",choose_lot.bind(amount)))
	return list

func choose_lot(amount: int) -> void:
	world.lot = amount
	world.refresh()

func put_lots(buttons: Array, at: Vector2) -> void:
	for i in buttons.size():
		place(buttons[i],Rect2(at+Vector2(i*62,0),Vector2(58,50)))
		buttons[i].show()
		Look.mark(buttons[i],world.LOTS[i]==world.lot)

func update() -> void:
	var game = world.game
	var wide: bool = not world.portrait
	var town: int = world.last_town
	size = Vector2(780,420) if wide else Vector2(464,770)
	position = (world.view_size-size)/2
	crown("%s   ·   %d oro   ·   Carga %d/%d" % [Trade.TOWNS[town],game.gold,game.cargo(),game.capacity()])
	for i in world.rows.size():
		var made: Dictionary = world.rows[i]
		put_ware(made,Vector2(8+i%2*386,54+int(i/2.0)*74) if wide else Vector2(8,54+i*74),Vector2(378 if wide else size.x-16,70))
		var change: float = game.trends.factor(town,i,Trade.MAIN)
		var local: bool = Trade.MAIN[town]==i
		made.frame.add_theme_stylebox_override("panel",Look.sheet(Color("fbe7a4"),Color("d99a2b")) if local else Look.sheet())
		made.qty.text = "Llevas %d" % game.bag[i]
		made.trend.text = "Precio alto" if change>1.05 else "Muy bajo" if change<0.7 else "Precio bajo" if change<0.95 else "Se produce aquí" if local else "Precio normal"
		made.trend.add_theme_color_override("font_color",Look.GOOD if change>1.05 else Look.BAD if change<0.95 else Look.SOFT)
		made.buy.text = "Comprar\n%d oro" % game.cost(town,i)
		made.sell.text = "Vender\n%d oro" % game.value(town,i)
		made.buy.disabled = not game.allowed(i,true)
		made.sell.disabled = not game.allowed(i,false)
	var low := 356.0 if wide else 652.0
	put_lots(lots,Vector2(8,low))
	passage.visible = town in [3,4]
	passage.disabled = not game.can_sail()
	passage.text = "Barco a %s\n%d de oro" % [Trade.TOWNS[3 if game.island else 4],Trade.FARE]
	place(passage,Rect2(size.x-178,low,170,50))
	note.text = "Reserva %d de oro para volver." % Trade.FARE if passage.visible else "Lo de fuera viene de lejos y sale caro."
	var rumor: String = world.gossip()
	var event: Dictionary = game.trends.event
	if not event.is_empty() and event.place==town:
		note.text += " %s aquí: vender da fama (%d). Quedan %d min." % ["Feria" if event.kind==game.trends.FAIR else "Escasez de "+Trade.GOODS[event.item].to_lower(),game.jobs.fame[town],game.trends.minutes_left()]
	elif not rumor.is_empty():
		note.text += " %s. Quedan %d min." % [rumor,game.trends.minutes_left()]
	elif game.trends.raining:
		note.text += " Llueve: trigo, sal y pescado se pagan más donde no los producen."
	place(note,Rect2(202,low-2,size.x-210-(186 if passage.visible else 0),56) if wide else Rect2(8,low+54,size.x-16,60))
