extends "res://mapa.gd"
# Lo que gana cada pueblo al crecer: casas, puestos, fuente, muralla y guardias.
# Los obstáculos existen siempre; los modelos, solo cerca del jugador.

const Sites = preload("res://solares.gd")
const NEAR := 75.0
const FAR := 95.0
# Casas nuevas en cada etapa. Las más alejadas del centro son de dos plantas.
const HOUSES := [0,2,4,6,8]
const TALL := [8,8,8,4,2]
var world
# Etapa levantada en cada pueblo y casillas que ocupa.
var stages: Array[int] = []
var own := []
# Pueblos dibujados: {pueblo: {node,lamps,vents,guards}}.
var drawn := {}
var wait := 0.0
# Obra en marcha: el pueblo se levanta por partes para no dar tirones.
var work: Array[Callable] = []
var building := -1
const BUDGET := 3000

func _init() -> void:
	stages.resize(15)
	stages.fill(0)
	for i in 15:
		own.append([])

func setup(scene) -> void:
	world = scene
	model = world.game
	for town in 15:
		raise(town)

# Los modelos del mapa reservan sitio al dibujarse; aquí eso lo hace claim().
func block(_p: Vector3, _w: float, _d: float) -> void:
	pass

# Pone un pueblo en su etapa. Devuelve si ha cambiado.
func raise(town: int) -> bool:
	model = world.game
	var stage: int = model.towns.stage(town)
	if stage==stages[town]:
		return false
	for spot in own[town]:
		model.obstacles.erase(spot)
		world.grid.set_point_solid(spot,false)
	own[town].clear()
	stages[town] = stage
	erase(town)
	if stage>0:
		var site: Dictionary = Sites.TOWNS[town]
		for i in HOUSES[stage]:
			claim(town,site.houses[i],4.7,3.8)
		for i in site.wall:
			claim(town,ring(site.radius,i),1.9,1.9)
		if stage>=2:
			for spot in site.fountain:
				claim(town,spot,2.8,2.8)
			for spot in site.stalls:
				claim(town,spot,3.6,1.8)
	# La muralla deja fuera a los monstruos.
	for camp in world.combat.camps:
		if camp.base.distance_to(Trade.POINTS[town])<Sites.TOWNS[town].radius:
			camp["walled"] = stage>0
	wait = 0
	return true

func walled(p: Vector2) -> bool:
	for town in 15:
		if stages[town]>0 and p.distance_squared_to(Trade.POINTS[town])<pow(Sites.TOWNS[town].radius,2):
			return true
	return false

func claim(town: int, at: Vector2, w: float, d: float) -> void:
	var p: Vector2 = Trade.POINTS[town]+at
	for x in range(ceili(p.x-w/2),floori(p.x+w/2)+1):
		for z in range(ceili(p.y-d/2),floori(p.y+d/2)+1):
			var spot := Vector2i(x,z)
			if not model.obstacles.has(spot):
				model.obstacles[spot] = true
				own[town].append(spot)
				if world.grid.is_in_boundsv(spot):
					world.grid.set_point_solid(spot)

static func ring(radius: float, i: int) -> Vector2:
	var angle := TAU*(i+0.5)/Sites.PARTS
	return Vector2(sin(angle),cos(angle))*radius

func erase(town: int) -> void:
	if building==town:
		building = -1
		work.clear()
		batches.clear()
	if drawn.has(town):
		drawn[town].node.queue_free()
		drawn.erase(town)
		share()

func _process(delta: float) -> void:
	for town in drawn:
		for guard in drawn[town].guards:
			guard.pose(delta,Vector2.ZERO)
	if building>=0:
		var start := Time.get_ticks_usec()
		while not work.is_empty() and Time.get_ticks_usec()-start<BUDGET:
			work.pop_front().call()
		return
	wait -= delta
	if wait>0:
		return
	wait = 0.5
	var here: Vector2 = world.game.pos
	for town in 15:
		var gap: float = here.distance_to(Trade.POINTS[town])
		if drawn.has(town) and gap>FAR:
			erase(town)
		elif not drawn.has(town) and stages[town]>0 and gap<NEAR:
			plan(town)
			return

# Faroles y chimeneas de los pueblos dibujados, para la luz y el humo.
func share() -> void:
	var ambience = world.ambience
	ambience.urban.clear()
	ambience.urban_vents.clear()
	for town in drawn:
		ambience.urban.append_array(drawn[town].lamps)
		ambience.urban_vents.append_array(drawn[town].vents)
	ambience.cell = Vector2i(1<<20,0)

# Levanta un pueblo entero de una vez.
func draw(town: int) -> void:
	plan(town)
	while not work.is_empty():
		work.pop_front().call()

func plan(town: int) -> void:
	if building>=0:
		erase(building)
	building = town
	var stage := stages[town]
	var site: Dictionary = Sites.TOWNS[town]
	var origin: Vector2 = Trade.POINTS[town]
	var p := Vector3(origin.x,0,origin.y)
	var main: int = Trade.MAIN[town]
	var node := Node3D.new()
	add_child(node)
	drawn[town] = {"node":node,"lamps":[],"vents":[],"guards":[]}
	lamps.clear()
	vents.clear()
	for i in HOUSES[stage]:
		var at := p+Vector3(site.houses[i].x,0,site.houses[i].y)
		var roof: String = ROOFS[main] if i%3 else ROOFS[(main+3)%8]
		var wall: String = WALLS[main] if i%2==0 else "ffdfa1"
		work.append((townhouse if i>=TALL[stage] else cottage).bind(at,roof,wall))
	if stage>=2:
		for spot in site.fountain:
			work.append(fountain.bind(p+Vector3(spot.x,0,spot.y),stage>=4))
		for i in site.stalls.size():
			work.append(stall.bind(p+Vector3(site.stalls[i].x,0,site.stalls[i].y),ROOFS[(main+2+i*3)%8]))
	for i in site.wall:
		work.append(rampart.bind(p,site,stage,ROOFS[main],i))
	if stage>=2:
		for spot in gates(town).slice(0,2 if stage==2 else 4):
			work.append(post.bind(town,spot))
	work.append(finish_town.bind(town))

func post(town: int, spot: Vector2) -> void:
	var guard = world.npcs.person(drawn[town].node,"Guardia","3f6f8f",[6,30,52,70,-1,-1,-1,-1,-1])
	guard.position = Vector3(spot.x,0.05,spot.y)
	guard.heading = (spot-Trade.POINTS[town]).angle_to(Vector2.DOWN)
	drawn[town].guards.append(guard)

# Cada fotograma crea unos cuantos grupos de piezas; al acabar, enciende los faroles.
func finish_town(town: int) -> void:
	var all := batches
	for key in all:
		work.append(func():
			batches = {key:all[key]}
			flush(drawn[town].node))
	batches = {}
	work.append(func():
		drawn[town].lamps = lamps.filter(func(l): return l[1]>0)
		drawn[town].vents = vents.duplicate()
		building = -1
		share())

# Sitio de los guardias: a los dos lados de cada camino, justo dentro de la muralla.
func gates(town: int) -> Array[Vector2]:
	var origin: Vector2 = Trade.POINTS[town]
	var inside: float = Sites.TOWNS[town].radius-2.0
	var list: Array[Vector2] = []
	for line in Roads.lines:
		for i in range(1,line.size()):
			var a: float = line[i-1].distance_to(origin)
			var b: float = line[i].distance_to(origin)
			if (a<inside)!=(b<inside):
				var at: Vector2 = line[i-1].lerp(line[i],(inside-a)/(b-a))
				var side: Vector2 = line[i-1].direction_to(line[i]).orthogonal()*2.9
				for spot in [at+side,at-side]:
					if model.clear(spot) and list.all(func(q): return q.distance_to(spot)>2):
						list.append(spot)
	if list.is_empty():
		# La isla no tiene caminos: vigilan la puerta del sur.
		for s in [-1,1]:
			list.append(origin+Vector2(s*2.2,inside))
	return list

# Empalizada hasta villa y muralla de piedra desde ciudad, con torres junto a los huecos.
func rampart(p: Vector3, site: Dictionary, stage: int, roof: String, i: int) -> void:
	var stone := stage>=3
	var high: float = [0.0,1.7,2.1,2.9,3.3][stage]
	var at := ring(site.radius,i)
	var spot := p+Vector3(at.x,0,at.y)
	var angle: float = TAU*(i+0.5)/Sites.PARTS
	var wide: float = TAU*site.radius/Sites.PARTS+0.06
	if stone:
		box(spot+Vector3.UP*high/2,Vector3(wide,high,0.9),"aaa59e" if i%2 else "b6b0a6",Vector3(0,angle,0))
		for s in [-0.28,0.28]:
			box(spot+Vector3(cos(angle),0,-sin(angle))*s*wide+Vector3.UP*(high+0.22),Vector3(wide*0.3,0.45,0.95),"94908a",Vector3(0,angle,0))
	else:
		for j in 4:
			var q := spot+Vector3(cos(angle),0,-sin(angle))*(j-1.5)*wide/4
			var tall: float = high+0.12*((i+j)%2)
			drum(q+Vector3.UP*tall/2,0.52,tall,TIMBER if j%2 else WOOD)
			cone(q+Vector3.UP*(tall+0.2),0.52,0.42,TIMBER)
	var gate: bool = not (i+1)%Sites.PARTS in site.wall or not (i+Sites.PARTS-1)%Sites.PARTS in site.wall
	if gate or (stage>=4 and i%9==4):
		var top := high+(1.5 if stage>=4 else 0.9)
		box(spot+Vector3.UP*top/2,Vector3(1.7,top,1.7),"94908a" if stone else WOOD,Vector3(0,angle,0))
		cone(spot+Vector3.UP*(top+0.6),2.5,1.2,roof)
		if gate and stage>=2:
			# Farol por el lado de dentro.
			var inner := spot-Vector3(at.x,0,at.y).normalized()*1.0
			box(inner+Vector3.UP*(high-0.2),Vector3(0.3,0.38,0.3),"ffd479",Vector3(0,angle,0))
		if stage>=4:
			box(spot+Vector3.UP*(top+1.9),Vector3(0.08,1.8,0.08),WOOD)
			box(spot+Vector3(0.45,top+2.5,0),Vector3(0.9,0.5,0.05),"ffd35a")
