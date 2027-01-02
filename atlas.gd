extends "res://ventana.gd"
# Ventana del mapamundi: ocupa casi toda la pantalla.

var chart: Control
var tools := []

func setup(scene) -> void:
	build(scene,true)
	chart = preload("res://mapamundi.gd").new()
	add_child(chart)
	chart.setup(scene)
	tools = [
		world.button(self,Rect2(0,0,50,48),"−",chart.magnify.bind(1/1.4)),
		world.button(self,Rect2(0,0,50,48),"+",chart.magnify.bind(1.4)),
		world.button(self,Rect2(0,0,104,48),"Ver todo",chart.magnify.bind(0.01))]
	hide()

func section() -> int:
	return world.MAP

func arrange() -> void:
	size = world.view_size-Vector2(18+world.inset*2,20)
	position = Vector2(9+world.inset,10)
	var top := 90.0 if world.portrait else 48.0
	place(chart,Rect2(2,top,size.x-4,size.y-top-2))
	var x := 12.0
	for tool in tools:
		tool.position = Vector2(x,size.y-60)
		x += tool.size.x+6

func update() -> void:
	arrange()
	crown("Mapamundi   ·   Toca un lugar para ir")
