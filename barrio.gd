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
var porter
var bundle: Node3D
# Recorrido del mozo: del taller al mostrador, respecto al centro del pueblo.
const HAUL := [Vector2(-10.2,13.4),Vector2(-8,13)]
var wares := []
const COLORS := ["e0b24a","aa6535","c8413f","fffdf6","6b7178","efb041","7b3048","8fb7c9"]
var tag: Label3D
var ground: Node3D
# Etapa con la que está dibujada la ciudad propia.
var city_stage := 0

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
	porter = null
	bundle = null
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
	workshop(goods,p+Vector3(-10.2,0,11),home.level)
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
	if home.porter:
		porter = world.npcs.person(self,home.porter_name(home.town),"a8672f",[-1,-1,-1,-1,-1,-1,-1,-1,-1])
		bundle = prop(porter,Vector3(0,1.15,0.42),Vector3(0.5,0.4,0.4),COLORS[goods])

# Un taller distinto para cada recurso. Todos ocupan lo mismo y crecen con el nivel.
func workshop(goods: int, p: Vector3, level: int) -> void:
	var high: float = 1.9+level*0.22
	block(p,2.4,3)
	match goods:
		0: # Molino de trigo.
			var tall: float = 2.6+level*0.35
			drum(p+Vector3.UP*tall/2,2.2,tall,"e8d2a3")
			cone(p+Vector3.UP*(tall+0.6),2.8,1.3,"8c382a")
			box(p+Vector3(0,0.75,1.05),Vector3(0.8,1.5,0.2),WOOD)
			var rotor := Node3D.new()
			add_child(rotor)
			rotor.position = p+Vector3(0,tall-0.25,1.35)
			rotor.scale = Vector3.ONE*(0.36+level*0.035)
			blades.append(rotor)
			for i in 4:
				var arm := Node3D.new()
				rotor.add_child(arm)
				arm.rotation.z = PI*i/2
				prop(arm,Vector3(0,1.98,0),Vector3(0.15,4,0.18),WOOD)
				prop(arm,Vector3(0.42,2.5,0),Vector3(0.74,2.5,0.11),"fff4ce")
			for i in level:
				oval(p+Vector3(-1.0+i*0.48,0.28,1.5),0.46,0.6,0.42,"e3cf9c")
		1: # Serrería: cobertizo, sierra y troncos.
			shelter(p,high,ROOFS[1],false)
			box(p+Vector3(0,0.7,0),Vector3(1.9,0.24,0.8),TIMBER)
			put(2,p+Vector3(0.25,0.95,0),Vector3(1.0,0.06,1.0),"c9d2d6",Vector3(PI/2,0,0))
			put(2,p+Vector3(-0.55,0.98,0),Vector3(0.34,0.9,0.34),WOOD,Vector3(0,0,PI/2))
			for i in level+1:
				put(2,p+Vector3(0,0.2+int(i/3)*0.34,0.75+i%3*0.36),Vector3(0.34,2.0,0.34),WOOD if i%2 else TIMBER,Vector3(0,0,PI/2))
		2: # Telar: bastidor y telas de colores.
			shelter(p,high,ROOFS[2],true)
			for s in [-1,1]:
				box(p+Vector3(s*0.7,0.8,-0.3),Vector3(0.12,1.6,0.12),WOOD)
			for y in [0.45,1.55]:
				box(p+Vector3(0,y,-0.3),Vector3(1.6,0.1,0.14),TIMBER)
			box(p+Vector3(0,1.0,-0.28),Vector3(1.25,1.0,0.05),"fff4ce")
			for i in level:
				put(0,p+Vector3(-0.9+i*0.45,high-0.65,1.42),Vector3(0.4,1.1,0.05),["c8413f","2f7f9e","e8b23a","7a4a93","4f8f5b"][i],Vector3.ZERO,CLOTH)
		3: # Salina: balsas y montones de sal.
			box(p+Vector3(0,0.1,0.35),Vector3(2.4,0.2,2.3),"e9dcc0")
			for s in [-1,1]:
				box(p+Vector3(s*0.58,0.18,0.35),Vector3(1.0,0.1,2.0),"a9dbe0" if s<0 else "d9f0ee")
			for i in level+1:
				var size: float = 0.75+level*0.06
				cone(p+Vector3(-0.85+i%3*0.85,size/2+0.05,-1.15+int(i/3)*0.5),size,size,"fffdf6")
			box(p+Vector3(1.05,0.8,1.2),Vector3(0.07,1.6,0.07),WOOD)
			box(p+Vector3(1.05,0.3,1.2),Vector3(0.5,0.08,0.12),TIMBER)
		4: # Fragua: horno encendido, chimenea y yunque.
			shelter(p,high,ROOFS[4],true)
			box(p+Vector3(-0.35,0.7,-0.75),Vector3(1.5,1.4,1.0),"6b5f5c")
			glow(p+Vector3(-0.35,0.65,-0.22),Vector3(0.7,0.6,0.1))
			box(p+Vector3(-0.35,(high+1.4)/2,-0.95),Vector3(0.6,high+1.4,0.6),"7b6f6a")
			vents.append(p+Vector3(-0.35,high+1.5,-0.95))
			drum(p+Vector3(0.55,0.28,0.6),0.5,0.56,WOOD)
			box(p+Vector3(0.55,0.7,0.6),Vector3(0.85,0.26,0.34),"3c4249")
			for i in level:
				box(p+Vector3(-0.95+i%3*0.3,0.08+int(i/3)*0.14,1.1),Vector3(0.24,0.13,0.6),"6b7178")
		5: # Colmenar: una colmena más por nivel, entre flores.
			for i in level+1:
				var hive := p+Vector3(-0.75+i%3*0.75,0,-0.8+int(i/3)*1.3)
				box(hive+Vector3.UP*0.15,Vector3(0.68,0.3,0.68),WOOD)
				for y in 3:
					drum(hive+Vector3.UP*(0.46+y*0.3),0.7-y*0.11,0.3,"efb041" if y%2==0 else "dc962f")
				cone(hive+Vector3.UP*1.38,0.56,0.34,"b97738")
			for i in 12:
				var flower := p+Vector3(-1.1+i*0.2,0,1.25+0.2*sin(i*2.4))
				cone(flower+Vector3.UP*0.14,0.12,0.28,"568434")
				oval(flower+Vector3.UP*0.32,0.22,0.14,0.22,["d9567c","fff7ce","8f6fd0","ffb63d"][i%4])
		6: # Bodega: toneles apilados y prensa.
			shelter(p,high,ROOFS[6],true)
			for i in level+1:
				var barrel := p+Vector3(-0.72+i%3*0.72,0.38+int(i/3)*0.68,-0.75)
				put(2,barrel,Vector3(0.66,0.95,0.66),TIMBER,Vector3(PI/2,0,0))
				for z in [-0.3,0.3]:
					put(2,barrel+Vector3(0,0,z),Vector3(0.7,0.07,0.7),"473633",Vector3(PI/2,0,0))
			drum(p+Vector3(0.4,0.35,0.75),0.95,0.7,WOOD)
			drum(p+Vector3(0.4,0.71,0.75),0.8,0.05,"7b3048")
			box(p+Vector3(0.4,1.1,0.75),Vector3(0.1,0.9,0.1),"473633")
		7: # Pesquería: secadero, barca y cestas.
			for s in [-1,1]:
				box(p+Vector3(s*1.1,1.1,-0.7),Vector3(0.14,2.2,0.14),WOOD)
			for row in 1+int(level/3):
				box(p+Vector3(0,2.1-row*0.95,-0.7),Vector3(2.3,0.09,0.09),WOOD)
				for i in 5:
					oval(p+Vector3(-0.85+i*0.42,1.72-row*0.95,-0.7),0.2,0.66,0.12,"9fb6bf" if i%2 else "7b98a8")
			box(p+Vector3(0,0.32,0.45),Vector3(1.7,0.42,0.75),"2f7f9e")
			box(p+Vector3(0,0.56,0.45),Vector3(1.85,0.1,0.88),WOOD)
			for i in level:
				drum(p+Vector3(-0.95+i*0.47,0.18,1.25),0.42,0.36,TIMBER)
				oval(p+Vector3(-0.95+i*0.47,0.38,1.25),0.34,0.14,0.34,"8fb7c9")
	if level>=5:
		box(p+Vector3(1.15,1.7,1.4),Vector3(0.09,3.4,0.09),WOOD)
		box(p+Vector3(1.55,3.1,1.4),Vector3(0.8,0.5,0.05),"ffd35a")

# Cobertizo de cuatro postes, con pared trasera si se pide.
func shelter(p: Vector3, high: float, roof: String, wall: bool) -> void:
	for s in [-1,1]:
		for t in [-1,1]:
			box(p+Vector3(s*1.05,high/2,t*1.4),Vector3(0.18,high,0.18),WOOD)
	if wall:
		box(p+Vector3(0,high/2,-1.4),Vector3(2.1,high,0.12),TIMBER)
	box(p+Vector3(0,high+0.2,-0.1),Vector3(2.8,0.18,3.3),roof,Vector3(0.14,0,0))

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
	city_stage = city.stage()
	plaza(origin,City.RADIUS,0.05)
	if city_stage>=2:
		fountain(p+Vector3(0,0,5),city_stage>=4)
	town_hall(p+Vector3(0,0,-10),at[City.HALL])
	for i in at[City.HOUSES]:
		if city_stage>=3 and i<city_stage:
			townhouse(p+HOMES[i],ROOFS[[0,3,1,5,2][i]],WALLS[[0,3,2,5,6][i]])
		else:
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
	for i in mini(8,city.people())+city_stage:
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
	for rotor in blades:
		rotor.rotation.z = clock*0.63
	if clerk:
		clerk.heading = lerp_angle(clerk.heading,0.0,1-exp(-delta*6))
		clerk.pose(delta,Vector2.ZERO)
	if porter:
		# Espera en cada extremo y solo carga a la ida; si está parado, descansa junto al taller.
		var origin: Vector2 = Trade.POINTS[model.home.town]
		var length: float = HAUL[0].distance_to(HAUL[1])
		var t := fposmod(clock,length+4.0)
		var half := (length+4.0)/2
		var busy: bool = model.home.hauling
		var along := clampf((t-1.5)/(half-2.0),0,1) if t<half else 1-clampf((t-half-1.5)/(half-2.0),0,1)
		if not busy:
			along = 0
		var moving := busy and along>0 and along<1
		var way: Vector2 = HAUL[0].direction_to(HAUL[1])*(1.0 if t<half else -1.0)
		var at: Vector2 = origin+HAUL[0].lerp(HAUL[1],along)
		porter.position = Vector3(at.x,0.05,at.y)
		bundle.visible = busy and t<half
		porter.pose(delta,way*length/(half-2.0) if moving else Vector2.ZERO)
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
