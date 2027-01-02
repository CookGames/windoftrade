extends Control
# El terreno se dibuja una sola vez en "sheet" y se mueve con su transformación.
# Los rótulos y enemigos van en "pins", que conserva su tamaño con cualquier zoom.

const Trade = preload("res://comercio.gd")
const Roads = preload("res://caminos.gd")
const City = preload("res://ciudad.gd")
const SEA := Color("32727b")
const INK := Color("243d38")
const PAPER := Color("ffedc5")
# Zona visible en metros, con margen de mar.
const WORLD := Rect2(-560,-350,930,760)
const BASE := 2.0
const CLOSEST := 3.4
const START := 1.5
var world
var rng := RandomNumberGenerator.new()
var sheet := Node2D.new()
var pins := Node2D.new()
var dot := Node2D.new()
var zoom := START
var origin := Vector2.ZERO
var pressed := Vector2.INF
var dragging := false

func chart(p: Vector2) -> Vector2:
	return origin+p*zoom

func setup(scene) -> void:
	world = scene
	clip_contents = true
	for layer in [sheet,pins,dot]:
		add_child(layer)
	sheet.draw.connect(draw_land)
	pins.draw.connect(draw_pins)
	dot.draw.connect(draw_player)
	visibility_changed.connect(sync)
	resized.connect(place)
	set_process(false)

func widest() -> float:
	return minf(size.x/WORLD.size.x,size.y/WORLD.size.y)

# Mantiene el mapa dentro del marco y lo centra si sobra espacio.
func place() -> void:
	zoom = clampf(zoom,widest(),CLOSEST)
	for axis in 2:
		var extent: float = WORLD.size[axis]*zoom
		var start: float = -WORLD.position[axis]*zoom
		if extent<=size[axis]:
			origin[axis] = start+(size[axis]-extent)/2
		else:
			origin[axis] = clampf(origin[axis],start+size[axis]-extent,start)
	sheet.position = origin
	sheet.scale = Vector2.ONE*zoom/BASE
	dot.position = chart(world.game.pos)
	pins.queue_redraw()

func focus(p: Vector2) -> void:
	origin = size/2-p*zoom
	place()

func magnify(factor: float, anchor := Vector2.INF) -> void:
	if anchor==Vector2.INF:
		anchor = size/2
	var spot := (anchor-origin)/zoom
	zoom = clampf(zoom*factor,widest(),CLOSEST)
	origin = anchor-spot*zoom
	place()

func sync() -> void:
	set_process(is_visible_in_tree())
	if is_visible_in_tree():
		# En vertical se abre llenando el alto del panel.
		zoom = maxf(START,size.y/WORLD.size.y)
		focus(world.game.pos)
	pressed = Vector2.INF
	dragging = false

func _process(_delta: float) -> void:
	dot.position = chart(world.game.pos)
	dot.queue_redraw()

func draw_player() -> void:
	var pulse := sin(Time.get_ticks_msec()*0.005)
	var caravan = world.game.caravan
	if caravan.going():
		# Carro de la caravana, debajo del jugador.
		var c: Vector2 = (caravan.whereabouts(Time.get_unix_time_from_system())[0]-world.game.pos)*zoom
		dot.draw_circle(c,11,INK)
		dot.draw_circle(c,9,Color("7fc4d8"))
		dot.draw_rect(Rect2(c-Vector2(5,3),Vector2(10,4)),Color("7a4a2c"))
		for s in [-1,1]:
			dot.draw_circle(c+Vector2(s*3,3),2.2,INK)
	dot.draw_circle(Vector2.ZERO,11+2*pulse,Color(1,1,1,0.42))
	dot.draw_circle(Vector2.ZERO,8,INK)
	dot.draw_circle(Vector2.ZERO,6.6,Color.WHITE)
	dot.draw_circle(Vector2.ZERO,4.7,Color("ed322b"))

# De lejos solo se ven los jefes, y no sobre los rótulos.
func visible_enemy(enemy: Dictionary) -> bool:
	if enemy.sleep>0:
		return false
	if zoom<0.9 and not world.combat.TYPES[enemy.kind].boss:
		return false
	var p := chart(enemy.pos)
	return zoom>=1.4 or not Trade.POINTS.any(func(t): return absf(chart(t).x-p.x)<44 and absf(chart(t).y-p.y-26)<17)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and pressed!=Vector2.INF:
		if not dragging and event.position.distance_to(pressed)>9:
			dragging = true
		if dragging:
			origin += event.relative
			place()
		accept_event()
	elif event is InputEventMouseButton:
		accept_event()
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				pressed = event.position
				dragging = false
			else:
				var tapped := pressed!=Vector2.INF and not dragging
				pressed = Vector2.INF
				if tapped:
					choose(event.position)
		elif event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_UP:
			magnify(1.15,event.position)
		elif event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
			magnify(1/1.15,event.position)

func choose(point: Vector2) -> void:
	for enemy in world.combat.camps:
		if visible_enemy(enemy) and point.distance_to(chart(enemy.pos))<10:
			world.hunt.call_deferred(enemy.pos)
			return
	for i in City.PLOTS.size():
		# Con ciudad propia, las demás parcelas no se dibujan.
		if world.game.city.founded() and world.game.city.plot!=i:
			continue
		if point.distance_to(chart(City.PLOTS[i][1]))<17:
			world.visit_plot.call_deferred(i)
			return
	for i in Trade.POINTS.size():
		var d: Vector2 = point-chart(Trade.POINTS[i])
		if d.length()<18 or (absf(d.x)<label_width(i)/2+4 and absf(d.y-label_top(i)-12)<15):
			world.travel.call_deferred(i)
			return
	var goal: Vector2 = (point-origin)/zoom
	if world.game.clear(goal):
		world.hunt.call_deferred(goal)

# De lejos, el rótulo de la isla pasa abajo para no tapar el de Puerto Sol.
func label_top(i: int) -> float:
	return 14.0 if i==4 and zoom<1.3 else -38.0

func label_width(i: int) -> float:
	return ThemeDB.fallback_font.get_string_size(Trade.TOWNS[i],HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+14

func pine(p: Vector2) -> void:
	sheet.draw_line(p,p+Vector2(0,-9),INK,2)
	sheet.draw_colored_polygon(PackedVector2Array([p+Vector2(-6,-3),p+Vector2(0,-18),p+Vector2(6,-3)]),Color("356149"))
	sheet.draw_line(p+Vector2(-4,-4),p+Vector2(0,-15),Color("709351"),2.6)

func draw_land() -> void:
	rng.seed = 83
	# El mar sobresale para cubrir el marco cuando el mapa se ve entero.
	sheet.draw_rect(Rect2(WORLD.position*BASE,WORLD.size*BASE).grow(900),SEA)
	for i in 900:
		var p := Vector2(rng.randf_range(WORLD.position.x-150,WORLD.end.x+150),rng.randf_range(WORLD.position.y,WORLD.end.y))*BASE
		sheet.draw_line(p,p+Vector2(12,0),Color("569599"),1.5)
	var island: Vector2 = Trade.POINTS[4]*BASE
	for j in 4:
		var grow: int = [16,10,4,0][j]
		var col := Color(["428b90","67aba1","f1d392","c9c77c"][j])
		var line: PackedVector2Array = Trade.coast(grow/BASE)
		for i in line.size():
			line[i] *= BASE
		sheet.draw_colored_polygon(line,col)
		sheet.draw_circle(island,Trade.ISLE*BASE+grow,col)
	for i in 1400:
		var p := Vector2(rng.randf_range(Trade.LAND.position.x,Trade.LAND.end.x),rng.randf_range(Trade.LAND.position.y,Trade.LAND.end.y))
		if Trade.inland(p)>3:
			sheet.draw_circle(p*BASE,rng.randf_range(1.0,3.5),Color("b3b668"))
	var woods: Array = world.get_node("Mapa").woods
	for i in range(0,woods.size(),3):
		pine(woods[i]*BASE)
	for i in 30:
		var spot := Vector2(-500+i*23,Trade.LAND.position.y+52+rng.randf_range(-9,9))
		if Trade.inland(spot)<9:
			continue
		var base := spot*BASE
		sheet.draw_colored_polygon(PackedVector2Array([base+Vector2(-22,10),base-Vector2(0,20),base+Vector2(22,10)]),Color("86845b"))
		sheet.draw_colored_polygon(PackedVector2Array([base+Vector2(-9,-8),base-Vector2(0,20),base+Vector2(9,-8)]),PAPER)
	for pass_index in 2:
		for line in Roads.lines:
			var scaled := PackedVector2Array()
			for i in line.size():
				if i%2==0 or i==line.size()-1:
					scaled.append(line[i]*BASE)
			sheet.draw_polyline(scaled,Color("997647") if pass_index==0 else PAPER,9 if pass_index==0 else 5)
	sheet.draw_dashed_line(Trade.POINTS[3]*BASE,island,PAPER,3.4,9)
	for i in [0]:
		for j in 4:
			var a: Vector2 = Trade.POINTS[i]*BASE+Vector2(10,15+j*4)
			sheet.draw_line(a,a+Vector2(28,0),Color("c28c2d"),3)

func draw_pins() -> void:
	var font := ThemeDB.fallback_font
	var frame := Rect2(Vector2.ZERO,size).grow(8)
	var small := clampf(zoom/1.5,0.6,1.0)
	for enemy in world.combat.camps:
		var p := chart(enemy.pos)
		if not frame.has_point(p) or not visible_enemy(enemy):
			continue
		var data: Dictionary = world.combat.TYPES[enemy.kind]
		var big := 1.45 if data.boss else 0.9*small
		pins.draw_circle(p,6.0*big,Color("55263c"))
		pins.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*5*big,p+Vector2.RIGHT*4*big,p+Vector2.DOWN*5*big,p+Vector2.LEFT*4*big]),Color(data.color))
	for i in Trade.POINTS.size():
		var p := chart(Trade.POINTS[i])
		var width := label_width(i)
		pins.draw_circle(p,11,INK)
		pins.draw_circle(p,9,Color("ffcf5a") if world.game.home.town==i else Color("fff1bf"))
		pins.draw_rect(Rect2(p-Vector2(4,1),Vector2(8,6)),Color("9d5032"))
		pins.draw_colored_polygon(PackedVector2Array([p+Vector2(-7,0),p+Vector2(0,-7),p+Vector2(7,0)]),Color("9d5032"))
		pins.draw_rect(Rect2(p+Vector2(-width/2,label_top(i)),Vector2(width,24)),INK)
		pins.draw_string(font,p+Vector2(-width/2,label_top(i)+17),Trade.TOWNS[i],HORIZONTAL_ALIGNMENT_CENTER,width,15,Color("ffd584") if world.game.home.town==i else PAPER)
	var city = world.game.city
	for i in City.PLOTS.size():
		var p := chart(City.PLOTS[i][1])
		var mine: bool = city.plot==i
		if city.founded() and not mine:
			continue
		# Bandera: dorada en la ciudad propia, blanca en las parcelas libres.
		pins.draw_circle(p,11,INK)
		pins.draw_circle(p,9,Color("ffcf5a") if mine else Color("dfe8d8"))
		pins.draw_line(p+Vector2(-3,6),p+Vector2(-3,-6),INK,1.6)
		pins.draw_colored_polygon(PackedVector2Array([p+Vector2(-3,-6),p+Vector2(6,-3),p+Vector2(-3,0)]),Color("b6322b") if mine else Color("3f7a68"))
		if mine or zoom>=0.9:
			var text: String = city.title if mine else "Parcela · Nv. %d" % City.PLOTS[i][2]
			var width := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x+12
			pins.draw_rect(Rect2(p+Vector2(-width/2,14),Vector2(width,20)),INK)
			pins.draw_string(font,p+Vector2(-width/2,29),text,HORIZONTAL_ALIGNMENT_CENTER,width,13,Color("ffd584") if mine else PAPER)
	var compass := Vector2(size.x-38,size.y-62)
	pins.draw_circle(compass,31,Color(SEA,0.85))
	pins.draw_arc(compass,20,0,TAU,40,PAPER,1.5,true)
	for j in 4:
		var v := Vector2.UP.rotated(j*PI/2)
		pins.draw_colored_polygon(PackedVector2Array([compass+v*25,compass+v.orthogonal()*5,compass-v.orthogonal()*5]),Color("efab51") if j==0 else PAPER)
	var meters := 50*zoom
	var ruler := Vector2(size.x-14-meters,size.y-12)
	pins.draw_rect(Rect2(ruler-Vector2(8,17),Vector2(meters+16,23)),Color(SEA,0.85))
	pins.draw_line(ruler,ruler+Vector2(meters,0),PAPER,2)
	pins.draw_string(font,ruler-Vector2(0,4),"50 m",HORIZONTAL_ALIGNMENT_CENTER,meters,12,PAPER)
	pins.draw_rect(Rect2(Vector2.ZERO,size),Color("edca8e"),false,3)
