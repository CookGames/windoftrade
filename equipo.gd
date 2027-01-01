extends RefCounted
# Catálogo de equipo. El identificador de una pieza es ranura*20 + posición.
# No reordenes las filas: las partidas guardadas usan esos identificadores.

const SLOTS := ["Arma","Casco","Armadura","Botas","Amuleto"]
const PER_SLOT := 20
const RARITY := ["Común","Poco común","Raro","Épico","Legendario"]
const COLORS := ["d9dfd6","86dd78","6db8ff","d08cff","ffb13d"]
const SALE := [8,22,60,150,400]
const COST := [45,120,320,800,2000]
const WEIGHTS := [60.0,26.0,10.0,3.2,0.6]
# Columnas de bonificación, en el mismo orden que cada fila.
const STATS := ["ATQ","DEF","VIDA","CRÍT","VEL","SUERTE"]
enum { ATTACK, DEFENSE, LIFE, CRIT, SPEED, LUCK }

# [nombre, rareza, ataque, defensa, vida, crítico %, velocidad %, suerte]
const ITEMS := [
	# Armas
	["Daga",0,1,0,0,2,0,0],["Garrote",0,3,0,0,0,0,0],["Hoz de labrador",0,2,0,0,0,0,3],
	["Cuchillo de caza",0,2,0,0,4,0,0],["Hacha de leña",0,4,0,0,0,0,0],["Espada",0,5,0,0,0,0,0],
	["Lanza de guardia",1,6,1,0,0,0,0],["Estoque",1,5,0,0,6,0,0],["Maza de hierro",1,7,0,5,0,0,0],
	["Machete de contrabando",1,6,0,0,0,0,5],["Cimitarra",1,6,0,0,0,3,0],
	["Sable real",2,11,0,0,0,0,0],["Hacha de guerra",2,10,0,12,0,0,0],["Puñal de sombras",2,8,0,0,12,0,0],
	["Arpón de Caleta",2,9,2,0,0,0,6],
	["Espadón del valle",3,16,0,15,0,0,0],["Colmillo de plata",3,13,0,0,14,4,0],["Martillo de Fragua",3,15,5,0,0,0,0],
	["Filo del viento",4,20,0,0,15,8,0],["Sol de Trigales",4,24,0,25,0,0,10],
	# Cascos
	["Gorro de lana",0,0,0,5,0,0,0],["Sombrero de paja",0,0,0,0,0,0,3],["Capucha raída",0,0,0,0,2,0,0],
	["Pañuelo de camino",0,0,0,0,0,2,0],["Casco de cuero",0,0,1,0,0,0,0],["Cofia acolchada",0,0,1,4,0,0,0],
	["Casco de hierro",1,0,2,0,0,0,0],["Capucha de cazador",1,1,1,0,4,0,0],["Gorra de capitán",1,0,1,0,0,0,6],
	["Yelmo de guardia",1,0,2,8,0,0,0],["Diadema ligera",1,0,1,0,0,4,0],
	["Yelmo de acero",2,0,4,10,0,0,0],["Máscara de lobo",2,3,2,0,6,0,0],["Casco de minero",2,0,3,0,0,0,9],
	["Cresta de jabalí",2,2,2,18,0,0,0],
	["Yelmo del centinela",3,0,6,20,0,0,0],["Capucha del espectro",3,4,3,0,10,4,0],["Corona de mercader",3,0,3,12,0,0,16],
	["Corona del valle",4,4,7,30,0,0,8],["Yelmo del ogro rey",4,7,9,25,0,0,0],
	# Armaduras
	["Camisa",0,0,1,0,0,0,0],["Chaleco de viaje",0,0,1,0,0,2,0],["Túnica gruesa",0,0,1,8,0,0,0],
	["Delantal de herrero",0,1,1,0,0,0,0],["Jubón remendado",0,0,2,0,0,0,0],["Cuero",0,0,3,0,0,0,0],
	["Cuero tachonado",1,0,4,0,0,0,0],["Chaquetón marinero",1,0,3,0,0,0,5],["Peto de cazador",1,1,3,0,4,0,0],
	["Gambesón",1,0,3,14,0,0,0],["Coraza ligera",1,0,3,0,0,4,0],
	["Cota de malla",2,0,7,0,0,0,0],["Pieles de lobo",2,2,5,12,0,0,0],["Manto de seda",2,0,4,0,6,6,0],
	["Peto de bandido",2,3,5,0,0,0,7],
	["Armadura de placas",3,0,11,20,0,0,0],["Manto del espectro",3,3,7,0,10,6,0],["Coraza de Cantera",3,0,9,40,0,0,0],
	["Égida del valle",4,0,15,45,0,0,0],["Armadura del dragón",4,8,12,30,6,0,0],
	# Botas
	["Sandalias",0,0,0,0,0,2,0],["Zuecos",0,0,1,0,0,0,0],["Botas de labranza",0,0,0,6,0,0,0],
	["Alpargatas",0,0,0,0,0,3,0],["Botas de cuero",0,0,1,0,0,1,0],["Polainas",0,0,1,3,0,0,0],
	["Botas de caminante",1,0,1,0,0,5,0],["Botas de guardia",1,0,2,6,0,0,0],["Botas de grumete",1,0,1,0,0,2,4],
	["Botas de acecho",1,0,0,0,4,4,0],["Espuelas",1,2,0,0,0,4,0],
	["Botas de mensajero",2,0,1,0,0,9,0],["Grebas de acero",2,0,4,12,0,0,0],["Botas de sombra",2,0,2,0,8,5,0],
	["Botas de buscador",2,0,2,0,0,4,10],
	["Grebas del coloso",3,2,7,25,0,0,0],["Botas de tormenta",3,3,3,0,6,11,0],["Botas de contrabandista",3,0,3,0,0,8,16],
	["Pasos del viento",4,4,5,0,8,16,0],["Grebas del titán",4,5,10,40,0,4,0],
	# Amuletos
	["Cordón trenzado",0,0,0,4,0,0,0],["Trébol seco",0,0,0,0,0,0,4],["Diente de lobo",0,1,0,0,0,0,0],
	["Cuenta de vidrio",0,0,0,0,3,0,0],["Medalla gastada",0,0,1,0,0,0,1],["Concha de Isla Sal",0,0,0,3,0,1,0],
	["Anillo de cobre",1,2,0,0,0,0,0],["Herradura",1,0,0,0,0,0,9],["Ojo de araña",1,0,0,0,7,0,0],
	["Colgante de miel",1,0,0,15,0,0,0],["Pluma de gaviota",1,0,0,0,0,5,0],
	["Sello de bandido",2,3,0,0,5,0,4],["Corazón de roble",2,0,2,25,0,0,0],["Moneda doble",2,0,0,0,0,0,18],
	["Runa de hueso",2,4,2,0,0,0,0],
	["Ámbar antiguo",3,3,3,30,0,0,0],["Ojo de la tormenta",3,4,0,0,14,5,0],["Brújula dorada",3,0,2,0,0,7,22],
	["Lágrima del mar",4,5,5,35,10,0,10],["Estrella del mercader",4,6,0,20,8,8,30]
]

static func slot_of(id: int) -> int:
	return int(id/PER_SLOT)

static func title(id: int) -> String:
	return ITEMS[id][0]

static func rarity(id: int) -> int:
	return ITEMS[id][1]

static func color(id: int) -> Color:
	return Color(COLORS[rarity(id)])

static func bonus(id: int, stat: int) -> int:
	return ITEMS[id][2+stat] if id>=0 else 0

static func describe(id: int) -> String:
	var parts := PackedStringArray()
	for stat in STATS.size():
		if bonus(id,stat)>0:
			parts.append("+%d%s %s" % [bonus(id,stat),"%" if stat in [CRIT,SPEED] else "",STATS[stat]])
	return "  ".join(parts)

static func sale(id: int) -> int:
	return SALE[rarity(id)]

static func cost(id: int) -> int:
	return COST[rarity(id)]+(id%PER_SLOT)*5

# Cada población ofrece una pieza fija por ranura, hasta rareza Raro.
static func stock(town: int) -> Array[int]:
	var list: Array[int] = []
	for slot in SLOTS.size():
		list.append(slot*PER_SLOT+1+(town*3+slot*(5+2*int(town/14)))%14)
	return list

# pool limita el sorteo a las piezas propias de un monstruo.
static func roll(rng: RandomNumberGenerator, rank: int, luck: int, minimum := 0, pool := []) -> int:
	var total := 0.0
	var weights := []
	var candidates: Array = pool.filter(func(id): return rarity(id)>=minimum)
	if candidates.is_empty():
		candidates = range(ITEMS.size())
	for tier in WEIGHTS.size():
		var weight: float = 0.0 if tier<minimum or not candidates.any(func(id): return rarity(id)==tier) else WEIGHTS[tier]*(1.0+tier*(0.25*(rank-1)+luck/100.0))
		weights.append(weight)
		total += weight
	var pick := rng.randf()*total
	var chosen: int = rarity(candidates[0])
	for tier in weights.size():
		if weights[tier]<=0:
			continue
		chosen = tier
		pick -= weights[tier]
		if pick<0:
			break
	var options := []
	for id in candidates:
		if rarity(id)==chosen:
			options.append(id)
	return options[rng.randi_range(0,options.size()-1)]
