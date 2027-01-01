extends RefCounted

const Gear = preload("res://equipo.gd")
# Un trofeo común por monstruo y, a continuación, uno raro por monstruo.
const LOOT := ["Colmillo","Insignia","Cuerno","Seda","Hueso","Maza de ogro",
	"Escama","Bolsita de duende","Aguijón","Zarpa de oso","Ectoplasma","Núcleo de piedra","Escama de dragón",
	"Piel plateada","Mapa robado","Colmillo dorado","Glándula venenosa","Cráneo tallado","Anillo de ogro",
	"Corona de cobra","Pepita de oro","Caparazón negro","Miel ancestral","Lágrima espectral","Rubí de gólem","Corazón de dragón"]
const VALUE := [5,8,6,7,10,28,6,9,8,13,14,36,120,22,32,26,30,42,88,24,48,34,48,56,120,360]
const KINDS := 13
const RARE_CHANCE := 0.1

const STATS := ["Fuerza","Vitalidad","Resistencia","Destreza","Suerte"]
const STAT_HELP := ["+2 de ataque","+12 de vida máxima","+1 de defensa","+2% crítico, +1% velocidad","+4 de suerte: más y mejor equipo"]
const POINTS_PER_LEVEL := 2

const TAVERN := ["Mochila más grande","Baúl de equipo","Guiso del tabernero","Historias de veteranos","Atajos del valle"]
const TAVERN_HELP := ["+4 de carga comercial","+6 huecos para equipo","+10 de vida máxima","+10% de experiencia","+4% de velocidad"]
const TAVERN_COST := [[200,450,900,1600,2800],[150,350,700,1300],[180,400,800,1500,2600],[250,550,1100,2000],[200,480,1000,1900]]

var level := 1
var xp := 0
var hp := 60
var stats: Array[int] = [0,0,0,0,0]
var equipped: Array[int] = [0,-1,40,-1,-1,-1,-1,-1,-1]
var gear: Array[int] = []
var tavern: Array[int] = [0,0,0,0,0]
var loot: Array[int] = []
var kills := 0
var earned := 0
var rng := RandomNumberGenerator.new()

func _init() -> void:
	loot.resize(LOOT.size())

func sum(stat: int) -> int:
	var total := 0
	for id in equipped:
		total += Gear.bonus(id,stat)
	return total

func max_hp() -> int:
	return 60+(level-1)*10+stats[1]*12+tavern[2]*10+sum(Gear.LIFE)

func power() -> int:
	return 10+2*(level-1)+stats[0]*2+sum(Gear.ATTACK)

func defense() -> int:
	return int(level/2)+stats[2]+sum(Gear.DEFENSE)

func crit() -> int:
	return mini(60,5+stats[3]*2+sum(Gear.CRIT))

func speed() -> int:
	return mini(50,stats[3]+tavern[4]*4+sum(Gear.SPEED))

func luck() -> int:
	return stats[4]*4+sum(Gear.LUCK)

func required() -> int:
	var step := level-1
	return 120+110*step+45*step*step

func points() -> int:
	var spent := 0
	for value in stats:
		spent += value
	return (level-1)*POINTS_PER_LEVEL-spent

func improve(stat: int) -> bool:
	if points()<=0:
		return false
	var before := max_hp()
	stats[stat] += 1
	hp += max_hp()-before
	return true

# Los enemigos demasiado débiles para el nivel del jugador enseñan menos.
func learning(rank: int) -> float:
	return clampf(1.0-0.12*(level-rank*4),0.15,1.0)

func reward(kind: int, experience: int, rank := 1) -> int:
	var gain := maxi(1,int(experience*learning(rank)*(1+tavern[3]/10.0)))
	xp += gain
	kills += 1
	loot[kind] += 1
	while xp>=required():
		xp -= required()
		level += 1
		hp = max_hp()
	return gain

# Trofeo raro propio del monstruo, o -1.
func rare(kind: int) -> int:
	if rng.randf()>=RARE_CHANCE*(1.0+luck()/100.0):
		return -1
	loot[KINDS+kind] += 1
	return KINDS+kind

# Dos de cada tres piezas salen de las propias del monstruo.
# Devuelve la pieza que suelta un enemigo, o -1.
func drop(chance: float, rank: int, minimum := 0, pool := []) -> int:
	if rng.randf()>=chance*(1.0+luck()/100.0):
		return -1
	return Gear.roll(rng,rank,luck(),minimum,pool if rng.randf()<0.67 else [])

func price() -> int:
	var total := 0
	for i in loot.size():
		total += loot[i]*VALUE[i]
	return total

func carried() -> String:
	var parts := PackedStringArray()
	for i in range(loot.size()-1,-1,-1):
		if loot[i]>0:
			parts.append("%d %s" % [loot[i],LOOT[i]])
	if parts.size()>4:
		return ", ".join(parts.slice(0,4))+" y más"
	return ", ".join(parts)

func sell(game) -> int:
	if game.town()<0:
		return 0
	var total := price()
	game.gold += total
	earned += total
	loot.fill(0)
	return total

func room() -> int:
	return 20+tavern[1]*6

func full() -> bool:
	return gear.size()>=room()

# Hueco donde iría la pieza: los anillos prefieren uno libre.
func slot_for(id: int, wanted := -1) -> int:
	if Gear.accepts(wanted,id):
		return wanted
	var kind: int = Gear.kind_of(id)
	return kind+1 if kind==Gear.RING and equipped[kind]>=0 and equipped[kind+1]<0 else kind

# Guarda una pieza. Se equipa sola si su ranura está libre.
func take(id: int) -> bool:
	var slot := slot_for(id)
	if equipped[slot]<0:
		equipped[slot] = id
		return true
	if full():
		return false
	gear.append(id)
	return true

func unequip(slot: int) -> bool:
	if equipped[slot]<0 or full():
		return false
	gear.append(equipped[slot])
	equipped[slot] = -1
	hp = mini(hp,max_hp())
	return true

func equip(index: int, wanted := -1) -> void:
	if index<0 or index>=gear.size():
		return
	var id := gear[index]
	var slot := slot_for(id,wanted)
	var previous := equipped[slot]
	equipped[slot] = id
	if previous>=0:
		gear[index] = previous
	else:
		gear.remove_at(index)
	hp = mini(hp,max_hp())

func sell_gear(game, index: int) -> bool:
	if game.town()<0 or index<0 or index>=gear.size():
		return false
	game.gold += Gear.sale(gear[index])
	earned += Gear.sale(gear[index])
	gear.remove_at(index)
	return true

func can_buy_gear(game, id: int) -> bool:
	return game.town()>=0 and id in Gear.stock(game.town()) and game.affords(Gear.cost(id)) and (not full() or equipped[slot_for(id)]<0)

func buy_gear(game, id: int) -> bool:
	if not can_buy_gear(game,id):
		return false
	game.gold -= Gear.cost(id)
	return take(id)

func tavern_cost(upgrade: int) -> int:
	return -1 if tavern[upgrade]>=TAVERN_COST[upgrade].size() else TAVERN_COST[upgrade][tavern[upgrade]]

func can_improve_tavern(game, upgrade: int) -> bool:
	return game.town()>=0 and tavern_cost(upgrade)>=0 and game.affords(tavern_cost(upgrade))

func improve_tavern(game, upgrade: int) -> bool:
	if not can_improve_tavern(game,upgrade):
		return false
	game.gold -= tavern_cost(upgrade)
	var before := max_hp()
	tavern[upgrade] += 1
	hp += max_hp()-before
	return true
