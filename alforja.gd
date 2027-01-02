extends Panel
# Desplegable con las mercancías que lleva el personaje, bajo el indicador de carga.

const Trade = preload("res://comercio.gd")
const Look = preload("res://menus/estilo.gd")
const LINE := 28.0
var world
var opener: Button
var arrow: Polygon2D
var opened := false
var pictures := []
var names := []
var counts := []
var foot: Label

# purse es el panel del oro y la carga: entero hace de botón.
func setup(scene, purse: Control) -> void:
	world = scene
	set_meta("papel",true)
	add_theme_stylebox_override("panel",Look.window())
	for i in Trade.GOODS.size():
		pictures.append(Look.picture(self,i))
		pictures[i].size = Vector2(26,26)
		var title: Label = world.label(self,Rect2(46,0,130,LINE),"",16)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		names.append(title)
		var count: Label = world.label(self,Rect2(176,0,65,LINE),"",16,Look.PRICE)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		counts.append(count)
	foot = world.label(self,Rect2(0,0,257,LINE),"",13,Look.SOFT)
	opener = world.button(purse,Rect2(Vector2.ZERO,purse.size),"",toggle)
	for state in ["normal","hover","pressed"]:
		opener.add_theme_stylebox_override(state,world.box(Color(1,1,1,0.0 if state=="normal" else 0.07),11))
	# Triángulo dibujado: la letra de la web no tiene flechas.
	arrow = Polygon2D.new()
	arrow.polygon = PackedVector2Array([Vector2(-5,-3),Vector2(5,-3),Vector2(0,4)])
	arrow.color = world.PAPER
	arrow.position = Vector2(purse.size.x-16,purse.size.y/2)
	purse.add_child(arrow)
	hide()

func toggle() -> void:
	opened = not opened
	update()

func update() -> void:
	visible = opened and not world.paused()
	arrow.rotation = PI if opened else 0.0
	var bag: Array = world.game.bag
	var row := 0
	for i in names.size():
		names[i].visible = bag[i]>0
		counts[i].visible = bag[i]>0
		pictures[i].visible = bag[i]>0
		if bag[i]>0:
			names[i].text = Trade.GOODS[i]
			counts[i].text = "x %d" % bag[i]
			names[i].position.y = 8+row*LINE
			counts[i].position.y = names[i].position.y
			pictures[i].position = Vector2(12,names[i].position.y+1)
			row += 1
	var free: int = world.game.capacity()-world.game.cargo()
	foot.text = "No llevas mercancías" if row==0 else "Carga completa" if free<=0 else "Queda sitio para %d" % free
	foot.position.y = 8+row*LINE
	size = Vector2(257,foot.position.y+LINE+6)
	var purse: Control = opener.get_parent()
	position = purse.position+Vector2(0,purse.size.y+12)
