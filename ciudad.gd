extends RefCounted
# Ciudad propia del jugador: parcela, edificios, vecinos y almacén.

# Nombre, centro, nivel necesario, precio y producción extra (%).
# Cuanto más lejos de los caminos, más peligro y mejor tierra.
const PLOTS := [
	["Llano del Viento",Vector2(-18,61),3,600,0],
	["Vega Dorada",Vector2(-294,37),5,1300,10],
	["Loma Alta",Vector2(-180,-101),7,2400,20],
	["Bosque Viejo",Vector2(-162,-287),9,4000,30],
	["Cabo Bravo",Vector2(114,331),12,6500,40]]
# Radio despejado de cada parcela y zona de la ciudad en la que se pasea.
const CLEARING := 27.0
const RADIUS := 18.0
enum { HALL, HOUSES, FARM, SAWMILL, MINE, MARKET, TAVERN, WALL }
const BUILDINGS := ["Ayuntamiento","Casas","Granja","Serrería","Mina","Mercado","Taberna","Muralla"]
const TOP := 5
# Oro del primer nivel y aumento por nivel.
const GOLD := [300,150,180,200,300,350,300,400]
const GROWTH := [1.0,2.0,3.5,5.5,8.0]
# Mercancías por nivel: {producto: cantidad}, multiplicadas por el nivel.
const GOODS := [{1:6,4:4,2:4},{1:6,2:3},{1:4,4:2},{1:3,4:4},{1:6,7:3},{1:5,2:5},{1:4,5:3,6:4},{1:8,4:4}]
# Edificios que dan trabajo y lo que producen.
const WORKSHOPS := [FARM,SAWMILL,MINE]
const PRODUCTS := [0,1,4]
# Unidades por vecino y hora.
const RATE := 2.0
# La ciudad trabaja con el juego cerrado hasta este tiempo.
const REST := 8*3600.0
const NAMES := ["Nueva Aurora","Villa Esperanza","Puerta del Viento","Roca Clara","Montealegre","Buenaventura","Fuente Real","Valdesol","Torre Alta","Campo Libre"]
const LONGEST := 18

var plot := -1
var title := ""
var levels: Array[int] = [0,0,0,0,0,0,0,0]
var workers: Array[int] = [0,0,0]
var store: Array[float] = [0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0]
var stamp := 0.0
# Habitantes. Las casas marcan el máximo; nunca bajan.
const Census = preload("res://poblacion.gd")
const ROOMS := [150,400,900,1600,2400,3600]
const FIRST := 60.0
# Habitantes que atraen una obra y cada unidad producida o vendida.
const WORK := 20.0
const TRADE := 0.25
# Habitantes por cada trabajador de más.
const HANDS := 400
var folk := FIRST

func stage() -> int:
	return Census.stage_for(folk)

func grow(amount: float) -> void:
	folk = maxf(folk,minf(ROOMS[levels[HOUSES]],folk+amount))

func founded() -> bool:
	return plot>=0

func center() -> Vector2:
	return PLOTS[plot][1]

# Parcela en la que está un punto, o -1.
static func plot_at(p: Vector2, radius := RADIUS) -> int:
	for i in PLOTS.size():
		if p.distance_squared_to(PLOTS[i][1])<radius*radius:
			return i
	return -1

func holds(p: Vector2, radius := RADIUS) -> bool:
	return plot>=0 and p.distance_squared_to(center())<radius*radius

# Dentro de este radio no entran los monstruos salvo que persigan a alguien.
func refuge() -> float:
	return 24.0+levels[WALL]*3.0

static func clean(text: String) -> String:
	var line := ""
	for c in text.strip_edges():
		if c.unicode_at(0)>=32 and not c in "<>{}[]\\\"":
			line += c
	return line.left(LONGEST).strip_edges()

func can_found(game, which: int) -> bool:
	return plot<0 and which>=0 and which<PLOTS.size() and game.rpg.level>=PLOTS[which][2] and game.gold>=PLOTS[which][3]

func found(game, which: int, called: String, now: float) -> bool:
	if not can_found(game,which):
		return false
	game.gold -= PLOTS[which][3]
	plot = which
	title = clean(called)
	if title.is_empty():
		title = NAMES[which]
	levels[HALL] = 1
	folk = FIRST
	stamp = floorf(now)
	return true

func people() -> int:
	return 2+levels[HOUSES]*3+int(folk/HANDS)

func idle() -> int:
	return people()-workers[0]-workers[1]-workers[2]

func places(shop: int) -> int:
	return levels[WORKSHOPS[shop]]*2

func assign(shop: int, change: int) -> bool:
	var next := workers[shop]+change
	if next<0 or next>places(shop) or change>idle():
		return false
	workers[shop] = next
	return true

func room() -> int:
	return levels[HALL]*60

func stored() -> float:
	var total := 0.0
	for amount in store:
		total += amount
	return total

func units(item: int) -> int:
	# El margen evita perder una unidad por el redondeo.
	return int(store[item]+0.0001)

func boost() -> float:
	return (1+PLOTS[plot][4]/100.0)*(1+levels[TAVERN]*0.08)

# Unidades por hora de un taller.
func output(shop: int) -> float:
	return workers[shop]*RATE*boost()

# Suma lo producido desde la última vez. Devuelve las unidades añadidas.
func advance(now: float) -> float:
	if plot<0:
		return 0.0
	# Segundos enteros: se guardan en JSON sin perder precisión.
	now = floorf(now)
	var hours := clampf(now-stamp,0,REST)/3600
	stamp = now
	var made := 0.0
	for shop in 3:
		made += output(shop)*hours
	if made<=0:
		return 0.0
	var share := clampf((room()-stored())/made,0,1)
	for shop in 3:
		store[PRODUCTS[shop]] += output(shop)*hours*share
	grow(made*share*TRADE)
	return made*share

func gold_cost(building: int) -> int:
	return -1 if levels[building]>=TOP else int(GOLD[building]*GROWTH[levels[building]])

func goods_cost(building: int) -> Dictionary:
	var list := {}
	for item in GOODS[building]:
		list[item] = GOODS[building][item]*(levels[building]+1)
	return list

# Motivo por el que no se puede construir, o vacío.
func obstacle(game, building: int) -> String:
	if levels[building]>=TOP:
		return "Completo"
	if building!=HALL and levels[building]>=levels[HALL]:
		return "Mejora antes el ayuntamiento"
	if game.gold<gold_cost(building):
		return "Falta oro"
	var list := goods_cost(building)
	for item in list:
		if game.bag[item]+units(item)<list[item]:
			return "Faltan mercancías"
	return ""

# Gasta primero lo guardado en el almacén y después lo de la mochila.
func construct(game, building: int) -> bool:
	if plot<0 or not obstacle(game,building).is_empty():
		return false
	game.gold -= gold_cost(building)
	var list := goods_cost(building)
	for item in list:
		var used := mini(units(item),list[item])
		store[item] = maxf(0,store[item]-used)
		game.bag[item] -= list[item]-used
	levels[building] += 1
	grow(WORK)
	return true

# Pasa al almacén todo lo que quepa de la mochila.
func deposit(game) -> int:
	var total := 0
	for item in game.bag.size():
		var amount := mini(game.bag[item],int(room()-stored()+0.0001))
		if amount>0:
			game.bag[item] -= amount
			store[item] += amount
			total += amount
	return total

func withdraw(game, item: int) -> int:
	var amount := mini(units(item),game.capacity()-game.cargo())
	if amount<=0:
		return 0
	store[item] = maxf(0,store[item]-amount)
	game.bag[item] += amount
	return amount

# Cada unidad vendida baja el precio; un mercado mayor admite más ventas.
func drop(game) -> float:
	return game.trends.DROP/(2*levels[MARKET])

# El mercado propio paga menos que viajar: del 58 al 90 % del precio medio, antes de las bajadas.
func price(game) -> int:
	if levels[MARKET]==0:
		return 0
	var total := 0.0
	for item in store.size():
		var fall: float = game.trends.fall(game.trends.OWN,item)
		for n in units(item):
			total += average(game,item)*(1-fall)
			fall = minf(game.trends.DEEPEST,fall+drop(game))
	return int(total*(0.5+0.08*levels[MARKET]))

# Precio medio de un producto en los quince pueblos.
static func average(game, item: int) -> float:
	var total := 0.0
	for row in game.PRICES:
		total += row[item]
	return total/game.PRICES.size()

# Lo que fabrica la ciudad sale más barato; lo demás viene de lejos, y un mercado mayor lo abarata.
func made_here(item: int) -> bool:
	var shop := PRODUCTS.find(item)
	return shop>=0 and levels[WORKSHOPS[shop]]>0

func cost(game, item: int) -> int:
	return ceili(average(game,item)*(game.MARKUP if made_here(item) else game.IMPORT-0.1*(levels[MARKET]-1)))

# Lo que paga el mercado propio por la siguiente unidad de la mochila.
func value(game, item: int) -> int:
	return maxi(1,int(average(game,item)*(1-game.trends.fall(game.trends.OWN,item))*(0.5+0.08*levels[MARKET])))

# Lo comprado va a la mochila y, si está llena, al almacén.
func can_trade(game, item: int, buy: bool) -> bool:
	if plot<0 or levels[MARKET]==0:
		return false
	if not buy:
		return game.bag[item]>0
	return game.gold>=cost(game,item) and (game.cargo()<game.capacity() or stored()+1<=room()+0.0001)

func trade(game, item: int, buy: bool) -> bool:
	if not can_trade(game,item,buy):
		return false
	if buy:
		game.gold -= cost(game,item)
		if game.cargo()<game.capacity():
			game.bag[item] += 1
		else:
			store[item] += 1
	else:
		game.gold += value(game,item)
		game.bag[item] -= 1
		game.trends.sell(game.trends.OWN,item,drop(game))
	grow(TRADE)
	return true

func sell(game) -> int:
	var payment := price(game)
	if payment<=0:
		return 0
	for item in store.size():
		grow(units(item)*TRADE)
		if units(item)>0:
			game.trends.sell(game.trends.OWN,item,units(item)*drop(game))
		store[item] = maxf(0,store[item]-units(item))
	game.gold += payment
	return payment

func data() -> Dictionary:
	return {} if plot<0 else {"plot":plot,"title":title,"levels":levels.duplicate(),"workers":workers.duplicate(),"store":store.map(func(v): return snappedf(v,0.0001)),"stamp":stamp,"folk":snappedf(folk,0.01)}

static func number(value) -> bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(value) and value>=0

static func series(value, size: int) -> bool:
	return value is Array and value.size()==size and value.all(number)

# Carga una ciudad guardada. Devuelve falso si los datos no son válidos.
func restore(saved) -> bool:
	if not saved is Dictionary:
		return false
	if saved.is_empty():
		plot = -1
		return true
	if not saved.has_all(["plot","title","levels","workers","store","stamp"]) or not number(saved.plot) or not number(saved.stamp):
		return false
	if saved.plot>=PLOTS.size() or not saved.title is String or clean(saved.title).is_empty():
		return false
	if not series(saved.levels,8) or not series(saved.workers,3) or not series(saved.store,8):
		return false
	if saved.levels[HALL]<1 or saved.levels.any(func(v): return v>TOP or v>saved.levels[HALL]):
		return false
	for i in 8:
		levels[i] = int(saved.levels[i])
		store[i] = float(saved.store[i])
	for i in 3:
		workers[i] = int(saved.workers[i])
	plot = int(saved.plot)
	title = clean(saved.title)
	stamp = float(saved.stamp)
	# Una ciudad anterior empieza con los habitantes que le tocan por sus obras.
	var works := 0
	for level in levels:
		works += level
	if saved.has("folk") and not number(saved.folk):
		return false
	folk = clampf(saved.get("folk",FIRST+40.0*works),0,ROOMS[levels[HOUSES]])
	for i in 3:
		if workers[i]>places(i):
			return false
	return idle()>=0 and stored()<=room()+0.01
