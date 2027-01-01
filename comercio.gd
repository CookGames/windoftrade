extends RefCounted

const TOWNS := ["Trigales","Pinar","Villalba","Puerto Sol","Isla Sal","Fragua","Colmenar","Viñedos","Cantera","Caleta",
	"Robledal","Dehesa","Pedregal","Olivares","Almadraba"]
# Separación entre pueblos: 130 m de este a oeste y 120 m de norte a sur.
const POINTS := [Vector2(-56,28),Vector2(-56,-92),Vector2(74,28),Vector2(74,-92),Vector2(148,-92),
	Vector2(-186,-92),Vector2(-186,28),Vector2(-186,148),Vector2(-56,148),Vector2(74,148),
	Vector2(-316,-92),Vector2(-316,28),Vector2(-316,148),Vector2(-186,268),Vector2(-56,268)]
# Tierra firme transitable. La isla va aparte.
const LAND := Rect2(-365,-140,456,455)
const GOODS := ["Trigo","Madera","Tela","Sal","Hierro","Miel","Vino","Pescado"]
const PRICES := [
	[4,12,16,14,18,11,15,12],[10,5,14,12,20,16,19,18],[9,13,7,15,16,14,16,13],
	[8,10,17,9,23,17,22,6],[13,14,19,4,26,18,21,8],[12,8,13,16,6,14,17,20],
	[7,11,15,11,15,4,14,16],[9,16,18,13,19,11,5,17],[11,17,13,17,9,19,13,19],
	[12,15,16,10,22,13,18,3],
	[12,6,15,15,17,13,18,19],[8,12,8,17,20,12,14,18],[14,16,17,14,7,18,20,21],[10,14,15,19,18,10,7,16],[13,13,18,21,21,17,16,5]]
const CAPACITY := 12
const POUCH := 4
const GOAL := 500
const FARE := 10

var gold := 100
var bag: Array[int] = [0,0,0,0,0,0,0,0]
var rpg := preload("res://aventura.gd").new()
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
		if pos.distance_to(POINTS[i]) <= 6.5:
			return i
	return -1

func on_land(p: Vector2) -> bool:
	if island:
		return p.distance_to(POINTS[4]) < 22
	return p.x>=LAND.position.x and p.x<=LAND.end.x and p.y>=LAND.position.y and p.y<=LAND.end.y

var obstacles := {}
var delivered := 0
const JOBS := [[1,0,4,36],[2,1,6,56],[3,2,6,60],[4,0,5,85],[0,3,7,90],
	[8,5,4,56],[9,4,5,65],[7,7,6,70],[5,6,7,85],[6,4,6,60],
	[10,7,6,90],[11,3,7,95],[12,6,7,120],[13,3,8,130],[14,4,8,150]]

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
	return cargo() < capacity() and affords(PRICES[place][item])

func trade(item: int, buy: bool) -> bool:
	if not allowed(item,buy):
		return false
	var count := 1 if buy else -1
	gold -= PRICES[town()][item] * count
	bag[item] += count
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
