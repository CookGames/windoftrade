extends Node3D
# Vecinos que pasean por los pueblos y mercaderes que recorren los caminos y comercian.
# Cada mercader se mueve siempre, pero solo se dibuja cerca del jugador.

const Trade = preload("res://comercio.gd")
const Roads = preload("res://caminos.gd")
const Merchant = preload("res://mercader.gd")
const TRADERS := 36
# Vecinos a la vista en una aldea y los que suma cada etapa.
const NEIGHBORS := 7
const CROWD := 2
const SIGHT := 42.0
const SPEED := 2.1
const COATS := ["c8413f","2f7f9e","e8b23a","7a4a93","4f8f5b","a8672f","d9567c","46535f"]
# Puesto del mercado donde venden los mercaderes, respecto al centro.
const STALL := Vector2(-5,4)
enum { ROAD, ERRAND, DEAL, RETURN, STROLL, IDLE, BUYING }
var world
var rng := RandomNumberGenerator.new()
var traders := []
var folk := []
var place := -1
# Casillas del pueblo a las que se puede llegar andando desde el centro.
var spots: Array[Vector2i] = []
# Salidas de cada pueblo: [destino, recorrido].
var exits := []
var notes := []
var dressed := false

func setup(scene) -> void:
	world = scene
	rng.seed = 2027
	for i in Trade.POINTS.size():
		exits.append([])
	for i in Roads.LINKS.size():
		var link: Array = Roads.LINKS[i]
		var line: PackedVector2Array = Roads.lines[i]
		exits[link[0]].append([link[1],line])
		var back := line.duplicate()
		back.reverse()
		exits[link[1]].append([link[0],back])
	for i in TRADERS:
		var who := person(i)
		who.merge({"town":0,"load":0,"item":0,"gold":rng.randi_range(60,200)})
		who.town = Roads.LINKS[i%Roads.LINKS.size()][i%2]
		depart(who)
		# Repartidos por los caminos desde el principio.
		who.step = rng.randi_range(1,who.route.size()-2)
		who.pos = who.route[who.step]
		traders.append(who)

func person(i: int) -> Dictionary:
	return {"pos":Vector2.ZERO,"route":PackedVector2Array(),"step":0,"state":IDLE,"rest":0.0,"coat":COATS[i%COATS.size()],
		"side":0.0,"actor":null,"speed":SPEED*rng.randf_range(0.9,1.15),"velocity":Vector2.ZERO}

# Al reiniciar o cargar, los vecinos se recolocan; los mercaderes siguen su viaje.
func reset() -> void:
	for who in folk:
		undress(who)
	folk.clear()
	place = -1

func _process(delta: float) -> void:
	delta = minf(delta,0.1)
	# Con un panel abierto, los precios no se mueven.
	if world.paused():
		return
	dressed = false
	settle()
	for who in traders:
		move(who,delta)
		if who.route.size()<=who.step:
			trade(who,delta)
		show_person(who,delta)
	for who in folk:
		move(who,delta)
		if who.route.size()<=who.step:
			live(who,delta)
		show_person(who,delta)
	for note in notes.duplicate():
		note.position.y += delta*0.7
		note.modulate.a -= delta*0.45
		if note.modulate.a<=0.05:
			notes.erase(note)
			note.queue_free()

func move(who: Dictionary, delta: float) -> void:
	var left: float = who.speed*delta
	who.velocity = Vector2.ZERO
	while left>0 and who.step<who.route.size():
		var goal: Vector2 = who.route[who.step]
		var gap: float = who.pos.distance_to(goal)
		if gap<=left:
			who.pos = goal
			who.step += 1
			left -= gap
		else:
			who.velocity = who.pos.direction_to(goal)*who.speed
			who.pos += who.pos.direction_to(goal)*left
			left = 0
	# Por el camino cada uno va por su derecha.
	who.side = move_toward(who.side,0.8 if who.state==ROAD and who.route.size()-who.step>4 else 0.0,delta*0.6)

func show_person(who: Dictionary, delta: float) -> void:
	var near: bool = who.pos.distance_squared_to(world.game.pos)<SIGHT*SIGHT
	if not near:
		undress(who)
		return
	if who.actor==null:
		# Como mucho un personaje nuevo por fotograma.
		if dressed:
			return
		dressed = true
		who.actor = Merchant.new()
		who.actor.traveler = true
		who.actor.extras = false
		who.actor.tint = Color(who.coat,0.6)
		who.actor.scale = Vector3.ONE*0.88
		add_child(who.actor)
	var p: Vector2 = who.pos
	if who.velocity!=Vector2.ZERO:
		who["lane"] = who.velocity.normalized().orthogonal()
	p += who.get("lane",Vector2.ZERO)*who.side
	who.actor.position = Vector3(p.x,0.05,p.y)
	if who.state in [BUYING,DEAL] and who.velocity==Vector2.ZERO:
		who.actor.heading = lerp_angle(who.actor.heading,PI,1-exp(-delta*6))
	who.actor.pose(delta,who.velocity)

func undress(who: Dictionary) -> void:
	if who.actor!=null:
		who.actor.queue_free()
		who.actor = null

func walk(who: Dictionary, goal: Vector2) -> void:
	who.route = world.grid.get_point_path(world.game.cell(who.pos),world.game.cell(goal))
	who.step = 0

func say(at: Vector2, text: String) -> void:
	if at.distance_squared_to(world.game.pos)>SIGHT*SIGHT:
		return
	var note := Label3D.new()
	note.text = text
	note.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	note.font_size = 44
	note.pixel_size = 0.0075
	note.outline_size = 14
	note.modulate = Color("ffe9b0")
	note.outline_modulate = Color("16282c")
	note.no_depth_test = true
	note.position = Vector3(at.x,2.7,at.y)
	add_child(note)
	notes.append(note)

# --- Mercaderes ---

func home_open(town: int) -> bool:
	return world.game.home.town==town and world.game.home.open_for_sale()

func trade(who: Dictionary, delta: float) -> void:
	match who.state:
		ROAD:
			who.state = ERRAND
			var origin: Vector2 = Trade.POINTS[who.town]
			walk(who,origin+(world.game.home.QUEUE[1] if home_open(who.town) else STALL))
		ERRAND:
			who.state = DEAL
			who.rest = rng.randf_range(2.5,5.0)
		DEAL:
			who.rest -= delta
			if who.rest<=0:
				deal(who)
				who.state = RETURN
				walk(who,Trade.POINTS[who.town])
		_:
			depart(who)

# Vende su carga y compra el producto del pueblo, con los mismos precios que el jugador.
func deal(who: Dictionary) -> void:
	var game = world.game
	var town: int = who.town
	if who.load>0:
		game.towns.grow(town,who.load*game.towns.TRADER)
		for n in who.load:
			who.gold += game.value(town,who.item,false)
			game.trends.sell(town,who.item,game.drop(town))
		say(who.pos,"Vende %d de %s" % [who.load,Trade.GOODS[who.item].to_lower()])
		who.load = 0
	var item: int = Trade.MAIN[town]
	var amount := rng.randi_range(4,8)
	if home_open(town):
		var price: int = game.value(town,item)
		amount = mini(amount,int(who.gold/price))
		if amount>0:
			var before: int = game.home.till
			amount = game.home.serve(game,amount)
			who.gold -= game.home.till-before
			world.sold(amount,game.home.till-before,who.pos)
	else:
		amount = mini(amount,int(who.gold/game.cost(town,item,false)))
		who.gold -= amount*game.cost(town,item,false)
	who.load = amount
	who.item = item
	if amount==0:
		# Sin oro para comprar: hace algún recado hasta reunirlo.
		who.gold += 25

# Casi siempre va adonde mejor pagan en ese momento; a veces, a otro sitio.
func depart(who: Dictionary) -> void:
	var ways: Array = exits[who.town]
	var way: Array = ways[rng.randi_range(0,ways.size()-1)]
	if who.load>0 and rng.randf()<0.7:
		for other in ways:
			if world.game.value(other[0],who.item,false)>world.game.value(way[0],who.item,false):
				way = other
	who.town = way[0]
	who.route = way[1]
	who.step = 0
	who.state = ROAD

# --- Vecinos ---

# Casillas a las que se llega andando desde el centro de un pueblo.
func reachable(town: int) -> Array[Vector2i]:
	var middle: Vector2i = world.game.cell(Trade.POINTS[town])
	var found := {middle:true}
	var list: Array[Vector2i] = [middle]
	var at := 0
	while at<list.size():
		for step in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var next: Vector2i = list[at]+step
			if not found.has(next) and Vector2(next-middle).length()<16.5 and world.game.clear(Vector2(next)):
				found[next] = true
				list.append(next)
		at += 1
	return list

func settle() -> void:
	var here: Vector2 = world.game.pos
	if place>=0 and here.distance_to(Trade.POINTS[place])>60:
		reset()
	if place>=0:
		return
	for i in Trade.POINTS.size():
		if here.distance_to(Trade.POINTS[i])<54:
			place = i
			spots = reachable(i)
			var crowd: int = NEIGHBORS+CROWD*world.game.towns.stage(i)
			for n in crowd if world.get_node("Mapa").lush else int(crowd/2.0):
				var who := person(n*3+i)
				who.pos = Vector2(spots[rng.randi_range(0,spots.size()-1)])
				who.rest = rng.randf_range(0,4)
				folk.append(who)
			return

func live(who: Dictionary, delta: float) -> void:
	if who.state==ERRAND:
		who.state = BUYING
		who.rest = 2.5
	who.rest -= delta
	if who.rest>0:
		return
	if who.state==BUYING:
		world.serve_customer(who.pos)
	elif who.state==STROLL:
		who.state = IDLE
		who.rest = rng.randf_range(1.0,6.0)
		return
	who.state = STROLL
	walk(who,Vector2(spots[rng.randi_range(0,spots.size()-1)]))

# Manda a un vecino al mostrador. Devuelve falso si no hay ninguno a la vista que pueda ir.
func send_customer() -> bool:
	var home = world.game.home
	if place<0 or place!=home.town:
		return false
	var busy: int = folk.filter(func(w): return w.state in [ERRAND,BUYING]).size()
	if busy>=home.QUEUE.size():
		return false
	for who in folk:
		if who.state in [STROLL,IDLE]:
			who.state = ERRAND
			walk(who,Trade.POINTS[place]+home.QUEUE[busy])
			if who.route.is_empty():
				who.state = IDLE
				continue
			return true
	return false
