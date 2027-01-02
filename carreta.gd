extends "res://mapa.gd"
# La caravana del jugador por los caminos: mula, carro y arriero. Solo existe cerca.

const NEAR := 62.0
const FAR := 78.0
const HIDE := "8a6f5a"
const PLANK := "9b6a42"
const BEAM := "6b452d"
const SACKS := ["e0b24a","aa6535","c8413f","fffdf6","6b7178","efb041","7b3048","8fb7c9"]
var world
var body: Node3D
var driver
var legs := []
var wheels := []
# Con qué está dibujada: [caravana, nivel, producto, unidades].
var look := []
var pace := 0.0
var step := 0.0
var facing := 0.0

func setup(scene) -> void:
	world = scene
	model = world.game

func block(_p: Vector3, _w: float, _d: float) -> void:
	pass

func place() -> Vector2:
	return world.game.caravan.whereabouts(Time.get_unix_time_from_system())[0]

func erase() -> void:
	if body:
		body.queue_free()
	body = null
	driver = null
	look = []
	legs.clear()
	wheels.clear()

func _process(delta: float) -> void:
	var caravan = world.game.caravan
	if not caravan.going():
		erase()
		return
	var now := Time.get_unix_time_from_system()
	var spot: Array = caravan.whereabouts(now)
	var gap: float = spot[0].distance_to(world.game.pos)
	if gap>(FAR if body else NEAR):
		erase()
		return
	var wanted := [caravan,caravan.level,caravan.item(world.game),caravan.cargo]
	var fresh := body==null
	if look!=wanted:
		var previous: float = facing
		erase()
		draw(caravan)
		facing = previous
		look = wanted
	var turn: float = atan2(spot[1].x,spot[1].y)
	facing = turn if fresh else lerp_angle(facing,turn,1-exp(-delta*4))
	# Por su derecha, sin estorbar en el centro del camino.
	var side: Vector2 = Vector2(cos(facing),-sin(facing))*-1.1
	body.position = Vector3(spot[0].x+side.x,0.05,spot[0].y+side.y)
	body.rotation.y = facing
	var speed: float = 0.0 if caravan.loading(now) else caravan.SPEED
	pace = move_toward(pace,speed,delta*2)
	step += delta*pace
	for i in legs.size():
		legs[i].rotation.x = 0.5*sin(step*4.2+PI*(i%2)+PI*int(i/2)*0.5)*pace/caravan.SPEED
	for wheel in wheels:
		wheel.rotation.x += delta*pace/0.62
	driver.heading = 0.0
	driver.pose(delta,Vector2(0,0.001+pace) if pace>0.05 else Vector2.ZERO)
	driver.rotation.y = 0.0

func draw(caravan) -> void:
	body = Node3D.new()
	add_child(body)
	mule(Vector3(0,0,2.1))
	cart(Vector3(0,0,-0.9),caravan)
	if caravan.level>=5:
		cart(Vector3(0,0,-4.5),caravan)
	# El arriero camina junto a la mula.
	driver = world.npcs.person(body,"Tu caravana","3f6f8f",[-1,-1,45,-1,-1,-1,-1,-1,-1])
	driver.position = Vector3(-1.15,0,2.5)
	flush(body)

func mule(p: Vector3) -> void:
	oval(p+Vector3(0,1.12,0),0.72,0.74,1.55,HIDE)
	box(p+Vector3(0,1.5,0.82),Vector3(0.3,0.8,0.36),HIDE,Vector3(0.5,0,0))
	oval(p+Vector3(0,1.86,1.16),0.34,0.38,0.74,HIDE)
	oval(p+Vector3(0,1.79,1.47),0.28,0.28,0.26,"d8c2a8")
	for s in [-1,1]:
		box(p+Vector3(s*0.12,2.16,0.94),Vector3(0.09,0.4,0.1),HIDE,Vector3(-0.15,0,-s*0.2))
		box(p+Vector3(s*0.16,1.93,1.24),Vector3(0.03,0.08,0.08),"2b2530")
		# Varas hasta el carro.
		box(p+Vector3(s*0.45,0.98,-0.7),Vector3(0.08,0.08,2.5),BEAM)
	box(p+Vector3(0,1.72,0.72),Vector3(0.12,0.62,0.16),"4a372c",Vector3(0.5,0,0))
	box(p+Vector3(0,1.02,-0.82),Vector3(0.1,0.62,0.1),"4a372c",Vector3(0.25,0,0))
	box(p+Vector3(0,1.46,-0.05),Vector3(0.66,0.1,0.62),"b6322b")
	for z in [0.5,-0.5]:
		for s in [-1,1]:
			var leg := Node3D.new()
			body.add_child(leg)
			leg.position = p+Vector3(s*0.2,0.95,z)
			prop(leg,Vector3(0,-0.4,0),Vector3(0.17,0.84,0.19),HIDE)
			prop(leg,Vector3(0,-0.86,0),Vector3(0.19,0.14,0.22),"3a2e28")
			legs.append(leg)

func cart(p: Vector3, caravan) -> void:
	box(p+Vector3(0,0.85,0),Vector3(1.5,0.14,2.5),PLANK)
	for s in [-1,1]:
		box(p+Vector3(s*0.75,1.1,0),Vector3(0.1,0.42,2.5),PLANK)
		box(p+Vector3(s*0.77,1.33,0),Vector3(0.14,0.08,2.6),BEAM)
	box(p+Vector3(0,1.1,-1.22),Vector3(1.5,0.42,0.1),PLANK)
	box(p+Vector3(0,0.66,0),Vector3(1.9,0.12,0.14),BEAM)
	# Sacos según la carga.
	var full: int = ceili(6.0*caravan.cargo/caravan.room())
	var tint: String = SACKS[caravan.item(world.game)]
	for i in full:
		oval(p+Vector3(-0.35+i%2*0.7,1.16+0.06*(i%3),-0.8+int(i/2)*0.8),0.66,0.62,0.74,tint)
	if caravan.level>=3:
		# Toldo sobre arcos.
		for i in 7:
			var angle := -1.35+i*0.45
			box(p+Vector3(sin(angle)*0.82,1.42+cos(angle)*0.82,-0.1),Vector3(0.42,0.06,2.2),"f2e6cb" if i%2 else "e2cfa6",Vector3(0,0,-angle))
	if caravan.level>=4:
		box(p+Vector3(0.7,2.0,-1.2),Vector3(0.06,2.1,0.06),BEAM)
		box(p+Vector3(0.7,2.8,-1.52),Vector3(0.04,0.42,0.62),"ffd35a")
	flush(body)
	for s in [-1,1]:
		var wheel := Node3D.new()
		body.add_child(wheel)
		wheel.position = p+Vector3(s*0.95,0.62,0)
		for i in 10:
			var angle := TAU*i/10
			box(Vector3(0,cos(angle)*0.55,sin(angle)*0.55),Vector3(0.14,0.13,0.38),BEAM,Vector3(angle,0,0))
		for i in 3:
			box(Vector3.ZERO,Vector3(0.08,1.06,0.09),PLANK,Vector3(PI*i/3,0,0))
		box(Vector3.ZERO,Vector3(0.24,0.2,0.2),BEAM)
		flush(wheel)
		wheels.append(wheel)
