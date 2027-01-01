extends Node3D

const Trade = preload("res://comercio.gd")
const Merchant = preload("res://mercader.gd")
const REACH := 2.85
const INTERVAL := 0.53
const Gear = preload("res://equipo.gd")
const Outfit = preload("res://atuendo.gd")
# respawn: segundos de juego hasta reaparecer. drop: probabilidad de soltar equipo.
const TYPES := [
	{"name":"Lobo","life":30,"damage":7,"speed":3.2,"xp":20,"respawn":30.0,"drop":0.16,"boss":false,"tall":2.1,"color":"ffba64"},
	{"name":"Bandido","life":40,"damage":10,"speed":2.5,"xp":30,"respawn":36.0,"drop":0.24,"boss":false,"tall":2.75,"color":"ff8d6b"},
	{"name":"Jabalí","life":45,"damage":9,"speed":2.9,"xp":25,"respawn":32.0,"drop":0.16,"boss":false,"tall":2.0,"color":"d9a27a"},
	{"name":"Araña","life":28,"damage":11,"speed":3.6,"xp":28,"respawn":28.0,"drop":0.18,"boss":false,"tall":1.9,"color":"c79bff"},
	{"name":"Esqueleto","life":52,"damage":12,"speed":2.3,"xp":38,"respawn":42.0,"drop":0.28,"boss":false,"tall":2.75,"color":"f1ead2"},
	{"name":"Ogro","life":150,"damage":17,"speed":2.1,"xp":120,"respawn":120.0,"drop":1.0,"boss":true,"tall":4.2,"color":"ff4f3f"}
]
const PICKUP := 1.7
const DROP_TIME := 90.0
var world
var camps := []
var drops := []
var cooldown := 0.0
var heal := 0.0
var held := false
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
		var offsets := [Vector2(14,-6),Vector2(-16,15),Vector2(16,19)]
		if i==4:
			offsets = [Vector2(-9,12),Vector2(13,-6)]
		for j in offsets.size():
			spawn(origin+offsets[j],(i+j)%2,1 if i<5 else 2)
	for i in Trade.POINTS.size():
		var origin: Vector2 = Trade.POINTS[i]
		var offsets := [Vector2(-19,-14),Vector2(-10,25),Vector2(25,-17)]
		if i==4:
			offsets = [Vector2(9,12)]
		for j in offsets.size():
			spawn(origin+offsets[j],2+(i+j)%3,1 if i<5 else 2)
	# Interior de las cuatro regiones entre pueblos, con un ogro en el centro.
	for center in [Vector2(-121,-32),Vector2(9,-32),Vector2(-121,88),Vector2(9,88)]:
		spawn(center,5,4)
		var spots := [Vector2(-34,-32),Vector2(2,-36),Vector2(36,-28),Vector2(-38,4),Vector2(38,6),Vector2(-32,34),Vector2(4,36),Vector2(35,33)]
		for j in spots.size():
			spawn(center+spots[j],(j+camps.size())%5,2+j%2)
	# Bordes del valle.
	for spot in [Vector2(-215,-32),Vector2(-215,88),Vector2(-121,-122),Vector2(9,-122),Vector2(-121,178),Vector2(9,178)]:
		spawn(spot,camps.size()%5,3)
	cooldown = 0
	swing = 0
	heal = 0
	arc.hide()
	cancel()
	dress()

func spawn(point: Vector2, kind: int, rank: int) -> void:
	for step in 24:
		var p := point+Vector2.RIGHT.rotated(step*2.4)*floorf((step+3)/4.0)
		if world.game.obstacles.has(world.game.cell(p)) or not wilderness(p) or (p.x>Trade.LAND.end.x and p.distance_to(Trade.POINTS[4])>=21):
			continue
		var life: int = TYPES[kind].life+(rank-1)*15
		camps.append({"base":p,"pos":p,"kind":kind,"rank":rank,"hp":life,"max":life,
			"cool":0.8,"sleep":0.0,"node":null,"label":null,"step":0.0,"flash":0.0})
		return

func wilderness(p: Vector2) -> bool:
	for spot in Trade.POINTS:
		if p.distance_squared_to(spot)<81:
			return false
	for pair in world.get_node("Mapa").LINKS:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p,Trade.POINTS[pair[0]],Trade.POINTS[pair[1]]))<3.7:
			return false
	return true

func humanoid(kind: int) -> Node3D:
	var actor := Merchant.new()
	actor.traveler = true
	if kind==4:
		actor.tint = Color("efe8d0",0.86)
	elif kind==5:
		actor.tint = Color("6f8f4a",0.68)
	add_child(actor)
	weapon(hand(actor,14),[0,1,0,0,2,3][kind])
	if kind==1:
		piece(actor,Vector3(0,1.63,0.18),Vector3(0.35,0.14,0.14),"271d26")
		piece(actor,Vector3(0,1.98,0),Vector3(0.54,0.26,0.54),"442a37")
	elif kind==4:
		piece(actor,Vector3(0,1.98,0),Vector3(0.5,0.3,0.5),"6c7480")
		for side in [-1,1]:
			piece(actor,Vector3(side*0.09,1.73,0.23),Vector3(0.1,0.1,0.05),"d83a2c")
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
	return actor

func model(e: Dictionary) -> void:
	var actor := humanoid(e.kind) if e.kind in [1,4,5] else beast(e.kind)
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
	show_life(victim)
	if victim.hp>0:
		if critical:
			world.notify_player("¡Golpe crítico!")
		return
	var type: Dictionary = TYPES[victim.kind]
	victim.sleep = type.respawn
	if victim.node:
		victim.node.hide()
	var previous: int = stats.level
	var xp: int = stats.reward(victim.kind,type.xp+(victim.rank-1)*5)
	world.dirty = true
	var msg := "+%d EXP   ·   %s" % [xp,stats.LOOT[victim.kind]]
	if stats.level>previous:
		msg += "   ·   ¡Nivel %d!" % stats.level
		world.urgent = true
	var item: int = stats.drop(type.drop,victim.rank,2 if type.boss else 0)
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
	if game.town()>=0 and stats.hp<stats.max_hp():
		heal += delta
		if heal>=0.5:
			stats.hp = mini(stats.hp+5,stats.max_hp())
			heal = 0
	var safe := not wilderness(game.pos)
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
		if dist>32:
			if e.node:
				e.node.queue_free()
				e.node = null
				e.label = null
			e.pos = e.base
			e.hp = e.max
			continue
		if not e.node:
			model(e)
		var chase: bool = not safe and dist<9 and game.pos.distance_to(e.base)<13
		var goal: Vector2 = game.pos if chase else e.base
		var dir: Vector2 = e.pos.direction_to(goal)
		var moving: bool = e.pos.distance_to(goal)>(1.64 if chase else 0.16)
		if moving:
			var next: Vector2 = e.pos.move_toward(goal,delta*TYPES[e.kind].speed)
			if game.clear(next) and wilderness(next):
				e.pos = next
		e.flash = maxf(0,e.flash-delta)
		e.cool = maxf(0,e.cool-delta)
		if chase and dist<=1.95 and e.cool<=0 and open_line(game.pos,e.pos):
			e.cool = 1.4
			var damage := maxi(1+e.rank,TYPES[e.kind].damage+e.rank*2-stats.defense())
			stats.hp -= damage
			world.dirty = true
			world.notify_player("%s   −%d de vida" % [TYPES[e.kind].name,damage])
			if stats.hp<=0:
				world.rescue()
				return
		e.step += delta*10
		var lunge: float = maxf(0,e.cool-1.18)*1.75 if chase else 0.0
		var pos: Vector2 = e.pos+dir*lunge
		e.node.visible = true
		e.node.position = Vector3(pos.x,0.06+e.flash+absf(sin(e.step))*0.06*int(moving),pos.y)
		if e.kind in [1,4,5]:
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
