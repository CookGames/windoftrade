extends Panel
# Panel de encargos (tablón del pueblo y encargos en curso) y de logros.

const Trade = preload("res://comercio.gd")
enum { JOBS, GOALS }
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

func setup(scene) -> void:
	world = scene
	add_theme_stylebox_override("panel",world.box(world.INK,8))
	title = world.label(self,Rect2(),"",19,world.GOLD)
	for i in 2:
		tabs.append(world.button(self,Rect2(),["Encargos","Logros"][i],open.bind(i)))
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
		place(title,Rect2(10,6,w-456,38))
		for i in 2:
			place(tabs[i],Rect2(w-436+i*132,6,126,40))
		place(back,Rect2(w-168,6,158,40))
	else:
		place(title,Rect2(0,6,w,34))
		for i in 2:
			place(tabs[i],Rect2(8+i*112,44,108,40))
		place(back,Rect2(w-226,44,218,40))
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
	if tab==JOBS:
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
	for i in 2:
		for state in ["normal","hover"]:
			tabs[i].add_theme_stylebox_override(state,world.box(Color("c07a2c") if i==tab else Color("30655b")))
	if tab==JOBS:
		draw_jobs()
	else:
		draw_goals()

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
				"Ya lo has aceptado hoy" if done else "Tiempo: %s" % jobs.clock(job.left) if job.kind==jobs.EXPRESS else "Se cobra aquí","Aceptar")
			offers[i].act.disabled = not jobs.can_accept(job)
		var need: int = jobs.RANKS[mini(jobs.rank(town),jobs.RANKS.size()-1)]
		var favor: int = roundi(jobs.rank(town)*jobs.FAVOR*100)
		foot.text = "Fama en la ciudad: %d%s.\nPrecios aquí: %d %% mejores. Ofertas nuevas en %d h.\n%s\n%s" % [jobs.fame[town]," de %d para el siguiente rango" % need if jobs.rank(town)<jobs.RANKS.size() else "",favor,jobs.hours_left(now),room_text(jobs),game.towns.goal(game.towns.people[town])]
	else:
		heads[0].text = "Tablones"
		foot.text = "En cada ciudad hay un tablón con tres encargos\nnuevos cada día. Acércate a uno para verlos.\n"+room_text(jobs)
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
