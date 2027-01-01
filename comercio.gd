extends RefCounted

const TOWNS := ["Trigales", "Pinar", "Villalba", "Puerto Sol", "Isla Sal"]
const POINTS := [Vector2(87,138), Vector2(199,82), Vector2(199,194), Vector2(311,138), Vector2(407,186)]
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
		if pos.distance_to(POINTS[i]) <= 18:
			return i
	return -1

static func project(tile: Vector2) -> Vector2:
	return Vector2(174,276) + Vector2(32*(tile.x-tile.y),16*(tile.x+tile.y))

static func grid(point: Vector2) -> Vector2:
	var d := point - Vector2(174,276)
	return Vector2(d.y/32 + d.x/64,d.y/32 - d.x/64)

func on_land(p: Vector2) -> bool:
	var tile := grid(p*2)
	if island:
		return absf(tile.x-13)<2.35 and absf(tile.y+7)<2.35
	return tile.x < 8.35

func walk(direction: Vector2, delta: float) -> void:
	var dest := (pos + direction.limit_length() * 54 * minf(delta,0.1)).clamp(Vector2(8,39),Vector2(472,244))
	if on_land(Vector2(dest.x,pos.y)):
		pos.x = dest.x
	if on_land(Vector2(pos.x,dest.y)):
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
