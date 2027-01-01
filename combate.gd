extends Node3D

const Trade = preload("res://comercio.gd")
const Merchant = preload("res://mercader.gd")
const REACH := 2.85
const INTERVAL := 0.53
const Roads = preload("res://caminos.gd")
const Gear = preload("res://equipo.gd")
const Outfit = preload("res://atuendo.gd")
# Todos reaparecen a los 2 minutos de juego.
const RESPAWN := 120.0
# drop: probabilidad de soltar equipo. gear: piezas propias (identificadores de equipo.gd).
const TYPES := [
	{"name":"Lobo","life":30,"damage":7,"speed":3.2,"xp":20,"drop":0.18,"boss":false,"tall":2.1,"color":"ffba64","reach":1.95,
		"gear":[3,52,32,82,27,16]},
	{"name":"Bandido","life":40,"damage":10,"speed":2.5,"xp":30,"drop":0.26,"boss":false,"tall":2.8,"color":"ff8d6b","reach":1.95,
		"gear":[1,9,44,54,91,77]},
	{"name":"Jabalí","life":45,"damage":9,"speed":2.9,"xp":25,"drop":0.18,"boss":false,"tall":2.0,"color":"d9a27a","reach":1.95,
		"gear":[34,45,65,4,46]},
	{"name":"Araña","life":28,"damage":11,"speed":3.6,"xp":28,"drop":0.20,"boss":false,"tall":1.9,"color":"c79bff","reach":1.95,
		"gear":[88,53,13,69,73]},
	{"name":"Esqueleto","life":52,"damage":12,"speed":2.3,"xp":38,"drop":0.28,"boss":false,"tall":2.8,"color":"f1ead2","reach":1.95,
		"gear":[94,6,29,31,36,75]},
	{"name":"Ogro","life":150,"damage":17,"speed":2.1,"xp":120,"drop":1.00,"boss":true,"tall":4.2,"color":"ff4f3f","reach":1.95,
		"gear":[8,12,39,57,75,79]},
	{"name":"Serpiente","life":24,"damage":9,"speed":3.0,"xp":22,"drop":0.18,"boss":false,"tall":1.7,"color":"9be36b","reach":1.95,
		"gear":[86,83,64,7,10]},
	{"name":"Duende","life":32,"damage":8,"speed":3.7,"xp":26,"drop":0.32,"boss":false,"tall":2.1,"color":"7fd06a","reach":1.95,
		"gear":[81,93,74,28,33,97]},
	{"name":"Escorpión","life":44,"damage":13,"speed":2.8,"xp":34,"drop":0.22,"boss":false,"tall":2.1,"color":"ff9a4d","reach":1.95,
		"gear":[88,13,50,72,96]},
	{"name":"Oso","life":85,"damage":15,"speed":2.9,"xp":55,"drop":0.26,"boss":false,"tall":2.6,"color":"c98d5a","reach":2.10,
		"gear":[95,92,89,49,12]},
	{"name":"Espectro","life":60,"damage":16,"speed":2.7,"xp":60,"drop":0.34,"boss":false,"tall":3.0,"color":"8fe3ff","reach":1.95,
		"gear":[36,56,94,76,18]},
	{"name":"Gólem","life":230,"damage":21,"speed":1.8,"xp":190,"drop":1.00,"boss":true,"tall":4.1,"color":"ffd24a","reach":2.30,
		"gear":[17,55,35,75,58]},
	{"name":"Dragón","life":420,"damage":28,"speed":2.6,"xp":450,"drop":1.00,"boss":true,"tall":5.0,"color":"ff3b6b","reach":2.75,
		"gear":[59,19,38,78,98,15]}
]
const HUMANOIDS := [1,4,5,7,10]
# Monstruos habituales de cada franja. La franja depende de la distancia al camino.
const ZONES := [[0,1,2,6,7],[0,2,3,6,7],[1,3,4,7,8],[4,8,9],[8,9,10],[9,10]]
const BANDS := [13.0,22.0,33.0,46.0,62.0]
const SPACING := 25.0
# Radio de los pueblos en el que no entran monstruos.
const REFUGE := 24.0
# Segundos que un monstruo herido persigue al jugador, también por caminos y pueblos.
const GRUDGE := 12.0
const PURSUIT := 25.0
const PICKUP := 1.7
const DROP_TIME := 90.0
var world
var camps := []
var drops := []
var cooldown := 0.0
var heal := 0.0
var held := false
# Algún monstruo herido persigue al jugador: no se recupera vida en el pueblo.
var hunted := false
# Los navegadores pueden identificar un dedo con un número negativo.
const NO_TOUCH := -(1<<40)
var finger := NO_TOUCH
var sword: Node3D
var shield: Node3D
var arc: MeshInstance3D
var swing := 0.0
var target_angle := 0.0
var blade_level := -1
var mail_level := -1
var head: Node3D
var neck: Node3D
var boots := []
# Pieza mostrada en cada ranura; -2 obliga a dibujarla la primera vez.
var worn := [-2,-2,-2,-2,-2]

func setup(scene) -> void:
	world = scene
	var hero = scene.hero
	sword = hand(hero,14)
	shield = hand(hero,8)
	head = hand(hero,2)
	neck = hand(hero,1)
	boots = [[hand(hero,4),hand(hero,5)],[hand(hero,10),hand(hero,11)]]
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 16:
		var angle := -1.3+i*0.16
		for point in [[0,0],[1,0],[0,1],[1,0],[1,1],[0,1]]:
			var a: float = angle+point[0]*0.16
			mesh.surface_add_vertex(Vector3(sin(a),0,cos(a))*(1.85+point[1]*0.45))
	mesh.surface_end()
	arc = MeshInstance3D.new()
	arc.mesh = mesh
	var light := StandardMaterial3D.new()
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.albedo_color = Color(1,0.82,0.4,0.73)
	light.cull_mode = BaseMaterial3D.CULL_DISABLED
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	arc.material_override = light
	hero.add_child(arc)
	arc.position.y = 1.1
	arc.hide()
	reset()

func hand(actor, id: int) -> Node3D:
	var joint := BoneAttachment3D.new()
	actor.rig.add_child(joint)
	joint.bone_idx = id
	return joint

func piece(node: Node3D,p: Vector3,size: Vector3,c: String) -> MeshInstance3D:
	return world.get_node("Mapa").prop(node,p,size,c)

func weapon(node: Node3D, tier: int) -> void:
	var length := 0.76+tier*0.155
	piece(node,Vector3.ZERO,Vector3(0.095,0.1,0.45),"653122")
	piece(node,Vector3(0,0,0.19),Vector3(0.39,0.09,0.095),"eeb14b")
	piece(node,Vector3(0,0,0.2+length/2),Vector3(0.13,0.065,length),["b6c8c9","c9f5bd","a9d6ff","dfb1ff","ffd061"][tier])

func dress() -> void:
	var gear: Array = world.game.rpg.equipped
	wear(gear)
	if blade_level!=gear[0]:
		blade_level = gear[0]
		for part in sword.get_children():
			part.queue_free()
		if blade_level>=0:
			weapon(sword,Gear.rarity(blade_level))
	if mail_level!=gear[2]:
		mail_level = gear[2]
		for part in shield.get_children():
			part.queue_free()
		if mail_level>=0 and Gear.bonus(mail_level,Gear.DEFENSE)>=3:
			piece(shield,Vector3(-0.15,0.12,0),Vector3(0.13,0.71,0.59),"915533" if Gear.rarity(mail_level)<2 else "657991")
			piece(shield,Vector3(-0.24,0.12,0),Vector3(0.09,0.47,0.12),"ffd066")
			piece(shield,Vector3(-0.24,0.16,0),Vector3(0.09,0.12,0.39),"ffd066")

func wear(gear: Array) -> void:
	if worn[1]!=gear[1]:
		worn[1] = gear[1]
		Outfit.clear(head)
		world.hero.hat.visible = gear[1]<0
		if gear[1]>=0:
			Outfit.helmet(head,gear[1]%Gear.PER_SLOT)
	if worn[3]!=gear[3]:
		worn[3] = gear[3]
		for i in 2:
			for part in boots[i]:
				Outfit.clear(part)
			if gear[3]>=0:
				Outfit.boot(boots[i][0],boots[i][1],i*2-1,gear[3]%Gear.PER_SLOT)
	if worn[4]!=gear[4]:
		worn[4] = gear[4]
		Outfit.clear(neck)
		if gear[4]>=0:
			Outfit.amulet(neck,gear[4]%Gear.PER_SLOT)

func reset() -> void:
	for enemy in camps:
		if enemy.node:
			enemy.node.queue_free()
	camps.clear()
	for item in drops:
		item.node.queue_free()
	drops.clear()
	for i in Trade.POINTS.size():
		var origin: Vector2 = Trade.POINTS[i]
		var offsets := [Vector2(30,-12),Vector2(-29,19),Vector2(24,27)]
		if i==4:
			offsets = [Vector2(-12,25),Vector2(14,-24)]
		for j in offsets.size():
			spawn(origin+offsets[j],(i+j)%2,2 if i==4 else 1)
	lairs()
	populate()
	cooldown = 0
	swing = 0
	heal = 0
	arc.hide()
	cancel()
	dress()

# Los jefes viven en los puntos más alejados de los caminos.
func lairs() -> void:
	var spots := []
	for x in range(int(Trade.LAND.position.x),int(Trade.LAND.end.x),12):
		for z in range(int(Trade.LAND.position.y),int(Trade.LAND.end.y),12):
			var p := Vector2(x,z)
			if Trade.inland(p)>12:
				var d := minf(road_distance(p),town_distance(p))
				if d>40:
					spots.append([d,p])
	spots.sort_custom(func(a,b): return a[0]>b[0])
	var used := []
	for spot in spots:
		if used.any(func(p): return p.distance_squared_to(spot[1])<9000):
			continue
		var order := used.size()
		spawn(spot[1],12 if order<3 else 11 if order<8 else 5,7 if order<3 else 6 if order<8 else 5)
		used.append(spot[1])
		if used.size()==16:
			return

# Reparte monstruos por todo el terreno salvaje.
func populate() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 2027
	var x := Trade.LAND.position.x+8
	while x<Trade.LAND.end.x-4:
		var z := Trade.LAND.position.y+8
		while z<Trade.LAND.end.y-4:
			var p := Vector2(x+dice.randf_range(-8,8),z+dice.randf_range(-8,8))
			z += SPACING
			if Trade.inland(p)<4 or camps.any(func(e): return e.base.distance_squared_to(p)<150):
				continue
			var rank := tier(p)
			var options: Array = ZONES[rank-1]
			spawn(p,options[dice.randi_range(0,options.size()-1)],rank)
		x += SPACING

# Nivel de los monstruos: cuanto más lejos de los caminos, más fuertes.
func tier(p: Vector2) -> int:
	var d := minf(road_distance(p),maxf(0,town_distance(p)-12))
	return 1+BANDS.filter(func(limit): return d>=limit).size()

func road_distance(p: Vector2) -> float:
	return Roads.distance(p)

func town_distance(p: Vector2) -> float:
	var nearest := INF
	for spot in Trade.POINTS:
		nearest = minf(nearest,p.distance_to(spot))
	return nearest

func spawn(point: Vector2, kind: int, rank: int) -> void:
	for step in 24:
		var p := point+Vector2.RIGHT.rotated(step*2.4)*floorf((step+3)/4.0)
		if world.game.obstacles.has(world.game.cell(p)) or not wilderness(p) or (Trade.inland(p)<2 and p.distance_to(Trade.POINTS[4])>=Trade.ISLE-1):
			continue
		var life := int(TYPES[kind].life*(1+0.4*(rank-1)))
		camps.append({"base":p,"pos":p,"kind":kind,"rank":rank,"hp":life,"max":life,
			"cool":0.8,"sleep":0.0,"node":null,"label":null,"step":0.0,"flash":0.0,"angry":0.0})
		return

func wilderness(p: Vector2) -> bool:
	for spot in Trade.POINTS:
		if p.distance_squared_to(spot)<REFUGE*REFUGE:
			return false
	return road_distance(p)>=3.7

# Tras una derrota, los perseguidores vuelven a su guarida.
func calm() -> void:
	hunted = false
	for e in camps:
		if e.angry>0:
			e.angry = 0.0
			e.pos = e.base

func humanoid(kind: int) -> Node3D:
	var actor := Merchant.new()
	actor.traveler = true
	if kind==4:
		actor.tint = Color("efe8d0",0.86)
	elif kind==5:
		actor.tint = Color("6f8f4a",0.68)
	elif kind==7:
		actor.tint = Color("5fa83f",0.6)
	elif kind==10:
		actor.tint = Color("7fd4f2",0.85)
	add_child(actor)
	weapon(hand(actor,14),{1:1,4:2,5:3,7:0,10:4}[kind])
	if kind==1:
		piece(actor,Vector3(0,1.63,0.18),Vector3(0.35,0.14,0.14),"271d26")
		piece(actor,Vector3(0,1.98,0),Vector3(0.54,0.26,0.54),"442a37")
	elif kind==4:
		piece(actor,Vector3(0,1.98,0),Vector3(0.5,0.3,0.5),"6c7480")
		for side in [-1,1]:
			piece(actor,Vector3(side*0.09,1.73,0.23),Vector3(0.1,0.1,0.05),"d83a2c")
	elif kind==7:
		actor.scale = Vector3.ONE*0.74
		piece(actor,Vector3(0,1.98,0),Vector3(0.48,0.24,0.48),"8a3b2e")
		piece(actor,Vector3(0,1.64,0.3),Vector3(0.09,0.09,0.2),"78c455")
		for side in [-1,1]:
			piece(actor,Vector3(side*0.37,1.76,0),Vector3(0.34,0.14,0.06),"78c455").rotation.z = side*0.35
			piece(actor,Vector3(side*0.1,1.75,0.24),Vector3(0.09,0.09,0.04),"ffe14d")
	elif kind==10:
		actor.scale = Vector3.ONE*1.12
		piece(actor,Vector3(0,1.9,-0.04),Vector3(0.58,0.44,0.56),"27425f")
		piece(actor,Vector3(0,1.66,-0.26),Vector3(0.58,0.6,0.12),"27425f")
		piece(actor,Vector3(0,0.55,0),Vector3(0.72,0.95,0.56),"345a7d")
		for side in [-1,1]:
			piece(actor,Vector3(side*0.1,1.73,0.24),Vector3(0.1,0.07,0.05),"f2ffff").material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		actor.scale = Vector3.ONE*1.6
		piece(actor,Vector3(0,1.98,0),Vector3(0.52,0.28,0.52),"5c3a2a")
		for side in [-1,1]:
			piece(actor,Vector3(side*0.3,2.1,0),Vector3(0.13,0.4,0.13),"f2e6c4").rotation.z = -side*0.5
			piece(actor,Vector3(side*0.1,1.62,0.25),Vector3(0.06,0.16,0.06),"fff6dc")
	return actor

func legs(actor: Node3D, positions: Array, size: Vector3, color: String, lean := 0.0) -> void:
	for spot in positions:
		var foot := piece(actor,spot,size,color)
		foot.rotation.z = lean*signf(spot.x)
		foot.set_meta("stride",signf(spot.x)*(1 if int(round(spot.z*10))%2==0 else -1))

func beast(kind: int) -> Node3D:
	var actor := Node3D.new()
	add_child(actor)
	match kind:
		0:
			piece(actor,Vector3(0,0.71,0),Vector3(0.58,0.66,1.32),"585665")
			piece(actor,Vector3(0,0.89,0.48),Vector3(0.71,0.69,0.64),"363343")
			piece(actor,Vector3(0,1.11,0.79),Vector3(0.62,0.54,0.59),"706d7b")
			piece(actor,Vector3(0,1.01,1.13),Vector3(0.35,0.23,0.3),"dad4c2")
			piece(actor,Vector3(0,1.09,1.27),Vector3(0.24,0.12,0.14),"29212a")
			piece(actor,Vector3(0,0.76,-0.97),Vector3(0.21,0.2,0.83),"353243").rotation.x = 0.49
			for side in [-1,1]:
				piece(actor,Vector3(side*0.2,1.43,0.68),Vector3(0.18,0.29,0.16),"392e39").rotation.z = -side*0.19
				piece(actor,Vector3(side*0.17,1.19,1.09),Vector3(0.103,0.072,0.046),"ff9027")
			legs(actor,[Vector3(-0.22,0.29,-0.5),Vector3(0.22,0.29,-0.5),Vector3(-0.22,0.29,0.4),Vector3(0.22,0.29,0.4)],Vector3(0.16,0.58,0.19),"373242")
		2:
			piece(actor,Vector3(0,0.72,-0.05),Vector3(0.82,0.78,1.4),"6b4630")
			piece(actor,Vector3(0,1.18,0.05),Vector3(0.24,0.2,1.3),"33241f")
			piece(actor,Vector3(0,0.78,0.85),Vector3(0.62,0.58,0.55),"7c5339")
			piece(actor,Vector3(0,0.66,1.2),Vector3(0.34,0.28,0.24),"c98b78")
			for side in [-1,1]:
				piece(actor,Vector3(side*0.25,0.7,1.2),Vector3(0.09,0.34,0.09),"fff3d2").rotation.z = side*0.35
				piece(actor,Vector3(side*0.25,1.12,0.78),Vector3(0.18,0.2,0.1),"4b3023")
				piece(actor,Vector3(side*0.2,0.93,1.13),Vector3(0.08,0.07,0.04),"e0452b")
			legs(actor,[Vector3(-0.28,0.2,-0.5),Vector3(0.28,0.2,-0.5),Vector3(-0.28,0.2,0.4),Vector3(0.28,0.2,0.4)],Vector3(0.2,0.42,0.2),"33241f")
		3:
			piece(actor,Vector3(0,0.72,-0.5),Vector3(0.95,0.72,0.95),"3b2a4d")
			piece(actor,Vector3(0,1.09,-0.5),Vector3(0.4,0.06,0.5),"d35cff")
			piece(actor,Vector3(0,0.6,0.3),Vector3(0.6,0.46,0.66),"53396b")
			for side in [-1,1]:
				piece(actor,Vector3(side*0.14,0.72,0.64),Vector3(0.13,0.12,0.05),"ff3e4e")
				piece(actor,Vector3(side*0.1,0.38,0.68),Vector3(0.07,0.2,0.07),"efe3ff")
			var feet := []
			for side in [-1,1]:
				for j in 4:
					feet.append(Vector3(side*0.72,0.42,-0.35+j*0.3))
			legs(actor,feet,Vector3(0.1,1.0,0.1),"2a1d38",0.75)
		6:
			for i in 7:
				piece(actor,Vector3(sin(i*1.25)*0.28,0.17,0.35-i*0.27),Vector3(0.34-i*0.032,0.3-i*0.025,0.34),"5f9e3d" if i%2==0 else "3f7230")
			piece(actor,Vector3(0,0.5,0.5),Vector3(0.24,0.7,0.24),"5f9e3d")
			piece(actor,Vector3(0,0.68,0.4),Vector3(0.62,0.5,0.1),"86c455")
			piece(actor,Vector3(0,0.93,0.63),Vector3(0.32,0.22,0.46),"5f9e3d")
			piece(actor,Vector3(0,0.86,0.94),Vector3(0.05,0.03,0.24),"e0333f")
			for side in [-1,1]:
				piece(actor,Vector3(side*0.13,1.0,0.8),Vector3(0.07,0.08,0.08),"ffd83d")
		8:
			piece(actor,Vector3(0,0.42,0),Vector3(0.78,0.34,1.1),"9a4a24")
			piece(actor,Vector3(0,0.46,0.58),Vector3(0.6,0.3,0.32),"b75d2e")
			var tail := [Vector3(0,0.5,-0.64),Vector3(0,0.74,-0.82),Vector3(0,1.02,-0.84),Vector3(0,1.28,-0.7),Vector3(0,1.42,-0.45)]
			for i in tail.size():
				piece(actor,tail[i],Vector3(0.27,0.32,0.32),"9a4a24" if i%2==0 else "b75d2e")
			piece(actor,Vector3(0,1.36,-0.2),Vector3(0.12,0.32,0.14),"2b1a1a").rotation.x = 0.7
			for side in [-1,1]:
				piece(actor,Vector3(side*0.55,0.42,0.72),Vector3(0.18,0.17,0.5),"b75d2e").rotation.y = side*0.35
				piece(actor,Vector3(side*0.62,0.46,1.12),Vector3(0.36,0.26,0.34),"c96b35")
				piece(actor,Vector3(side*0.13,0.64,0.72),Vector3(0.08,0.08,0.05),"fff04d")
			var claws := []
			for side in [-1,1]:
				for j in 3:
					claws.append(Vector3(side*0.56,0.26,-0.35+j*0.3))
			legs(actor,claws,Vector3(0.1,0.62,0.1),"6b3018",0.7)
		9:
			piece(actor,Vector3(0,1.0,-0.1),Vector3(1.12,1.06,1.75),"6a4529")
			piece(actor,Vector3(0,1.4,0.35),Vector3(0.95,0.55,0.7),"74502f")
			piece(actor,Vector3(0,1.33,1.02),Vector3(0.76,0.68,0.6),"7d5735")
			piece(actor,Vector3(0,1.18,1.4),Vector3(0.38,0.3,0.3),"c9a27a")
			piece(actor,Vector3(0,1.27,1.56),Vector3(0.17,0.11,0.07),"241813")
			for side in [-1,1]:
				piece(actor,Vector3(side*0.29,1.72,0.95),Vector3(0.22,0.22,0.12),"5a3a22")
				piece(actor,Vector3(side*0.19,1.42,1.33),Vector3(0.08,0.08,0.04),"20120c")
			legs(actor,[Vector3(-0.38,0.3,-0.7),Vector3(0.38,0.3,-0.7),Vector3(-0.38,0.3,0.6),Vector3(0.38,0.3,0.6)],Vector3(0.34,0.62,0.38),"4d3220")
		11:
			piece(actor,Vector3(0,2.05,0),Vector3(1.75,1.35,1.05),"7e8288")
			piece(actor,Vector3(0,1.25,0),Vector3(1.1,0.55,0.8),"666a70")
			piece(actor,Vector3(0,3.0,0.12),Vector3(0.72,0.62,0.7),"8f9399")
			piece(actor,Vector3(0,2.1,0.54),Vector3(0.42,0.42,0.08),"ffb52e").material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			piece(actor,Vector3(-0.5,2.76,0.1),Vector3(0.7,0.14,0.8),"6f9a4a")
			for side in [-1,1]:
				piece(actor,Vector3(side*0.17,3.05,0.49),Vector3(0.14,0.1,0.05),"ffd24a").material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				piece(actor,Vector3(side*1.15,1.9,0.1),Vector3(0.5,1.15,0.55),"74787e")
				piece(actor,Vector3(side*1.2,1.05,0.2),Vector3(0.66,0.72,0.72),"8f9399")
			legs(actor,[Vector3(-0.38,0.5,0),Vector3(0.38,0.5,0)],Vector3(0.5,1.0,0.58),"666a70")
		12:
			piece(actor,Vector3(0,1.35,-0.3),Vector3(1.35,1.25,2.3),"a3283a")
			piece(actor,Vector3(0,0.95,-0.25),Vector3(1.0,0.6,2.0),"f0b45a")
			piece(actor,Vector3(0,2.15,0.95),Vector3(0.6,1.35,0.62),"a3283a").rotation.x = 0.45
			piece(actor,Vector3(0,2.95,1.45),Vector3(0.72,0.58,0.85),"b93045")
			piece(actor,Vector3(0,2.83,2.0),Vector3(0.5,0.34,0.55),"b93045")
			piece(actor,Vector3(0,2.63,1.95),Vector3(0.42,0.1,0.5),"f0b45a")
			for i in 4:
				piece(actor,Vector3(0,1.2-i*0.2,-1.65-i*0.5),Vector3(0.62-i*0.13,0.55-i*0.11,0.62),"a3283a" if i%2==0 else "8b2033")
			for i in 5:
				piece(actor,Vector3(0,2.08,0.5-i*0.42),Vector3(0.12,0.34,0.24),"f0b45a").rotation.x = PI/4
			for side in [-1,1]:
				piece(actor,Vector3(side*0.24,3.38,1.15),Vector3(0.13,0.5,0.13),"f6e7c4").rotation.x = -0.5
				piece(actor,Vector3(side*0.28,3.05,1.85),Vector3(0.12,0.12,0.1),"ffe84d").material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				piece(actor,Vector3(side*1.45,2.45,-0.35),Vector3(1.9,0.09,1.35),"d9523f").rotation.z = side*0.5
				piece(actor,Vector3(side*1.4,2.52,0.3),Vector3(2.0,0.16,0.16),"8b2033").rotation.z = side*0.5
			legs(actor,[Vector3(-0.55,0.4,-1.0),Vector3(0.55,0.4,-1.0),Vector3(-0.55,0.4,0.4),Vector3(0.55,0.4,0.4)],Vector3(0.38,0.82,0.45),"8b2033")
	return actor

func model(e: Dictionary) -> void:
	var actor := humanoid(e.kind) if e.kind in HUMANOIDS else beast(e.kind)
	e.node = actor
	var tag := Label3D.new()
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.position.y = TYPES[e.kind].tall/actor.scale.y
	tag.font_size = 34
	tag.outline_size = 10
	tag.pixel_size = 0.016
	tag.modulate = Color(TYPES[e.kind].color)
	actor.add_child(tag)
	e.label = tag
	show_life(e)

func show_life(e: Dictionary) -> void:
	if e.label:
		e.label.text = "%s %d   %d/%d" % [TYPES[e.kind].name,e.rank,e.hp,e.max]

# Deja una pieza en el suelo. El jugador la recoge al acercarse.
func drop(id: int, p: Vector2) -> void:
	var node := Node3D.new()
	add_child(node)
	node.position = Vector3(p.x,0,p.y)
	var hue: String = "#"+Gear.COLORS[Gear.rarity(id)]
	piece(node,Vector3(0,0.28,0),Vector3(0.62,0.44,0.48),"73412b")
	piece(node,Vector3(0,0.53,0),Vector3(0.68,0.12,0.54),hue)
	var beam := piece(node,Vector3(0,1.9,0),Vector3(0.1,2.6,0.1),hue)
	beam.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tag := Label3D.new()
	tag.text = Gear.title(id)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.font_size = 32
	tag.outline_size = 10
	tag.pixel_size = 0.015
	tag.modulate = Color(hue)
	tag.position.y = 3.5
	node.add_child(tag)
	drops.append({"id":id,"pos":p,"node":node,"time":DROP_TIME,"warned":false})

func collect(delta: float) -> void:
	for i in range(drops.size()-1,-1,-1):
		var item: Dictionary = drops[i]
		item.time -= delta
		item.node.rotation.y += delta*1.6
		var near: bool = world.game.pos.distance_to(item.pos)<PICKUP
		if near:
			if world.game.rpg.take(item.id):
				item.time = 0.0
				dress()
				world.urgent = true
				world.notify_player("%s   ·   %s" % [Gear.title(item.id),Gear.RARITY[Gear.rarity(item.id)]])
			elif not item.warned:
				item.warned = true
				world.notify_player("Equipo lleno. Vende piezas en un pueblo.")
		else:
			item.warned = false
		if item.time<=0:
			item.node.queue_free()
			drops.remove_at(i)

func cancel() -> void:
	held = false
	finger = NO_TOUCH

func open_line(a: Vector2,b: Vector2) -> bool:
	for i in range(1,8):
		if not world.game.clear(a.lerp(b,i/8.0)):
			return false
	return true

func attack() -> void:
	if world.paused() or cooldown>0:
		return
	var game = world.game
	var stats = game.rpg
	cooldown = INTERVAL
	swing = 0.32
	target_angle = world.hero.heading
	var closest := REACH
	var victim := {}
	for e in camps:
		var distance: float = game.pos.distance_to(e.pos)
		if e.sleep<=0 and distance<=closest and open_line(game.pos,e.pos):
			victim = e
			closest = distance
	if victim.is_empty():
		return
	world.path.clear()
	world.marker.hide()
	var d: Vector2 = victim.pos-game.pos
	target_angle = atan2(d.x,d.y)
	var critical: bool = stats.rng.randf()*100<stats.crit()
	victim.hp = maxi(0,victim.hp-stats.power()*(2 if critical else 1))
	victim.flash = 0.17
	victim.angry = GRUDGE
	show_life(victim)
	if victim.hp>0:
		if critical:
			world.notify_player("¡Golpe crítico!")
		return
	var type: Dictionary = TYPES[victim.kind]
	victim.sleep = RESPAWN
	victim.angry = 0.0
	if victim.node:
		victim.node.hide()
	var previous: int = stats.level
	var xp: int = stats.reward(victim.kind,int(type.xp*(1+0.25*(victim.rank-1))),victim.rank)
	world.dirty = true
	var msg := "+%d EXP   ·   %s" % [xp,stats.LOOT[victim.kind]]
	if stats.level>previous:
		msg += "   ·   ¡Nivel %d!" % stats.level
		world.urgent = true
	var rare: int = stats.rare(victim.kind)
	if rare>=0:
		msg += "   ·   ¡%s!" % stats.LOOT[rare]
		world.urgent = true
	var item: int = stats.drop(type.drop,victim.rank,0 if not type.boss else 3 if victim.kind==12 else 2,type.gear)
	if item>=0:
		drop(item,victim.pos)
	world.notify_player(msg)

func animate(delta: float) -> void:
	swing = maxf(0,swing-delta)
	arc.visible = swing>0.08 and swing<0.27
	if swing>0:
		var t := 1.0-swing/0.32
		world.hero.heading = target_angle
		world.hero.rotation.y = target_angle
		world.hero.rig.set_bone_pose_rotation(12,Quaternion.from_euler(Vector3(-0.32-sin(t*PI)*1.12,1.3-t*2.5,0.26)))
		arc.rotation.y = 0.83-t*1.7

func tick(delta: float) -> void:
	cooldown = maxf(0,cooldown-delta)
	if held or Input.is_key_pressed(KEY_SPACE):
		attack()
	animate(delta)
	collect(delta)
	var game = world.game
	var stats = game.rpg
	if game.town()>=0 and not hunted and stats.hp<stats.max_hp():
		heal += delta
		if heal>=0.5:
			stats.hp = mini(stats.hp+5,stats.max_hp())
			heal = 0
	var safe := not wilderness(game.pos)
	hunted = false
	for e in camps:
		if e.sleep>0:
			e.sleep -= delta
			if e.sleep<=0:
				if game.pos.distance_to(e.base)<7:
					e.sleep = 4
					continue
				e.hp = e.max
				e.pos = e.base
				e.cool = 0.8
				show_life(e)
			continue
		var dist: float = game.pos.distance_to(e.pos)
		if dist>32 and not e.node:
			continue
		if dist>32:
			if e.node:
				e.node.queue_free()
				e.node = null
				e.label = null
			e.pos = e.base
			e.hp = e.max
			e.angry = 0.0
			continue
		if not e.node:
			model(e)
		e.angry = maxf(0,e.angry-delta) if dist<PURSUIT else 0.0
		var angry: bool = e.angry>0
		hunted = hunted or angry
		var chase: bool = angry or not safe and dist<9 and game.pos.distance_to(e.base)<13
		var goal: Vector2 = game.pos if chase else e.base
		var dir: Vector2 = e.pos.direction_to(goal)
		var moving: bool = e.pos.distance_to(goal)>(TYPES[e.kind].reach-0.31 if chase else 0.16)
		if moving:
			var next: Vector2 = e.pos.move_toward(goal,delta*TYPES[e.kind].speed)
			# Quien ha salido al camino puede volver a su guarida.
			var free: bool = angry or not wilderness(e.pos)
			for option in [next,Vector2(next.x,e.pos.y),Vector2(e.pos.x,next.y)]:
				if option!=e.pos and game.clear(option) and (free or wilderness(option)):
					e.pos = option
					break
		e.flash = maxf(0,e.flash-delta)
		e.cool = maxf(0,e.cool-delta)
		if chase and dist<=TYPES[e.kind].reach and e.cool<=0 and open_line(game.pos,e.pos):
			e.cool = 1.4
			if angry:
				e.angry = GRUDGE
			var damage := maxi(1+e.rank,2+int(TYPES[e.kind].damage*(1+0.22*(e.rank-1)))-stats.defense())
			stats.hp -= damage
			world.dirty = true
			world.notify_player("%s   −%d de vida" % [TYPES[e.kind].name,damage])
			if stats.hp<=0:
				calm()
				world.rescue()
				return
		e.step += delta*10
		var lunge: float = maxf(0,e.cool-1.18)*1.75 if chase else 0.0
		var pos: Vector2 = e.pos+dir*lunge
		e.node.visible = true
		e.node.position = Vector3(pos.x,0.06+e.flash+absf(sin(e.step))*0.06*int(moving),pos.y)
		if e.kind in HUMANOIDS:
			e.node.pose(delta,dir*2.5 if moving else Vector2.ZERO)
			if chase:
				e.node.heading = atan2(dir.x,dir.y)
			if lunge>0:
				e.node.rig.set_bone_pose_rotation(12,Quaternion(Vector3.RIGHT,-1.45))
		else:
			if dir!=Vector2.ZERO:
				e.node.rotation.y = atan2(dir.x,dir.y)
			for leg in e.node.get_children():
				if leg.has_meta("stride"):
					leg.rotation.x = sin(e.step)*0.55*leg.get_meta("stride") if moving else 0.0
