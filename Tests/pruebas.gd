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

# Sin argumentos ejecuta todo. Con "-- comercio", "-- aventura", "-- ciudad", "-- casa", "-- encargos", "-- sonido", "-- clima", "-- urbes" o "-- caravana", solo ese bloque.
func run() -> void:
	var part := OS.get_cmdline_user_args()
	var all := part.is_empty()
	if all or "comercio" in part:
		economy()
	var world = load("res://valle.tscn").instantiate()
	world.autosave = false
	root.add_child(world)
	# Mediodía sin lluvia: las pruebas no dependen de la hora.
	world.climate.frozen = clear_noon(world.climate)
	world.climate.paint()
	await process_frame
	if all or "comercio" in part:
		await valley(world)
	if all or "aventura" in part:
		await adventure(world)
	if all or "casa" in part:
		await own_house(world)
	if all or "sonido" in part:
		await sounds(world)
	if all or "clima" in part:
		await weather(world)
	if all or "urbes" in part:
		await growing_towns(world)
		city_market(world)
	if all or "caravana" in part:
		caravan_trips(world)
	if all or "encargos" in part:
		job_shifts()
		await board_jobs(world)
	if all or "ciudad" in part:
		await own_city(world)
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
		# Con una pausa entre viajes, los precios se recuperan.
		t.trends.advance(t.trends.stamp+300,[])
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
	changing_prices()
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

func changing_prices() -> void:
	t = Trade.new()
	t.pos = Trade.POINTS[1]
	t.bag[0] = 5
	check(t.cost(1,1)==8 and t.cost(1,0)==25,"Cada ciudad vende de todo: barato lo suyo, caro lo de fuera")
	var purse := t.gold
	t.gold = 60
	check(t.allowed(0,true) and t.allowed(1,true),"Comprar lo de fuera")
	t.gold = 24
	check(not t.allowed(0,true) and t.allowed(1,true),"Lo de fuera cuesta más")
	t.gold = purse
	t.bag[0] = 30
	var first := t.value(1,0)
	check(first==Trade.PRICES[1][0],"Precio habitual")
	for i in 12:
		t.trade(0,false)
	check(t.value(1,0)<first and t.value(0,0)==Trade.PRICES[0][0],"Vender baja el precio solo en ese pueblo")
	for i in 18:
		t.trade(0,false)
	check(t.value(1,0)==first/2,"Bajada máxima")
	var copy := Trade.new()
	copy.trends.restore(JSON.parse_string(JSON.stringify(t.trends.data())))
	check(copy.value(1,0)==t.value(1,0),"Guardar los precios")
	for broken in [null,[],{"sold":3,"stamp":1},{"sold":[[99,0,1],[0,-1,1],["a",1,1],[0,0]],"stamp":1}]:
		copy.trends.restore(broken)
		check(copy.trends.sold.is_empty(),"Ignorar precios dañados")
	t.trends.advance(120,[])
	check(t.value(1,0)>first/2 and t.value(1,0)<first,"Recuperación gradual")
	t.trends.advance(60,[])
	check(t.trends.fall(1,0)>0,"Reloj atrasado")
	t.trends.advance(600,[])
	check(t.value(1,0)==first,"Recuperación completa")
	# Sucesos.
	var kinds := [0,0,0]
	for slot in 2000:
		var event: Dictionary = t.trends.happening(slot,Trade.MAIN)
		check(event==t.trends.happening(slot,Trade.MAIN),"Suceso repetible")
		if event.is_empty():
			kinds[2] += 1
			continue
		kinds[event.kind] += 1
		check(event.item!=Trade.MAIN[event.place] and event.item<8 and event.place<15,"Suceso válido")
	check(kinds.min()>200,"Variedad de sucesos")
	t.trends.event = {"kind":t.trends.SCARCITY,"place":1,"item":0,"slot":1}
	check(t.value(1,0)==16 and t.value(1,2)==Trade.PRICES[1][2],"Escasez")
	t.trends.event.kind = t.trends.FAIR
	check(t.value(1,2)>Trade.PRICES[1][2] and t.value(1,1)==Trade.PRICES[1][1],"Feria")
	t = Trade.new()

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
	var center: Vector2 = world.game.pos
	check(world.npcs.near(center)<0 and not world.action.visible,"Hay que acercarse para hablar")
	meet(world,0)
	check(world.action.visible and world.action.text.contains("comerciante"),"Botón para hablar")
	var key := InputEventKey.new()
	key.keycode = KEY_E
	key.pressed = true
	Input.parse_input_event(key)
	await process_frame
	check(world.market.visible,"Abrir mercado con E")
	world.rows[0].buy.pressed.emit()
	check(world.game.gold == 94 and world.rows[0].qty.text.begins_with("Llevas 1"),"Compra en interfaz")
	await capture("mercado")
	world.close()
	world.game.pos = center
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
	world.market.passage.pressed.emit()
	world.voyage(4)
	check(world.game.island and world.hero.position.x == Trade.POINTS[4].x,"Barco en interfaz")
	world.game.gold = 500
	world.refresh()
	check(world.victory.visible,"Victoria")
	world.restart()
	check(not world.victory.visible and world.game.gold == 100,"Reinicio")

# Coloca al jugador junto a uno de los tres personajes del pueblo.
func meet(w, who: int) -> void:
	w.close()
	w.game.pos = w.npcs.spot(w.game.town(),who)+w.npcs.FRONT
	check(w.game.clear(w.game.pos) and w.npcs.near(w.game.pos)==who,"Hueco para hablar con "+w.npcs.TITLES[who])
	w.refresh()

# Secciones comunes: cada una se abre desde cualquier otra y se cierra tocando fuera.
func check_menus(w) -> void:
	w.close()
	for id in w.SECTIONS.size():
		if not w.section_open(id):
			continue
		w.open_section(id)
		var open: Array = w.windows().filter(func(n): return n.visible)
		check(open.size()==1 and open[0].section()==id and w.paused(),"Abrir %s" % w.SECTIONS[id][0])
		if id!=w.MAP:
			fits(w,open[0])
		for other in w.SECTIONS.size():
			check(open[0].sections[other].visible==(w.section_open(other) or other==id),"Secciones a la vista")
		for a in open[0].sections:
			for b in open[0].sections+[open[0].back]:
				check(a==b or not a.visible or not a.get_rect().intersects(b.get_rect()),"Pestañas sin pisarse")
	w.open_section(w.GOALS)
	w.board_panel.sections[w.HERO].pressed.emit()
	check(w.profile.visible and not w.board_panel.visible,"Pasar de una sección a otra")
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	tap.position = w.view_size/2
	w._unhandled_input(tap)
	check(w.profile.visible,"Tocar dentro no cierra")
	tap.position = Vector2(2,2)
	w._unhandled_input(tap)
	check(not w.paused(),"Tocar fuera cierra")
	w.open_profile()
	w.profile.back.pressed.emit()
	check(not w.paused(),"Cerrar con el aspa")

func screens(w) -> void:
	# Los paneles deben caber en horizontal con la interfaz de móvil y la de escritorio.
	for touch in [true,false]:
		w.touch_screen = touch
		w.resize()
		var base := Vector2(800,450) if touch else Vector2(960,540)
		var window := Vector2(root.size)
		var area := Rect2(Vector2.ZERO,window/minf(window.x/base.x,window.y/base.y)).grow(0.1)
		for node in [w.profile,w.market,w.route_map,w.victory,w.toggle,w.action,w.attack_button,w.mission]:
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
	check(w.route_map.size.x>=root.get_visible_rect().size.x-20,"Mapa a pantalla completa")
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
	check(w.rows.size()==8 and w.rows.all(func(r): return r.buy.visible and r.sell.disabled),"Mercado con los ocho productos")
	fits(w,w.market)
	w.close()
	w.game.bag = [0,1,1,1,1,0,0,0] as Array[int]
	w.open_market()
	check(w.rows[1].name.text=="Madera" and not w.rows[1].sell.disabled and w.rows[0].sell.disabled,"Se vende lo que se lleva")
	w.rows[1].sell.pressed.emit()
	w.rows[1].sell.pressed.emit()
	check(w.game.bag==([0,0,1,1,1,0,0,0] as Array[int]) and w.rows[1].name.text=="Madera","Las filas no se mueven al vender")
	# Cantidad por toque.
	w.game.bag = [0,0,7,0,0,0,0,0] as Array[int]
	w.market.lots[1].pressed.emit()
	w.rows[2].sell.pressed.emit()
	check(w.game.bag[2]==2 and w.lot==5,"Vender de cinco en cinco")
	w.market.lots[2].pressed.emit()
	w.rows[2].sell.pressed.emit()
	check(w.game.bag[2]==0,"Venderlo todo")
	var purse: int = w.game.gold
	w.game.milestone = true
	w.game.gold = 1000
	w.game.milestone = true
	w.rows[Trade.MAIN[w.game.town()]].buy.pressed.emit()
	check(w.game.cargo()==w.game.capacity() and w.rows.all(func(r): return r.buy.disabled),"Comprar hasta llenar")
	w.game.gold = purse
	w.game.bag.fill(0)
	w.market.lots[0].pressed.emit()
	check_menus(w)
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
	for i in 60:
		await process_frame
		if not w.path.is_empty():
			break
	for i in 600:
		if w.path.is_empty():
			break
		w._physics_process(1.0/60)
	check(w.game.pos.distance_to(wolf.pos)<3.0,"Ir a la caza desde el mapa (%s, lobo %s, vida %d)" % [w.game.pos,wolf.pos,a.hp])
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
	meet(w,1)
	w.action.pressed.emit()
	check(w.profile.visible and w.profile.tab==3,"El tabernero abre la taberna")
	w.close()
	w.open_profile(2)
	check(w.profile.tab==0,"Sin tienda lejos del tendero")
	meet(w,2)
	w.action.pressed.emit()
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
	check(not w.paused() and w.game.allowed(5,true),"Seguir tras 500 de oro")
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
	check(not w.decode_progress('{"format":14}'),"No sobrescribir partidas de versiones futuras")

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
	a.equipped = [0,-1,40,-1,-1,-1,-1,-1,-1] as Array[int]
	check(Gear.SLOTS.size()==9 and Gear.ITEMS.size()==240,"240 piezas")
	var names := {}
	var profiles := {}
	for id in 240:
		var row: Array = Gear.ITEMS[id]
		check(row.size()==8 and not Gear.describe(id).is_empty(),"Datos de "+Gear.title(id))
		names[row[0]] = true
		profiles[[Gear.kind_of(id)]+row.slice(2)] = true
	check(names.size()==240 and profiles.size()==240,"Piezas distintas")
	var looks := {}
	for kind in 8:
		check(range(240).filter(func(id): return Gear.kind_of(id)==kind).size()==30,"Treinta piezas por clase")
		for index in 30:
			looks[[kind,index]] = true
	for id in 240:
		looks.erase([Gear.kind_of(id),Gear.index_of(id)])
	check(looks.is_empty(),"Un modelo por pieza")
	var Outfit = w.combat.look.Outfit
	for table in [Outfit.HEAD,Outfit.BODY,Outfit.FEET,Outfit.NECK,Outfit.HANDS,Outfit.LEGS,Outfit.BANDS]:
		var unique := {}
		for row in table:
			unique[row] = true
		check(table.size()==30 and unique.size()==30,"Treinta aspectos distintos")
	var blades := {}
	for i in 30:
		blades[load("res://armas/%02d.res" % i).resource_name] = true
	check(blades.size()==30,"Cada arma con su modelo")
	for slot in 8:
		for tier in 5:
			check(range(240).any(func(id): return Gear.kind_of(id)==slot and Gear.rarity(id)==tier),"Rareza en cada ranura")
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
	w.game.milestone = true
	w.game.gold = 1000
	meet(w,1)
	w.profile.show()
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
	meet(w,2)
	w.game.gold = 9000
	w.profile.show()
	w.profile.open(2)
	for i in 8:
		w.profile.rows[i].main.pressed.emit()
	check(a.equipped.slice(0,8).all(func(id): return id>=0) and a.equipped[8]<0 and a.gear.size()==2,"Comprar y llenar huecos")
	await capture("tienda")
	a.take(18)
	a.take(39)
	a.take(238)
	check(a.equipped[8]==238,"Segundo anillo")
	w.profile.open(1)
	check(w.profile.shown.size()==4,"Inventario completo")
	w.profile.pick(0)
	check(w.profile.shown.size()==2 and a.gear[w.profile.shown[0]]==18,"Filtrar por hueco")
	w.profile.choose(0)
	check(w.profile.change.text.contains("ATQ"),"Comparar con lo puesto")
	await capture("equipamiento")
	attack = a.power()
	w.profile.wear_button.pressed.emit()
	check(a.equipped[0]==18 and a.power()>attack and a.gear.size()==4,"Equipar conserva la pieza anterior")
	gold = w.game.gold
	w.profile.choose(0)
	var sale: int = Gear.sale(a.gear[w.profile.chosen])
	w.profile.sell_button.pressed.emit()
	check(w.game.gold==gold+sale and a.gear.size()==3,"Vender una pieza")
	w.profile.pick(8)
	w.profile.wear_button.pressed.emit()
	check(a.equipped[8]<0 and 238 in a.gear,"Quitar una pieza")
	w.profile.choose(w.profile.shown.find(a.gear.find(238)))
	w.profile.wear_button.pressed.emit()
	check(a.equipped[8]==238 and a.gear.size()==3,"Poner el anillo en el hueco elegido")
	while not a.full():
		a.gear.append(1)
	check(not a.take(2) and a.gear.size()==a.room(),"Inventario lleno")
	a.gear.resize(3)
	await wardrobe(w)
	a.hp = a.max_hp()
	a.equipped = [0,-1,40,-1,-1,-1,-1,-1,-1] as Array[int]

func wardrobe(w) -> void:
	var a = w.game.rpg
	var battle = w.combat
	for row in 30:
		var full := []
		for slot in 9:
			var kind: int = mini(slot,7)
			full.append(range(240).filter(func(id): return battle.Gear.kind_of(id)==kind and battle.Gear.index_of(id)==row)[0])
		a.equipped.assign(full)
		battle.dress()
		check(not w.hero.hat.visible,"El casco sustituye al sombrero")
		for slot in 9:
			check(battle.look.parts[slot].any(func(node): return node.get_children().any(func(n): return n is MeshInstance3D and not n.is_queued_for_deletion() or n.get_child_count()>0)),"Pieza visible %d en %d" % [row,slot])
	w.profile.hide()
	w.message.text = ""
	w.refresh()
	w.hero.heading = 0.32
	w.hero.pose(0.1,Vector2.ZERO)
	await capture("atuendo")
	a.equipped = [0,-1,40,-1,-1,-1,-1,-1,-1] as Array[int]
	battle.dress()
	check(w.hero.hat.visible and battle.look.parts[1][0].get_children().all(func(n): return n.is_queued_for_deletion()),"Recuperar el sombrero")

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
	check(a.equipped==[5,-1,45,-1,-1,-1,-1,-1,-1] and a.gear==[11] and a.points()==6 and a.price()==23 and a.loot.size()==a.LOOT.size() and w.game.gold==77 and w.game.town()==3,"Convertir equipo 0.6")
	for change in [["gear",[400]],["tavern",[9,0,0,0,0]],["equipped",[25,-1,-1,-1,-1,-1,-1,-1,-1]],["equipped",[0,-1,40,-1,-1,-1,-1,-1,160]],["gold",-4],["stats","x"]]:
		var broken: Dictionary = JSON.parse_string(w.encode_progress())
		broken[change[0]] = change[1]
		check(not w.decode_progress(JSON.stringify(broken)),"Rechazar dato dañado: "+change[0])

# Calidad gráfica: se puede cambiar y baja sola si el dispositivo no llega.
func graphics(w) -> void:
	var scene = w.ambience
	var map = w.get_node("Mapa")
	for data in map.MATERIALS:
		for layer in ["Diffuse","nor_gl","Rough"]:
			check(ResourceLoader.exists("res://pbr/%s_%s.webp" % [data[0],layer]),"Textura de "+data[0])
	check(scene.spots.size()>=60,"Faroles y fuegos")
	w.game.pos = Trade.POINTS[0]+Vector2(3,9)
	scene.cell = Vector2i(1<<20,0)
	scene._process(0.016)
	check(scene.lights.all(func(l): return l.visible) and scene.halos.multimesh.instance_count>=4,"Luces cercanas")
	check(scene.rays.multimesh.instance_count>0 and scene.env.glow_enabled and scene.env.adjustment_enabled,"Efectos altos")
	scene.high = false
	scene.apply()
	scene._process(0.016)
	check(not scene.env.glow_enabled and not scene.rays.visible and scene.lights.all(func(l): return not l.visible),"Efectos bajos")
	check(scene.mirror.render_target_update_mode==SubViewport.UPDATE_DISABLED and not scene.particles.air.emitting,"Sin reflejo ni partículas en bajos")
	check(w.get_tree().get_nodes_in_group("detalle").all(func(n): return not n.visible),"Sin hierba en bajos")
	scene.high = true
	scene.apply()
	# Reflejo plano solo junto al agua, con la cámara simétrica.
	w.game.pos = Trade.POINTS[3]+Vector2(38,0)
	w.camera()
	scene._process(0.6)
	check(scene.mirror.render_target_update_mode==SubViewport.UPDATE_ALWAYS and scene.mirroring>0,"Reflejo en la costa")
	check(absf(scene.mirror_cam.global_position.y+w.cam.global_position.y-2*scene.SEA)<0.01 and scene.mirror_cam.global_basis.determinant()>0.9,"Cámara espejo")
	w.game.pos = Trade.POINTS[0]+Vector2(3,9)
	w.camera()
	scene._process(0.6)
	check(scene.mirror.render_target_update_mode==SubViewport.UPDATE_DISABLED,"Sin reflejo tierra adentro")
	check(scene.particles.smokes[0].emitting,"Humo en las chimeneas")
	w.game.pos = Vector2(-106,-60)
	map._process(0.02)
	var growth: Array = w.get_tree().get_nodes_in_group("detalle")
	check(growth.size()>=2 and growth.any(func(n): return n.visible and n.multimesh.instance_count>100),"Hierba y calcomanías")
	for kind in w.combat.TYPES.size():
		var beast = load("res://monstruos.gd").new()
		w.add_child(beast)
		beast.setup(kind)
		beast.pose(0.1,true,Vector2.RIGHT,0.0)
		check(beast.rig.get_bone_count()>=10 and not beast.find_children("*","MeshInstance3D",true,false).is_empty(),"Esqueleto de "+w.combat.TYPES[kind].name)
		beast.die()
		beast._process(2.0)
		check(not beast.visible,"Muerte de "+w.combat.TYPES[kind].name)
		beast.revive()
		check(beast.visible and beast.scale==Vector3.ONE,"Reaparición de "+w.combat.TYPES[kind].name)
		beast.free()

# Fundar, construir, producir y guardar una ciudad propia.
func own_city(w) -> void:
	graphics(w)
	w.restart()
	var City = w.City
	var now: float = floorf(Time.get_unix_time_from_system())
	for i in City.PLOTS.size():
		var p: Vector2 = City.PLOTS[i][1]
		check(Trade.inland(p)>City.CLEARING and w.combat.road_distance(p)>City.CLEARING and w.combat.town_distance(p)>50,"Sitio de "+City.PLOTS[i][0])
		check(w.combat.camps.all(func(c): return c.base.distance_to(p)>City.CLEARING),"Parcela sin guaridas")
		check(w.combat.wilderness(p),"La parcela libre no es segura")
		check(not w.grid.get_point_path(w.game.cell(Trade.POINTS[0]),w.game.cell(p+Vector2(0,1))).is_empty(),"Camino a "+City.PLOTS[i][0])
	w.game.pos = City.PLOTS[0][1]+Vector2(0,1)
	w.refresh()
	check(w.action.visible and w.action.text=="Ver parcela","Cartel de la parcela")
	w.action.pressed.emit()
	check(w.town_panel.visible and w.town_panel.main.disabled,"Nivel y oro para fundar")
	w.game.milestone = true
	w.game.rpg.level = 3
	w.game.gold = 700
	w.refresh()
	check(not w.town_panel.main.disabled,"Se puede fundar")
	fits(w,w.town_panel)
	await capture("parcela")
	w.town_panel.field.text = "  Villa <Ñandú>  "
	w.town_panel.main.pressed.emit()
	var c = w.game.city
	check(c.founded() and c.title=="Villa Ñandú" and w.game.gold==100 and c.levels[0]==1 and c.people()==2,"Fundar")
	check(w.town_panel.tab==w.town_panel.BUILD and not w.combat.wilderness(c.center()),"Ciudad segura")
	check(not c.can_found(w.game,1),"Una sola ciudad")
	w.close()
	check(w.region.text=="Villa Ñandú" and w.nearby()<0,"Nombre en pantalla")
	w.visit_plot(0)
	for i in 400:
		w._physics_process(1.0/60)
	check(w.nearby()==w.MAYOR and w.action.text.contains("alcalde"),"Llegar al alcalde")
	w.action.pressed.emit()
	check(w.town_panel.visible,"El alcalde abre la ciudad")
	# Construcción: oro, mercancías de la mochila y del almacén y límite del ayuntamiento.
	check(not c.construct(w.game,City.FARM),"Faltan materiales")
	w.game.gold = 180
	w.game.bag[1] = 3
	w.game.bag[4] = 2
	c.store[1] = 1.0
	w.refresh()
	w.town_panel.cards[City.FARM].act.pressed.emit()
	check(c.levels[City.FARM]==1 and w.game.gold==0 and w.game.cargo()==0 and c.stored()==0,"Construir granja")
	w.game.gold = 5000
	w.game.bag[1] = 20
	w.game.bag[4] = 20
	check(c.obstacle(w.game,City.FARM).contains("ayuntamiento") and not c.construct(w.game,City.FARM),"Límite del ayuntamiento")
	w.game.bag.fill(0)
	# Producción.
	w.town_panel.open(w.town_panel.MANAGE)
	for i in 3:
		w.town_panel.crews[0].more.pressed.emit()
	check(c.workers==[2,0,0] and c.idle()==0 and w.town_panel.crews[0].more.disabled,"Repartir vecinos")
	c.stamp = now
	c.advance(now+3600)
	check(absf(c.store[0]-4)<0.01,"Producción por hora")
	c.advance(now+3600*100)
	check(absf(c.store[0]-36)<0.01,"Tope de ocho horas")
	c.advance(now)
	check(absf(c.store[0]-36)<0.01,"Reloj atrasado")
	c.store[1] = 23.0
	c.advance(now+3600)
	check(c.stored()<=60.001 and absf(c.store[0]-37)<0.01,"Almacén lleno")
	check(c.withdraw(w.game,0)==12 and w.game.cargo()==12 and c.units(0)==25,"Cargar la mochila")
	check(c.deposit(w.game)==12 and w.game.cargo()==0,"Guardar la mochila")
	check(c.sell(w.game)==0,"Sin mercado no se vende")
	# Ciudad completa.
	for level in range(1,6):
		for i in 8:
			if i==City.HALL and level==1 or i==City.FARM and level==1:
				continue
			w.game.gold = 9999
			w.game.bag.fill(50)
			check(c.construct(w.game,i),"Construir %s %d" % [City.BUILDINGS[i],level])
			if level==2 and i==City.WALL:
				w.quarter.rebuild()
				check_streets(w)
	w.quarter.rebuild()
	check_streets(w)
	check(c.people()==17+int(c.folk/c.HANDS) and c.folk>700 and c.folk<=c.ROOMS[5] and c.room()==300 and c.gold_cost(0)<0 and not c.construct(w.game,0),"Nivel máximo")
	w.game.bag.fill(0)
	for i in 3:
		while c.assign(i,1):
			pass
	check(c.idle()==0,"Todos trabajan")
	w.game.gold = 10
	var payment: int = c.price(w.game)
	w.refresh()
	fits(w,w.town_panel)
	await capture("gestion")
	w.town_panel.open(w.town_panel.BUILD)
	await capture("edificios")
	w.town_panel.open(w.town_panel.MANAGE)
	var full: Array[float] = c.store.duplicate()
	w.town_panel.sell.pressed.emit()
	check(payment>0 and w.game.gold==10+payment and c.stored()<1,"Vender el almacén")
	var left: Array[float] = c.store
	c.store = full
	check(c.price(w.game)<payment,"Vender otra vez paga menos")
	c.store = left
	w.close()
	w.zoom = 20
	w.refresh()
	for i in 20:
		w.quarter._process(0.1)
	await capture("ciudad")
	w.zoom = 11.5
	# Guardado, datos dañados y partida anterior sin ciudad.
	var wire: String = w.encode_progress()
	check(wire.length()<30000,"Tamaño del guardado")
	w.restart()
	check(not w.game.city.founded() and w.combat.wilderness(City.PLOTS[0][1]) and w.game.clear(City.PLOTS[0][1]+Vector2(0,-10)),"Partida nueva sin ciudad")
	check(w.decode_progress(wire) and w.game.city.levels.all(func(v): return v==5) and is_equal_approx(w.game.city.stored(),JSON.parse_string(wire).city.store.reduce(func(x,y): return x+y)) and w.game.city.title=="Villa Ñandú","Recuperar la ciudad")
	check(not w.game.clear(City.PLOTS[0][1]+Vector2(0,-10)),"Edificios de la ciudad cargada")
	for change in [["plot",9],["title",""],["levels",[1,2,0,0,0,0,0,0]],["workers",[50,0,0]],["store",[999,0,0,0,0,0,0,0]],["stamp",-1]]:
		var broken: Dictionary = JSON.parse_string(wire)
		broken.city[change[0]] = change[1]
		check(not w.decode_progress(JSON.stringify(broken)),"Rechazar ciudad dañada: "+change[0])
	var old: Dictionary = JSON.parse_string(wire)
	old.format = 5
	old.erase("city")
	check(w.decode_progress(JSON.stringify(old)) and not w.game.city.founded(),"Partida 0.14 sin ciudad")
	w.restart()
	await city_fixes(w)
	old_fixes(w)

# Fallos corregidos en la 0.17.2.
func old_fixes(w) -> void:
	w.checkpoint = 4
	for pair in [[20,20],[15,15],[21,20],[500,450]]:
		w.game.gold = pair[0]
		w.rescue()
		check(w.game.island and w.game.gold==pair[1],"Pasaje tras el rescate con %d" % pair[0])
	w.restart()
	w.game.gold = 20
	w.rescue()
	check(w.game.gold==18,"Rescate en tierra firme")
	w.must_turn = true
	var key := InputEventKey.new()
	key.keycode = KEY_M
	key.pressed = true
	w._unhandled_key_input(key)
	check(not w.route_map.visible,"Teclado en pausa")
	w.must_turn = false
	# Archivos propios de la prueba: nunca se toca la partida real.
	var source := "user://prueba-danada.save"
	for content in [{"format":6,"gold":-5},[1,2]]:
		var file := FileAccess.open(source,FileAccess.WRITE)
		file.store_var(content)
		file.close()
		w.read_file(source)
		check(w.storage_warning.is_empty() and FileAccess.file_exists(source+".copia"),"Copia de la partida dañada")
		DirAccess.remove_absolute(source)
		DirAccess.remove_absolute(source+".copia")
	w.restart()

# Fallos corregidos en la 0.17.1.
func city_fixes(w) -> void:
	var City = w.City
	var plot: Vector2 = City.PLOTS[0][1]
	# Cargar una partida guardada donde ahora hay un cartel.
	check(not w.game.clear(plot+Vector2(0,-1)),"El cartel ocupa sitio")
	w.game.pos = plot+Vector2(0,-1)
	var wire: String = w.encode_progress()
	w.restart()
	# Como al arrancar: la posición se lee antes de colocar los carteles.
	for spot in w.quarter.own:
		w.game.obstacles.erase(spot)
	check(w.decode_progress(wire),"Cargar sobre un cartel")
	check(w.game.clear(w.game.pos) and w.game.pos.distance_to(plot)<4,"Salir de un cartel")
	# Fundar justo donde se pone el alcalde.
	w.game.rpg.level = 3
	w.game.gold = 700
	w.game.pos = plot+w.quarter.MAYOR
	check(w.game.clear(w.game.pos),"Detrás del cartel se puede estar")
	check(w.game.city.found(w.game,0,"Prueba",Time.get_unix_time_from_system()),"Fundar detrás del cartel")
	w.settle()
	check(w.game.clear(w.game.pos),"No quedar atrapado al fundar")
	var from: Vector2 = w.game.pos
	for way in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		for i in 20:
			w.game.walk(way,0.05)
	check(from!=w.game.pos or w.game.clear(from+Vector2(0,1)),"Andar tras fundar")
	# Una chimenea por casa, sin copias al reconstruir.
	w.game.city.levels[City.HOUSES] = 3
	for i in 3:
		w.quarter.rebuild()
	check(w.quarter.vents.size()==3 and w.ambience.extra_vents.size()==3,"Una chimenea por casa")
	# El mapa ignora las parcelas que ya no dibuja.
	w.show_map()
	var chart = w.find_children("*","Control",true,false).filter(func(n): return n.has_method("choose") and n.has_method("chart"))[0]
	w.path.clear()
	w.game.pos = plot+w.quarter.MAYOR+w.npcs.FRONT
	var hidden: Vector2 = City.PLOTS[3][1]
	chart.focus(hidden)
	chart.choose(chart.chart(hidden)+Vector2(12,0))
	await process_frame
	await process_frame
	check(w.path.is_empty() or w.path[-1].distance_to(hidden+Vector2(0,1))>1.0,"Parcela oculta en el mapa")
	w.stop()
	w.close()
	# La muralla vacía las guaridas que quedan dentro.
	var camp: Dictionary = w.combat.camps[0]
	var base: Vector2 = camp.base
	camp.base = plot+Vector2(0,32)
	camp.pos = camp.base
	camp.sleep = 0.0
	w.game.pos = plot+Vector2(0,20)
	w.combat.tick(0.016)
	check(camp.sleep<=0 and camp.node!=null,"Guarida fuera de la zona segura")
	w.game.city.levels[City.WALL] = 3
	w.combat.tick(0.016)
	check(camp.sleep>0 and camp.node==null,"Guarida dentro de la muralla")
	camp.base = base
	camp.pos = base
	w.restart()
	check(w.quarter.vents.is_empty(),"Sin humo en la parcela vacía")

func check_streets(w) -> void:
	var middle: Vector2 = w.game.city.center()
	for street in w.quarter.STREETS:
		for step in 41:
			var p: Vector2 = middle+street[0].lerp(street[1],step/40.0)
			check(w.game.clear(p),"Calle libre en %s" % (p-middle))
	check(w.game.clear(middle+w.quarter.MAYOR+w.npcs.FRONT),"Sitio junto al alcalde")
	check(not w.grid.get_point_path(w.game.cell(Trade.POINTS[0]),w.game.cell(middle)).is_empty(),"Entrar en la ciudad")

func fits(w, node: Control) -> void:
	for touch in [true,false]:
		w.touch_screen = touch
		w.resize()
		for part in node.get_children():
			if part.visible:
				check(Rect2(Vector2.ZERO,node.size).grow(0.5).encloses(Rect2(part.position,part.size)),"Cabe en el panel: %s %s" % [part.get_class(),Rect2(part.position,part.size)])
		check(Rect2(Vector2.ZERO,w.view_size).grow(0.5).encloses(Rect2(node.position,node.size)),"Panel de ciudad en pantalla")

func capture(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if OS.has_feature("web"):
		return
	check(RenderingServer.get_current_rendering_method() == "forward_plus","Forward+")
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://Docs/"+name+".png")==OK,"Captura")


# Casa con taller, mostrador, vendedor y personajes que comercian.
func own_house(w) -> void:
	w.restart()
	var now := floorf(Time.get_unix_time_from_system())
	# En todos los pueblos se llega a la puerta, a la cola, al puesto y al vendedor.
	for town in Trade.POINTS.size():
		w.game.island = town==4
		w.game.home.town = town
		w.game.home.level = 5
		w.game.home.clerk = true
		w.quarter.rebuild()
		var walkable: Array = w.people.reachable(town)
		var origin: Vector2 = Trade.POINTS[town]
		check(walkable.size()>250,"Sitio para pasear en "+Trade.TOWNS[town])
		for spot in [w.game.home.DOOR,w.game.home.DOOR+Vector2(0,0.6),w.people.STALL]+w.game.home.QUEUE:
			check(w.game.cell(origin+spot) in walkable,"Llegar a %s en %s" % [spot,Trade.TOWNS[town]])
		for who in 3:
			check(w.game.cell(w.npcs.spot(town,who)+w.npcs.FRONT) in walkable,"Llegar a los personajes de "+Trade.TOWNS[town])
	w.restart()
	check(not w.game.home.owned() and w.quarter.clerk==null,"Partida nueva sin casa")
	# Cada recurso tiene su taller, que cabe en su sitio en cualquier nivel.
	var looks := {}
	for town in Trade.POINTS.size():
		for level in range(1,6):
			w.game.home.town = town
			w.game.home.level = level
			w.quarter.rebuild()
			var pieces := 0
			for node in w.quarter.get_children():
				if node is MultiMeshInstance3D and not node.is_queued_for_deletion():
					pieces += node.multimesh.instance_count
			if not looks.has(Trade.MAIN[town]):
				looks[Trade.MAIN[town]] = {}
			check(looks[Trade.MAIN[town]].get(level,pieces)==pieces,"Mismo taller para el mismo recurso")
			looks[Trade.MAIN[town]][level] = pieces
	check(looks.size()==8 and looks.values().all(func(l): return l[5]>l[1]),"Ocho talleres que crecen")
	w.restart()
	# Compra.
	w.game.milestone = true
	w.game.pos = Trade.POINTS[0]+w.game.home.DOOR
	w.refresh()
	check(w.action.visible and w.action.text=="Ver casa en venta","Cartel de la casa")
	w.action.pressed.emit()
	check(w.home_panel.visible and w.paused() and w.home_panel.purchase.disabled,"Casa sin oro suficiente")
	fits(w,w.home_panel)
	w.game.gold = 3000
	w.refresh()
	w.home_panel.purchase.pressed.emit()
	var h = w.game.home
	check(h.town==0 and w.game.gold==2000 and not h.can_hire(w.game),"Comprar la casa")
	w.home_panel.cards[0].act.pressed.emit()
	check(h.level==1 and h.units()==6 and w.game.gold==1000,"Montar el taller")
	w.home_panel.cards[1].act.pressed.emit()
	check(h.clerk and w.game.gold==500 and w.quarter.clerk!=null,"Contratar al vendedor")
	fits(w,w.home_panel)
	check(h.supplies(w.game)=={1:4,4:2} and h.obstacle(w.game)=="Falta oro","Mejorar pide oro")
	w.game.gold = 4000
	check(h.obstacle(w.game)=="Faltan mercancías","Mejorar pide mercancías de fuera")
	w.game.gold = 500
	# Producción, almacén y mostrador.
	h.stamp = now
	check(h.advance(now+3600)==0 and h.units()==26,"Producción por hora")
	h.advance(now+3600*50)
	check(h.units()==50,"Almacén lleno")
	h.advance(now)
	check(h.units()==50,"Reloj atrasado")
	w.home_panel.take_one.pressed.emit()
	check(w.game.bag[0]==1 and h.units()==49,"Coger del almacén")
	w.home_panel.show_one.pressed.emit()
	w.home_panel.show_all.pressed.emit()
	check(h.counter==49 and h.units()==0,"Poner en el mostrador")
	w.home_panel.remove.pressed.emit()
	check(h.counter==0 and h.units()==49,"Retirar del mostrador")
	w.home_panel.show_all.pressed.emit()
	await capture("casa")
	# Clientes con el juego cerrado.
	var first: int = w.game.value(0,0)
	check(h.serve(w.game,2)==2 and h.till==first*2 and h.counter==47 and w.game.trends.fall(0,0)>0.03,"Un cliente paga y baja el precio")
	h.stamp = now
	h.wait = 0
	check(h.advance(now+450)==10,"Clientes que llegan")
	check(h.catch_up(w.game,now+8*3600)==47 and h.counter==0 and h.till>first*6,"Vender con el juego cerrado")
	check(h.catch_up(w.game,now+9*3600)==0 and h.advance(now+10*3600)==0,"Mostrador vacío")
	var till: int = h.till
	var gold: int = w.game.gold
	w.refresh()
	w.home_panel.collect.pressed.emit()
	check(h.till==0 and w.game.gold==gold+till,"Recoger el oro")
	# Mozo de carga.
	w.game.gold = 400
	w.refresh()
	check(w.home_panel.cards[2].act.disabled,"Mozo sin oro")
	w.game.gold = 1100
	h.store = 10.0
	w.refresh()
	w.home_panel.cards[2].act.pressed.emit()
	check(h.porter and w.game.gold==100 and h.counter==10 and h.units()==0 and w.quarter.porter!=null,"El mozo llena el mostrador")
	fits(w,w.home_panel)
	w.home_panel.remove.pressed.emit()
	check(h.counter==0 and not h.hauling,"Retirar género para al mozo")
	w.home_panel.cards[2].act.pressed.emit()
	check(h.hauling and h.counter==10,"Reanudar el transporte")
	for level in [1,5]:
		h.level = level
		h.store = 0.0
		h.counter = 0
		h.stamp = now
		h.wait = 0
		w.game.trends.sold.clear()
		var earned: int = h.till
		var sold: int = h.catch_up(w.game,now+20*3600)
		var made: int = h.RATE[level-1]*8
		print("Ocho horas, nivel %d: fabrica %d, vende %d por %d de oro" % [level,made,sold,h.till-earned])
		check(absi(sold+h.counter+h.units()-made)<=1 and sold>made*0.85,"Aprovechar las ocho horas en el nivel %d" % level)
	h.level = 1
	h.store = 0
	h.till = 0
	for i in 200:
		w.quarter._process(0.05)
	# Un vecino acude andando al mostrador.
	w.close()
	h.counter = 10
	h.stamp = Time.get_unix_time_from_system()
	h.wait = 0
	w.people.reset()
	w.people._process(0.05)
	check(w.people.folk.size()>=5 and w.people.send_customer(),"Un vecino sale hacia el mostrador")
	for i in 900:
		w.people._process(0.05)
		if h.till>0:
			break
	check(h.till>0 and h.counter<10,"El vecino compra")
	w.zoom = 9
	for i in 8:
		w.people._process(0.05)
		w.quarter._process(0.05)
	w.refresh()
	await capture("mostrador")
	w.zoom = 11.5
	# Un mercader vende su carga en el pueblo y se surte en el mostrador.
	var who: Dictionary = w.people.traders[0]
	w.game.trends.sold.clear()
	h.counter = 15
	h.till = 0
	who.merge({"town":0,"load":5,"item":2,"gold":50,"state":w.people.ROAD,"pos":Trade.POINTS[0],"route":PackedVector2Array(),"step":0},true)
	for i in 900:
		w.people._process(0.05)
		if who.state==w.people.RETURN:
			break
	check(absf(w.game.trends.fall(0,2)-0.1)<0.045 and h.till>0 and who.load>=4 and who.item==0,"El mercader comercia")
	# Una hora de comercio sin el jugador: los precios se mueven sin hundirse.
	h.clerk = false
	w.game.pos = Vector2(-18,61)
	w.game.trends.sold.clear()
	var deepest := 0.0
	var total := 0.0
	var samples := 0
	w.game.trends.stamp = now
	for second in 1800:
		for who_else in w.people.traders:
			w.people.move(who_else,1.0)
			if who_else.route.size()<=who_else.step:
				w.people.trade(who_else,1.0)
		w.game.trends.advance(now+second,Trade.MAIN)
		if second%30==0:
			for town in 15:
				for item in 8:
					if item!=Trade.MAIN[town]:
						var low: float = w.game.trends.fall(town,item)
						deepest = maxf(deepest,low)
						total += low
						samples += 1
	print("Bajada media por los mercaderes: %.3f, máxima: %.2f" % [total/samples,deepest])
	check(deepest>0.08 and total/samples<0.15,"Efecto de los mercaderes en los precios")
	check(w.people.traders.all(func(t): return t.gold>=0 and t.load<=8),"Cuentas de los mercaderes")
	# Mejoras, guardado y venta.
	h.clerk = true
	for level in range(2,6):
		w.game.gold = 10000
		w.game.bag.fill(0)
		for id in h.supplies(w.game):
			w.game.bag[id] = h.supplies(w.game)[id]
		check(w.game.cargo()<=Trade.CAPACITY and h.improve(w.game) and w.game.cargo()==0,"Mejorar el taller")
	check(h.level==5 and h.room()==280 and not h.improve(w.game),"Taller completo")
	var wire: String = w.encode_progress()
	w.restart()
	check(w.decode_progress(wire) and w.game.home.level==5 and w.game.home.clerk and w.encode_progress()==wire,"Recuperar la casa")
	for change in [["town",15],["level",6],["counter",281],["store",-1],["clerk",3],["porter","x"],["till","x"]]:
		var broken: Dictionary = JSON.parse_string(wire)
		broken.home[change[0]] = change[1]
		check(not w.decode_progress(JSON.stringify(broken)),"Rechazar casa dañada: "+change[0])
	var earlier: Dictionary = JSON.parse_string(wire)
	earlier.format = 7
	earlier.home.erase("porter")
	earlier.home.erase("hauling")
	check(w.decode_progress(JSON.stringify(earlier)) and w.game.home.clerk and not w.game.home.porter,"Casa de la 0.20 sin mozo")
	var old: Dictionary = JSON.parse_string(wire)
	old.format = 6
	old.erase("home")
	check(w.decode_progress(JSON.stringify(old)) and not w.game.home.owned(),"Partida anterior sin casa")
	check(w.decode_progress(wire),"Volver a cargar")
	h = w.game.home
	h.store = 3
	check(h.leave(w.game)==0,"No se vende con género dentro")
	h.store = 0
	h.counter = 0
	h.till = 7
	gold = w.game.gold
	var back: int = h.refund()
	check(h.leave(w.game)==back+7 and w.game.gold==gold+back+7 and not h.owned(),"Vender la casa")
	w.restart()

# Tablones, encargos, fama, logros y títulos.
func board_jobs(w) -> void:
	w.restart()
	var jobs = w.game.jobs
	check(jobs.XP==w.combat.TYPES.map(func(k): return k.xp) and jobs.BOSSES.all(func(i): return w.combat.TYPES[i].boss),"Presas como en el combate")
	for town in Trade.POINTS.size():
		w.game.island = town==4
		check(w.game.cell(Trade.POINTS[town]+jobs.FRONT) in w.people.reachable(town),"Llegar al tablón de "+Trade.TOWNS[town])
	w.game.island = false
	# Ofertas de un mes: válidas, repetibles y con tiempo para llegar.
	var kinds := [0,0,0]
	var tightest := INF
	for day in 30:
		jobs.advance(day*86400.0+5)
		for town in 15:
			w.game.rpg.level = 1+day%20
			for slot in 3:
				var job: Dictionary = jobs.offer(w.game,town,slot)
				check(job==jobs.offer(w.game,town,slot),"Oferta repetible")
				kinds[job.kind] += 1
				check(job.gold>=40 and job.gold<1500 and job.amount>=1 and job.amount<=Trade.CAPACITY,"Recompensa %s" % job)
				if job.kind==jobs.DELIVER:
					check(job.what!=Trade.MAIN[town] and job.gold>job.amount*Trade.PRICES[town][job.what],"Entregar paga más que vender")
				if job.kind==jobs.EXPRESS and day<4:
					var route: PackedVector2Array = w.grid.get_point_path(w.game.cell(Trade.POINTS[town]+jobs.FRONT),w.game.cell(Trade.POINTS[job.goal]))
					var length := 0.0
					for i in range(1,route.size()):
						length += route[i].distance_to(route[i-1])
					tightest = minf(tightest,job.left/((length-16)/5.4))
	w.game.rpg.level = 1
	print("Margen mínimo de los envíos urgentes: x%.2f" % tightest)
	check(kinds.min()>300 and tightest>1.15,"Encargos variados y con tiempo")
	# Tablón en pantalla.
	jobs.advance(Time.get_unix_time_from_system())
	w.game.milestone = true
	w.game.pos = Trade.POINTS[1]+jobs.FRONT
	w.refresh()
	check(w.action.visible and w.action.text=="Ver los encargos","Botón del tablón")
	w.action.pressed.emit()
	check(w.board_panel.visible and w.paused(),"Abrir el tablón")
	for i in 3:
		w.board_panel.offers[i].act.pressed.emit()
	check(jobs.active.size()==3 and jobs.taken.size()==3 and w.board_panel.offers[0].act.disabled,"Aceptar tres encargos")
	fits(w,w.board_panel)
	check(not jobs.accept(jobs.offer(w.game,2,0)),"Máximo de encargos")
	await capture("encargos")
	# Entrega.
	var order: Dictionary = jobs.active[0]
	w.game.bag[order.what] = order.amount
	var gold: int = w.game.gold
	w.refresh()
	check(w.board_panel.mine[0].act.text=="Cobrar","Entrega lista")
	w.board_panel.mine[0].act.pressed.emit()
	check(w.game.gold==gold+order.gold and w.game.bag[order.what]==0 and jobs.fame[1]==2 and jobs.renown==2 and jobs.active.size()==2,"Cobrar la entrega")
	# Caza.
	var prey: Dictionary = jobs.active[0]
	for i in prey.amount:
		check(not jobs.ready(w.game,prey),"Caza sin terminar")
		check(w.hunted(prey.what).contains("Encargo"),"Contar la presa")
	check(w.hunted(prey.what).is_empty() and jobs.ready(w.game,prey),"Caza terminada")
	w.close()
	gold = w.game.gold
	w.mission.pressed.emit()
	check(w.game.gold>=gold+prey.gold and jobs.fame[1]==5 and jobs.rank(1)==1,"Cobrar la caza con el botón")
	# Envío urgente.
	var parcel: Dictionary = jobs.active[0]
	check(parcel.kind==jobs.EXPRESS and w.mission.text.contains(":"),"Reloj del envío")
	var left: float = parcel.left
	w._physics_process(0.1)
	check(parcel.left<left,"El reloj corre")
	w.open_board()
	left = parcel.left
	w._physics_process(0.1)
	check(parcel.left==left,"El reloj se para con un panel abierto")
	w.close()
	gold = w.game.gold
	w.game.pos = Trade.POINTS[parcel.goal]
	w._physics_process(0.016)
	check(jobs.active.is_empty() and w.game.gold==gold+parcel.gold,"Entregar el paquete al llegar")
	var late: Dictionary = jobs.offer(w.game,2,2)
	jobs.accept(late)
	check(jobs.tick(9999).size()==1 and jobs.active.is_empty() and not jobs.can_accept(late),"Paquete tarde")
	# Fama y precios.
	var before: int = w.game.value(1,0)
	w.game.trends.sold.clear()
	w.game.trends.event = {}
	jobs.fame[1] = 40
	check(jobs.rank(1)==5 and w.game.value(1,0)==11 and w.game.value(1,0,false)==10 and w.game.cost(1,1)==7 and w.game.cost(1,1,false)==8,"La fama mejora los precios")
	for town in 15:
		jobs.fame[town] = 40
		for item in 8:
			check(w.game.cost(town,item)>w.game.value(town,item),"Con fama tampoco se gana comprando y vendiendo en el sitio")
	population(w)
	# Ni con escasez, lluvia y fama máxima a la vez.
	w.game.trends.raining = true
	for town in 15:
		for item in 8:
			w.game.trends.event = {"kind":0,"place":town,"item":item,"slot":1}
			check(w.game.cost(town,item)>w.game.value(town,item),"Sin ganancia en el sitio: %d en %d" % [item,town])
	w.game.trends.raining = false
	w.game.trends.event = {}
	# La fama de la ciudad sube al vender en sus sucesos; la global, no.
	jobs.fame.fill(0)
	jobs.sales.fill(0)
	var global: int = jobs.renown
	w.game.pos = Trade.POINTS[1]
	w.game.bag.fill(0)
	for row in [[{},0,0],[{"kind":0,"place":1,"item":0,"slot":1},0,2],[{"kind":0,"place":1,"item":2,"slot":1},0,0],[{"kind":1,"place":1,"item":5,"slot":1},0,2],[{"kind":1,"place":2,"item":5,"slot":1},0,0]]:
		jobs.fame[1] = 0
		w.game.trends.event = row[0]
		w.game.bag[row[1]] = 8
		for i in 8:
			check(w.game.trade(row[1],false),"Vender en un suceso")
		check(jobs.fame[1]==row[2] and jobs.renown==global,"Fama por sucesos %s" % [row])
	w.game.trends.event = {"kind":0,"place":1,"item":0,"slot":1}
	w.refresh()
	w.open_market()
	w.game.trends.event = {"kind":0,"place":1,"item":0,"slot":1}
	w.refresh()
	check(w.market.note.text.contains("vender da fama"),"Aviso de fama en el mercado")
	fits(w,w.market)
	w.close()
	w.game.trends.event = {}
	w.game.trends.sold.clear()
	jobs.fame.fill(40)
	# Logros.
	var g = w.game.goals
	g.reached.clear()
	w.game.rpg.level = 5
	w.game.rpg.kills = 30
	var fresh: Array = g.check(w.game)
	check(9 in fresh and 14 in fresh and 22 in fresh and not 15 in fresh and g.title()!="Buhonero","Alcanzar logros")
	w.game.rpg.level = 1
	check(g.check(w.game).is_empty() and 14 in g.reached,"Los logros no se pierden")
	w.open_board(1)
	fits(w,w.board_panel)
	await capture("logros")
	gold = w.game.gold
	var first: int = g.order()[0]
	w.board_panel.goals[0].act.pressed.emit()
	check(w.game.gold==gold+g.LIST[first][4] and not g.claim(w.game,first),"Cobrar un logro una vez")
	for i in 3:
		w.board_panel.next.pressed.emit()
	w.board_panel.flip()
	check(w.board_panel.page==0,"Páginas de logros")
	w.close()
	for row in g.LIST:
		check(g.progress(w.game,row[2])>=0 and row[4]>0,"Medida de "+row[0])
	# Vender en el mercado cuenta; los 200 monstruos, también.
	w.game.pos = Trade.POINTS[1]
	w.game.bag[0] = 1
	var sales: int = g.counts.sold
	w.game.trade(0,false)
	check(g.counts.sold==sales+1,"Contar ventas")
	# La fama global sube los encargos que se pueden llevar, de tres a ocho.
	jobs.active.clear()
	jobs.taken.clear()
	jobs.fame.fill(0)
	for step in [[0,3],[9,3],[10,4],[25,5],[50,6],[90,7],[149,7],[150,8],[9000,8]]:
		jobs.renown = step[0]
		check(jobs.limit()==step[1],"Con %d de fama, %d encargos" % step)
	w.goal_check = 9
	w.job_source = jobs
	w.job_room = 7
	w.message.text = ""
	g.check(w.game)
	w.run_jobs(0.016)
	check(w.message.text.contains("8 encargos"),"Aviso de más encargos")
	for town in [1,2,3]:
		for slot in 3:
			jobs.accept(jobs.offer(w.game,town,slot))
	check(jobs.active.size()==8 and not jobs.can_accept(jobs.offer(w.game,3,2)),"Ocho encargos como máximo")
	w.game.pos = Trade.POINTS[9]
	w.game.bag.fill(0)
	w.open_board()
	var seen := []
	for i in 3:
		seen += w.board_panel.shown
		check(w.board_panel.more.visible and w.board_panel.shown.size()==3,"Página de encargos")
		fits(w,w.board_panel)
		await capture("ocho_%d" % i)
		w.board_panel.more.pressed.emit()
	seen.sort()
	check(seen==range(-1,8) and w.board_panel.mine_page==0,"Las páginas muestran todos los encargos")
	# El que está listo sale primero, y los botones actúan sobre el encargo de su hueco.
	var done: int = range(8).filter(func(i): return jobs.active[i].kind==jobs.HUNT)[-1]
	var target: Dictionary = jobs.active[done]
	target.done = target.amount
	w.game.pos = Trade.POINTS[target.goal]
	w.refresh()
	var hole: int = w.board_panel.shown.find(done)
	check(hole>=0 and range(hole+1).all(func(i): return w.board_panel.mine[i].act.text=="Cobrar"),"Primero lo que se cobra")
	w.board_panel.mine[hole].act.pressed.emit()
	check(jobs.active.size()==7 and not target in jobs.active,"Cobrar el encargo del hueco")
	var second: Dictionary = jobs.active[w.board_panel.shown[1]]
	w.board_panel.mine[1].drop.pressed.emit()
	check(jobs.active.size()==6 and not second in jobs.active,"Dejar el encargo del hueco")
	w.close()
	var many: String = w.encode_progress()
	check(w.decode_progress(many) and w.game.jobs.active.size()==6 and w.game.jobs.limit()==8,"Guardar más de tres encargos")
	jobs = w.game.jobs
	jobs.active.clear()
	jobs.taken.clear()
	# Las partidas anteriores empiezan con la suma como fama global.
	var older: Dictionary = JSON.parse_string(many)
	older.jobs.erase("renown")
	older.jobs.erase("sales")
	older.jobs.fame.fill(3)
	check(w.decode_progress(JSON.stringify(older)) and w.game.jobs.renown==45,"Fama global de una partida anterior")
	jobs = w.game.jobs
	# Guardado.
	jobs.active.clear()
	jobs.taken.clear()
	jobs.sales[3] = 2
	jobs.accept(jobs.offer(w.game,5,2))
	jobs.accept(jobs.offer(w.game,5,1))
	var wire: String = w.encode_progress()
	w.restart()
	check(w.game.jobs.active.is_empty() and w.game.goals.reached.is_empty(),"Partida nueva sin encargos")
	check(w.decode_progress(wire) and w.encode_progress()==wire and w.game.jobs.active.size()==2,"Recuperar encargos y logros")
	for change in [["jobs","active",[{}]],["jobs","fame",[1]],["jobs","taken","x"],["goals","reached",[99]],["goals","claimed",[25]],["goals","counts",{}]]:
		var broken: Dictionary = JSON.parse_string(wire)
		broken[change[0]][change[1]] = change[2]
		if change[1]=="claimed":
			broken.goals.reached = []
		check(not w.decode_progress(JSON.stringify(broken)),"Rechazar "+change[1])
	var old: Dictionary = JSON.parse_string(wire)
	old.format = 8
	old.erase("jobs")
	old.erase("goals")
	check(w.decode_progress(JSON.stringify(old)) and w.game.jobs.active.is_empty(),"Partida anterior sin encargos")
	w.restart()

# Música por zonas, efectos y ajuste de sonido.
func sounds(w) -> void:
	var a = w.audio
	var chosen: int = a.mode
	w.restart()
	w.game.milestone = true
	a.mode = a.ALL
	for title in a.LEVELS:
		check(a.streams[title] is AudioStreamWAV and (a.streams[title].loop_mode==AudioStreamWAV.LOOP_FORWARD)==(title in a.LOOPS),"Archivo "+title)
		check(a.streams[title].format==AudioStreamWAV.FORMAT_QOA,"Compresión de "+title)
	w.game.pos = Trade.POINTS[1]
	a.theme = ""
	for i in 60:
		a._process(0.05)
	check(a.theme=="plaza" and a.loops.plaza.playing and not a.loops.peligro.playing,"Música de ciudad")
	var wild: Vector2 = w.combat.camps.filter(func(e): return w.combat.wilderness(e.base))[0].base
	w.game.pos = wild
	a._process(0.05)
	check(a.theme=="plaza","La música no cambia por un instante")
	for i in 120:
		a._process(0.05)
	check(a.theme=="peligro" and a.loops.peligro.playing and not a.loops.plaza.playing,"Música de peligro")
	w.game.pos = Trade.POINTS[1]
	w.combat.hunted = true
	a.theme = "plaza"
	a._process(0.05)
	check(a.theme=="peligro","La persecución cambia la música al momento")
	w.combat.hunted = false
	w.game.pos = Trade.POINTS[3]
	var near: float = a.target("mar")
	w.game.pos = Trade.POINTS[1]
	check(a.target("mar")<1 and near>=a.target("mar"),"El mar suena cerca de la costa")
	# Efectos.
	a._process(0.05)
	a.last = ""
	a._process(0.05)
	check(a.last=="","Silencio si no pasa nada")
	w.game.gold += 5
	a._process(0.05)
	check(a.last=="moneda","Sonido de monedas")
	w.game.rpg.level += 1
	a._process(0.05)
	check(a.last=="nivel","Sonido de nivel")
	w.game.pos += Vector2(1.6,0)
	a._process(0.05)
	check(a.last.begins_with("paso"),"Sonido de pasos")
	w.combat.cooldown = 0
	w.combat.attack()
	check(a.last=="tajo","Golpe al aire")
	w.open_profile()
	check(a.last!="boton","Abrir sin botón")
	for wide in [false,true]:
		w.profile.tab = w.profile.OPTIONS
		w.profile.wide = wide
		w.profile.update()
		var shown: Array = (w.profile.sections+[w.profile.sound,w.profile.looks,w.profile.back,w.profile.logout]).filter(func(b): return b.visible)
		for one in shown:
			check(Rect2(Vector2.ZERO,w.profile.size).encloses(one.get_rect()),"Botón dentro de la ficha")
			for other in shown:
				check(one==other or not one.get_rect().intersects(other.get_rect()),"Botones de la ficha sin pisarse: %s y %s" % [one.text,other.text])
	w.close()
	a.last = ""
	w.restart()
	a._process(0.05)
	check(a.last=="","Cargar otra partida no suena")
	# Ajuste: se recorre entero y vuelve al de quien ejecuta la prueba.
	a.mode = a.EFFECTS
	for i in 60:
		a._process(0.05)
	check(not a.loops.plaza.playing and a.loops.campo.playing,"Sin música")
	w.open_section(w.OPTIONS)
	w.profile.sound.pressed.emit()
	check(a.mode==a.SILENT and w.profile.sound.text.contains("apagado"),"Apagar el sonido")
	for i in 20:
		a._process(0.05)
	a.play("moneda")
	check(a.loops.values().all(func(p): return not p.playing) and a.voices.all(func(v): return not v.playing),"Silencio total")
	while a.mode!=chosen:
		a.choose()
	w.close()
	w.restart()

func clear_noon(c) -> float:
	var at := 100.0
	while c.daylight(at)<1 or c.rainfall(at)>0:
		at += 60
	return at

# Día, noche, lluvia y desplegable de mercancías.
func weather(w) -> void:
	var c = w.climate
	w.restart()
	w.game.milestone = true
	var wet := 0
	var dark := 0
	for i in 20000:
		var at := 1.8e9+i*15.0
		wet += int(c.rainfall(at)>0)
		dark += int(c.daylight(at)<0.5)
		check(absf(c.daylight(at)-c.daylight(at+1))<0.03 and absf(c.rainfall(at)-c.rainfall(at+1))<0.05,"Cambios de tiempo suaves")
	print("Lluvia: %d %%, noche: %d %%" % [wet/200,dark/200])
	check(wet>3600 and wet<7600 and dark>5000 and dark<7500,"Reparto de lluvia y noche")
	check(c.daylight(960*3+5)==1 and c.daylight(960*3+770)==0,"Día y noche")
	var noon: float = c.frozen
	var bright: float = w.ambience.sun.light_energy
	check(not c.drops.emitting and not c.lantern.visible,"Mediodía despejado")
	c.frozen = 960*3+770
	while c.rainfall(c.frozen)>0:
		c.frozen += 960
	c.paint()
	check(w.ambience.sun.light_energy<bright*0.5 and w.ambience.blaze>2 and c.lantern.visible==w.ambience.high,"Luz de noche")
	# De noche: más daño, experiencia y botín.
	var beast: Dictionary = w.combat.camps.filter(func(e): return e.kind==1 and e.rank==3)[0]
	w.game.rpg.stats.fill(0)
	var hurt: int = w.combat.harm(beast)
	c.light = 1.0
	var mild: int = w.combat.harm(beast)
	var reward := [0,0]
	var fallen := [0,0]
	for pass_ in 2:
		c.light = float(pass_)
		w.game.rpg.rng.seed = 5
		for i in 400:
			w.game.rpg.level = 8
			w.game.rpg.xp = 0
			w.game.rpg.hp = 500
			w.game.pos = beast.base+Vector2(0.5,0)
			for e in w.combat.camps:
				e.sleep = 50.0
			beast.sleep = 0.0
			beast.pos = beast.base
			beast.hp = 1
			w.combat.cooldown = 0
			w.combat.attack()
			reward[pass_] = w.game.rpg.xp
		fallen[pass_] = w.combat.drops.size()
		for item in w.combat.drops:
			item.node.queue_free()
		w.combat.drops.clear()
	c.light = 1.0
	check(hurt==ceili(mild*1.25) and hurt>mild,"De noche pegan más")
	print("Noche y día: experiencia %s, piezas %s, daño %d y %d" % [reward,fallen,hurt,mild])
	check(reward[1]>0 and absf(float(reward[0])/reward[1]-1.3)<0.1 and fallen[0]>fallen[1]*1.2,"De noche dan más")
	w.combat.reset()
	w.game.rpg.hp = w.game.rpg.max_hp()
	c.paint()
	check(w.audio.target("grillos")==1 and w.audio.target("campo")==0 and w.audio.target("lluvia")==0,"Sonido de noche")
	c.frozen = 150
	while c.rainfall(c.frozen)<1 or c.daylight(c.frozen)<1:
		c.frozen += 300
	c.noted = "Día"
	w.message.text = ""
	c.paint()
	c.tell()
	check(c.drops.emitting and w.audio.target("lluvia")==1 and w.message.text.begins_with("Empieza a llover"),"Lluvia")
	# Lluvia: menos vista y precios más altos, sin ganar comprando y vendiendo en el sitio.
	check(w.combat.sight()<6 and w.game.trends.raining,"Con lluvia ven menos")
	w.game.trends.sold.clear()
	w.game.trends.event = {}
	check(w.game.value(1,0)==12 and w.game.value(0,0)==4 and w.game.value(1,2)==14,"Precios con lluvia")
	for town in 15:
		w.game.jobs.fame[town] = 40
		check(w.game.cost(town,Trade.MAIN[town])>w.game.value(town,Trade.MAIN[town]),"Sin ganancia en el mismo pueblo con lluvia")
		w.game.jobs.fame[town] = 0
	w.game.pos = Trade.POINTS[1]
	w.refresh()
	w.open_market()
	w.game.trends.event = {}
	w.refresh()
	check(w.market.note.text.contains("Llueve"),"Aviso de lluvia en el mercado")
	fits(w,w.market)
	c.frozen = noon
	c.paint()
	check(w.game.trends.raining,"Los precios no cambian con el mercado abierto")
	w.close()
	c.paint()
	check(not w.game.trends.raining and w.game.value(1,0)==10 and w.combat.sight()==9,"Al escampar todo vuelve")
	c.tell()
	check(is_equal_approx(w.ambience.sun.light_energy,bright) and not c.drops.emitting,"Vuelve el día")
	# Desplegable de la carga.
	w.refresh()
	check(not w.pack.visible,"Carga plegada al empezar")
	w.pack.opener.pressed.emit()
	check(w.pack.visible and w.pack.foot.text=="No llevas mercancías","Carga vacía")
	w.game.bag = [3,0,2,0,0,0,0,1] as Array[int]
	w.refresh()
	check(w.pack.names.filter(func(n): return n.visible).size()==3 and w.pack.counts[0].text=="x 3" and not w.pack.names[1].visible,"Solo lo que se lleva")
	fits(w,w.pack)
	w.game.bag = [2,2,2,2,1,1,1,1] as Array[int]
	w.refresh()
	fits(w,w.pack)
	check(w.pack.foot.text=="Carga completa" and w.pack.position.y+w.pack.size.y<400,"Carga completa en pantalla")
	await capture("carga")
	w.open_profile()
	check(not w.pack.visible,"Se oculta con un panel abierto")
	w.close()
	check(w.pack.visible,"Vuelve al cerrar el panel")
	w.pack.opener.pressed.emit()
	check(not w.pack.visible,"Plegar la carga")
	w.restart()

# Habitantes, etapas y sus ventajas.
func population(w) -> void:
	var game = w.game
	var towns = game.towns
	var before: Dictionary = {"people":towns.people.duplicate(),"gold":game.gold,"bag":game.bag.duplicate(),"pos":game.pos}
	towns.people.fill(200.0)
	towns.returned.fill(0)
	towns.news.clear()
	game.trends.event = {}
	game.trends.sold.clear()
	game.gold = 100000
	game.bag.fill(0)
	game.pos = Trade.POINTS[1]
	check(game.trade(1,true) and towns.people[1]==201,"Comprar atrae habitantes")
	for i in 20:
		game.trade(1,false)
		game.trade(1,true)
	check(towns.people[1]==201,"Comprar y revender lo propio no atrae a nadie")
	game.bag.fill(0)
	game.bag[0] = 2
	game.trade(0,false)
	check(towns.people[1]==202,"Vender atrae habitantes")
	game.trends.event = {"kind":0,"place":1,"item":0,"slot":1}
	game.trade(0,false)
	check(towns.people[1]==204,"El doble en un suceso")
	game.trends.event = {}
	# Etapas, con una oferta más en villa y otra en gran ciudad.
	for row in [[200,0,3],[399,0,3],[400,1,3],[800,2,4],[1600,3,4],[3000,4,5],[9000,4,5]]:
		towns.people[2] = row[0]
		check(towns.stage(2)==row[1] and game.jobs.slots(game,2)==row[2],"Etapa con %d habitantes" % row[0])
	check(is_equal_approx(game.drop(2),0.012) and game.drop(1)==0.02,"En una gran ciudad el precio baja menos")
	var keys := {}
	for town in 15:
		for slot in 5:
			var job: Dictionary = game.jobs.offer(game,town,slot)
			check(not keys.has(job.key) and job.gold>=40,"Oferta extra distinta")
			keys[job.key] = true
	towns.people[1] = 399
	towns.grow(1,5)
	towns.grow(1,5)
	check(towns.news==([1] as Array[int]),"Aviso de una etapa nueva")
	w.message.text = ""
	w.goal_check = 9
	w.job_source = null
	w.run_jobs(0.016)
	check(w.message.text.contains("un pueblo") and towns.news.is_empty(),"Mensaje de crecimiento")
	w.refresh()
	w.show_region()
	check(w.census.text=="Pueblo  ·  409 habitantes","Habitantes en pantalla")
	# Tablón con cinco ofertas: al aceptar una aparece la siguiente.
	towns.people[1] = 3000
	var active: Array = game.jobs.active.duplicate()
	var taken: Array[int] = game.jobs.taken.duplicate()
	game.jobs.active.clear()
	game.jobs.taken.clear()
	w.open_board()
	fits(w,w.board_panel)
	check(w.board_panel.listed==[0,1,2],"Primeras ofertas")
	w.board_panel.offers[0].act.pressed.emit()
	check(w.board_panel.listed==[3,1,2] and game.jobs.active.size()==1,"La siguiente oferta ocupa el hueco")
	w.board_panel.offers[0].act.pressed.emit()
	check(w.board_panel.listed==[4,1,2] and game.jobs.active[1].key==102,"Aceptar una oferta extra")
	w.close()
	game.jobs.active = active
	game.jobs.taken = taken
	# Guardado, y partidas de antes.
	towns.people[1] = 1234.5
	towns.returned[1] = 3
	var copy = preload("res://poblacion.gd").new()
	check(copy.restore(JSON.parse_string(JSON.stringify(towns.data()))) and copy.people==towns.people and copy.returned==towns.returned,"Guardar la población")
	check(copy.restore({}) and not copy.restore({"people":[1],"returned":[]}) and not copy.restore("x"),"Población dañada")
	# Ciudad propia: las casas marcan el máximo y cada obra atrae a más gente.
	var c = preload("res://ciudad.gd").new()
	c.plot = 0
	c.title = "Prueba"
	c.levels[0] = 2
	c.grow(5000)
	check(c.folk==150 and c.stage()==0,"Sin casas caben pocos")
	c.levels[1] = 2
	c.grow(5000)
	check(c.folk==900 and c.stage()==2 and c.people()==10,"Las casas dan sitio y trabajadores")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(c.data()))
	var other = preload("res://ciudad.gd").new()
	check(other.restore(saved) and other.folk==900,"Guardar los habitantes")
	saved.erase("folk")
	check(other.restore(saved) and other.folk==220,"Ciudad de una partida anterior")
	for i in 15:
		towns.people[i] = before.people[i]
	towns.returned.fill(0)
	towns.news.clear()
	game.gold = before.gold
	game.bag = before.bag
	game.pos = before.pos
	game.trends.sold.clear()
	w.refresh()

# Mercado de la ciudad propia: los ocho productos, sin ganar comprando y vendiendo allí.
func city_market(w) -> void:
	w.restart()
	var game = w.game
	game.trends.event = {}
	game.trends.raining = false
	game.gold = 99999
	game.rpg.level = 20
	game.city.found(game,0,"Prueba",Time.get_unix_time_from_system())
	w.settle()
	var c = game.city
	game.milestone = true
	check(not c.trade(game,3,true),"Sin mercado no se compra")
	for level in range(1,6):
		c.levels[c.MARKET] = level
		for item in 8:
			check(c.cost(game,item)>c.value(game,item),"Sin ganancia en el sitio")
			var best := 0
			for town in 15:
				best = maxi(best,game.PRICES[town][item])
			check(c.cost(game,item)>best*1.1,"Lo de fuera no deja ganancia: %s" % game.GOODS[item])
	c.levels[c.MARKET] = 1
	c.levels[c.HALL] = 1
	var dear: int = c.cost(game,0)
	c.levels[c.FARM] = 1
	check(c.cost(game,0)<dear,"Lo propio sale más barato")
	var folk: float = c.folk
	var gold: int = game.gold
	check(c.trade(game,3,true) and game.bag[3]==1 and game.gold==gold-c.cost(game,3) and c.folk==folk+c.TRADE,"Comprar en la ciudad propia")
	gold = game.gold
	var pay: int = c.value(game,3)
	check(c.trade(game,3,false) and game.bag[3]==0 and game.gold==gold+pay and c.value(game,3)<=pay,"Vender en la ciudad propia")
	game.bag[1] = game.capacity()
	check(c.trade(game,7,true) and c.units(7)==1 and game.bag[7]==0,"Con la mochila llena va al almacén")
	c.store[1] = c.room()-1.0
	check(not c.can_trade(game,7,true),"Sin sitio no se compra")
	c.store[1] = 0.0
	game.gold = 0
	check(not c.can_trade(game,7,true),"Sin oro no se compra")
	game.gold = 500
	game.pos = c.center()
	w.open_city()
	w.town_panel.open(w.town_panel.SHOP)
	check(w.town_panel.wares.all(func(r): return r.buy.visible and r.sell.visible),"Ocho productos a la venta")
	fits(w,w.town_panel)
	w.town_panel.wares[5].buy.pressed.emit()
	check(c.units(5)==1,"Comprar desde el panel")
	w.town_panel.wares[1].sell.pressed.emit()
	check(game.bag[1]==game.capacity()-1,"Vender desde el panel")
	w.close()
	w.restart()

# Las ofertas cambian cada cuatro horas y lo aceptado deja de contar.
func job_shifts() -> void:
	var game := Trade.new()
	var jobs = game.jobs
	var now := 1800000000.0
	now -= fmod(now,4*3600)
	jobs.advance(now)
	var first: Dictionary = jobs.offer(game,1,0)
	check(jobs.accept(first) and jobs.time_left(now)=="4 h 0 min" and jobs.time_left(now+4*3600-90)=="2 min","Tiempo hasta la tanda siguiente")
	jobs.advance(now+4*3600-1)
	check(jobs.offer(game,1,0)==first and not jobs.can_accept(first),"La tanda dura cuatro horas")
	var changed := 0
	var before := range(15).map(func(t): return jobs.offer(game,t,0))
	jobs.advance(now+4*3600)
	for town in 15:
		changed += int(jobs.offer(game,town,0)!=before[town])
	check(changed>=13 and jobs.taken.is_empty() and jobs.active.size()==1,"Ofertas nuevas a las cuatro horas")

# Caravana: rutas, cuentas, ausencias, guardado, panel y carro por el camino.
func caravan_trips(w) -> void:
	const Roads = preload("res://caminos.gd")
	w.restart()
	var game = w.game
	game.milestone = true
	game.trends.event = {}
	game.trends.raining = false
	var c = game.caravan
	for a in 15:
		for b in 15:
			if not c.valid(a,b):
				check(a==b or a==4 or b==4,"Ruta no válida")
				continue
			var line: PackedVector2Array = Roads.route(a,b)
			check(line.size()>2 and line[0]==Trade.POINTS[a] and line[-1]==Trade.POINTS[b],"Camino de %d a %d" % [a,b])
			for i in range(1,line.size()):
				if line[i].distance_to(line[i-1])>2.1:
					check(false,"Camino con saltos de %d a %d" % [a,b])
					break
	check(not c.improve(game) and not c.send(game,0,1,0) and not c.going(),"Sin oro no hay caravana")
	game.gold = 3500
	check(c.improve(game) and game.gold==500 and c.till==200 and c.room()==12,"Comprar la caravana")
	check(not c.send(game,4,1,0) and not c.send(game,2,2,0),"Sin viajes a la isla ni a la misma ciudad")
	var now := floorf(Time.get_unix_time_from_system())
	check(c.send(game,8,9,now) and c.cargo==12 and c.till+c.paid==200,"Carga al salir")
	check(c.advance(game,now+c.duration()-1).trips==0 and c.loading(now+5) and not c.loading(now+c.LOADING+1),"Todavía de camino")
	var people: float = game.towns.people[9]
	var price: int = game.value(9,4,false)
	var till: int = c.till+c.paid
	var done: Dictionary = c.advance(game,now+c.duration())
	check(done.trips==1 and done.place==9 and done.units==12 and c.at==1 and game.value(9,4,false)<price,"Vende al llegar")
	check(c.till+c.paid==till+done.gain and c.last==done.gain,"Las cuentas cuadran")
	check(is_equal_approx(game.towns.people[9],people+12*game.towns.CARAVAN),"La ciudad crece")
	# El carro recorre el camino sin saltos y en los dos sentidos.
	for turn in 2:
		var start: float = c.since
		var before: Vector2 = c.whereabouts(start)[0]
		check(before.distance_to(Trade.POINTS[c.stops[c.at]])<c.PARK+1,"Carga junto a la ciudad")
		for i in int(c.duration()):
			var spot: Array = c.whereabouts(start+i)
			check(spot[0].distance_to(before)<2 and spot[1].length()>0.9,"Avance sin saltos") if spot[0].distance_to(before)>=2 or spot[1].length()<=0.9 else null
			before = spot[0]
		c.advance(game,start+c.duration())
	# Ausencia larga: como mucho ocho horas de viajes, y las cuentas siguen cuadrando.
	till = c.till+c.paid
	var trips: int = c.trips
	done = c.advance(game,c.since+40*3600)
	check(done.trips==int(8*3600/c.duration()) and c.trips==trips+done.trips and c.till+c.paid==till+done.gain,"Ocho horas como máximo")
	check(c.till>=0 and c.since>now,"Caja sin deudas")
	# El reloj hacia atrás no regala viajes.
	done = c.advance(game,now-5000)
	check(done.trips==0 and c.since<=now-5000,"Reloj atrasado")
	# Recoger y reponer.
	c.till = 2000
	var gold: int = game.gold
	var spare: int = c.spare(game)
	check(spare>0 and c.settle_till(game)==spare and game.gold==gold+spare and c.spare(game)==0,"Recoger la caja")
	c.till = 0
	c.cargo = 0
	c.paid = 0
	game.gold = 50
	check(c.spare(game)<0 and c.settle_till(game)==-50 and game.gold==0 and c.till==50,"Reponer la caja con lo que haya")
	# Cambiar de ruta devuelve la carga.
	c.till = 500
	c.send(game,8,9,now)
	check(c.send(game,1,0,now) and c.till+c.paid==500 and c.item(game)==1,"Cambiar de ruta sin perder oro")
	game.gold = 99999
	while c.improve(game):
		pass
	check(c.level==5 and c.room()==32,"Caravana al máximo")
	# Guardado.
	var copy = preload("res://caravana.gd").new()
	check(copy.restore(JSON.parse_string(JSON.stringify(c.data()))) and copy.data()==c.data() and copy.length()==c.length(),"Guardar la caravana")
	for bad in [5,{"level":1},{"level":9,"stops":[0,1],"at":0,"since":0,"cargo":0,"paid":0,"till":0,"last":0,"earned":0,"trips":0},{"level":1,"stops":[0,4],"at":0,"since":0,"cargo":0,"paid":0,"till":0,"last":0,"earned":0,"trips":0}]:
		check(not preload("res://caravana.gd").new().restore(bad),"Caravana dañada")
	var wire: String = w.encode_progress()
	w.restart()
	check(not w.game.caravan.owned() and w.decode_progress(wire) and w.game.caravan.level==5 and w.game.caravan.stops==([1,0] as Array[int]),"Recuperar la caravana")
	# Ganancia razonable con la mejor ruta, sin sucesos.
	var best := 0
	for a in 15:
		for b in range(a+1,15):
			if not c.valid(a,b):
				continue
			var g := Trade.new()
			g.caravan.level = 1
			g.caravan.till = 1000
			g.caravan.send(g,a,b,1e6)
			g.caravan.advance(g,1e6+4*3600)
			best = maxi(best,int(g.caravan.earned/4))
	print("Caravana nueva, mejor ruta: %d de oro por hora" % best)
	check(best>250 and best<800,"Ganancia de la caravana")
	# Panel, en los dos formatos, y carro dibujado.
	w.restart()
	game = w.game
	game.milestone = true
	game.gold = 99999
	w.open_board(w.board_panel.CARAVAN)
	fits(w,w.board_panel)
	w.board_panel.upgrade.pressed.emit()
	check(game.caravan.level==1 and w.board_panel.sendoff.visible,"Comprar desde el panel")
	for i in 20:
		w.board_panel.ends[i%2].more.pressed.emit()
		check(game.caravan.valid(w.board_panel.draft[0],w.board_panel.draft[1]),"Elegir paradas")
	w.board_panel.draft = [1,0]
	w.board_panel.update()
	w.board_panel.sendoff.pressed.emit()
	check(game.caravan.going() and w.board_panel.sendoff.disabled,"Enviar desde el panel")
	fits(w,w.board_panel)
	w.close()
	game.pos = game.caravan.whereabouts(Time.get_unix_time_from_system())[0]
	for level in range(1,6):
		game.caravan.level = level
		w.wagon._process(0.016)
		check(w.wagon.body!=null and w.wagon.legs.size()==4 and w.wagon.wheels.size()==(4 if level==5 else 2),"Carro a la vista")
	game.pos = Trade.POINTS[12]
	w.wagon._process(0.016)
	check(w.wagon.body==null,"Carro lejos")
	game.caravan.since = floorf(Time.get_unix_time_from_system())-game.caravan.duration()
	w.message.text = ""
	w.run_caravan()
	check(w.message.text.contains("Tu caravana llega a Trigales"),"Aviso de llegada")
	w.goal_check = 9
	w.restart()
	check(w.wagon.world.game==w.game and not w.game.caravan.owned(),"Partida nueva sin caravana")

# Crecimiento a la vista: casas, muralla y guardias sin cortar el paso.
func growing_towns(w) -> void:
	const Roads = preload("res://caminos.gd")
	w.restart()
	w.game.milestone = true
	w.autosave = false
	var empty: int = w.game.obstacles.size()
	check(w.urban.drawn.is_empty() and w.urban.stages.max()==0,"Al empezar todo son aldeas")
	var slowest := 0
	var previous := 0
	for stage in range(1,5):
		for town in 15:
			w.game.towns.people[town] = w.game.towns.NEEDS[stage]
		w.urban.setup(w)
		check(w.urban.stages.min()==stage and w.game.obstacles.size()>previous,"Etapa %d" % stage)
		previous = w.game.obstacles.size()
		for line in Roads.lines:
			for p in line:
				check(w.game.clear(p),"Camino libre en %s" % p)
		for camp in w.combat.camps:
			w.game.island = camp.base.distance_to(Trade.POINTS[4])<Trade.ISLE
			check(w.game.clear(camp.base),"Guarida libre en %s" % camp.base)
		for town in 15:
			w.game.island = town==4
			var origin: Vector2 = Trade.POINTS[town]
			var spots: Array = w.people.reachable(town)
			for p in [w.game.jobs.FRONT,w.game.home.DOOR,w.people.STALL]:
				check(w.game.cell(origin+p) in spots,"Llegar a %s en %s" % [p,Trade.TOWNS[town]])
			for who in 3:
				var host: Vector2 = preload("res://ciudadanos.gd").spot(town,who)
				check(spots.any(func(c): return Vector2(c).distance_to(host)<2.5),"Llegar al personaje %d de %s" % [who,Trade.TOWNS[town]])
			# Se puede salir de la muralla por los cuatro lados que den a tierra.
			var ways := 0
			for side in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
				var out: Vector2 = origin+side*31
				if w.game.on_land(out) and town!=4:
					for shift in 9:
						var goal: Vector2i = w.game.cell(out+side.orthogonal()*(shift-4))
						if w.game.clear(Vector2(goal)) and not w.grid.get_id_path(w.game.cell(origin),goal).is_empty():
							ways += 1
							break
			check(ways>=2 or town==4,"Salidas de "+Trade.TOWNS[town])
			var start := Time.get_ticks_usec()
			w.urban.draw(town)
			slowest = maxi(slowest,Time.get_ticks_usec()-start)
			var made: Dictionary = w.urban.drawn[town]
			check(made.guards.size()==[0,0,2,4,4][stage] or (stage>=2 and made.guards.size()>=2),"Guardias de %s: %d" % [Trade.TOWNS[town],made.guards.size()])
			w.urban.erase(town)
	w.game.island = false
	print("Dibujar un pueblo: hasta %.1f ms" % (slowest/1000.0))
	for line in Roads.LINKS:
		check(not w.grid.get_id_path(w.game.cell(Trade.POINTS[line[0]]),w.game.cell(Trade.POINTS[line[1]])).is_empty(),"Camino entre pueblos con muralla")
	# Dentro de la muralla no hay monstruos; fuera, los de siempre.
	w.game.pos = Trade.POINTS[1]
	w.combat.tick(0.016)
	var inside := 0
	for camp in w.combat.camps:
		if w.urban.walled(camp.base):
			inside += 1
			check(camp.sleep>0 and camp.node==null and not w.combat.wilderness(camp.base),"Sin monstruos dentro de la muralla")
	print("Guaridas dentro de las murallas: %d de %d" % [inside,w.combat.camps.size()])
	check(inside>0 and inside<80,"Solo se vacían las guaridas de dentro")
	# La casa con taller sigue teniendo sitio.
	w.game.home.town = 1
	w.game.home.level = 5
	w.quarter.rebuild()
	for p in w.game.home.QUEUE:
		check(w.game.cell(Trade.POINTS[1]+p) in w.people.reachable(1),"Cola del mostrador en una gran ciudad")
	# Solo se dibuja lo cercano.
	w.game.pos = Trade.POINTS[1]
	w.urban.wait = 0
	w.urban._process(0.1)
	var steps := 0
	var worst := 0
	while w.urban.building>=0 and steps<400:
		var tick := Time.get_ticks_usec()
		w.urban._process(0.016)
		worst = maxi(worst,Time.get_ticks_usec()-tick)
		steps += 1
	print("Gran ciudad en %d fotogramas, el peor de %.1f ms" % [steps,worst/1000.0])
	check(w.urban.drawn.keys()==[1] and w.ambience.urban.size()>0,"Dibujar solo el pueblo cercano")
	w.game.pos = Trade.POINTS[12]
	w.urban.wait = 0
	w.urban._process(0.1)
	w.urban._process(0.1)
	check(w.urban.drawn.keys()==[12],"Retirar el pueblo lejano")
	# Crecer con el jugador encima de un solar.
	w.restart()
	check(w.game.obstacles.size()==empty and w.urban.stages.max()==0 and w.urban.drawn.is_empty(),"Partida nueva sin murallas")
	w.game.pos = Trade.POINTS[1]+w.urban.Sites.TOWNS[1].houses[0]
	w.game.towns.people[1] = 395
	w.game.towns.grow(1,10)
	w.message.text = ""
	w.goal_check = 9
	w.run_jobs(0.016)
	w.goal_check = 0
	check(w.urban.stages[1]==1 and w.game.clear(w.game.pos),"Una casa nueva no atrapa al jugador")
	# Se conserva al guardar.
	var wire: String = w.encode_progress()
	w.restart()
	check(w.decode_progress(wire) and w.urban.stages[1]==1,"Recuperar la etapa al cargar")
	w.restart()
	check(w.game.obstacles.size()==empty and not w.combat.camps.any(func(e): return e.get("walled",false)),"Sin restos tras cargar")
	# Ciudad propia.
	w.game.gold = 99999
	w.game.rpg.level = 20
	w.game.city.found(w.game,0,"Prueba",Time.get_unix_time_from_system())
	w.settle()
	w.game.city.levels = [5,5,1,1,1,1,1,5] as Array[int]
	w.game.city.folk = 3500
	w.message.text = ""
	w.goal_check = 9
	w.run_jobs(0.016)
	check(w.quarter.city_stage==4 and w.message.text.contains("gran ciudad") and w.quarter.folk.size()==12,"Crece la ciudad propia")
	var middle: Vector2 = w.game.city.center()
	check(w.game.clear(middle) and not w.grid.get_id_path(w.game.cell(middle),w.game.cell(Trade.POINTS[0])).is_empty(),"Entrar y salir de la ciudad propia")
	w.restart()
