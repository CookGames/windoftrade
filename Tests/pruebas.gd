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
	print("Pruebas completadas. Fallos: ",failures)
	quit(1 if failures else 0)

func capture(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if OS.has_feature("web"):
		return
	check(RenderingServer.get_current_rendering_method() == "forward_plus","Forward+")
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://Docs/"+name+".png")==OK,"Captura")

