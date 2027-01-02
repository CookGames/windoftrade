extends RefCounted

const TOWNS := ["Trigales","Pinar","Villalba","Puerto Sol","Isla Sal","Fragua","Colmenar","Viñedos","Cantera","Caleta",
	"Robledal","Dehesa","Pedregal","Olivares","Almadraba"]
const POINTS := [Vector2(-70,20),Vector2(-118,-150),Vector2(78,62),Vector2(206,-90),Vector2(318,-90),
	Vector2(-268,-238),Vector2(-252,-42),Vector2(-212,160),Vector2(-12,196),Vector2(186,165),
	Vector2(-432,-158),Vector2(-402,22),Vector2(-440,205),Vector2(-300,300),Vector2(-75,338)]
# Rectángulo que contiene la tierra firme. La costa es irregular y la isla va aparte.
const LAND := Rect2(-545,-335,790,730)
const ISLE := 32.0
# Radio en el que se puede comerciar.
const TOWN := 16.0
const GOODS := ["Trigo","Madera","Tela","Sal","Hierro","Miel","Vino","Pescado"]
const PRICES := [
	[4,12,16,14,18,11,15,12],[10,5,14,12,20,16,19,18],[9,13,7,15,16,14,16,13],
	[8,10,17,9,23,17,22,6],[13,14,19,4,26,18,21,8],[12,8,13,16,6,14,17,20],
	[7,11,15,11,15,4,14,16],[9,16,18,13,19,11,5,17],[11,17,13,17,9,19,13,19],
	[12,15,16,10,22,13,18,3],
	[12,6,15,15,17,13,18,19],[8,12,8,17,20,12,14,18],[14,16,17,14,7,18,20,21],[10,14,15,19,18,10,7,16],[13,13,18,21,21,17,16,5]]
# Producto propio de cada pueblo: es lo que vende barato.
const MAIN := [0,1,2,7,3,4,5,6,4,7,1,2,4,6,7]
# Los mercados venden más caro de lo que compran.
const MARKUP := 1.5
# Lo que no produce el pueblo viene de lejos. Con menos de 2,3 se podría ganar
# comprando y vendiendo en el mismo sitio durante una escasez con lluvia.
const IMPORT := 2.5
const CAPACITY := 12
const POUCH := 4
const GOAL := 500
const FARE := 20

var gold := 100
var bag: Array[int] = [0,0,0,0,0,0,0,0]
var rpg := preload("res://aventura.gd").new()
var city := preload("res://ciudad.gd").new()
var home := preload("res://casa.gd").new()
var jobs := preload("res://encargos.gd").new()
var goals := preload("res://metas.gd").new()
var towns := preload("res://poblacion.gd").new()
var caravan := preload("res://caravana.gd").new()
var trends := preload("res://mercado.gd").new()
var milestone := false
var pos: Vector2 = POINTS[0]
var island := false

func capacity() -> int:
	return CAPACITY+rpg.tavern[0]*POUCH

# En la isla siempre se reserva el pasaje de vuelta.
func affords(cost: int) -> bool:
	return gold >= cost+(FARE if island else 0)

func cargo() -> int:
	var total := 0
	for quantity in bag:
		total += quantity
	return total

func town() -> int:
	for i in POINTS.size():
		if pos.distance_to(POINTS[i]) <= TOWN:
			return i
	return -1

# Distancia del centro a la costa en cada dirección.
static func shore(angle: float) -> float:
	var half := LAND.size/2
	var base := pow(pow(absf(cos(angle)/half.x),4)+pow(absf(sin(angle)/half.y),4),-0.25)
	return base*(1-0.06*(1+0.6*sin(5*angle+1)+0.4*sin(11*angle+2.3)))

# Metros que faltan hasta el mar; negativo en el agua.
static func inland(p: Vector2) -> float:
	var from := p-LAND.get_center()
	return shore(from.angle())-from.length()

static func coast(margin := 0.0) -> PackedVector2Array:
	var line := PackedVector2Array()
	for i in 360:
		var angle := TAU*i/360
		line.append(LAND.get_center()+Vector2.from_angle(angle)*(shore(angle)+margin))
	return line

# La fama del jugador mejora sus precios; los mercaderes pagan los normales.
func cost(place: int, item: int, known := true) -> int:
	return ceili(PRICES[place][item]*(MARKUP if item==MAIN[place] else IMPORT)*(1-(jobs.rank(place)*jobs.FAVOR if known else 0.0)))

# Lo que paga ahora un pueblo por la siguiente unidad.
func value(place: int, item: int, known := true) -> int:
	return maxi(1,roundi(PRICES[place][item]*trends.factor(place,item,MAIN)*(1+(jobs.rank(place)*jobs.FAVOR if known else 0.0))))

# Lo que baja el precio con cada unidad: menos cuanto mayor es el pueblo.
func drop(place: int) -> float:
	return trends.DROP*towns.steadiness(place)

# Todos los productos: primero el del pueblo, luego los que llevas y al final el resto.
func stall(place: int) -> Array[int]:
	var list: Array[int] = [MAIN[place]]
	for item in bag.size():
		if bag[item]>0 and item!=MAIN[place]:
			list.append(item)
	for item in bag.size():
		if not item in list:
			list.append(item)
	return list

func on_land(p: Vector2) -> bool:
	if island:
		return p.distance_to(POINTS[4]) < ISLE
	return inland(p)>=0

var obstacles := {}
var delivered := 0
const JOBS := [[1,0,4,22],[2,1,6,34],[3,2,6,36],[4,0,5,50],[0,3,7,54],
	[8,5,4,34],[9,4,5,40],[7,7,6,42],[5,6,7,50],[6,4,6,36],
	[10,7,6,55],[11,3,7,58],[12,6,7,72],[13,3,8,78],[14,4,8,90]]

func deliver() -> int:
	if delivered >= JOBS.size():
		return 0
	var job: Array = JOBS[delivered]
	if town()!=job[0] or bag[job[1]]<job[2]:
		return 0
	bag[job[1]] -= job[2]
	var payment: int = job[3]+job[2]*PRICES[job[0]][job[1]]
	gold += payment
	delivered += 1
	jobs.earn(job[0],1)
	towns.grow(job[0],towns.JOB)
	return payment

func cell(p: Vector2) -> Vector2i:
	return Vector2i(p.round())

func clear(p: Vector2) -> bool:
	return on_land(p) and not obstacles.has(cell(p))

func walk(direction: Vector2, delta: float) -> void:
	var dest := pos + direction.limit_length() * 5.4 * (1.0+rpg.speed()/100.0) * minf(delta,0.1)
	if clear(Vector2(dest.x,pos.y)):
		pos.x = dest.x
	if clear(Vector2(pos.x,dest.y)):
		pos.y = dest.y

func allowed(item: int, buy: bool) -> bool:
	var place := town()
	if place < 0 or item < 0 or item >= bag.size():
		return false
	if not buy:
		return bag[item] > 0
	return cargo() < capacity() and affords(cost(place,item))

func trade(item: int, buy: bool) -> bool:
	if not allowed(item,buy):
		return false
	if buy:
		gold -= cost(town(),item)
	else:
		gold += value(town(),item)
		trends.sell(town(),item,drop(town()))
		goals.count("sold")
		if trends.hot(town(),item,MAIN):
			jobs.sold(town())
	towns.traded(town(),item==MAIN[town()],buy,trends.hot(town(),item,MAIN))
	bag[item] += 1 if buy else -1
	return true

func can_sail() -> bool:
	return town() == (4 if island else 3) and gold >= (FARE if island else FARE*2)

func sail() -> bool:
	if not can_sail():
		return false
	gold -= FARE
	island = not island
	pos = POINTS[4 if island else 3]
	return true
