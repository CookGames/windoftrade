extends Control

const Trade = preload("res://comercio.gd")
const SEA := Color("32727b")
const INK := Color("243d38")
const PAPER := Color("ffedc5")
const CENTER := Vector2(214,174)
const SCALE := 1.86
var world
var rng := RandomNumberGenerator.new()
var dot := Node2D.new()

func chart(p: Vector2) -> Vector2:
	return CENTER+p*SCALE

func setup(scene) -> void:
	world = scene
	add_child(dot)
	dot.draw.connect(draw_player)
	visibility_changed.connect(sync)
	set_process(false)

func sync() -> void:
	dot.position = chart(world.game.pos)
	set_process(is_visible_in_tree())

func _process(_delta: float) -> void:
	dot.position = chart(world.game.pos)
	dot.queue_redraw()

func draw_player() -> void:
	var pulse := sin(Time.get_ticks_msec()*0.005)
	dot.draw_circle(Vector2.ZERO,11+2*pulse,Color(1,1,1,0.42))
	dot.draw_circle(Vector2.ZERO,8,INK)
	dot.draw_circle(Vector2.ZERO,6.6,Color.WHITE)
	dot.draw_circle(Vector2.ZERO,4.7,Color("ed322b"))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		for i in Trade.POINTS.size():
			var d: Vector2 = event.position-chart(Trade.POINTS[i])
			if d.length()<18 or (absf(d.x)<52 and absf(d.y+25)<15):
				world.travel(i)
				return
		var goal: Vector2 = (event.position-CENTER)/SCALE
		if world.game.clear(goal):
			world.close()
			world.go(goal)

func pine(p: Vector2) -> void:
	draw_line(p,p+Vector2(0,-6),INK,1.4)
	draw_colored_polygon(PackedVector2Array([p+Vector2(-4,-2),p+Vector2(0,-12),p+Vector2(4,-2)]),Color("356149"))
	draw_line(p+Vector2(-3,-3),p+Vector2(0,-10),Color("709351"),1.8)

func _draw() -> void:
	rng.seed = 83
	draw_rect(Rect2(Vector2.ZERO,size),SEA)
	for i in 450:
		var p := Vector2(rng.randf_range(0,size.x-10),rng.randf_range(0,size.y))
		draw_line(p,p+Vector2(8,0),Color("569599"),1)
	var land := Rect2(chart(Vector2(-101,-85)),Vector2(142,170)*SCALE)
	var island := chart(Trade.POINTS[4])
	for j in 4:
		var grow: int = [11,7,3,0][j]
		var col := Color(["428b90","67aba1","f1d392","c9c77c"][j])
		draw_rect(land.grow(grow),col)
		draw_circle(island,22*SCALE+grow,col)
	for i in 600:
		var p := Vector2(rng.randf_range(-100,40),rng.randf_range(-84,84))
		draw_circle(chart(p),rng.randf_range(0.7,2.4),Color("b3b668"))
	for cell in world.game.obstacles:
		var loc := Vector2(cell)
		if loc.x>40 or loc.y< -78 or rng.randf()>0.49:
			continue
		if Trade.POINTS.any(func(t): return t.distance_to(loc)<12):
			continue
		pine(chart(loc))
	for i in 8:
		var base := Vector2(60+i*30,34+rng.randf_range(-6,6))
		draw_colored_polygon(PackedVector2Array([base+Vector2(-16,7),base-Vector2(0,14),base+Vector2(15,7)]),Color("86845b"))
		draw_colored_polygon(PackedVector2Array([base+Vector2(-6,-6),base-Vector2(0,14),base+Vector2(5,-6)]),PAPER)
	for pair in world.get_node("Mapa").LINKS:
		var a := chart(Trade.POINTS[pair[0]])
		var b := chart(Trade.POINTS[pair[1]])
		draw_line(a,b,Color("997647"),5)
		draw_line(a,b,PAPER,2.7)
	draw_dashed_line(chart(Trade.POINTS[3]),island,PAPER,2.3,6)
	for i in [0,2]:
		for j in 4:
			var a := chart(Trade.POINTS[i])+Vector2(7,10+j*3)
			draw_line(a,a+Vector2(19,0),Color("c28c2d"),2)
	for i in 5:
		var p := chart(Trade.POINTS[i])
		draw_circle(p,11,INK)
		draw_circle(p,9,Color("fff1bf"))
		draw_rect(Rect2(p-Vector2(4,1),Vector2(8,6)),Color("9d5032"))
		draw_colored_polygon(PackedVector2Array([p+Vector2(-7,0),p+Vector2(0,-7),p+Vector2(7,0)]),Color("9d5032"))
		draw_rect(Rect2(p-Vector2(48,38),Vector2(96,24)),INK)
		draw_string(ThemeDB.fallback_font,p+Vector2(-48,-21),Trade.TOWNS[i],HORIZONTAL_ALIGNMENT_CENTER,96,15,PAPER)
	var compass := Vector2(380,257)
	draw_arc(compass,26,0,TAU,48,PAPER,1.5,true)
	for j in 4:
		var v := Vector2.UP.rotated(j*PI/2)
		draw_colored_polygon(PackedVector2Array([compass+v*34,compass+v.orthogonal()*6,compass-v.orthogonal()*6]),Color("efab51") if j==0 else PAPER)
	draw_string(ThemeDB.fallback_font,compass-Vector2(11,39),"N",HORIZONTAL_ALIGNMENT_CENTER,22,17,PAPER)
	draw_line(Vector2(327,319),Vector2(420,319),PAPER,2)
	draw_string(ThemeDB.fallback_font,Vector2(327,338),"50 m",HORIZONTAL_ALIGNMENT_CENTER,93,13,PAPER)
	draw_rect(Rect2(Vector2.ZERO,size),Color("edca8e"),false,2)
