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
	check(t.on_land(t.pos) and t.pos.x < 370 and not t.trade(0,true),"Costa")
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
	await capture("valle")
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
	world.game.pos = Trade.POINTS[3]
	world.market.show()
	world.refresh()
	world.passage.pressed.emit()
	check(world.game.island and world.hero.position == Trade.POINTS[4]*2,"Barco en interfaz")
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

