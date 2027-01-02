extends Panel
# Panel de encargos (tablón del pueblo y encargos en curso), de logros y de la caravana.

const Trade = preload("res://comercio.gd")
enum { JOBS, GOALS, CARAVAN }
const PAGE := 8
var world
var tab := JOBS
var page := 0
# Página de los encargos en curso y qué encargo ocupa cada hueco (GUILD, el del gremio).
const GUILD := -1
var mine_page := 0
# Oferta que ocupa cada hueco: primero las que no has aceptado.
var listed := []
var listed_at := Vector2i(-1,-1)
var shown := []
var more: Button
var title: Label
var tabs := []
var back: Button
var heads := []
var offers := []
var mine := []
var goals := []
var foot: Label
var next: Button
# Caravana: ruta elegida en el panel, que no sale hasta confirmarla.
var draft := [0,1]
var ends := []
var lines := []
var cards := []
var sendoff: Button
var purse: Button
var upgrade: Button

func setup(scene) -> void:
	world = scene
	add_theme_stylebox_override("panel",world.box(world.INK,8))
	title = world.label(self,Rect2(),"",19,world.GOLD)
	for i in 3:
		tabs.append(world.button(self,Rect2(),["Encargos","Logros","Caravana"][i],open.bind(i)))
		tabs[i].add_theme_font_size_override("font_size",15)
	back = world.button(self,Rect2(),"Volver al valle",world.close)
	for i in 2:
		heads.append(world.label(self,Rect2(),"",15))
	for i in 3:
		offers.append(card(accept.bind(i)))
	for i in 4:
		mine.append(card(act.bind(i),abandon.bind(i)))
	for i in PAGE:
		goals.append(card(claim.bind(i)))
	more = world.button(self,Rect2(),"",flip_mine)
	foot = world.label(self,Rect2(),"",13,world.MUTED)
	next = world.button(self,Rect2(),"",flip)
	for i in 2:
		cards.append(world.panel(self,Rect2(),Color("20353a"),6))
	for i in 2:
		ends.append({"less":world.button(self,Rect2(),"«",turn.bind(i,-1)),"name":left(17,world.PAPER),"info":left(13,world.MUTED),"more":world.button(self,Rect2(),"»",turn.bind(i,1))})
		for key in ["name","info"]:
			ends[i][key].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in 7:
		lines.append(left(14,world.GOLD if i in [3,4] else world.PAPER))
	sendoff = world.button(self,Rect2(),"",dispatch)
	purse = world.button(self,Rect2(),"",collect)
	upgrade = world.button(self,Rect2(),"",improve)
	hide()

func card(action: Callable, second := Callable()) -> Dictionary:
	var made := {"frame":world.panel(self,Rect2(),Color("20353a"),6),"name":left(15,world.PAPER),"info":left(12,world.MUTED),
		"state":left(12,world.GOLD),"act":world.button(self,Rect2(),"",action)}
	made.act.add_theme_font_size_override("font_size",14)
	if second.is_valid():
		made.drop = world.button(self,Rect2(),"Dejar",second)
		made.drop.add_theme_font_size_override("font_size",13)
	return made

func left(size_px: int, color: Color) -> Label:
	var node: Label = world.label(self,Rect2(),"",size_px,color)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	node.clip_text = true
	return node

func open(which: int) -> void:
	tab = which
	page = 0
	mine_page = 0
	listed_at = Vector2i(-1,-1)
	if which==CARAVAN:
		start_draft()
	show()
	world.refresh()

func flip() -> void:
	page = (page+1)%ceili(world.game.goals.LIST.size()/float(PAGE))
	update()

func flip_mine() -> void:
	mine_page += 1
	update()

func place(node: Control, rect: Rect2) -> void:
	node.position = rect.position
	node.size = rect.size

func put(made: Dictionary, at: Vector2, size_px: Vector2) -> void:
	place(made.frame,Rect2(at,size_px))
	var used := 108.0+(66.0 if made.has("drop") else 0.0)
	place(made.name,Rect2(at+Vector2(10,3),Vector2(size_px.x-used-10,24)))
	place(made.info,Rect2(at+Vector2(10,27),Vector2(size_px.x-used-10,20)))
	place(made.state,Rect2(at+Vector2(10,47),Vector2(size_px.x-used-10,20)))
	place(made.act,Rect2(at+Vector2(size_px.x-102,(size_px.y-46)/2),Vector2(94,46)))
	if made.has("drop"):
		place(made.drop,Rect2(at+Vector2(size_px.x-168,(size_px.y-46)/2),Vector2(60,46)))

func arrange() -> void:
	var wide: bool = not world.portrait
	size = Vector2(780,420) if wide else Vector2(464,770)
	position = (world.view_size-size)/2
	var w := size.x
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
	var half := 378.0 if wide else w-16
	var right := Vector2(394,52) if wide else Vector2(8,350)
	place(heads[0],Rect2(8,52 if wide else 90,half,24))
	place(heads[1],Rect2(right,Vector2(half,24)))
	for i in 3:
		put(offers[i],Vector2(8,(80 if wide else 116)+i*78),Vector2(half,72))
	for i in 4:
		put(mine[i],right+Vector2(0,28+i*78),Vector2(half,72))
	place(more,Rect2(right+Vector2(0,266),Vector2(half,46)))
	for i in PAGE:
		put(goals[i],Vector2(8+i%2*386,54+int(i/2)*78) if wide else Vector2(8,92+i*78),Vector2(half,72))
	# Caravana: ruta a un lado, cuentas al otro.
	var low := Vector2(394,56) if wide else Vector2(8,392)
	var top := Vector2(8,56 if wide else 92)
	place(cards[0],Rect2(top,Vector2(half,290)))
	place(cards[1],Rect2(low,Vector2(half,290)))
	for i in 2:
		var y := top.y+12+i*68
		place(ends[i].less,Rect2(top.x+10,y,56,56))
		place(ends[i].more,Rect2(top.x+half-66,y,56,56))
		place(ends[i].name,Rect2(top.x+70,y+4,half-140,26))
		place(ends[i].info,Rect2(top.x+70,y+30,half-140,22))
	for i in 2:
		place(lines[i],Rect2(top.x+14,top.y+152+i*25,half-28,24))
	place(sendoff,Rect2(top.x+10,top.y+222,half-20,56))
	for i in range(2,7):
		place(lines[i],Rect2(low.x+14,low.y+10+(i-2)*26,half-28,24))
	place(purse,Rect2(low.x+10,low.y+158,half-20,56))
	place(upgrade,Rect2(low.x+10,low.y+222,half-20,56))
	if tab==CARAVAN:
		place(foot,Rect2(8,352,w-16,62) if wide else Rect2(8,688,w-16,78))
	elif tab==JOBS:
		place(foot,Rect2(8,318,half,92) if wide else Rect2(8,688,half,80))
	else:
		place(foot,Rect2(8,370 if wide else 720,w-160,44))
		place(next,Rect2(w-144,370 if wide else 720,136,44))

func board() -> int:
	return world.game.town()

func update() -> void:
	arrange()
	for node in get_children():
		node.hide()
	for node in [title,back,foot]+tabs:
		node.show()
	var waiting: int = world.game.goals.pending()
	tabs[1].text = "Logros (%d)" % waiting if waiting>0 else "Logros"
	for i in 3:
		for state in ["normal","hover"]:
			tabs[i].add_theme_stylebox_override(state,world.box(Color("c07a2c") if i==tab else Color("30655b")))
	if tab==JOBS:
		draw_jobs()
	elif tab==GOALS:
		draw_goals()
	else:
		draw_caravan()

func start_draft() -> void:
	var c = world.game.caravan
	if c.going():
		draft = c.stops.duplicate()
		return
	var here: int = world.checkpoint if world.checkpoint!=c.ISLE else 3
	draft = [here,1 if here!=1 else 0]

# Cambia una parada de la ruta. Se salta la isla y la otra parada.
func turn(which: int, step: int) -> void:
	var c = world.game.caravan
	draft[which] = posmod(draft[which]+step,15)
	while not c.valid(draft[0],draft[1]):
		draft[which] = posmod(draft[which]+step,15)
	update()

func draw_caravan() -> void:
	var game = world.game
	var c = game.caravan
	var now := Time.get_unix_time_from_system()
	title.text = "Caravana   ·   %d oro" % game.gold
	foot.text = "La caravana va y viene sola: en cada ciudad vende lo que trae y compra lo que se produce allí.\nSigue con el juego cerrado, hasta 8 horas. Tú eliges la ruta: los precios de cada ciudad mandan."
	upgrade.show()
	cards[1].show()
	for i in range(2,7):
		lines[i].show()
		lines[i].text = ""
	upgrade.disabled = not c.can_improve(game)
	if not c.owned():
		lines[2].text = "Una mula, un carro y un arriero a tu servicio."
		lines[3].text = "Lleva %d unidades en cada viaje." % c.ROOM[0]
		lines[4].text = "Empieza con %d de oro en la caja." % c.FUND
		lines[5].text = "Se puede mejorar hasta llevar %d unidades." % c.ROOM[-1]
		upgrade.text = "Comprar caravana   ·   %d oro" % c.GOLD[0]
		return
	cards[0].show()
	for i in 2:
		for part in ends[i].values():
			part.show()
		lines[i].show()
		ends[i].name.text = Trade.TOWNS[draft[i]]
		ends[i].info.text = "Produce "+Trade.GOODS[Trade.MAIN[draft[i]]].to_lower()
	# Distancia y gastos de la ruta elegida, sin decir si conviene.
	var plan := preload("res://caravana.gd").new()
	plan.level = c.level
	plan.stops = [draft[0],draft[1]] as Array[int]
	plan.trace()
	lines[0].text = "%d m  ·  %d min por viaje" % [plan.length(),ceili(plan.duration()/60)]
	lines[1].text = "Las dos producen lo mismo." if Trade.MAIN[draft[0]]==Trade.MAIN[draft[1]] else "Gastos: %d de oro por viaje" % plan.toll()
	var same: bool = c.going() and draft[0]==c.stops[0] and draft[1]==c.stops[1]
	sendoff.show()
	sendoff.text = "En ruta" if same else "Cambiar la ruta" if c.going() else "Enviar la caravana"
	sendoff.disabled = same
	purse.show()
	lines[2].text = "Sin ruta" if not c.going() else "%s en %s" % ["Cargando",Trade.TOWNS[c.stops[c.at]]] if c.loading(now) else "De camino a %s" % Trade.TOWNS[c.goal()]
	if c.going():
		lines[2].text += "  ·  llega en %s" % game.jobs.clock(c.left(now))
		lines[3].text = "Lleva %d de %d: %s" % [c.cargo,c.room(),Trade.GOODS[c.item(game)].to_lower()]
	lines[4].text = "Caja: %d de oro" % c.till
	if c.trips>0:
		lines[5].text = "Último viaje: %+d de oro" % c.last
		lines[6].text = "En total: %+d de oro en %d viajes" % [c.earned,c.trips]
	var spare: int = c.spare(game)
	purse.text = "Recoger   +%d oro" % spare if spare>0 else "Poner %d de oro en la caja" % -spare if spare<0 else "Nada que recoger"
	purse.disabled = spare==0 or (spare<0 and game.gold<1)
	upgrade.text = "Caravana al máximo" if c.level>=c.TOP else "Mejorar: %d unidades   ·   %d oro" % [c.ROOM[c.level],c.GOLD[c.level]]

func changed() -> void:
	world.urgent = true
	world.refresh()

func dispatch() -> void:
	var game = world.game
	var now := Time.get_unix_time_from_system()
	game.caravan.advance(game,now)
	if game.caravan.send(game,draft[0],draft[1],now):
		changed()

func collect() -> void:
	if world.game.caravan.settle_till(world.game)!=0:
		changed()

func improve() -> void:
	if world.game.caravan.improve(world.game):
		start_draft()
		changed()

func reveal(made: Dictionary, title_text: String, info: String, state: String, act_text: String) -> void:
	for part in made.values():
		part.show()
	made.name.text = title_text
	made.info.text = info
	made.state.text = state
	made.act.text = act_text
	made.act.visible = not act_text.is_empty()
	made.act.disabled = false

func draw_jobs() -> void:
	var game = world.game
	var jobs = game.jobs
	var now := Time.get_unix_time_from_system()
	jobs.advance(now)
	var town := board()
	title.text = "%s   ·   %d oro" % [Trade.TOWNS[town] if town>=0 else "Tus encargos",game.gold]
	heads[0].show()
	heads[1].show()
	if town>=0:
		heads[0].text = "Tablón: %d ofertas   ·   Fama aquí: %d de %d" % [jobs.slots(game,town),jobs.rank(town),jobs.RANKS.size()]
		# El orden solo se decide al abrir: nada se mueve mientras se elige.
		if listed_at!=Vector2i(town,jobs.day):
			listed_at = Vector2i(town,jobs.day)
			var fresh := untaken(town)
			listed = (fresh+range(jobs.slots(game,town)).filter(func(i): return not i in fresh)).slice(0,offers.size())
		for i in listed.size():
			var job: Dictionary = jobs.offer(game,town,listed[i])
			var done: bool = job.key in jobs.taken
			reveal(offers[i],jobs.describe(game,job),"%d oro · Fama +%d%s" % [job.gold,job.fame," · Equipo" if job.gear else ""],
				"Ya lo has aceptado" if done else "Tiempo: %s" % jobs.clock(job.left) if job.kind==jobs.EXPRESS else "Se cobra aquí","Aceptar")
			offers[i].act.disabled = not jobs.can_accept(job)
		var need: int = jobs.RANKS[mini(jobs.rank(town),jobs.RANKS.size()-1)]
		var favor: int = roundi(jobs.rank(town)*jobs.FAVOR*100)
		foot.text = "Fama en la ciudad: %d%s.\nPrecios aquí: %d %% mejores. Ofertas nuevas en %s.\n%s\n%s" % [jobs.fame[town]," de %d para el siguiente rango" % need if jobs.rank(town)<jobs.RANKS.size() else "",favor,jobs.time_left(now),room_text(jobs),game.towns.goal(game.towns.people[town])]
	else:
		heads[0].text = "Tablones"
		foot.text = "En cada ciudad hay un tablón con tres encargos\nnuevos cada 4 horas. Acércate a uno para verlos.\n"+room_text(jobs)
	heads[1].text = "En curso: %d de %d" % [jobs.active.size(),jobs.limit()]
	# Primero los que ya se pueden cobrar; el del gremio, al final.
	var order := range(jobs.active.size())
	order = order.filter(func(i): return jobs.ready(game,jobs.active[i]))+order.filter(func(i): return not jobs.ready(game,jobs.active[i]))
	if game.delivered<Trade.JOBS.size():
		order.append(GUILD)
	# Si no caben en los cuatro huecos, el último deja sitio al botón de página.
	var room := mine.size() if order.size()<=mine.size() else mine.size()-1
	var pages := maxi(1,ceili(order.size()/float(room)))
	mine_page %= pages
	shown = order.slice(mine_page*room,(mine_page+1)*room)
	more.visible = pages>1
	more.text = "Más encargos   %d/%d" % [mine_page+1,pages]
	for i in shown.size():
		if shown[i]==GUILD:
			draw_guild(game,mine[i],town)
			continue
		var job: Dictionary = jobs.active[shown[i]]
		var ready: bool = jobs.ready(game,job)
		var hunting: bool = job.kind==jobs.HUNT and job.done<job.amount
		var state: String = "Listo para cobrar" if ready else "Llevas %d de %d" % [mini(game.bag[job.what],job.amount),job.amount] if job.kind==jobs.DELIVER else "Cazados: %d de %d" % [job.done,job.amount] if job.kind==jobs.HUNT else "Quedan %s" % jobs.clock(job.left)
		reveal(mine[i],"Paquete urgente" if job.kind==jobs.EXPRESS else jobs.describe(game,job),"%s · %d oro" % [Trade.TOWNS[job.goal],job.gold],state,"Cobrar" if ready else "Buscar" if hunting else "Ir")

# Lo que falta para poder llevar otro encargo.
func room_text(jobs) -> String:
	var total: int = jobs.renown
	if jobs.limit()>=jobs.MOST:
		return "Fama global: %d. Ya llevas el máximo de encargos." % total
	return "Fama global: %d. Con %d podrás llevar %d encargos." % [total,jobs.RENOWN[jobs.limit()-jobs.LIMIT],jobs.limit()+1]

# Encargo del gremio, el de siempre.
func draw_guild(game, made: Dictionary, town: int) -> void:
	var row: Array = Trade.JOBS[game.delivered]
	var ready: bool = town==row[0] and game.bag[row[1]]>=row[2]
	reveal(made,"Gremio: %d de %s" % [row[2],Trade.GOODS[row[1]].to_lower()],"%s · Prima de %d oro" % [Trade.TOWNS[row[0]],row[3]],
		"Listo para cobrar" if ready else "Llevas %d de %d" % [mini(game.bag[row[1]],row[2]),row[2]],"Cobrar" if ready else "Ir")
	made.drop.hide()

func draw_goals() -> void:
	var g = world.game.goals
	title.text = "%s   ·   %d oro" % [g.title(),world.game.gold]
	var list: Array = g.order().slice(page*PAGE,(page+1)*PAGE)
	for i in list.size():
		var row: Array = g.LIST[list[i]]
		var got: bool = list[i] in g.reached
		var paid: bool = list[i] in g.claimed
		reveal(goals[i],row[0],row[1],"Conseguido" if paid else "Premio: %d oro" % row[4] if got else "%d de %d · Premio: %d oro" % [mini(g.progress(world.game,row[2]),row[3]),row[3],row[4]],"" if paid or not got else "Cobrar")
	foot.text = "%d de %d logros.%s" % [g.reached.size(),g.LIST.size()," Próximo título: %s." % g.upcoming() if not g.upcoming().is_empty() else " ¡Tienes el título más alto!"]
	next.text = "Más   %d/%d" % [page+1,ceili(g.LIST.size()/float(PAGE))]
	next.show()

func untaken(town: int) -> Array:
	var jobs = world.game.jobs
	return range(jobs.slots(world.game,town)).filter(func(i): return not jobs.offer(world.game,town,i).key in jobs.taken)

func accept(slot: int) -> void:
	var game = world.game
	if board()>=0 and game.jobs.accept(game.jobs.offer(game,board(),listed[slot])):
		# Si quedan ofertas sin enseñar, una ocupa el hueco de la aceptada.
		var hidden := untaken(board()).filter(func(i): return not i in listed)
		if not hidden.is_empty():
			listed[slot] = hidden[0]
		world.urgent = true
		world.refresh()

func act(index: int) -> void:
	if index>=shown.size():
		return
	if shown[index]==GUILD:
		world.close()
		world.contract()
	else:
		world.follow(shown[index])

func abandon(index: int) -> void:
	if index>=shown.size() or shown[index]==GUILD:
		return
	world.game.jobs.abandon(shown[index])
	world.urgent = true
	world.refresh()

func claim(index: int) -> void:
	var g = world.game.goals
	if g.claim(world.game,g.order()[page*PAGE+index]):
		world.urgent = true
		world.refresh()
