extends RefCounted
# Encargos de los tablones, que se renuevan cada cuatro horas, fama global y fama en cada pueblo.
# La global sube con los encargos y permite llevar más a la vez. La de un pueblo
# sube con sus encargos y al vender allí durante sus sucesos, y mejora sus precios.

enum { DELIVER, HUNT, EXPRESS }
# Segundos entre una tanda de ofertas y la siguiente. "day" es el número de la tanda.
const DAY := 4*3600
# Ofertas por tablón.
const SLOTS := 3
# Encargos a la vez: tres al principio y uno más con cada cantidad de fama global.
const LIMIT := 3
const RENOWN := [10,25,50,90,150]
const MOST := 8
# Unidades vendidas durante un suceso que dan un punto de fama en el pueblo.
const EVENT_UNITS := 4
# Fama necesaria para cada rango. Cada uno mejora un 2 % los precios del pueblo.
const RANKS := [3,8,15,25,40]
const FAVOR := 0.02
# Presas por nivel del jugador: [nivel máximo, monstruos]. El orden es el de combate.gd.
const PREY := [[3,[0,1,6,7]],[7,[2,3,4,7,8]],[13,[4,8,9,10]],[999,[9,10,5,11]]]
const PLURALS := ["lobos","bandidos","jabalíes","arañas","esqueletos","ogros","serpientes","duendes","escorpiones","osos","espectros","gólems","dragones"]
# De los jefes se caza uno solo.
const ALONE := {5:"ogro",11:"gólem",12:"dragón"}
const XP := [20,30,25,28,38,120,22,26,34,55,60,190,450]
const BOSSES := [5,11,12]
# Tablón del pueblo y sitio para leerlo, respecto al centro.
const BOARD := Vector2(6.5,4)
const FRONT := Vector2(6.5,5.3)

var active := []
# Ofertas aceptadas de esta tanda: pueblo*SLOTS+hueco, o 100+pueblo*2+hueco extra.
var taken: Array[int] = []
var day := -1
var fame: Array[int] = []
var renown := 0
# Unidades vendidas en sucesos que aún no han dado fama, por pueblo.
var sales: Array[int] = []

func _init() -> void:
	fame.resize(15)
	fame.fill(0)
	sales.resize(15)
	sales.fill(0)

func rank(town: int) -> int:
	return RANKS.filter(func(need): return fame[town]>=need).size()

# Un encargo cumplido da las dos famas.
func earn(town: int, amount: int) -> void:
	fame[town] += amount
	renown += amount

# Una venta durante un suceso solo da fama en ese pueblo.
func sold(town: int) -> void:
	sales[town] += 1
	if sales[town]>=EVENT_UNITS:
		sales[town] = 0
		fame[town] += 1

func limit() -> int:
	return LIMIT+RENOWN.filter(func(need): return renown>=need).size()

# Un pueblo grande tiene más ofertas: cuatro desde villa y cinco en la gran ciudad.
func slots(game, town: int) -> int:
	var stage: int = game.towns.stage(town)
	return SLOTS+int(stage>=2)+int(stage>=4)

func advance(now: float) -> void:
	if int(now/DAY)!=day:
		day = int(now/DAY)
		taken.clear()

func time_left(now: float) -> String:
	var minutes := maxi(1,ceili((DAY-fmod(now,DAY))/60.0))
	return "%d h %d min" % [int(minutes/60.0),minutes%60] if minutes>=60 else "%d min" % minutes

# La misma oferta para toda la tanda, aunque se cierre el juego.
func offer(game, town: int, slot: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("encargo%d-%d-%d" % [day,town,slot])
	var job := {"kind":[DELIVER,HUNT,EXPRESS,DELIVER,HUNT][slot],"town":town,"goal":town,"what":0,"amount":1,"done":0,"gold":0,"fame":2,"gear":false,"left":0.0,"key":town*SLOTS+slot if slot<SLOTS else 100+town*2+slot-SLOTS}
	# Desde la isla no se llega a tiempo a ningún otro pueblo.
	if job.kind==EXPRESS and town==4:
		job.kind = DELIVER
	match job.kind:
		DELIVER:
			job.what = (game.MAIN[town]+rng.randi_range(1,7))%8
			job.amount = rng.randi_range(4,10)
			job.gold = fives(job.amount*game.PRICES[town][job.what]*1.7+20)
		HUNT:
			var pool: Array = PREY.filter(func(p): return game.rpg.level<=p[0])[0][1]
			job.what = pool[rng.randi_range(0,pool.size()-1)]
			var boss: bool = job.what in BOSSES
			job.amount = 1 if boss else rng.randi_range(3,5)
			job.gold = fives(job.amount*XP[job.what]*(3.0 if boss else 1.5)+30)
			job.gear = boss or rng.randf()<0.35
			job.fame = 3
		EXPRESS:
			var far: Array = range(15).filter(func(i): return i!=town and i!=4 and game.POINTS[i].distance_to(game.POINTS[town])<380)
			job.goal = far[rng.randi_range(0,far.size()-1)]
			var distance: float = game.POINTS[town].distance_to(game.POINTS[job.goal])
			job.left = float(ceili(30+distance*0.42))
			job.gold = fives(40+distance*0.4)
	return job

static func fives(amount: float) -> int:
	return roundi(amount/5)*5

func can_accept(job: Dictionary) -> bool:
	return active.size()<limit() and not job.key in taken

func accept(job: Dictionary) -> bool:
	if not can_accept(job):
		return false
	taken.append(job.key)
	active.append(job.duplicate())
	return true

func ready(game, job: Dictionary) -> bool:
	if game.town()!=job.goal:
		return false
	match int(job.kind):
		DELIVER: return game.bag[job.what]>=job.amount
		HUNT: return job.done>=job.amount
	return true

# Cobra un encargo terminado. Devuelve el encargo, con la pieza de equipo en "prize" si la hay.
func finish(game, index: int) -> Dictionary:
	if index<0 or index>=active.size() or not ready(game,active[index]):
		return {}
	var job: Dictionary = active[index]
	active.remove_at(index)
	if job.kind==DELIVER:
		game.bag[job.what] -= job.amount
	game.gold += job.gold
	earn(job.goal,job.fame)
	game.towns.grow(job.goal,game.towns.JOB)
	if job.gear:
		var id: int = game.rpg.Gear.roll(game.rpg.rng,3,game.rpg.luck(),2)
		if game.rpg.take(id):
			job.prize = id
		else:
			# Sin sitio para la pieza, se paga su valor.
			game.gold += game.rpg.Gear.sale(id)
	game.goals.count("express" if job.kind==EXPRESS else "jobs")
	return job

func abandon(index: int) -> void:
	if index>=0 and index<active.size():
		active.remove_at(index)

func killed(kind: int) -> Dictionary:
	for job in active:
		if job.kind==HUNT and job.what==kind and job.done<job.amount:
			job.done += 1
			return job
	return {}

# Descuenta el tiempo de los envíos urgentes. Devuelve los que han caducado.
func tick(delta: float) -> Array:
	var late := []
	for job in active.duplicate():
		if job.kind==EXPRESS:
			job.left -= delta
			if job.left<=0:
				active.erase(job)
				late.append(job)
	return late

func describe(game, job: Dictionary) -> String:
	match int(job.kind):
		DELIVER: return "Entrega %d de %s" % [job.amount,game.GOODS[job.what].to_lower()]
		HUNT: return "Caza %d %s" % [job.amount,PLURALS[job.what] if job.amount>1 else ALONE[job.what]]
	return "Paquete urgente a %s" % game.TOWNS[job.goal]

static func clock(seconds: float) -> String:
	return "%d:%02d" % [int(seconds/60),int(seconds)%60]

func data() -> Dictionary:
	var list := []
	for job in active:
		var copy: Dictionary = job.duplicate()
		copy.left = snappedf(copy.left,0.1)
		list.append(copy)
	return {"active":list,"taken":taken.duplicate(),"day":day,"fame":fame.duplicate(),"renown":renown,"sales":sales.duplicate()}

static func number(value) -> bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(value) and value>=0

func restore(saved, game) -> bool:
	if not saved is Dictionary:
		return false
	if saved.is_empty():
		return true
	if not saved.get("active") is Array or not saved.get("taken") is Array or not saved.get("fame") is Array or typeof(saved.get("day")) not in [TYPE_INT,TYPE_FLOAT]:
		return false
	if saved.active.size()>MOST or saved.fame.size()!=fame.size() or not saved.fame.all(number) or not saved.taken.all(number):
		return false
	for entry in saved.active:
		if not entry is Dictionary or not entry.get("gear") is bool:
			return false
		var job := {"gear":entry.gear}
		for field in ["kind","town","goal","what","amount","done","gold","fame","key","left"]:
			if not number(entry.get(field)):
				return false
			job[field] = float(entry[field]) if field=="left" else int(entry[field])
		if job.kind>EXPRESS or job.town>=fame.size() or job.goal>=fame.size() or job.what>=(PLURALS.size() if job.kind==HUNT else game.GOODS.size()):
			return false
		active.append(job)
	day = int(saved.day)
	for key in saved.taken:
		taken.append(int(key))
	for i in fame.size():
		fame[i] = int(saved.fame[i])
		renown += fame[i]
	# Las partidas anteriores no la guardaban: era la suma de todos los pueblos.
	if saved.has("renown"):
		if not number(saved.renown) or not saved.get("sales") is Array or saved.sales.size()!=sales.size() or not saved.sales.all(number):
			return false
		renown = int(saved.renown)
		for i in sales.size():
			sales[i] = int(saved.sales[i])
	return true
