extends RefCounted
# Catálogo de equipo: 30 piezas de cada una de las ocho clases.
# Identificadores: 0-99, veinte de cada clase original; 100-149, diez más de
# esas cinco; 150-239, treinta de guantes, pantalones y anillos.
# No reordenes las filas: las partidas guardadas usan esos identificadores.

const KINDS := ["Arma","Casco","Armadura","Botas","Amuleto","Guantes","Pantalones","Anillo"]
# Huecos del personaje. Los dos últimos admiten anillos.
const SLOTS := ["Arma","Casco","Armadura","Botas","Amuleto","Guantes","Pantalones","Anillo I","Anillo II"]
const RING := 7
const PER_KIND := 30
const RARITY := ["Común","Poco común","Raro","Épico","Legendario"]
const COLORS := ["d9dfd6","86dd78","6db8ff","d08cff","ffb13d"]
const SALE := [4,10,26,65,170]
const COST := [90,260,700,1800,4500]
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
	["Lágrima del mar",4,5,5,35,10,0,10],["Estrella del mercader",4,6,0,20,8,8,30],
	# Ampliación: diez piezas más por cada una de las cinco clases anteriores.
	["Vara de peregrino",0,2,0,3,0,1,0],["Hachuela de cocina",0,3,0,0,1,0,0],["Hacha doble de leñador",1,8,0,0,0,0,0],
	["Daga de plata",1,4,0,0,8,0,0],["Báculo de amatista",1,5,0,10,0,0,3],["Hacha del verdugo",2,12,0,0,5,0,0],
	["Mazo de asedio",2,10,3,8,0,0,0],["Espada del juramento",3,15,3,10,0,0,5],["Báculo de tormentas",3,14,0,20,6,3,0],
	["Hacha del dragón",4,23,4,15,8,0,0],
	["Gorro de cocinero",0,0,0,3,0,0,1],["Corona de flores",0,0,0,0,1,0,2],["Turbante del desierto",1,0,1,0,0,2,3],
	["Tricornio",1,1,1,0,2,0,3],["Casco con cuernos",1,2,2,4,0,0,0],["Sombrero de mago",2,2,1,12,5,0,4],
	["Yelmo de justa",2,0,5,6,0,0,0],["Yelmo alado",3,2,5,10,0,6,0],["Máscara de dragón",3,5,4,15,6,0,0],["Halo solar",4,5,6,35,6,0,12],
	["Hábito de monje",0,0,1,5,0,0,1],["Chaleco de pescador",0,0,1,0,0,1,2],["Brigantina",1,0,5,4,0,0,0],
	["Casaca de duelista",1,2,2,0,5,0,0],["Túnica de mago",1,1,2,10,0,0,5],["Coraza de escamas",2,0,8,8,0,0,0],
	["Arnés de gladiador",2,5,4,15,0,0,0],["Armadura de obsidiana",3,5,10,10,5,0,0],["Vestidura solar",3,0,8,30,0,0,15],
	["Coraza del fénix",4,6,13,50,0,5,0],
	["Botas de goma",0,0,0,2,0,1,0],["Mocasines",0,0,0,0,1,1,0],["Botas de montaña",1,0,2,3,0,2,0],
	["Botas forradas",1,0,1,10,0,1,0],["Zapatos de baile",1,0,0,0,3,3,3],["Botas de escamas",2,0,3,8,0,4,0],
	["Botas de duelista",2,3,1,0,5,3,0],["Botas glaciares",3,0,6,15,0,7,0],["Botas de lava",3,5,4,10,4,5,0],["Sandalias aladas",4,2,4,10,6,20,5],
	["Botón de nácar",0,0,0,2,0,0,2],["Campanilla",0,0,0,0,1,1,0],["Llave oxidada",1,0,1,0,0,0,6],
	["Medallón de guardia",1,0,2,8,0,0,0],["Colmillo doble",1,2,0,0,4,0,0],["Ojo de serpiente",2,2,0,0,9,2,0],
	["Cristal de sal",2,0,1,15,0,0,9],["Luna de plata",3,2,2,15,8,4,0],["Sol de bronce",3,5,2,20,0,0,6],["Corazón de gólem",4,4,8,60,0,0,0],
	# Guantes
	["Mitones de lana",0,0,0,3,0,0,0],["Guantes de trabajo",0,1,0,0,0,0,0],["Vendas",0,0,0,0,1,0,0],
	["Guantes de hilo",0,0,0,0,0,1,0],["Manoplas de cocina",0,0,1,0,0,0,0],["Guantes de jardín",0,0,0,0,0,0,2],
	["Puños de cuero",0,1,0,2,0,0,0],["Guantes de pescador",0,0,0,2,0,0,1],["Guantes remendados",0,0,1,0,0,0,1],
	["Guantes de arquero",1,1,0,0,3,0,0],["Brazales de bronce",1,0,2,0,0,0,0],["Guantes de ladrón",1,0,0,0,2,0,4],
	["Guantes de jinete",1,0,0,0,0,3,0],["Manoplas de hierro",1,0,2,4,0,0,0],["Guantes de herrero",1,2,0,4,0,0,0],
	["Guantes de seda",1,0,0,0,0,1,4],["Brazales de cazador",1,2,0,0,2,0,0],
	["Guanteletes de acero",2,0,4,6,0,0,0],["Garras de lobo",2,4,0,0,4,0,0],["Guantes de tahúr",2,0,0,0,0,0,11],
	["Manoplas de oso",2,3,0,14,0,0,0],["Guantes de sombra",2,0,0,0,7,2,0],["Brazales de cobra",2,3,0,0,3,3,0],
	["Guantes de minero",2,0,3,0,0,0,6],
	["Guanteletes de Fragua",3,6,5,0,0,0,0],["Garras del espectro",3,4,0,0,9,3,0],["Guantes del alquimista",3,0,0,25,0,0,12],
	["Puños del gólem",3,0,7,25,0,0,0],
	["Manos del titán",4,9,8,25,0,0,0],["Toque de Midas",4,4,4,0,0,0,28],
	# Pantalones
	["Calzones de lino",0,0,0,3,0,0,0],["Pantalón de faena",0,0,1,0,0,0,0],["Bombachos",0,0,0,0,0,1,0],
	["Pantalón de paño",0,0,0,4,0,0,0],["Falda de lana",0,0,0,2,0,0,1],["Pantalón corto",0,0,0,0,0,2,0],
	["Calzas a rayas",0,0,0,0,0,0,2],["Pantalón de pana",0,0,1,2,0,0,0],["Peto vaquero",0,0,1,0,0,0,1],
	["Calzas de cuero",1,0,2,0,0,0,0],["Pantalón de jinete",1,0,0,0,0,4,0],["Pantalón de marinero",1,0,0,0,0,1,4],
	["Calzas acolchadas",1,0,1,10,0,0,0],["Pantalón de cazador",1,1,1,0,2,0,0],["Quijotes de bronce",1,0,3,0,0,0,0],
	["Falda de batalla",1,2,0,4,0,0,0],["Pantalón con bolsillos",1,0,0,0,0,0,6],
	["Quijotes de acero",2,0,5,8,0,0,0],["Pantalón de pieles",2,0,2,18,0,0,0],["Calzas de sombra",2,0,0,0,5,4,0],
	["Calzas de escamas",2,0,4,0,0,2,0],["Pantalón de pirata",2,2,0,0,0,0,9],["Calzas de malla",2,0,6,0,0,0,0],
	["Pantalón del viento",2,0,0,0,0,7,0],
	["Quijotes del centinela",3,0,8,22,0,0,0],["Calzas del espectro",3,3,0,0,7,5,0],["Pantalón del magnate",3,0,3,0,0,0,18],
	["Quijotes de obsidiana",3,5,7,0,0,0,0],
	["Quijotes del dragón",4,7,10,30,0,0,0],["Calzas de la aurora",4,0,5,20,0,10,10],
	# Anillos
	["Aro de madera",0,0,0,2,0,0,0],["Anillo de hueso",0,1,0,0,0,0,0],["Anillo de cuerda",0,0,0,0,0,1,0],
	["Anillo de cristal",0,0,0,0,1,0,0],["Anillo de latón",0,0,1,0,0,0,0],["Anillo de trébol",0,0,0,0,0,0,2],
	["Anillo de coral",0,0,0,1,0,0,1],["Anillo de barro",0,0,0,3,0,0,0],["Anillo de plomo",0,0,1,1,0,0,0],
	["Anillo de plata",1,0,0,6,0,0,0],["Anillo de jade",1,0,0,0,0,0,4],["Anillo de rubí",1,2,0,0,0,0,0],
	["Anillo de zafiro",1,0,2,0,0,0,0],["Anillo de topacio",1,0,0,0,0,2,0],["Anillo de ónice",1,0,0,0,3,0,0],
	["Anillo de ámbar",1,0,0,4,0,0,2],["Anillo del escudero",1,1,1,0,0,0,0],
	["Sello del capitán",2,2,1,5,0,0,0],["Anillo de la víbora",2,2,0,0,4,0,0],["Anillo del mercader",2,0,0,0,0,0,9],
	["Anillo del roble",2,0,0,18,0,0,0],["Anillo del halcón",2,0,0,0,3,3,0],["Anillo del lobo",2,3,0,6,0,0,0],
	["Anillo del faro",2,0,2,0,0,0,5],
	["Anillo del eclipse",3,4,0,0,6,0,0],["Anillo del océano",3,0,3,22,0,0,0],["Anillo del trueno",3,3,0,0,2,5,0],
	["Anillo de la fortuna",3,0,0,0,0,0,17],
	["Anillo del rey",4,6,4,20,0,0,5],["Anillo del infinito",4,4,0,15,6,6,0]
]

# Clase de la pieza, que coincide con su hueco salvo en el segundo anillo.
static func kind_of(id: int) -> int:
	return int(id/20) if id<100 else int((id-100)/10) if id<150 else 5+int((id-150)/PER_KIND)

# Posición dentro de su clase, de 0 a 29. Determina el modelo.
static func index_of(id: int) -> int:
	return id%20 if id<100 else 20+id%10 if id<150 else (id-150)%PER_KIND

static func accepts(slot: int, id: int) -> bool:
	return id>=0 and id<ITEMS.size() and kind_of(id)==mini(slot,RING)

const ICON := 96
const ICON_COLUMNS := 16
static var icons := {}

static func icon(id: int) -> Texture2D:
	if not icons.has(id):
		var texture := AtlasTexture.new()
		texture.atlas = preload("res://armas/iconos.png")
		texture.region = Rect2(Vector2(id%ICON_COLUMNS,int(id/ICON_COLUMNS))*ICON,Vector2.ONE*ICON)
		icons[id] = texture
	return icons[id]

static func title(id: int) -> String:
	return ITEMS[id][0]

static func rarity(id: int) -> int:
	return ITEMS[id][1]

static func color(id: int) -> Color:
	return Color(COLORS[rarity(id)])

# El color de la rareza, oscuro para leerse sobre pergamino.
static func ink(id: int) -> Color:
	return [Color("5b4a3a"),Color("2f7a1f"),Color("1f5f9e"),Color("7d2fae"),Color("b35600")][rarity(id)]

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
	return COST[rarity(id)]+(index_of(id)%20)*8

# Cada población ofrece una pieza fija de cada clase, hasta rareza Raro.
static func stock(town: int) -> Array[int]:
	var list: Array[int] = []
	for kind in KINDS.size():
		var options := range(ITEMS.size()).filter(func(id): return kind_of(id)==kind and index_of(id)>0 and rarity(id)<=2)
		list.append(options[(town*4+kind*5)%options.size()])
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
