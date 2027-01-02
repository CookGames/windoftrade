extends RefCounted
# Casa del jugador en un pueblo: taller que fabrica el producto local y mostrador que lo vende.

const TOP := 5
# Unidades por hora y sitio del almacén (y del mostrador) en cada nivel.
const RATE := [20,35,55,80,110]
const ROOM := [50,90,140,200,280]
# Oro y mercancías de otras ciudades para alcanzar cada nivel. Caben en la mochila inicial.
const PRICE := 1000
const GOLD := [1000,3000,4500,6500,9000]
const GOODS := [[0,0],[4,2],[5,3],[6,4],[7,5]]
# Nombre del taller según el producto y cómo se presenta al comprar la casa.
const KINDS := ["Molino","Serrería","Telar","Salina","Fragua","Colmenar","Bodega","Pesquería"]
const OFFERS := ["un molino","una serrería","un telar","una salina","una fragua","un colmenar","una bodega","una pesquería"]
const SUPPLIES := [1,4,2]
# Primera remesa, para estrenar el taller sin esperar.
const START := 6.0
const WAGE := 500
# Mozo de carga: pasa lo fabricado del almacén al mostrador.
const PORTER := 1000
# El taller y el mostrador siguen con el juego cerrado hasta este tiempo.
const REST := 8*3600.0
# Segundos entre clientes y unidades que compra cada uno, como máximo.
const PACE := 45.0
# Más clientes cuanto mayor es el pueblo. No se guarda: sale de su población.
var bustle := 1.0
const BASKET := 3
# Sitios respecto al centro del pueblo.
const HOUSE := Vector2(-7,6)
const DOOR := Vector2(-7,8.9)
const COUNTER := Vector2(-6,12.3)
const CLERK := Vector2(-6,11)
const QUEUE := [Vector2(-6,14),Vector2(-7,14),Vector2(-5,14),Vector2(-6,15)]
const CLERKS := ["Inés","Bruno","Carmen","Tomás","Lucía","Martín","Elena","Hugo","Rosa","Diego","Alba","Simón","Nuria","Pablo","Vera"]

var town := -1
var level := 0
var clerk := false
var porter := false
# El mozo repone el mostrador solo si está activo.
var hauling := false
var store := 0.0
var counter := 0
var till := 0
var spent := 0
var stamp := 0.0
var wait := 0.0
var rng := RandomNumberGenerator.new()

func owned() -> bool:
	return town>=0

func item(game) -> int:
	return game.MAIN[town]

func can_buy(game, which: int) -> bool:
	return town<0 and which>=0 and game.affords(PRICE)

func buy(game, which: int, now: float) -> bool:
	if not can_buy(game,which):
		return false
	spent = PRICE
	game.gold -= spent
	town = which
	stamp = floorf(now)
	return true

func room() -> int:
	return ROOM[level-1] if level>0 else 0

func units() -> int:
	return int(store+0.0001)

# Mercancías para el nivel siguiente: {producto: cantidad}. Nunca pide la que se fabrica aquí.
func supplies(game) -> Dictionary:
	var list := {}
	if level>=TOP:
		return list
	for id in SUPPLIES:
		if id!=item(game) and list.size()<2 and GOODS[level][list.size()]>0:
			list[id] = GOODS[level][list.size()]
	return list

# Motivo por el que no se puede mejorar el taller, o vacío.
func obstacle(game) -> String:
	if level>=TOP:
		return "Completo"
	if not game.affords(GOLD[level]):
		return "Falta oro"
	var list := supplies(game)
	for id in list:
		if game.bag[id]<list[id]:
			return "Faltan mercancías"
	return ""

func improve(game) -> bool:
	if town<0 or not obstacle(game).is_empty():
		return false
	var list := supplies(game)
	for id in list:
		game.bag[id] -= list[id]
	game.gold -= GOLD[level]
	spent += GOLD[level]
	level += 1
	if level==1:
		store = START
	return true

func can_hire(game) -> bool:
	return level>0 and not clerk and game.affords(WAGE)

func hire(game) -> bool:
	if not can_hire(game):
		return false
	game.gold -= WAGE
	spent += WAGE
	clerk = true
	wait = 0
	return true

func can_hire_porter(game) -> bool:
	return clerk and not porter and game.affords(PORTER)

func hire_porter(game) -> bool:
	if not can_hire_porter(game):
		return false
	game.gold -= PORTER
	spent += PORTER
	porter = true
	hauling = true
	haul()
	return true

func haul() -> void:
	if porter and hauling:
		display(units())

static func porter_name(which: int) -> String:
	return CLERKS[(which+7)%CLERKS.size()]

# Del almacén a la mochila.
func take(game, amount: int) -> int:
	amount = mini(amount,mini(units(),game.capacity()-game.cargo()))
	if amount<=0:
		return 0
	store = maxf(0,store-amount)
	game.bag[item(game)] += amount
	return amount

# Del almacén al mostrador. Con una cantidad negativa, al revés.
func display(amount: int) -> int:
	if amount>0:
		amount = mini(amount,mini(units(),room()-counter))
	else:
		amount = -mini(-amount,mini(counter,int(room()-store+0.0001)))
	store = maxf(0,store-amount)
	counter += amount
	return amount

func collect(game) -> int:
	var amount := till
	game.gold += till
	till = 0
	return amount

func open_for_sale() -> bool:
	return clerk and counter>0

# Fabrica lo del tiempo transcurrido y devuelve cuántos clientes han llegado.
func advance(now: float) -> int:
	if town<0:
		return 0
	now = floorf(now)
	var passed := clampf(now-stamp,0,REST)
	stamp = now
	if level>0:
		store = maxf(store,minf(room(),store+RATE[level-1]*passed/3600))
		haul()
	if not open_for_sale():
		wait = 0
		return 0
	wait += passed*bustle
	var arrived := int(wait/PACE)
	wait -= arrived*PACE
	return arrived

# Un cliente paga el precio actual del pueblo, que baja como con cualquier venta. Devuelve las unidades.
func serve(game, amount := 0) -> int:
	if not open_for_sale():
		return 0
	amount = mini(counter,amount if amount>0 else rng.randi_range(1,BASKET))
	for n in amount:
		till += game.value(town,item(game))
		game.trends.sell(town,item(game),game.drop(town))
	counter -= amount
	game.towns.grow(town,amount*game.towns.COUNTER)
	return amount

func liven(game) -> void:
	bustle = 1.0+game.towns.BUSTLE*game.towns.stage(town)

# Pone al día el taller tras una ausencia: produce, repone y vende a la vez, por tramos.
# Devuelve las unidades vendidas.
func catch_up(game, now: float) -> int:
	now = floorf(now)
	liven(game)
	stamp = clampf(stamp,now-REST,now)
	var total := 0
	while stamp<now:
		var arrivals := advance(minf(now,stamp+PACE))
		game.trends.ease(town,item(game),PACE)
		for i in arrivals:
			total += serve(game)
	return total

func refund() -> int:
	return int(spent/2)

func empty() -> bool:
	return units()==0 and counter==0

# Vender la casa devuelve la mitad de lo gastado y el oro guardado.
func leave(game) -> int:
	if town<0 or not empty():
		return 0
	var payment := refund()+till
	game.gold += payment
	town = -1
	level = 0
	clerk = false
	porter = false
	hauling = false
	store = 0
	till = 0
	spent = 0
	wait = 0
	return payment

func data() -> Dictionary:
	return {} if town<0 else {"town":town,"level":level,"clerk":clerk,"porter":porter,"hauling":hauling,"store":snappedf(store,0.0001),"counter":counter,"till":till,"spent":spent,"stamp":stamp}

static func number(value) -> bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(value) and value>=0

# Carga una casa guardada. Devuelve falso si los datos no son válidos.
func restore(saved, towns: int) -> bool:
	if not saved is Dictionary:
		return false
	if saved.is_empty():
		return true
	for field in ["town","level","store","counter","till","spent","stamp"]:
		if not number(saved.get(field)):
			return false
	# Las casas de la versión 0.20 no tenían mozo.
	if not saved.get("porter",false) is bool or not saved.get("hauling",false) is bool:
		return false
	if not saved.get("clerk") is bool or saved.town>=towns or saved.level>TOP:
		return false
	town = int(saved.town)
	level = int(saved.level)
	clerk = saved.clerk
	porter = saved.get("porter",false)
	hauling = saved.get("hauling",false)
	store = float(saved.store)
	counter = int(saved.counter)
	till = int(saved.till)
	spent = int(saved.spent)
	stamp = float(saved.stamp)
	return store<=room()+0.01 and counter<=room() and (level>0 or not clerk) and (clerk or not porter)
