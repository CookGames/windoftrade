extends RefCounted

const LOOT := ["Colmillo","Insignia"]
const VALUE := [12,20]
const NAMES := [["Daga","Espada","Sable real"],["Camisa","Cuero","Cota de malla"]]
const COST := [[0,70,185],[0,55,145]]
const BONUS := [[0,5,11],[0,3,7]]
var level := 1
var xp := 0
var hp := 60
var owned := [0,0]
var equipped := [0,0]
var loot := [0,0]
var kills := 0
var earned := 0

func max_hp() -> int:
	return 60+(level-1)*10

func power() -> int:
	return 10+2*(level-1)+BONUS[0][equipped[0]]

func defense() -> int:
	return int(level/2)+BONUS[1][equipped[1]]

func required() -> int:
	return 40+20*(level-1)

func reward(kind: int) -> int:
	var gain := 20+kind*10
	xp += gain
	kills += 1
	loot[kind] += 1
	while xp>=required():
		xp -= required()
		level += 1
		hp = max_hp()
	return gain

func price() -> int:
	return loot[0]*VALUE[0]+loot[1]*VALUE[1]

func sell(game) -> int:
	if game.town()<0:
		return 0
	var total := price()
	game.gold += total
	earned += total
	loot = [0,0]
	return total

func can_upgrade(game, slot: int) -> bool:
	var next: int = owned[slot]+1
	return game.town()>=0 and next<NAMES[slot].size() and game.gold >= COST[slot][next]+(game.FARE if game.island else 0)

func upgrade(game, slot: int) -> bool:
	if not can_upgrade(game,slot):
		return false
	owned[slot] += 1
	game.gold -= COST[slot][owned[slot]]
	equipped[slot] = owned[slot]
	return true

func cycle(slot: int) -> void:
	equipped[slot] = (equipped[slot]+1)%(owned[slot]+1)
