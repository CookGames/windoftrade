extends RefCounted
# Caravana del jugador: va y viene entre dos pueblos por los caminos. En cada uno vende
# lo que trae y compra el producto del lugar. Sigue con el juego cerrado.

const TOP := 5
# Oro de la compra y de cada mejora, y unidades que lleva en cada nivel.
const GOLD := [3000,3000,4500,6500,9000]
const ROOM := [12,16,21,26,32]
# Dinero con el que empieza la caja.
const FUND := 200
# Segundos parada para descargar y cargar, y metros por segundo en el camino.
const LOADING := 480.0
const SPEED := 1.6
# Gastos de cada viaje: fijos y por metro.
const TOLL := 10.0
const METER := 0.06
# Vende al por mayor: cada unidad baja el precio la mitad que una venta suelta.
const BULK := 0.5
const REST := 8*3600.0
# A Isla Sal no llega ningún camino.
const ISLE := 4
# La carreta espera a esta distancia del centro del pueblo, sobre el camino.
const PARK := 13.0

var level := 0
var stops: Array[int] = [-1,-1]
# Parada de la que sale el viaje en curso y hora a la que llegó a ella.
var at := 0
var since := 0.0
var cargo := 0
var paid := 0
var till := 0
var last := 0
var earned := 0
var trips := 0
# Recorrido de la primera parada a la segunda y metros hasta cada punto.
var line := PackedVector2Array()
var marks := PackedFloat32Array()

func owned() -> bool:
	return level>0

func going() -> bool:
	return level>0 and stops[0]>=0

func room() -> int:
	return ROOM[level-1] if level>0 else 0

func can_improve(game) -> bool:
	return level<TOP and game.affords(GOLD[level])

func improve(game) -> bool:
	if not can_improve(game):
		return false
	game.gold -= GOLD[level]
	if level==0:
		till = FUND
	level += 1
	return true

static func valid(a: int, b: int) -> bool:
	return a!=b and a>=0 and b>=0 and a<15 and b<15 and a!=ISLE and b!=ISLE

# Empieza una ruta. La carga de la anterior se devuelve al precio de compra.
func send(game, a: int, b: int, now: float) -> bool:
	if level==0 or not valid(a,b):
		return false
	till += paid
	stops = [a,b] as Array[int]
	at = 0
	since = floorf(now)
	trace()
	fill(game)
	return true

func trace() -> void:
	line = load("res://caminos.gd").route(stops[0],stops[1])
	marks.resize(line.size())
	for i in line.size():
		marks[i] = 0.0 if i==0 else marks[i-1]+line[i-1].distance_to(line[i])

func length() -> float:
	return marks[-1]-2*PARK if going() else 0.0

func duration() -> float:
	return LOADING+ceilf(length()/SPEED)

func toll() -> int:
	return roundi(TOLL+METER*length())

func item(game) -> int:
	return game.MAIN[stops[at]]

func goal() -> int:
	return stops[1-at]

func fill(game) -> void:
	var price: int = game.cost(stops[at],item(game),false)
	cargo = mini(room(),int(till/price))
	paid = cargo*price
	till -= paid

# Hace los viajes que tocan hasta ahora. Devuelve los completados y lo ganado.
func advance(game, now: float) -> Dictionary:
	if not going():
		return {}
	since = clampf(since,floorf(now-REST),maxf(since,0) if since<=now else floorf(now))
	var result := {"trips":0,"gain":0,"units":0,"item":0,"place":0}
	var visited := {}
	while now-since>=duration():
		var when := since+duration()
		var place := goal()
		var good := item(game)
		var key := Vector2i(place,good)
		# Tras una ausencia, los precios se recuperan entre una visita y la siguiente.
		if visited.has(key):
			game.trends.ease(place,good,when-visited[key])
		visited[key] = when
		result.units = cargo
		result.item = good
		result.place = place
		result.gain += arrive(game,when,now-when<60)
		result.trips += 1
	for key in visited:
		game.trends.ease(key.x,key.y,now-visited[key])
	return result

# Los sucesos y la lluvia de ahora solo cuentan para quien llega ahora.
func arrive(game, when: float, live: bool) -> int:
	var place := goal()
	var good := item(game)
	var sales := 0
	for n in cargo:
		sales += game.value(place,good,false) if live else maxi(1,roundi(game.PRICES[place][good]*(1-game.trends.fall(place,good))))
		game.trends.sell(place,good,game.drop(place)*BULK)
	game.towns.grow(place,cargo*game.towns.CARAVAN)
	last = sales-paid-toll()
	earned += last
	trips += 1
	till = maxi(0,till+sales-toll())
	at = 1-at
	since = when
	fill(game)
	return last

# Dinero que necesita para llenar el carro en la parada más cara y pagar los gastos.
func reserve(game) -> int:
	if not going():
		return FUND
	return maxi(game.cost(stops[0],game.MAIN[stops[0]],false),game.cost(stops[1],game.MAIN[stops[1]],false))*room()+toll()

# Lo que se puede recoger; negativo si a la caja le falta dinero.
func spare(game) -> int:
	return mini(till,till+paid-reserve(game))

func settle_till(game) -> int:
	var amount := spare(game)
	if amount<0:
		amount = -mini(-amount,maxi(0,game.gold-(game.FARE if game.island else 0)))
	till -= amount
	game.gold += amount
	return amount

# Segundos para llegar, y si todavía está cargando.
func left(now: float) -> int:
	return maxi(0,ceili(since+duration()-now))

func loading(now: float) -> bool:
	return now-since<LOADING

# Dónde está ahora: [punto, dirección].
func whereabouts(now: float) -> Array:
	var gone := clampf((now-since-LOADING)*SPEED,0,length())+PARK
	var total := marks[-1]
	var here := point(gone if at==0 else total-gone)
	var ahead := point(gone+1.5 if at==0 else total-gone-1.5)
	return [here,here.direction_to(ahead)]

func point(distance: float) -> Vector2:
	var i := clampi(marks.bsearch(distance),1,marks.size()-1)
	return line[i-1].lerp(line[i],clampf(inverse_lerp(marks[i-1],marks[i],distance),0,1))

func data() -> Dictionary:
	return {} if level==0 else {"level":level,"stops":stops.duplicate(),"at":at,"since":since,"cargo":cargo,"paid":paid,"till":till,"last":last,"earned":earned,"trips":trips}

func restore(saved) -> bool:
	if not saved is Dictionary:
		return false
	if saved.is_empty():
		return true
	for field in ["level","at","since","cargo","paid","till","last","earned","trips"]:
		if typeof(saved.get(field)) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(saved[field]) or (saved[field]<0 and not field in ["last","earned"]):
			return false
	if saved.level<1 or saved.level>TOP or saved.at>1 or saved.cargo>ROOM[int(saved.level)-1]:
		return false
	if not saved.get("stops") is Array or saved.stops.size()!=2 or not saved.stops.all(func(v): return typeof(v) in [TYPE_INT,TYPE_FLOAT]):
		return false
	var a := int(saved.stops[0])
	var b := int(saved.stops[1])
	if not valid(a,b) and not (a==-1 and b==-1):
		return false
	for field in ["level","at","cargo","paid","till","last","earned","trips"]:
		set(field,int(saved[field]))
	since = float(saved.since)
	stops = [a,b] as Array[int]
	if going():
		trace()
	return true
