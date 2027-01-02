extends SceneTree
# Busca en cada pueblo los sitios donde puede crecer y los escribe en solares.gd.
# Ejecútalo si cambian los pueblos o los caminos: --headless --script Tests/solares.gd

const Trade = preload("res://comercio.gd")
const Roads = preload("res://caminos.gd")
const Town = preload("res://ciudadanos.gd")
const Home = preload("res://casa.gd")
const HOUSES := 8
const PARTS := 72
var w
var origin := Vector2.ZERO
var taken := {}
var keep: Array[Vector2] = []

func _initialize() -> void:
	run.call_deferred()

func land(p: Vector2, margin: float) -> bool:
	return p.distance_to(Trade.POINTS[4])<Trade.ISLE-margin if origin==Trade.POINTS[4] else Trade.inland(p)>margin

func road(p: Vector2) -> float:
	var best := INF
	for line in Roads.lines:
		for i in range(1,line.size()):
			if line[i].distance_squared_to(p)<3600:
				best = minf(best,p.distance_to(Geometry2D.get_closest_point_to_segment(p,line[i-1],line[i])))
	return best

func cells(p: Vector2, wide: float, deep: float) -> Array:
	var list := []
	for x in range(ceili(p.x-wide/2),floori(p.x+wide/2)+1):
		for z in range(ceili(p.y-deep/2),floori(p.y+deep/2)+1):
			list.append(Vector2i(x,z))
	return list

# Cuántas casillas se alcanzan desde el centro y si llega a los sitios importantes.
func connected() -> bool:
	var middle := Vector2i(origin.round())
	var found := {middle:true}
	var list := [middle]
	var at := 0
	while at<list.size():
		for step in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var next: Vector2i = list[at]+step
			if not found.has(next) and Vector2(next-middle).length()<27 and not taken.has(next) and w.game.clear(Vector2(next)):
				found[next] = true
				list.append(next)
		at += 1
	return keep.all(func(p): return found.has(Vector2i(p.round())))

func fits(p: Vector2, wide: float, deep: float) -> bool:
	if not land(p,4) or road(p)<2.4+maxf(wide,deep)/2:
		return false
	for spot in cells(p,wide+2.2,deep+2.2):
		if taken.has(spot) or not w.game.clear(Vector2(spot)):
			return false
	for spot in keep:
		if Rect2(p-Vector2(wide,deep)/2,Vector2(wide,deep)).grow(1.3).has_point(spot):
			return false
	return true

# Sitios del más cercano al centro al más lejano.
func search(count: int, wide: float, deep: float, near: float, far: float) -> Array:
	var spots := []
	for x in range(-24,25):
		for z in range(-24,25):
			var d := Vector2(x,z).length()
			if d>=near and d<=far:
				spots.append(Vector2(x,z))
	spots.sort_custom(func(a,b): return a.length_squared()+a.x*0.01<b.length_squared()+b.x*0.01)
	var chosen := []
	for spot in spots:
		if chosen.size()>=count:
			break
		if not fits(origin+spot,wide,deep):
			continue
		var used := cells(origin+spot,wide,deep)
		for c in used:
			taken[c] = true
		if connected():
			chosen.append(spot)
		else:
			for c in used:
				taken.erase(c)
	return chosen

func wall(radius: float) -> Array:
	var list := []
	for i in PARTS:
		var angle := TAU*(i+0.5)/PARTS
		var side := Vector2(sin(angle),cos(angle))*radius
		var p := origin+side
		if minf(absf(side.x),absf(side.y))<3 or not land(p,1.5) or road(p)<3.6:
			continue
		if cells(p,1.9,1.9).all(func(c): return w.game.clear(Vector2(c)) and not taken.has(c)):
			list.append(i)
	return list

func run() -> void:
	w = load("res://valle.tscn").instantiate()
	w.autosave = false
	root.add_child(w)
	await process_frame
	var lines := PackedStringArray()
	for town in 15:
		origin = Trade.POINTS[town]
		w.game.island = town==4
		taken.clear()
		# Las guaridas de monstruos cercanas tampoco se pisan.
		for camp in w.combat.camps:
			if camp.base.distance_to(origin)<34:
				for spot in cells(camp.base,4,4):
					taken[spot] = true
		# La casa del jugador puede estar en cualquier pueblo: su sitio queda libre.
		for spot in cells(origin+Vector2(-9.5,12),9,8):
			if w.game.clear(Vector2(spot)):
				taken[spot] = true
		keep.assign([origin+Home.DOOR,origin+w.people.STALL,origin+w.game.jobs.FRONT])
		for spot in Town.SPOTS:
			keep.append(origin+spot+Vector2(0,1))
		keep = keep.filter(func(p): return w.game.clear(p.round()) and not taken.has(Vector2i(p.round())))
		var fountain := search(1,2.8,2.8,5,17)
		var stalls := search(2,3.6,1.8,5,19)
		var houses := search(HOUSES,4.7,3.8,9,22.5)
		var best := []
		var size := 0.0
		for radius in [24.0,25.0,26.0,27.0,28.0]:
			var ring := wall(radius)
			if ring.size()>best.size():
				best = ring
				size = radius
		print("%s: fuente %d, puestos %d, casas %d, muralla %d de %d (radio %d)" % [Trade.TOWNS[town],fountain.size(),stalls.size(),houses.size(),best.size(),PARTS,size])
		lines.append("\t{\"fountain\":%s,\"stalls\":%s,\"houses\":%s,\"radius\":%.1f,\"wall\":%s}" % [text(fountain),text(stalls),text(houses),size,str(best).replace(" ","")])
	var file := FileAccess.open("res://solares.gd",FileAccess.WRITE)
	file.store_string("extends RefCounted\n# Generado por Tests/solares.gd: sitios donde crece cada pueblo, respecto a su centro.\n# La muralla se divide en %d tramos; los que faltan son puertas, caminos o costa.\n\nconst PARTS := %d\nconst TOWNS := [\n%s]\n" % [PARTS,PARTS,",\n".join(lines)])
	file.close()
	quit()

func text(list: Array) -> String:
	return "[%s]" % ",".join(list.map(func(p): return "Vector2(%d,%d)" % [p.x,p.y]))
