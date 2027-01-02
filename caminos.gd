extends RefCounted
# Trazado de los caminos y distancia de cualquier punto al más cercano.

const Trade = preload("res://comercio.gd")
const N := Vector2.UP
const S := Vector2.DOWN
const E := Vector2.RIGHT
const W := Vector2.LEFT
# Pueblos unidos, lado por el que sale de cada uno y amplitud de las curvas.
const LINKS := [
	[0,1,N,S,22],[0,2,E,W,-17],[1,3,E,W,30],[2,3,N,S,18],[5,1,E,W,-20],[6,0,E,W,22],[5,6,S,N,-24],
	[6,7,S,N,25],[7,8,E,W,-22],[0,8,S,N,-20],[8,9,E,W,24],[2,9,S,N,16],[10,5,E,W,-18],[11,6,E,W,18],
	[10,11,S,N,22],[12,7,E,W,26],[12,13,S,W,-14],[7,13,S,N,-16],[8,14,S,N,15],[13,14,E,W,-24]]
# Las calles salen rectas de cada pueblo antes de curvarse.
const EXIT := 19.0
const STEP := 2.0
const NEAR := 12
const FAR := 8
static var lines := []
static var ends := PackedVector2Array()
static var close := {}
static var coarse := PackedInt32Array()
static var columns := 0
static var lines_rows := 0

static func setup() -> void:
	if not lines.is_empty():
		return
	for i in LINKS.size():
		lines.append(trace(i))
	for line in lines:
		for i in range(0,line.size()-1,2):
			var a: Vector2 = line[i]
			var b: Vector2 = line[mini(i+2,line.size()-1)]
			var id := ends.size()/2
			ends.append(a)
			ends.append(b)
			var low := (a.min(b)-Vector2.ONE*NEAR)/NEAR
			var high := (a.max(b)+Vector2.ONE*NEAR)/NEAR
			for x in range(floori(low.x),floori(high.x)+1):
				for z in range(floori(low.y),floori(high.y)+1):
					var key := Vector2i(x,z)
					if not close.has(key):
						close[key] = PackedInt32Array()
					close[key].append(id)
	spread()

static func trace(index: int) -> PackedVector2Array:
	var link: Array = LINKS[index]
	var start: Vector2 = Trade.POINTS[link[0]]
	var finish: Vector2 = Trade.POINTS[link[1]]
	var a: Vector2 = start+link[2]*EXIT
	var b: Vector2 = finish+link[3]*EXIT
	var reach := a.distance_to(b)*0.3
	var raw := PackedVector2Array([start])
	for i in 161:
		var t := i/160.0
		var p := a.bezier_interpolate(a+link[2]*reach,b+link[3]*reach,b,t)
		var side := a.bezier_derivative(a+link[2]*reach,b+link[3]*reach,b,t).normalized().orthogonal()
		raw.append(p+side*link[4]*sin(PI*t)*sin(PI*t)*(sin(TAU*1.5*t+index)+0.2*sin(TAU*3.0*t+index*2.0)))
	raw.append(finish)
	# Puntos a la misma distancia para recorrerlos a velocidad constante.
	var even := PackedVector2Array([start])
	var rest := STEP
	for i in range(1,raw.size()):
		var from := raw[i-1]
		var length := from.distance_to(raw[i])
		while rest<=length:
			even.append(from.lerp(raw[i],rest/length))
			rest += STEP
		rest -= length
	even.append(finish)
	return even

# Camino más corto entre dos pueblos, de centro a centro. Vacío si no hay.
static func route(from: int, to: int) -> PackedVector2Array:
	setup()
	var far := {from:0.0}
	var came := {}
	var open := [from]
	while not open.is_empty():
		open.sort_custom(func(a,b): return far[a]<far[b])
		var town: int = open.pop_front()
		if town==to:
			break
		for i in LINKS.size():
			if not town in [LINKS[i][0],LINKS[i][1]]:
				continue
			var next: int = LINKS[i][1] if LINKS[i][0]==town else LINKS[i][0]
			var length: float = far[town]+lines[i].size()*STEP
			if length<far.get(next,INF):
				far[next] = length
				came[next] = [town,i]
				if not next in open:
					open.append(next)
	var path := PackedVector2Array()
	if not came.has(to):
		return path
	var town := to
	while town!=from:
		var piece: PackedVector2Array = lines[came[town][1]].duplicate()
		if LINKS[came[town][1]][0]==town:
			piece.reverse()
		if not path.is_empty():
			piece.remove_at(piece.size()-1)
		piece.append_array(path)
		path = piece
		town = came[town][0]
	return path

# Anota en una cuadrícula el tramo más cercano a cada casilla.
static func spread() -> void:
	columns = ceili(Trade.LAND.size.x/FAR)+1
	lines_rows = ceili(Trade.LAND.size.y/FAR)+1
	coarse.resize(columns*lines_rows)
	coarse.fill(-1)
	for i in ends.size()/2:
		var c := Vector2i((ends[i*2]-Trade.LAND.position)/FAR)
		coarse[c.y*columns+c.x] = i
	for turn in 2:
		for n in coarse.size():
			var k := n if turn==0 else coarse.size()-1-n
			var x := k%columns
			var z := int(k/columns)
			var spot: Vector2 = Trade.LAND.position+Vector2(x+0.5,z+0.5)*FAR
			var best := INF if coarse[k]<0 else middle(coarse[k]).distance_squared_to(spot)
			var sense := -1 if turn==0 else 1
			for step in [Vector2i(sense,0),Vector2i(0,sense),Vector2i(1,sense),Vector2i(-1,sense)]:
				var xx: int = x+step.x
				var zz: int = z+step.y
				if xx<0 or zz<0 or xx>=columns or zz>=lines_rows:
					continue
				var other := coarse[zz*columns+xx]
				if other>=0:
					var d := middle(other).distance_squared_to(spot)
					if d<best:
						best = d
						coarse[k] = other

static func middle(id: int) -> Vector2:
	return (ends[id*2]+ends[id*2+1])/2

static func gap(id: int, p: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p,ends[id*2],ends[id*2+1]))

static func distance(p: Vector2) -> float:
	var best := INF
	var key := Vector2i((p/NEAR).floor())
	if close.has(key):
		for id in close[key]:
			best = minf(best,gap(id,p))
	if best>NEAR:
		var c := Vector2i((p-Trade.LAND.position)/FAR).clamp(Vector2i.ZERO,Vector2i(columns-1,lines_rows-1))
		best = minf(best,gap(coarse[c.y*columns+c.x],p))
	return best
