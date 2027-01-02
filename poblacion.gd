extends RefCounted
# Habitantes de cada pueblo. Crecen con el comercio y nunca bajan. Son de cada partida.

const STAGES := ["Aldea","Pueblo","Villa","Ciudad","Gran ciudad"]
# Habitantes con los que empieza cada etapa.
const NEEDS := [200,400,800,1600,3000]
const START := 200.0
const MOST := 9999.0
# Habitantes que atrae cada unidad comprada o vendida por el jugador y cada encargo.
const TRADE := 1.0
const JOB := 8.0
# Por unidad: mercaderes del mundo, clientes del mostrador.
const TRADER := 0.02
const COUNTER := 0.1
# Por unidad que vende la caravana del jugador.
const CARAVAN := 0.2
# Por etapa: bajan menos los precios al vender y llegan más clientes al mostrador.
const STEADY := 0.1
const BUSTLE := 0.15

var people: Array[float] = []
# Producto propio revendido en su mismo pueblo: volver a comprarlo no atrae a nadie.
var returned: Array[int] = []
# Pueblos que acaban de cambiar de etapa.
var news: Array[int] = []

func _init() -> void:
	people.resize(15)
	people.fill(START)
	returned.resize(15)
	returned.fill(0)

static func stage_for(amount: float) -> int:
	return maxi(0,NEEDS.filter(func(need): return amount>=need).size()-1)

func stage(town: int) -> int:
	return stage_for(people[town])

func grow(town: int, amount: float) -> void:
	var before := stage(town)
	people[town] = minf(MOST,people[town]+amount)
	if stage(town)>before and not town in news:
		news.append(town)

# Una unidad comprada o vendida por el jugador. own: es el producto del pueblo.
func traded(town: int, own: bool, buy: bool, event: bool) -> void:
	if own and not buy:
		returned[town] = mini(99,returned[town]+1)
	elif own and returned[town]>0:
		returned[town] -= 1
	else:
		grow(town,TRADE*(2 if event else 1))

# Lo que baja el precio cada unidad vendida.
func steadiness(town: int) -> float:
	return 1.0-STEADY*stage(town)

static func describe(amount: float) -> String:
	return "%s  ·  %d habitantes" % [STAGES[stage_for(amount)],int(amount)]

# Lo que falta para la etapa siguiente.
static func goal(amount: float) -> String:
	var now := stage_for(amount)
	return "%d habitantes. %s con %d." % [int(amount),STAGES[now+1],NEEDS[now+1]] if now+1<NEEDS.size() else "%d habitantes. Etapa máxima." % int(amount)

func data() -> Dictionary:
	return {"people":people.map(func(v): return snappedf(v,0.01)),"returned":returned.duplicate()}

func restore(saved) -> bool:
	if not saved is Dictionary:
		return false
	if saved.is_empty():
		return true
	for field in ["people","returned"]:
		if not saved.get(field) is Array or saved[field].size()!=15:
			return false
		for value in saved[field]:
			if typeof(value) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(value) or value<0:
				return false
	for i in 15:
		people[i] = clampf(saved.people[i],START,MOST)
		returned[i] = int(saved.returned[i])
	return true
