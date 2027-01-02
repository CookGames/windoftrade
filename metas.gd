extends RefCounted
# Logros con premio y títulos del jugador.

# Texto, explicación, medida, cantidad y premio en oro. Los nuevos se añaden al final:
# la partida guarda su posición.
const LIST := [
	["Caminante","Visita 5 ciudades","visits",5,100],
	["Trotamundos","Visita las 15 ciudades","visits",15,600],
	["Primeras ventas","Vende 100 unidades en los mercados","sold",100,150],
	["Buen negocio","Vende 1000 unidades en los mercados","sold",1000,800],
	["Imperio comercial","Vende 5000 unidades en los mercados","sold",5000,3000],
	["De confianza","Completa 5 encargos","jobs",5,200],
	["Imprescindible","Completa 25 encargos","jobs",25,1000],
	["Leyenda del tablón","Completa 100 encargos","jobs",100,4000],
	["Veloz como el viento","Entrega 10 paquetes urgentes","express",10,800],
	["Cazador","Derrota a 25 monstruos","kills",25,150],
	["Exterminador","Derrota a 200 monstruos","kills",200,1000],
	["Azote del valle","Derrota a 1000 monstruos","kills",1000,4000],
	["Matagigantes","Derrota a un jefe","bosses",1,300],
	["Terror de los jefes","Derrota a 10 jefes","bosses",10,2000],
	["Aprendiz","Alcanza el nivel 5","level",5,200],
	["Veterano","Alcanza el nivel 12","level",12,1000],
	["Héroe del valle","Alcanza el nivel 20","level",20,3000],
	["Hogar, dulce hogar","Compra una casa","house",1,300],
	["Gran taller","Lleva tu taller al nivel 5","workshop",5,4000],
	["Fundador","Funda tu propia ciudad","city",1,300],
	["Gobernador","Ayuntamiento de tu ciudad al nivel 5","hall",5,3000],
	["Vecino ilustre","Alcanza la fama máxima en una ciudad","fame",1,1000],
	["Famoso en el valle","Fama máxima en 5 ciudades","fame",5,4000],
	["Bolsa llena","Reúne 5000 de oro","gold",5000,300],
	["Fortuna","Reúne 50000 de oro","gold",50000,3000],
	["Pieza de leyenda","Ponte una pieza legendaria","legendary",1,1000],
	["Impulso local","Haz que una ciudad llegue a villa","villas",1,500],
	["Valle próspero","Haz que 5 ciudades lleguen a villa","villas",5,3000],
	["Gran urbanista","Haz que una llegue a gran ciudad","capitals",1,4000],
	["En ruta","Compra tu propia caravana","caravan",1,500],
	["Ruta de oro","Gana 10000 de oro con tu caravana","hauled",10000,3000]]
# Logros necesarios para cada título.
const TITLES := [[0,"Buhonero"],[3,"Vendedor ambulante"],[7,"Mercader"],[12,"Mercader respetado"],[18,"Maestre del gremio"],[24,"Gran Mercader"]]

var counts := {"sold":0,"jobs":0,"express":0,"bosses":0}
var visited: Array[int] = []
var reached: Array[int] = []
var claimed: Array[int] = []

func count(what: String, amount := 1) -> void:
	counts[what] += amount

func visit(town: int) -> void:
	if not town in visited:
		visited.append(town)

func progress(game, what: String) -> int:
	match what:
		"visits": return visited.size()
		"jobs": return counts.jobs+counts.express+game.delivered
		"kills": return game.rpg.kills
		"level": return game.rpg.level
		"house": return int(game.home.owned())
		"workshop": return game.home.level
		"city": return int(game.city.founded())
		"hall": return game.city.levels[0]
		"fame": return range(15).filter(func(i): return game.jobs.rank(i)>=5).size()
		"gold": return game.gold
		"caravan": return int(game.caravan.owned())
		"hauled": return maxi(0,game.caravan.earned)
		"villas": return grown(game,2)
		"capitals": return grown(game,4)
		"legendary": return game.rpg.equipped.filter(func(id): return id>=0 and game.rpg.Gear.rarity(id)==4).size()
	return counts[what]

# Ciudades que han llegado a una etapa, con la propia.
func grown(game, stage: int) -> int:
	return range(15).filter(func(i): return game.towns.stage(i)>=stage).size()+int(game.city.founded() and game.city.stage()>=stage)

# Apunta los logros recién alcanzados y los devuelve. Una vez alcanzado, no se pierde.
func check(game) -> Array[int]:
	var fresh: Array[int] = []
	for i in LIST.size():
		if not i in reached and progress(game,LIST[i][2])>=LIST[i][3]:
			reached.append(i)
			fresh.append(i)
	return fresh

func claim(game, index: int) -> bool:
	if not index in reached or index in claimed:
		return false
	claimed.append(index)
	game.gold += LIST[index][4]
	return true

func pending() -> int:
	return reached.size()-claimed.size()

func title() -> String:
	return TITLES.filter(func(t): return reached.size()>=t[0])[-1][1]

# Lo que falta para el siguiente título, o vacío.
func upcoming() -> String:
	for row in TITLES:
		if reached.size()<row[0]:
			return "%s, con %d" % [row[1],row[0]]
	return ""

# Primero lo que se puede cobrar, luego lo pendiente y al final lo cobrado.
func order() -> Array:
	var list := range(LIST.size())
	var group := func(i): return 2 if i in claimed else 0 if i in reached else 1
	list.sort_custom(func(a,b): return group.call(a)*100+a<group.call(b)*100+b)
	return list

func data() -> Dictionary:
	return {"counts":counts.duplicate(),"visited":visited.duplicate(),"reached":reached.duplicate(),"claimed":claimed.duplicate()}

func restore(saved) -> bool:
	if not saved is Dictionary:
		return false
	if saved.is_empty():
		return true
	if not saved.get("counts") is Dictionary:
		return false
	for what in counts:
		var value = saved.counts.get(what)
		if typeof(value) not in [TYPE_INT,TYPE_FLOAT] or value<0:
			return false
		counts[what] = int(value)
	for row in [["visited",visited,15],["reached",reached,LIST.size()],["claimed",claimed,LIST.size()]]:
		if not saved.get(row[0]) is Array:
			return false
		for value in saved[row[0]]:
			if typeof(value) not in [TYPE_INT,TYPE_FLOAT] or value<0 or value>=row[2] or int(value) in row[1]:
				return false
			row[1].append(int(value))
	return claimed.all(func(i): return i in reached)
