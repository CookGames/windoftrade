extends "res://mapa.gd"
# Dibuja las parcelas libres y la ciudad del jugador con los modelos del mapa.

const City = preload("res://ciudad.gd")
# Sitio del alcalde respecto al centro y de cada casa.
const MAYOR := Vector2(0,-4)
const HOMES := [Vector3(-9,0,-9),Vector3(-9,0,-2),Vector3(-15.5,0,-6),Vector3(-15.5,0,1),Vector3(-9,0,5)]
# Calles por las que pasean los vecinos.
const STREETS := [[Vector2(-4.5,-5),Vector2(-4.5,16)],[Vector2(3.6,-4),Vector2(3.6,16)],[Vector2(-17,8.6),Vector2(17,8.6)],[Vector2(-4.5,1.5),Vector2(3.6,1.5)]]
const COATS := ["c8413f","2f7f9e","e8b23a","7a4a93","4f8f5b","a8672f"]
var world
var own := []
var folk := []
var mayor
# Vendedor del mostrador y mercancía a la vista.
var clerk
var wares := []
const COLORS := ["e0b24a","aa6535","c8413f","fffdf6","6b7178","efb041","7b3048","8fb7c9"]
var tag: Label3D
var ground: Node3D

func setup(scene) -> void:
	world = scene
	rebuild()

func block(p: Vector3, w: float, d: float) -> void:
	for x in range(ceili(p.x-w/2),floori(p.x+w/2)+1):
		for z in range(ceili(p.z-d/2),floori(p.z+d/2)+1):
			var spot := Vector2i(x,z)
			if not model.obstacles.has(spot):
				model.obstacles[spot] = true
				own.append(spot)

# Vuelve a levantar todo: se llama al fundar, construir, cargar o reiniciar.
func rebuild() -> void:
	model = world.game
	for spot in own:
		model.obstacles.erase(spot)
		world.grid.set_point_solid(spot,false)
	own.clear()
	for node in get_children():
		node.queue_free()
	blades.clear()
	lamps.clear()
	vents.clear()
	flames.clear()
	folk.clear()
	mayor = null
	clerk = null
	wares.clear()
	tag = null
	rng.seed = 99
	for i in City.PLOTS.size():
		if i!=model.city.plot:
			lot(i)
	if model.city.founded():
		settle()
	homes()
	flush()
	for spot in own:
		if world.grid.is_in_boundsv(spot):
			world.grid.set_point_solid(spot)
	free_player()
	if world.ambience.world:
		world.ambience.extra = lamps.filter(func(l): return l[1]>0)
		world.ambience.extra_vents = vents.duplicate()
		world.ambience.cell = Vector2i(1<<20,0)

# Una obra o un cartel nuevos pueden caer sobre el jugador: pasa al hueco más cercano.
func free_player() -> void:
	if model.clear(model.pos) or not model.on_land(model.pos):
		return
	var middle: Vector2i = model.cell(model.pos)
	for radius in range(1,12):
		var best := Vector2.INF
		for x in range(-radius,radius+1):
			for z in range(-radius,radius+1):
				var spot := Vector2(middle+Vector2i(x,z))
				if maxi(absi(x),absi(z))==radius and model.clear(spot) and spot.distance_squared_to(model.pos)<best.distance_squared_to(model.pos):
					best = spot
		if best!=Vector2.INF:
			model.pos = best
			world.path.clear()
			return

func lot(i: int) -> void:
	var origin: Vector2 = City.PLOTS[i][1]
	var p := Vector3(origin.x,0,origin.y)
	for side in 4:
		var turn := side*PI/2
		for j in range(-4,5):
			var post := p+Vector3(j*3.5,0,14).rotated(Vector3.UP,turn)
			box(post+Vector3.UP*0.4,Vector3(0.16,0.8,0.16),WOOD)
		for j in range(-4,4):
			box(p+Vector3(j*3.5+1.75,0.62,14).rotated(Vector3.UP,turn),Vector3(3.5,0.05,0.05),"e9dcc0",Vector3(0,turn,0))
	for s in [-1,1]:
		box(p+Vector3(s*1.2,0.9,-1),Vector3(0.18,1.8,0.18),WOOD)
	box(p+Vector3(0,1.5,-1),Vector3(3,1.1,0.14),TIMBER)
	box(p+Vector3(0,1.5,-0.91),Vector3(2.8,0.9,0.04),"f4e4bd")
	block(p+Vector3(0,0,-1),2.8,0.6)
	write(City.PLOTS[i][0],p+Vector3(0,1.62,-0.86),44)
	write("Parcela libre" if not model.city.founded() else "Terreno libre",p+Vector3(0,1.28,-0.86),30)
	timber(p+Vector3(5,0,-3),3)

# Cartel de las casas en venta o, si ya hay una, el taller y el mostrador del jugador.
func homes() -> void:
	var home = model.home
	if not home.owned():
		for town in Trade.POINTS.size():
			sign_board(town,"SE VENDE","d8432f")
		return
	var origin: Vector2 = Trade.POINTS[home.town]
	var p := Vector3(origin.x,0,origin.y)
	var who := ""
	if OS.has_feature("web"):
		who = str(JavaScriptBridge.eval("window.windSave?.name?.()||''",true))
	sign_board(home.town,who.left(16) if not who.is_empty() else "MI CASA","3f6f8f")
	if home.level==0:
		return
	var goods: int = Trade.MAIN[home.town]
	# Taller: crece con cada nivel.
	var shed := p+Vector3(-10.2,0,11)
	var high: float = 1.9+home.level*0.22
	for s in [-1,1]:
		for t in [-1,1]:
			box(shed+Vector3(s*1.05,high/2,t*1.4),Vector3(0.2,high,0.2),WOOD)
	box(shed+Vector3(0,high/2,-1.4),Vector3(2.1,high,0.12),TIMBER)
	box(shed+Vector3(0,high+0.2,0),Vector3(2.9,0.18,3.6),ROOFS[goods],Vector3(0,0,0.16))
	box(shed+Vector3(0,0.45,-0.4),Vector3(1.7,0.9,0.8),TIMBER)
	for i in home.level:
		box(shed+Vector3(-0.6+i%3*0.55,1.05+int(i/3)*0.32,-0.4),Vector3(0.45,0.3,0.45),COLORS[goods])
	block(shed,2.4,3)
	if home.level>=3:
		box(shed+Vector3(-0.7,high+0.9,-0.9),Vector3(0.5,1.5,0.5),"a87558")
		vents.append(shed+Vector3(-0.7,high+1.8,-0.9))
	if home.level>=5:
		box(shed+Vector3(1.05,high+1.2,1.4),Vector3(0.09,1.9,0.09),WOOD)
		box(shed+Vector3(1.5,high+1.8,1.4),Vector3(0.9,0.55,0.05),"ffd35a")
	# Mostrador con toldo.
	var desk: Vector3 = p+Vector3(home.COUNTER.x,0,home.COUNTER.y)
	box(desk+Vector3.UP*0.45,Vector3(2.6,0.9,0.8),TIMBER)
	box(desk+Vector3.UP*0.94,Vector3(2.8,0.1,0.95),WOOD)
	for s in [-1,1]:
		box(desk+Vector3(s*1.3,1.25,-0.3),Vector3(0.12,2.5,0.12),WOOD)
	for i in 7:
		put(0,desk+Vector3(-1.2+0.4*i,2.5,0),Vector3(0.409,0.1,1.7),ROOFS[goods] if i%2==0 else "ffedbe",Vector3(0.22,0,0),CLOTH)
	block(desk,2.8,0.9)
	for i in 8:
		wares.append(prop(self,desk+Vector3(-1.0+i%4*0.65,1.14,-0.2+int(i/4)*0.42),Vector3(0.42,0.3,0.34),COLORS[goods]))
	show_wares()
	if home.clerk:
		clerk = world.npcs.person(self,home.CLERKS[home.town],"4f8f5b",[-1,-1,45,-1,-1,-1,-1,-1,-1])
		clerk.position = Vector3(origin.x+home.CLERK.x,0.05,origin.y+home.CLERK.y)
		block(clerk.position,0.6,0.6)

func sign_board(town: int, text: String, tint: String) -> void:
	var at: Vector2 = Trade.POINTS[town]+model.home.HOUSE
	var p := Vector3(at.x,2.75,at.y+2.5)
	box(p,Vector3(2.6,0.66,0.12),WOOD)
	box(p+Vector3(0,0,0.07),Vector3(2.4,0.5,0.04),"f4e4bd")
	box(p+Vector3(0,-0.36,0.07),Vector3(2.4,0.08,0.05),tint)
	write(text,p+Vector3(0,0,0.11),48 if text.length()<10 else 34)

# El mostrador se ve más lleno cuanto más hay a la venta.
func show_wares() -> void:
	var home = model.home
	for i in wares.size():
		wares[i].visible = home.counter*wares.size()>i*home.room()

func write(text: String, p: Vector3, size: int) -> void:
	var line := Label3D.new()
	line.text = text
	line.font_size = size
	line.pixel_size = 0.0068
	line.outline_size = 0
	line.modulate = Color("54291d")
	line.position = p
	add_child(line)

func settle() -> void:
	var city = model.city
	var origin: Vector2 = city.center()
	var p := Vector3(origin.x,0,origin.y)
	var at: Array = city.levels
	plaza(origin,City.RADIUS,0.05)
	town_hall(p+Vector3(0,0,-10),at[City.HALL])
	for i in at[City.HOUSES]:
		cottage(p+HOMES[i],ROOFS[[0,3,1,5,2][i]],WALLS[[0,3,2,5,6][i]])
	if at[City.TAVERN]>0:
		cottage(p+Vector3(9.5,0,-9),"7b3048","e5c3a8")
		tavern(p+Vector3(9.5,0,-9))
		for i in at[City.TAVERN]-1:
			cask(p+Vector3(13.2+i%2*1.7,0,-10+int(i/2)*2.4),1.2)
	if at[City.MARKET]>0:
		stall(p+Vector3(9,0,-1.5),"2f7f9e")
		for i in at[City.MARKET]-1:
			crate(p+Vector3(7+i*1.4,0,1.6))
	if at[City.FARM]>0:
		field(p+Vector3(5,0,10.5),at[City.FARM])
	if at[City.SAWMILL]>0:
		sawmill(p+Vector3(-10,0,13),at[City.SAWMILL])
	if at[City.MINE]>0:
		pit(p+Vector3(17,0,1),at[City.MINE])
	if at[City.WALL]>0:
		rampart(p,at[City.WALL])
	mayor = world.npcs.person(self,"Alcalde","8b2f52",[-1,35,55,-1,92,-1,-1,-1,-1])
	mayor.position = Vector3(origin.x+MAYOR.x,0.05,origin.y+MAYOR.y)
	var key := Vector2i((origin+MAYOR).round())
	if not model.obstacles.has(key):
		model.obstacles[key] = true
		own.append(key)
	for s in [-1,1]:
		for z in [-5.2,6.8]:
			var lamp := p+Vector3(s*6,0,z)
			box(lamp+Vector3.UP*1.3,Vector3(0.16,2.6,0.16),WOOD)
			box(lamp+Vector3.UP*2.7,Vector3(0.42,0.5,0.42),"ffd479")
			block(lamp,0.6,0.6)
	for i in mini(8,city.people()):
		var actor := preload("res://mercader.gd").new()
		actor.traveler = true
		actor.extras = false
		actor.tint = Color(COATS[i%COATS.size()],0.6)
		actor.scale = Vector3.ONE*0.87
		add_child(actor)
		folk.append(actor)

func town_hall(p: Vector3, level: int) -> void:
	hall(p,7.6,4.8,3.0+level*0.35,"3f6f8f","f3e6cc")
	box(p+Vector3(0,0.12,3.2),Vector3(3,0.24,1.4),"c9bda4")
	if level>=2:
		for s in [-1,1]:
			drum(p+Vector3(s*1.5,1.5,3.5),0.34,3,"efe6d2")
			box(p+Vector3(s*2.9,1.8,2.55),Vector3(0.7,1.8,0.06),"a32a33")
		box(p+Vector3(0,3.05,3.2),Vector3(3.6,0.25,1.5),"3f6f8f")
	if level>=3:
		var top := 6.6+level*0.5
		box(p+Vector3.UP*top/2,Vector3(1.9,top,1.9),"f3e6cc")
		cone(p+Vector3.UP*(top+0.9),2.9,1.9,"3f6f8f")
		put(2,p+Vector3(0,top-1,0.97),Vector3(1.1,0.1,1.1),"fff7e3",Vector3(PI/2,0,0))
		box(p+Vector3(0,top-0.85,1.05),Vector3(0.07,0.42,0.04),"2b2530")
		box(p+Vector3(0.12,top-1,1.05),Vector3(0.3,0.07,0.04),"2b2530")
	if level>=5:
		for s in [-1,1]:
			box(p+Vector3(s*3.3,4.9,1.2),Vector3(0.1,3.4,0.1),WOOD)
			box(p+Vector3(s*3.3+0.6,6.1,1.2),Vector3(1.2,0.75,0.05),"ffd35a")

func field(p: Vector3, level: int) -> void:
	# El cultivo crece con el nivel: una parcela de trigo por cada uno.
	for i in level:
		var q := p+Vector3(1.6+i%3*3.9,0,1.5+int(i/3)*3.6)
		box(q+Vector3.UP*0.1,Vector3(3.5,0.2,3.1),"a8702f")
		for x in 7:
			for z in 7:
				cone(q+Vector3(-1.5+x*0.5,rng.randf_range(0.42,0.6),-1.3+z*0.43),0.22,0.62,"ffd765")
		block(q,3,2.6)
	if level>=3:
		var bale := p+Vector3(9.4,0,5.3)
		put(2,bale+Vector3.UP*0.7,Vector3(1.4,1.5,1.4),"e0b24a",Vector3(0,0,PI/2))
		block(bale,1.5,1.4)

func sawmill(p: Vector3, level: int) -> void:
	for s in [-1,1]:
		for t in [-1,1]:
			box(p+Vector3(s*2.8,1.4,t*1.7),Vector3(0.28,2.8,0.28),WOOD)
		box(p+Vector3(0,3.2,s*1.05),Vector3(6.4,0.22,2.7),"56703f",Vector3(s*0.45,0,0))
	box(p+Vector3.UP*0.8,Vector3(4.4,0.3,1.1),TIMBER)
	put(2,p+Vector3(0.4,1.2,0),Vector3(1.6,0.07,1.6),"c9d2d6",Vector3(PI/2,0,0))
	put(2,p+Vector3(-1.4,1.2,0),Vector3(0.6,2.4,0.6),WOOD,Vector3(0,0,PI/2))
	block(p,6,3.8)
	if level>=2:
		timber(p+Vector3(0.5,0,4.2),mini(level,4))

func pit(p: Vector3, level: int) -> void:
	for i in 4+level:
		boulder(p+Vector3(1.6+i%3*1.1,0,-4.5+i*1.15),2.5+sin(i*2.0)*0.6,"6d7077" if i%2 else "7b7e84")
	for i in level:
		oval(p+Vector3(2.6,1.9,-2.5+i*1.1),1.9,1.7,1.9,"85888e")
	box(p+Vector3(0.1,1.1,0),Vector3(0.9,2.2,2.2),"17181b")
	for s in [-1,1]:
		box(p+Vector3(-0.35,1.2,s*1.3),Vector3(0.32,2.4,0.32),TIMBER)
		box(p+Vector3(-1.9,0.08,s*0.45),Vector3(3,0.1,0.11),"565b62")
	box(p+Vector3(-0.35,2.5,0),Vector3(0.38,0.36,3.3),TIMBER)
	box(p+Vector3(-2,0.7,0),Vector3(1.6,0.75,1.3),"565b62")
	oval(p+Vector3(-2,1.12,0),1.3,0.55,1.1,"a8603f")
	block(p+Vector3(-1,0,0),3.4,2)

func rampart(p: Vector3, level: int) -> void:
	# Empalizada y, desde el tercer nivel, muralla de piedra. Cuatro puertas.
	var stone := level>=3
	var high := 1.5+level*0.35
	for i in 72:
		var angle := TAU*(i+0.5)/72
		var spot := p+Vector3(sin(angle),0,cos(angle))*23
		if minf(absf(spot.x-p.x),absf(spot.z-p.z))<3:
			continue
		if stone:
			box(spot+Vector3.UP*high/2,Vector3(2.1,high,0.9),"aaa59e" if i%2 else "b6b0a6",Vector3(0,angle,0))
			box(spot+Vector3.UP*(high+0.22),Vector3(0.9,0.45,0.95),"94908a",Vector3(0,angle,0))
		else:
			for j in 4:
				var q := spot+Vector3(cos(angle),0,-sin(angle))*(j-1.5)*0.5
				drum(q+Vector3.UP*high/2,0.44,high,TIMBER if j%2 else WOOD)
				cone(q+Vector3.UP*(high+0.2),0.44,0.42,TIMBER)
		block(spot,1.9,1.9)
	for side in 4:
		for s in [-1,1]:
			var tower := p+Vector3(s*3.9,0,22.7).rotated(Vector3.UP,side*PI/2)
			box(tower+Vector3.UP*(high+0.8)/2,Vector3(1.5,high+0.8,1.5),"94908a" if stone else WOOD)
			cone(tower+Vector3.UP*(high+1.3),2.3,1.1,"3f6f8f" if level>=4 else "b64728")
			block(tower,1.5,1.5)

func _process(delta: float) -> void:
	clock += delta
	if clerk:
		clerk.heading = lerp_angle(clerk.heading,0.0,1-exp(-delta*6))
		clerk.pose(delta,Vector2.ZERO)
	if not model or not model.city.founded():
		return
	var middle: Vector2 = model.city.center()
	var near: bool = model.pos.distance_to(middle)<48
	for i in folk.size():
		var actor = folk[i]
		actor.visible = near
		if not near:
			continue
		var street: Array = STREETS[i%STREETS.size()]
		var length: float = street[0].distance_to(street[1])
		var t := fposmod(clock*1.5+i*9.7,length*2)
		var direction: Vector2 = street[0].direction_to(street[1])
		var spot: Vector2 = middle+street[0]+direction*pingpong(t,length)+direction.orthogonal()*(0.5 if i%2 else -0.5)
		actor.position = Vector3(spot.x,0.05,spot.y)
		actor.pose(delta,direction*(1.5 if t<length else -1.5))
	if mayor and near:
		var d: Vector2 = model.pos-middle-MAYOR
		if d.length()<7:
			mayor.heading = lerp_angle(mayor.heading,atan2(d.x,d.y),1-exp(-delta*6))
		mayor.pose(delta,Vector2.ZERO)
