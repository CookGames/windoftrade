extends Node3D

const Trade = preload("res://comercio.gd")
const Merchant = preload("res://mercader.gd")
const REACH := 2.85
const INTERVAL := 0.53
const TYPES := ["Lobo","Bandido"]
var world
var camps := []
var cooldown := 0.0
var heal := 0.0
var held := false
var finger := -1
var sword: Node3D
var shield: Node3D
var arc: MeshInstance3D
var swing := 0.0
var target_angle := 0.0
var blade_level := -1
var mail_level := -1

func setup(scene) -> void:
	world = scene
	var hero = scene.hero
	sword = hand(hero,14)
	shield = hand(hero,8)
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
	var length := 0.76+tier*0.31
	piece(node,Vector3.ZERO,Vector3(0.095,0.1,0.45),"653122")
	piece(node,Vector3(0,0,0.19),Vector3(0.39,0.09,0.095),"eeb14b")
	piece(node,Vector3(0,0,0.2+length/2),Vector3(0.13,0.065,length),["b6c8c9","ecf6ff","ffd061"][tier])

func dress() -> void:
	var gear: Array = world.game.rpg.equipped
	if blade_level!=gear[0]:
		blade_level = gear[0]
		for part in sword.get_children():
			part.queue_free()
		weapon(sword,blade_level)
	if mail_level!=gear[1]:
		mail_level = gear[1]
		for part in shield.get_children():
			part.queue_free()
		if mail_level>0:
			piece(shield,Vector3(-0.15,0.12,0),Vector3(0.13,0.71,0.59),"915533" if mail_level==1 else "657991")
			piece(shield,Vector3(-0.24,0.12,0),Vector3(0.09,0.47,0.12),"ffd066")
			piece(shield,Vector3(-0.24,0.16,0),Vector3(0.09,0.12,0.39),"ffd066")

func reset() -> void:
	for enemy in camps:
		if enemy.node:
			enemy.node.queue_free()
	camps.clear()
	for i in Trade.POINTS.size():
		var origin: Vector2 = Trade.POINTS[i]
		var offsets := [Vector2(14,-6),Vector2(-16,15),Vector2(16,19)]
		if i==4:
			offsets = [Vector2(-9,12),Vector2(13,-6)]
		for j in offsets.size():
			spawn(origin+offsets[j],(i+j)%2,1 if i<5 else 2)
	for x in [-97,-17]:
		for z in [-10,65]:
			spawn(Vector2(x,z),1,3)
	cooldown = 0
	swing = 0
	heal = 0
	arc.hide()
	cancel()
	dress()

func spawn(point: Vector2, kind: int, rank: int) -> void:
	for step in 24:
		var p := point+Vector2.RIGHT.rotated(step*2.4)*floorf((step+3)/4.0)
		if world.game.obstacles.has(world.game.cell(p)) or not wilderness(p) or (p.x>41 and p.distance_to(Trade.POINTS[4])>=21):
			continue
		var life := 30+kind*10+(rank-1)*15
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

func model(e: Dictionary) -> void:
	var actor: Node3D
	if e.kind==1:
		var bandit := Merchant.new()
		bandit.traveler = true
		add_child(bandit)
		weapon(hand(bandit,14),1)
		piece(bandit,Vector3(0,1.63,0.18),Vector3(0.35,0.14,0.14),"271d26")
		piece(bandit,Vector3(0,1.98,0),Vector3(0.54,0.26,0.54),"442a37")
		actor = bandit
	else:
		actor = Node3D.new()
		add_child(actor)
		piece(actor,Vector3(0,0.71,0),Vector3(0.58,0.66,1.32),"585665")
		piece(actor,Vector3(0,0.89,0.48),Vector3(0.71,0.69,0.64),"363343")
		piece(actor,Vector3(0,1.11,0.79),Vector3(0.62,0.54,0.59),"706d7b")
		piece(actor,Vector3(0,1.01,1.13),Vector3(0.35,0.23,0.3),"dad4c2")
		piece(actor,Vector3(0,1.09,1.27),Vector3(0.24,0.12,0.14),"29212a")
		piece(actor,Vector3(0,0.76,-0.97),Vector3(0.21,0.2,0.83),"353243").rotation.x = 0.49
		for side in [-1,1]:
			piece(actor,Vector3(side*0.2,1.43,0.68),Vector3(0.18,0.29,0.16),"392e39").rotation.z = -side*0.19
			piece(actor,Vector3(side*0.17,1.19,1.09),Vector3(0.103,0.072,0.046),"ff9027")
			for end in [-1,1]:
				var foot := piece(actor,Vector3(side*0.22,0.29,end*0.46),Vector3(0.16,0.58,0.19),"373242")
				foot.set_meta("stride",side*end)
	e.node = actor
	var tag := Label3D.new()
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.position.y = 2.75 if e.kind else 2.1
	tag.font_size = 34
	tag.outline_size = 10
	tag.pixel_size = 0.016
	tag.modulate = Color("ffb29c")
	actor.add_child(tag)
	e.label = tag
	show_life(e)

func show_life(e: Dictionary) -> void:
	if e.label:
		e.label.text = "%s %d   %d/%d" % [TYPES[e.kind],e.rank,e.hp,e.max]

func cancel() -> void:
	held = false
	finger = -1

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
	victim.hp = maxi(0,victim.hp-stats.power())
	victim.flash = 0.17
	show_life(victim)
	if victim.hp>0:
		return
	victim.sleep = 48.0
	if victim.node:
		victim.node.hide()
	var previous: int = stats.level
	var xp: int = stats.reward(victim.kind)
	world.dirty = true
	var msg := "+%d EXP   ·   %s" % [xp,stats.LOOT[victim.kind]]
	if stats.level>previous:
		msg += "   ·   ¡Nivel %d!" % stats.level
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
				if game.pos.distance_to(e.base)<10:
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
			var next: Vector2 = e.pos.move_toward(goal,delta*(2.5 if e.kind else 3.2))
			if game.clear(next) and wilderness(next):
				e.pos = next
		e.flash = maxf(0,e.flash-delta)
		e.cool = maxf(0,e.cool-delta)
		if chase and dist<=1.95 and e.cool<=0 and open_line(game.pos,e.pos):
			e.cool = 1.4
			var damage := maxi(1,7+e.kind*3+e.rank*2-stats.defense())
			stats.hp -= damage
			world.dirty = true
			world.notify_player("%s   −%d de vida" % [TYPES[e.kind],damage])
			if stats.hp<=0:
				world.rescue()
				return
		e.step += delta*10
		var lunge: float = maxf(0,e.cool-1.18)*1.75 if chase else 0.0
		var pos: Vector2 = e.pos+dir*lunge
		e.node.visible = true
		e.node.position = Vector3(pos.x,0.06+e.flash+absf(sin(e.step))*0.06*int(moving),pos.y)
		if e.kind:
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
