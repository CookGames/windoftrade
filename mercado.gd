extends RefCounted
# Precios de venta que cambian: bajan al vender, se recuperan con el tiempo y suben con los sucesos.

# Bajada por unidad vendida y bajada máxima, como fracción del precio habitual.
const DROP := 0.02
const DEEPEST := 0.5
# Recuperación por segundo: el equivalente a cuatro unidades por minuto.
const RECOVERY := 0.08/60
# Cada tramo de tiempo puede traer un suceso, que dura el tramo entero.
const SPAN := 600
const CHANCE := 0.6
enum { SCARCITY, FAIR }
const RISE := [1.6,1.25]
# Con lluvia, el trigo y la sal se mojan y los barcos no pescan: se pagan más.
const WET := [0,3,7]
const WET_RISE := 1.2
# La ciudad propia va detrás de los quince pueblos.
const OWN := 15
const ITEMS := 8

# Bajada actual de cada venta reciente: {Vector2i(lugar,producto): fracción}.
var sold := {}
var stamp := 0.0
# Suceso en curso: {kind,place,item,slot}, o vacío.
var event := {}
var slot := -1
# La fija clima.gd. No se guarda.
var raining := false

func advance(now: float, main: Array) -> void:
	now = floorf(now)
	var back := maxf(0,now-stamp)*RECOVERY
	stamp = now
	for key in sold.keys():
		sold[key] -= back
		if sold[key]<=0.0001:
			sold.erase(key)
	if int(now/SPAN)!=slot:
		slot = int(now/SPAN)
		event = happening(slot,main)

# Depende solo de la hora: cerrar y abrir el juego no cambia el suceso.
static func happening(when: int, main: Array) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("mercado%d" % when)
	if rng.randf()>=CHANCE:
		return {}
	var place := rng.randi_range(0,main.size()-1)
	# Nunca escasea lo que produce el propio pueblo.
	var item: int = (main[place]+rng.randi_range(1,ITEMS-1))%ITEMS
	return {"kind":SCARCITY if rng.randf()<0.6 else FAIR,"place":place,"item":item,"slot":when}

func minutes_left() -> int:
	return maxi(1,ceili(((slot+1)*SPAN-stamp)/60.0))

func fall(place: int, item: int) -> float:
	return sold.get(Vector2i(place,item),0.0)

func sell(place: int, item: int, drop: float) -> void:
	sold[Vector2i(place,item)] = minf(DEEPEST,fall(place,item)+drop)

# Recuperación de un solo producto durante unos segundos.
func ease(place: int, item: int, seconds: float) -> void:
	sold[Vector2i(place,item)] = maxf(0,fall(place,item)-seconds*RECOVERY)

# Si el suceso en curso sube ese producto en ese pueblo.
func hot(place: int, item: int, main: Array) -> bool:
	return not event.is_empty() and event.place==place and main[place]!=item and (event.kind==FAIR or event.item==item)

# Proporción sobre el precio habitual de ese lugar.
func factor(place: int, item: int, main: Array) -> float:
	var rise := 1.0
	if hot(place,item,main):
		rise = RISE[event.kind]
	# Como los sucesos, nunca afecta a lo que produce el propio pueblo.
	if raining and place<main.size() and main[place]!=item and item in WET:
		rise *= WET_RISE
	return rise*(1-fall(place,item))

func data() -> Dictionary:
	var list := []
	for key in sold:
		list.append([key.x,key.y,snappedf(sold[key],0.0001)])
	return {"sold":list,"stamp":stamp}

# Lo que no sea válido se ignora: solo se pierde una bajada temporal de precios.
func restore(saved) -> void:
	sold.clear()
	stamp = 0
	event = {}
	slot = -1
	if not saved is Dictionary or not saved.get("sold") is Array or not number(saved.get("stamp")):
		return
	stamp = float(saved.stamp)
	for entry in saved.sold:
		if entry is Array and entry.size()==3 and entry.all(number) and entry[0]<=OWN and entry[1]<ITEMS:
			sold[Vector2i(int(entry[0]),int(entry[1]))] = minf(DEEPEST,entry[2])

static func number(value) -> bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(value) and value>=0
