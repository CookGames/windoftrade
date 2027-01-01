extends RefCounted

const TOWNS := ["Trigales", "Pinar", "Villalba", "Puerto Sol", "Isla Sal"]
const POINTS := [Vector2(-56,28),Vector2(-56,-46),Vector2(24,28),Vector2(24,-46),Vector2(98,-46)]
const GOODS := ["Trigo", "Madera", "Tela", "Sal"]
const PRICES := [[4,12,16,14], [10,5,14,12], [9,13,7,15], [8,10,17,9], [13,14,19,4]]
const CAPACITY := 12
const GOAL := 500
const FARE := 10

var gold := 100
var bag: Array[int] = [0,0,0,0]
var pos: Vector2 = POINTS[0]
var island := false

func cargo() -> int:
	return bag[0] + bag[1] + bag[2] + bag[3]

func town() -> int:
	for i in POINTS.size():
		if pos.distance_to(POINTS[i]) <= 6.5:
			return i
	return -1

func on_land(p: Vector2) -> bool:
	if island:
		return p.distance_to(POINTS[4]) < 22
	return p.x >= -101 and p.x <= 41 and absf(p.y)<=85

var obstacles := {}
var delivered := 0
const JOBS := [[1,0,4,36],[2,1,6,56],[3,2,6,60],[4,0,5,85],[0,3,7,90]]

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
	var dest := pos + direction.limit_length() * 5.4 * minf(delta,0.1)
	if clear(Vector2(dest.x,pos.y)):
		pos.x = dest.x
	if clear(Vector2(pos.x,dest.y)):
		pos.y = dest.y

func allowed(item: int, buy: bool) -> bool:
	var place := town()
	if place < 0 or gold >= GOAL or item < 0 or item >= bag.size():
		return false
	if not buy:
		return bag[item] > 0
	return cargo() < CAPACITY and gold >= PRICES[place][item] + (FARE if island else 0)

func trade(item: int, buy: bool) -> bool:
	if not allowed(item,buy):
		return false
	var count := 1 if buy else -1
	gold -= PRICES[town()][item] * count
	bag[item] += count
	return true

func can_sail() -> bool:
	return town() == (4 if island else 3) and gold >= (FARE if island else FARE*2) and gold < GOAL

func sail() -> bool:
	if not can_sail():
		return false
	gold -= FARE
	island = not island
	pos = POINTS[4 if island else 3]
	return true
