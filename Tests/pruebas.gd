extends SceneTree

const Trade = preload("res://comercio.gd")
var t := Trade.new()
var failures := 0

func check(result: bool, message: String) -> void:
	if not result:
		failures += 1
		push_error(message)

func visit(id: int) -> void:
	for i in 400:
		var direction: Vector2 = Trade.POINTS[id]-t.pos
		if direction.length() < 5:
			break
		t.walk(direction,0.1)
	check(t.town()==id,"Ruta a "+Trade.TOWNS[id])

func _initialize() -> void:
	run.call_deferred()

# Sin argumentos ejecuta todo. Con "-- comercio" o "-- aventura", solo ese bloque.
func run() -> void:
	var part := OS.get_cmdline_user_args()
	if not "aventura" in part:
		economy()
	var world = load("res://valle.tscn").instantiate()
	world.autosave = false
	root.add_child(world)
	await process_frame
	if not "aventura" in part:
		await valley(world)
	if not "comercio" in part:
		await adventure(world)
	print("Pruebas completadas. Fallos: ",failures)
	quit(1 if failures else 0)

func release_notes() -> void:
	var version: String = ProjectSettings.get_setting("application/config/version")
	var list = JSON.parse_string(FileAccess.get_file_as_string("res://web/novedades.json"))
	check(list is Array and list[0].version==version,"La versión tiene su entrada en el historial")
	check(FileAccess.get_file_as_string("res://web/inicio.html").contains("const VERSION='%s'" % version),"Versión de la página")
	for entry in list:
		check(entry.has_all(["version","fecha","titulo","puntos"]) and not entry.puntos.is_empty(),"Datos de la versión "+entry.version)

func economy() -> void:
	release_notes()
	check(not t.sail() and not t.trade(0,false),"Inicio")
	for lap in 8:
		if t.gold>=Trade.GOAL:
			break
		for i in 12:
			check(t.trade(0,true),"Compra de trigo")
		check(not t.trade(0,true),"Capacidad")
		visit(1)
		for i in 12:
			check(t.trade(0,false),"Venta de trigo")
		for i in 12:
			check(t.trade(1,true),"Compra de madera")
		visit(0)
		for i in 12:
			if t.gold >= Trade.GOAL:
				break
			check(t.trade(1,false),"Venta de madera")
	check(t.gold >= Trade.GOAL,"Victoria terrestre")
	t = Trade.new()
	visit(2)
	visit(3)
	for i in 100:
		t.walk(Vector2.RIGHT,0.1)
	check(t.on_land(t.pos) and t.pos.x<=Trade.LAND.end.x and not t.trade(0,true),"Costa")
	visit(3)
	t.gold = 39
	check(not t.sail(),"Reserva")
	t.gold = 47
	check(t.sail() and t.town()==4,"Ida")
	check(t.trade(3,true) and not t.trade(3,true),"Reserva de vuelta")
	check(t.sail() and t.trade(3,false) and t.gold==10,"Vuelta")

func valley(world) -> void:
	check(world.hero.rig.get_bone_count()==15 and world.hero.body.skin.get_bind_count()==15,"Esqueleto y piel")
	var bones = world.hero.body.mesh.surface_get_arrays(0)[Mesh.ARRAY_WEIGHTS]
	# ArrayMesh guarda los pesos normalizados con precisión limitada.
	check(Array(bones).any(func(w): return absf(w-0.5)<0.0001),"Pesos compartidos en rodillas")
	world.hero.pose(0.1,Vector2(4,0))
	check(world.hero.rig.get_bone_pose_rotation(3)!=Quaternion.IDENTITY,"Animación")
	world.hero.heading = 0.32
	world.hero.pose(0.4,Vector2.ZERO)
	await capture("valle")
	world.show_map()
	await process_frame
	check(world.chart.dot.position.is_equal_approx(world.chart.chart(world.game.pos)),"Posición en mapamundi")
	await capture("mapamundi")
	map_view(world)
	screens(world)
	world.show_map()
	world.show_map()
	world.close()
	var finger := InputEventScreenTouch.new()
	finger.pressed = true
	finger.index = 3
	finger.position = Vector2(837,321)
	world._unhandled_input(finger)
	check(world.touch_id<0,"No mover desde la derecha")
	finger.position = Vector2(140,310)
	world._unhandled_input(finger)
	var drag := InputEventScreenDrag.new()
	drag.index = 3
	drag.position = finger.position+Vector2(70,0)
	world._input(drag)
	check(world.stick==Vector2.RIGHT,"Joystick izquierdo")
	finger.pressed = false
	world._input(finger)
	check(world.stick==Vector2.ZERO and world.touch_id<0,"Soltar joystick")
	# Identificadores negativos o enormes, como los que envían algunos móviles.
	for id in [-1482639011,-1,3904771203]:
		finger.index = id
		drag.index = id
		finger.pressed = true
		world._unhandled_input(finger)
		world._input(drag)
		var mouse := InputEventMouseMotion.new()
		mouse.position = drag.position
		world._input(mouse)
		check(world.stick==Vector2.RIGHT,"Mover con el dedo %d" % id)
		finger.pressed = false
		world._input(finger)
		world._input(mouse)
		var resting: Vector2 = world.game.pos
		for i in 10:
			world._physics_process(1.0/60)
		check(world.stick==Vector2.ZERO and world.game.pos==resting,"Quieto al soltar el dedo %d" % id)
	var key := InputEventKey.new()
	key.keycode = KEY_E
	key.pressed = true
	Input.parse_input_event(key)
	await process_frame
	check(world.market.visible,"Abrir mercado con E")
	world.rows[0].buy.pressed.emit()
	check(world.game.gold == 94 and world.rows[0].qty.text == "1","Compra en interfaz")
	await capture("mercado")
	world.close()
	var start: Vector2 = world.game.pos
	check(not world.game.clear(start+Vector2(-5,-5)),"Colisión de la casa")
	world.go(start+Vector2(-8,-9))
	for i in 300:
		world._physics_process(1.0/60)
	check(world.game.pos.distance_to(start+Vector2(-8,-9))<0.2,"Atajo fuera de caminos rodeando una casa")
	world.game.pos = start
	world.go(Trade.POINTS[1])
	for i in 3600:
		world._physics_process(1.0/60)
	check(world.game.town()==1,"Camino completo hasta Pinar")
	world.game.bag[0] = 4
	world.contract()
	check(world.game.delivered==1 and world.game.gold==156,"Entrega de trigo")
	world.game.pos = world.get_node("Mapa").CACHE[0]
	world._physics_process(1.0/60)
	world._physics_process(1.0/60)
	check(world.game.gold==181,"Alijo de campo de un solo uso")
	world.game.pos = Trade.POINTS[3]
	world.market.show()
	world.refresh()
	world.passage.pressed.emit()
	world.voyage(4)
	check(world.game.island and world.hero.position.x == Trade.POINTS[4].x,"Barco en interfaz")
	world.game.gold = 500
	world.refresh()
	check(world.victory.visible,"Victoria")
	world.restart()
	check(not world.victory.visible and world.game.gold == 100,"Reinicio")

func screens(w) -> void:
	# Los paneles deben caber en horizontal con la interfaz de móvil y la de escritorio.
	for touch in [true,false]:
		w.touch_screen = touch
		w.resize()
		var base := Vector2(800,450) if touch else Vector2(960,540)
		var window := Vector2(root.size)
		var area := Rect2(Vector2.ZERO,window/minf(window.x/base.x,window.y/base.y)).grow(0.1)
		for node in [w.profile,w.market,w.route_map,w.victory,w.toggle,w.action,w.tavern,w.attack_button,w.mission]:
			check(area.encloses(Rect2(node.position,node.size)),"Cabe en pantalla: %s en %s" % [Rect2(node.position,node.size),area])
	w.must_turn = true
	var still: Vector2 = w.game.pos
	w.stick = Vector2.RIGHT
	w._physics_process(0.1)
	check(w.paused() and w.game.pos==still,"En pausa mientras hay que girar el móvil")
	var map_open: bool = w.route_map.visible
	w.route_map.hide()
	w.page_state("00.99.0")
	check(not w.paused() and w.update_button.visible,"Botón de versión nueva")
	w.page_state("1")
	check(w.paused() and not w.update_button.visible,"En pausa con el historial abierto")
	w.page_state("0")
	check(not w.paused() and not w.update_button.visible,"Última versión")
	w.route_map.visible = map_open

func map_view(w) -> void:
	var map = w.chart
	check(w.route_map.size.x>=root.get_visible_rect().size.x-10,"Mapa a pantalla completa")
	var place: Vector2 = Trade.POINTS[0]
	map.magnify(0.01)
	for spot in Trade.POINTS:
		check(Rect2(Vector2.ZERO,map.size).has_point(map.chart(spot)),"Ver todos los pueblos")
	map.magnify(3.0)
	map.focus(place)
	check(Rect2(Vector2.ZERO,map.size).has_point(map.chart(place)),"Centrar el mapa")
	var before: Vector2 = map.origin
	var hold := InputEventMouseButton.new()
	hold.button_index = MOUSE_BUTTON_LEFT
	hold.pressed = true
	hold.position = map.size/2
	map._gui_input(hold)
	var pan := InputEventMouseMotion.new()
	pan.position = map.size/2+Vector2(40,-30)
	pan.relative = Vector2(40,-30)
	map._gui_input(pan)
	hold.pressed = false
	hold.position = pan.position
	map._gui_input(hold)
	check(map.origin!=before and w.route_map.visible and w.path.is_empty(),"Arrastrar no inicia un viaje")

func adventure(w) -> void:
	check(Trade.TOWNS.size()==15 and Trade.POINTS.size()==15 and Trade.PRICES.size()==15 and Trade.GOODS.size()==8,"Mapa y economía")
	for i in Trade.TOWNS.size():
		check(Trade.PRICES[i].size()==8,"Precios en "+Trade.TOWNS[i])
		if i!=4:
			w.go(Trade.POINTS[i])
			check(not w.path.is_empty(),"Destino accesible "+Trade.TOWNS[i])
			check(not Array(w.path).any(func(p): return w.combat.wilderness(p)),"Viaje por caminos a "+Trade.TOWNS[i])
		w.stop()
	for spot in w.get_node("Mapa").CACHE:
		if spot.x<Trade.LAND.end.x:
			w.go(spot)
			check(not w.path.is_empty(),"Alijo accesible")
			w.stop()
	w.open_market()
	w.flip_page()
	w.rows[0].buy.pressed.emit()
	check(w.game.bag[4]==1 and w.game.gold==73,"Compra de hierro")
	w.rows[0].sell.pressed.emit()
	w.close()
	var a = w.game.rpg
	var battle = w.combat
	check(battle.camps.size()>=500,"Campamentos")
	check(a.KINDS==battle.TYPES.size() and a.LOOT.size()==a.KINDS*2 and a.VALUE.size()==a.LOOT.size(),"Trofeos por monstruo")
	loot_tables(battle)
	for kind in battle.TYPES.size():
		check(battle.camps.any(func(c): return c.kind==kind),"Aparece "+battle.TYPES[kind].name)
	var wolf: Dictionary = battle.camps[0]
	w.show_map()
	var tap := InputEventMouseButton.new()
	tap.position = w.chart.get_global_position()+w.chart.chart(wolf.pos)
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	root.push_input(tap,true)
	tap.pressed = false
	root.push_input(tap,true)
	await process_frame
	await process_frame
	await process_frame
	for i in 600:
		if w.path.is_empty():
			break
		w._physics_process(1.0/60)
	check(w.game.pos.distance_to(wolf.pos)<3.0,"Ir a la caza desde el mapa")
	w.restart()
	a = w.game.rpg
	for camp in battle.camps:
		check(battle.wilderness(camp.base),"Aparición fuera de caminos")
	world_shape(w)
	a.rng.seed = 7
	a.xp = 70
	for index in [0,1]:
		for i in 35:
			w._physics_process(1.0/60)
		var foe: Dictionary = battle.camps[index]
		w.game.pos = foe.base+Vector2(-1,0)
		if not w.game.clear(w.game.pos):
			w.game.pos = foe.base
		w.refresh()
		w._physics_process(0.05)
		var left := InputEventScreenTouch.new()
		left.index = 0
		left.position = Vector2(100,300)
		left.pressed = true
		w._unhandled_input(left)
		var right := InputEventScreenTouch.new()
		right.index = 1
		right.pressed = true
		right.position = w.attack_button.get_global_rect().get_center()
		w._input(right)
		check(w.touch_id==0 and battle.held,"Dos dedos")
		left.pressed = false
		w._input(left)
		check(w.touch_id<0 and battle.held,"Soltar solo el joystick")
		left.pressed = true
		w._unhandled_input(left)
		check(w.touch_id==0 and battle.held,"Recuperar joystick sin interrumpir ataque")
		var now: int = foe.hp
		battle.attack()
		check(foe.hp==now and now<foe.max,"Daño y espera entre golpes")
		if index==0:
			await capture("combate")
		for i in 145:
			w._physics_process(1.0/60)
		right.pressed = false
		w._input(right)
		check(w.touch_id==0 and not battle.held and foe.sleep>0,"Ataque sostenido y derrota")
		left.pressed = false
		w._input(left)
	check(a.level==2 and a.kills==2 and a.price()==13,"Nivel y botín")
	check(a.points()==2,"Puntos por nivel")
	check(a.sell(w.game)==0 and not a.buy_gear(w.game,1) and not a.improve_tavern(w.game,0),"Sin comercio en campo")
	w.game.pos = Trade.POINTS[6]
	w.refresh()
	w.open_market()
	w.shop.pressed.emit()
	check(w.profile.visible and w.profile.tab==2,"Abrir tienda")
	await capture("tienda")
	w.profile.sell_loot.pressed.emit()
	check(w.game.gold==113 and a.price()==0,"Venta de botín")
	await character(w)
	w.close()
	w.game.pos = battle.camps[2].base
	a.hp = 1
	for i in 80:
		w._physics_process(1.0/60)
	check(w.game.town()==6 and a.hp==a.max_hp(),"Rescate tras derrota")
	pursuit(w)
	await respawn(w)
	w.game.pos = Trade.POINTS[6]
	w.refresh()
	w.game.gold = 501
	w.refresh()
	w.continue_game()
	check(not w.paused() and w.game.allowed(0,true),"Seguir tras 500 de oro")
	var saved = bytes_to_var(var_to_bytes(w.snapshot()))
	var before: String = w.encode_progress()
	w.restart()
	check(w.game.capacity()==12 and w.game.rpg.gear.is_empty(),"La partida nueva empieza sin mejoras")
	w.restore(saved)
	w.refresh()
	check(w.encode_progress()==before and w.game.town()==6,"Recuperar progreso")
	var wire: String = w.encode_progress()
	w.restart()
	check(w.decode_progress(wire) and w.encode_progress()==wire,"Estado JSON en la nube")
	check(not w.decode_progress('{"format":5}'),"No sobrescribir partidas de versiones futuras")

	migration(w)

func world_shape(w) -> void:
	var battle = w.combat
	for line in w.Roads.lines:
		var turned := 0.0
		for i in range(1,line.size()-1):
			turned += absf((line[i]-line[i-1]).angle_to(line[i+1]-line[i]))
		check(turned>1.2,"Camino con curvas")
		for p in line:
			check(Trade.inland(p)>4 and not battle.wilderness(p),"Camino seguro")
	# Distancia rápida frente a la exacta.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for n in 60:
		var p: Vector2 = Trade.POINTS[0]+Vector2(rng.randf_range(-150,150),rng.randf_range(-150,150))
		var exact := INF
		for line in w.Roads.lines:
			for i in line.size()-1:
				exact = minf(exact,p.distance_to(Geometry2D.get_closest_point_to_segment(p,line[i],line[i+1])))
		check(absf(exact-w.Roads.distance(p))<(0.3 if exact<w.Roads.NEAR else 7.0),"Distancia al camino")
	# Cuanto más lejos del camino, más fuertes.
	var life := [0.0,0.0]
	var count := [0,0]
	for camp in battle.camps:
		if battle.TYPES[camp.kind].boss:
			check(camp.rank>=5 and battle.road_distance(camp.base)>25,"Jefes lejos de los caminos")
			continue
		var far := int(battle.road_distance(camp.base)>40)
		life[far] += camp.max
		count[far] += 1
	check(count[0]>100 and count[1]>50 and life[1]/count[1]>life[0]/count[0]*2.5,"Enemigos más fuertes lejos del camino")
	for i in Trade.POINTS.size():
		check(Trade.PRICES[i].min()==Trade.PRICES[i][Trade.MAIN[i]],"Producto propio de "+Trade.TOWNS[i])
		for item in 8:
			check(w.game.cost(i,item)>Trade.PRICES[i][item],"Comprar cuesta más que vender")
	var a = w.game.rpg
	a.level = 12
	check(a.learning(1)<0.3 and a.learning(4)==1.0,"Menos experiencia con enemigos débiles")
	a.level = 1

func pursuit(w) -> void:
	# Un monstruo golpeado desde el camino debe entrar en él y atacar.
	w.restart()
	var battle = w.combat
	var a = w.game.rpg
	var line: PackedVector2Array = w.Roads.lines[0]
	var spot: Vector2 = line[int(line.size()/2)]
	var side: Vector2 = line[int(line.size()/2)-1].direction_to(spot).orthogonal()
	var foe: Dictionary = battle.camps[0]
	for enemy in battle.camps:
		if enemy!=foe:
			enemy.sleep = 999
	w.game.pos = spot+side*2
	foe.base = spot+side*4.4
	foe.pos = foe.base
	foe.hp = 500
	a.hp = a.max_hp()
	for i in 120:
		battle.tick(1.0/60)
	check(a.hp==a.max_hp() and foe.pos==foe.base,"El camino es seguro si no atacas")
	battle.cooldown = 0
	battle.attack()
	check(foe.hp<500 and foe.angry>0,"Golpear desde el camino")
	w.game.pos = spot-side*2
	for i in 150:
		battle.tick(1.0/60)
	check(a.hp<a.max_hp() and not battle.wilderness(foe.pos),"El monstruo herido ataca dentro del camino")
	w.game.pos = spot-side*27
	a.hp = 1000
	for i in 1500:
		battle.tick(1.0/60)
	check(foe.angry<=0 and foe.pos.distance_to(foe.base)<0.3,"Vuelve a su guarida")
	w.restart()

func loot_tables(battle) -> void:
	var Gear = battle.Gear
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var seen := {}
	for type in battle.TYPES:
		var minimum := 2 if type.boss else 0
		for i in 60:
			var id: int = Gear.roll(rng,2,0,minimum,type.gear)
			check(id in type.gear and Gear.rarity(id)>=minimum,"Equipo propio de "+type.name)
		seen[type.gear] = true
	check(seen.size()==battle.TYPES.size() and battle.RESPAWN==120.0,"Botín distinto y reaparición a los 2 minutos")

func character(w) -> void:
	var a = w.game.rpg
	var Gear = a.Gear
	a.gear.clear()
	a.equipped = [0,-1,40,-1,-1] as Array[int]
	check(Gear.SLOTS.size()==5 and Gear.ITEMS.size()==100,"Cien piezas")
	var names := {}
	var profiles := {}
	for id in 100:
		var row: Array = Gear.ITEMS[id]
		check(row.size()==8 and not Gear.describe(id).is_empty(),"Datos de "+Gear.title(id))
		names[row[0]] = true
		profiles[[Gear.slot_of(id)]+row.slice(2)] = true
	check(names.size()==100 and profiles.size()==100,"Piezas distintas")
	for slot in 5:
		for tier in 5:
			check(range(slot*20,slot*20+20).any(func(id): return Gear.rarity(id)==tier),"Rareza en cada ranura")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var tiers := [0,0,0,0,0]
	for i in 4000:
		tiers[Gear.rarity(Gear.roll(rng,1,0))] += 1
		check(Gear.rarity(Gear.roll(rng,4,0,2))>=2,"Botín mínimo del ogro")
	check(tiers[0]>tiers[1] and tiers[1]>tiers[2] and tiers[2]>tiers[3] and tiers[3]>tiers[4] and tiers[4]>0,"Reparto de rarezas")
	# Atributos.
	w.profile.open(0)
	var attack: int = a.power()
	var life: int = a.max_hp()
	w.profile.rows[0].main.pressed.emit()
	w.profile.rows[1].main.pressed.emit()
	check(a.power()==attack+2 and a.max_hp()==life+12 and a.points()==0,"Mejorar atributos")
	check(w.profile.rows[0].main.disabled and not a.improve(0),"Sin puntos")
	await capture("atributos")
	# Economía: cada nivel y cada mejora cuestan más que los anteriores.
	for line in a.TAVERN_COST:
		for i in range(1,line.size()):
			check(line[i]>line[i-1],"Mejoras cada vez más caras")
	for id in 100:
		check(Gear.sale(id)*4<Gear.cost(id),"Sin ganancia al revender")
	# Taberna.
	w.game.milestone = true
	w.game.gold = 1000
	w.profile.open(3)
	w.profile.rows[0].main.pressed.emit()
	check(w.game.capacity()==16 and w.game.gold==800,"Ampliar la mochila")
	await capture("taberna")
	for i in 10:
		a.improve_tavern(w.game,1)
	check(a.tavern[1]==4 or w.game.gold<a.tavern_cost(1),"Límite de mejoras")
	var gold: int = w.game.gold
	w.game.gold = 0
	check(not a.improve_tavern(w.game,0),"Mejora sin oro")
	w.game.gold = gold+6000
	# Compra, cambio y venta.
	w.profile.open(2)
	for i in 5:
		w.profile.rows[i].main.pressed.emit()
	check(a.equipped.all(func(id): return id>=0) and a.gear.size()==2,"Comprar y llenar ranuras")
	a.take(18)
	a.take(39)
	w.profile.show()
	w.profile.open(1)
	w.profile.pick(0)
	await capture("equipamiento")
	attack = a.power()
	w.profile.rows[0].main.pressed.emit()
	check(a.equipped[0]==18 and a.power()>attack and a.gear.size()==4,"Equipar conserva la pieza anterior")
	gold = w.game.gold
	var sale: int = Gear.sale(a.gear[w.profile.shown[0]])
	w.profile.rows[0].second.pressed.emit()
	check(w.game.gold==gold+sale and a.gear.size()==3,"Vender una pieza")
	while not a.full():
		a.gear.append(1)
	check(not a.take(2) and a.gear.size()==a.room(),"Inventario lleno")
	a.gear.resize(3)
	await wardrobe(w)
	a.hp = a.max_hp()
	a.equipped = [0,-1,40,-1,-1] as Array[int]

func wardrobe(w) -> void:
	var a = w.game.rpg
	var battle = w.combat
	for row in 20:
		a.equipped = [row,20+row,40+row,60+row,80+row] as Array[int]
		battle.dress()
		check(not w.hero.hat.visible,"El casco sustituye al sombrero")
		for node in [battle.head,battle.neck]+battle.boots[0]+battle.boots[1]:
			check(node.get_children().any(func(n): return not n.is_queued_for_deletion()),"Pieza visible %d" % row)
	w.profile.hide()
	w.message.text = ""
	w.refresh()
	w.hero.heading = 0.32
	w.hero.pose(0.1,Vector2.ZERO)
	await capture("atuendo")
	a.equipped = [0,-1,40,-1,-1] as Array[int]
	battle.dress()
	check(w.hero.hat.visible and battle.head.get_children().all(func(n): return n.is_queued_for_deletion()),"Recuperar el sombrero")

func respawn(w) -> void:
	var a = w.game.rpg
	var battle = w.combat
	w.restart()
	a = w.game.rpg
	var ogre: Dictionary = battle.camps.filter(func(c): return c.kind==5)[0]
	w.game.pos = ogre.base+Vector2(-1.9,0.6)
	a.equipped[4] = 99
	a.hp = a.max_hp()
	w.refresh()
	battle.tick(0.1)
	await capture("ogro")
	ogre.hp = 1
	battle.cooldown = 0
	battle.attack()
	check(ogre.sleep>0 and battle.drops.size()==1,"El ogro suelta equipo")
	var id: int = battle.drops[0].id
	check(a.Gear.rarity(id)>=2,"Calidad del botín del ogro")
	battle.drops[0].pos = w.game.pos
	battle.collect(0.01)
	check(battle.drops.is_empty() and (id in a.gear or id in a.equipped),"Recoger equipo")
	for enemy in battle.camps:
		if enemy!=ogre:
			enemy.sleep = 999
	w.game.pos = Trade.POINTS[0]
	for i in 118:
		battle.tick(1)
	check(ogre.sleep>0,"Reaparición pendiente")
	for i in 4:
		battle.tick(1)
	check(ogre.sleep<=0 and ogre.hp==ogre.max,"Reaparición del enemigo")
	w.restart()

func migration(w) -> void:
	var old := {"format":1,"checkpoint":3,"chests":[false,true,true,true,true,true],"camps":[12.0],"gold":77,
		"bag":[1,0,0,0],"pos":[24,-46],"island":false,"delivered":2,"milestone":false,"level":4,"xp":5,"hp":50,
		"owned":[2,1],"equipped":[1,1],"loot":[3,1],"kills":9,"earned":40}
	var distance: float = Trade.POINTS[0].distance_to(Trade.POINTS[1])
	check(distance>=120,"Pueblos separados")
	w.restart()
	check(w.decode_progress(JSON.stringify(old)),"Cargar partida 0.6")
	var a = w.game.rpg
	check(a.equipped==[5,-1,45,-1,-1] and a.gear==[11] and a.points()==6 and a.price()==23 and a.loot.size()==a.LOOT.size() and w.game.gold==77 and w.game.town()==3,"Convertir equipo 0.6")
	for change in [["gear",[400]],["tavern",[9,0,0,0,0]],["equipped",[25,-1,-1,-1,-1]],["gold",-4],["stats","x"]]:
		var broken: Dictionary = JSON.parse_string(w.encode_progress())
		broken[change[0]] = change[1]
		check(not w.decode_progress(JSON.stringify(broken)),"Rechazar dato dañado: "+change[0])

func capture(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if OS.has_feature("web"):
		return
	check(RenderingServer.get_current_rendering_method() == "forward_plus","Forward+")
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://Docs/"+name+".png")==OK,"Captura")

