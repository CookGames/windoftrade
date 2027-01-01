extends SceneTree

const Trade = preload("res://comercio.gd")
var t := Trade.new()
var failures := 0

func check(result: bool, message: String) -> void:
	if not result:
		failures += 1
		push_error(message)

func visit(id: int) -> void:
	for i in 200:
		var direction: Vector2 = Trade.POINTS[id]-t.pos
		if direction.length() < 5:
			break
		t.walk(direction,0.1)
	check(t.town()==id,"Ruta a "+Trade.TOWNS[id])

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	check(not t.sail() and not t.trade(0,false),"Inicio")
	for lap in 3:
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
	check(t.on_land(t.pos) and t.pos.x <= 41 and not t.trade(0,true),"Costa")
	visit(3)
	t.gold = 19
	check(not t.sail(),"Reserva")
	t.gold = 24
	check(t.sail() and t.town()==4,"Ida")
	check(t.trade(3,true) and not t.trade(3,true),"Reserva de vuelta")
	check(t.sail() and t.trade(3,false) and t.gold==9,"Vuelta")
	var world = load("res://valle.tscn").instantiate()
	world.autosave = false
	root.add_child(world)
	await process_frame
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
	var key := InputEventKey.new()
	key.keycode = KEY_E
	key.pressed = true
	Input.parse_input_event(key)
	await process_frame
	check(world.market.visible,"Abrir mercado con E")
	world.rows[0].buy.pressed.emit()
	check(world.game.gold == 96 and world.rows[0].qty.text == "1","Compra en interfaz")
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
	for i in 1000:
		world._physics_process(1.0/60)
	check(world.game.town()==1,"Camino completo hasta Pinar")
	world.game.bag[0] = 4
	world.contract()
	check(world.game.delivered==1 and world.game.gold==172,"Entrega de trigo")
	world.game.pos = world.get_node("Mapa").CACHE[0]
	world._physics_process(1.0/60)
	world._physics_process(1.0/60)
	check(world.game.gold==197,"Alijo de campo de un solo uso")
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
	await adventure(world)
	print("Pruebas completadas. Fallos: ",failures)
	quit(1 if failures else 0)

func adventure(w) -> void:
	check(Trade.TOWNS.size()==10 and Trade.GOODS.size()==8,"Mapa y economía")
	for i in Trade.TOWNS.size():
		check(Trade.PRICES[i].size()==8,"Precios en "+Trade.TOWNS[i])
		if i!=4:
			w.go(Trade.POINTS[i])
			check(not w.path.is_empty(),"Destino accesible "+Trade.TOWNS[i])
		w.stop()
	w.open_market()
	w.flip_page()
	w.rows[0].buy.pressed.emit()
	check(w.game.bag[4]==1 and w.game.gold==82,"Compra de hierro")
	w.rows[0].sell.pressed.emit()
	w.close()
	var a = w.game.rpg
	var battle = w.combat
	check(battle.camps.size()>=26,"Campamentos")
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
	for i in 200:
		w._physics_process(1.0/60)
	check(w.game.pos.distance_to(wolf.pos)<3.0,"Ir a la caza desde el mapa")
	w.restart()
	a = w.game.rpg
	for camp in battle.camps:
		check(battle.wilderness(camp.base),"Aparición fuera de caminos")
	for pair in w.get_node("Mapa").LINKS:
		check(not battle.wilderness(Trade.POINTS[pair[0]].lerp(Trade.POINTS[pair[1]],0.5)),"Camino seguro")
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
	check(a.level==2 and a.kills==2 and a.price()==32,"Nivel y botín")
	check(a.sell(w.game)==0 and not a.can_upgrade(w.game,0),"Sin comercio en campo")
	w.game.pos = Trade.POINTS[6]
	w.refresh()
	w.open_market()
	w.shop.pressed.emit()
	await capture("tienda")
	w.sell_loot.pressed.emit()
	check(w.game.gold==132 and a.price()==0,"Venta de botín")
	w.shop_buttons[0].pressed.emit()
	w.shop_buttons[1].pressed.emit()
	check(w.game.gold==7 and a.power()==17 and a.defense()==4,"Arma y protección")
	w.cycle_gear(0)
	check(a.power()==12,"Cambio de arma")
	w.close()
	w.game.pos = battle.camps[2].base
	a.hp = 1
	for i in 80:
		w._physics_process(1.0/60)
	check(w.game.town()==6 and a.hp==a.max_hp(),"Rescate tras derrota")
	w.game.gold = 501
	w.refresh()
	w.continue_game()
	check(not w.paused() and w.game.allowed(0,true),"Seguir tras 500 de oro")
	var saved = bytes_to_var(var_to_bytes(w.snapshot()))
	w.restart()
	w.restore(saved)
	w.refresh()
	check(w.game.rpg.level==2 and w.game.gold==501 and w.game.rpg.owned[1]==1 and w.game.town()==6,"Recuperar progreso")
	var wire: String = w.encode_progress()
	w.restart()
	check(w.decode_progress(wire) and w.game.rpg.level==2 and w.game.rpg.owned[1]==1 and w.game.gold==501,"Estado JSON en la nube")
	check(not w.decode_progress('{"format":2}'),"No sobrescribir partidas de versiones futuras")

func capture(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if OS.has_feature("web"):
		return
	check(RenderingServer.get_current_rendering_method() == "forward_plus","Forward+")
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://Docs/"+name+".png")==OK,"Captura")

