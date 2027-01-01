extends Node3D
# Comerciante, tabernero y tendero de cada ciudad. Hay que acercarse a ellos
# para abrir el mercado, la taberna o la tienda de equipo.

const Trade = preload("res://comercio.gd")
const Merchant = preload("res://mercader.gd")
const Vestidor = preload("res://vestidor.gd")
enum { MERCHANT, INNKEEPER, SHOPKEEPER }
const TITLES := ["Comerciante","Tabernero","Tendero"]
const CALLS := ["Hablar con el comerciante","Hablar con el tabernero","Hablar con el tendero"]
# Posición de cada uno respecto al centro del pueblo y sitio para hablarle.
const SPOTS := [Vector2(-3,4),Vector2(5,-3),Vector2(11,-3)]
const FRONT := Vector2(0.6,1.7)
const NEAR := 3.2
const LOOKS := [[-1,-1,47,-1,98,-1,-1,-1,-1],[-1,110,45,-1,-1,-1,-1,-1,-1],[14,24,43,-1,-1,151,-1,-1,-1]]
const TINTS := ["2f6fa8","b8863b","7a4a3a"]
var world
var place := -1
var people := []

static func spot(town: int, who: int) -> Vector2:
	return Trade.POINTS[town]+SPOTS[who]

# Con quién se puede hablar desde un punto, o -1.
static func near(p: Vector2) -> int:
	for town in Trade.POINTS.size():
		if p.distance_squared_to(Trade.POINTS[town])>400:
			continue
		var best := -1
		var closest := NEAR
		for who in SPOTS.size():
			var d := p.distance_to(spot(town,who))
			if d<closest:
				closest = d
				best = who
		return best
	return -1

func setup(scene) -> void:
	world = scene

func _process(delta: float) -> void:
	var here: Vector2 = world.game.pos
	if place>=0 and here.distance_to(Trade.POINTS[place])>52:
		for actor in people:
			actor.queue_free()
		people.clear()
		place = -1
	if place<0:
		for i in Trade.POINTS.size():
			if here.distance_to(Trade.POINTS[i])<46:
				place = i
				arrive()
				break
	for who in people.size():
		var actor = people[who]
		var d: Vector2 = here-spot(place,who)
		if d.length()<7:
			actor.heading = lerp_angle(actor.heading,atan2(d.x,d.y),1-exp(-delta*6))
		actor.pose(delta,Vector2.ZERO)

func arrive() -> void:
	for who in SPOTS.size():
		var actor := person(self,TITLES[who],TINTS[who],LOOKS[who])
		var p := spot(place,who)
		actor.position = Vector3(p.x,0.05,p.y)
		if who==INNKEEPER:
			# Delantal y jarra.
			var map = world.get_node("Mapa")
			var fist: Node3D = actor.get_meta("mano")
			map.prop(actor,Vector3(0,0.95,0.22),Vector3(0.42,0.62,0.05),"f4ead2")
			map.prop(fist,Vector3(0,0.02,0.14),Vector3(0.16,0.2,0.16),"a8672f")
			map.prop(fist,Vector3(0,0.14,0.14),Vector3(0.17,0.06,0.17),"fff7e3")
		people.append(actor)

# Personaje vestido y con su oficio escrito encima.
static func person(parent: Node3D, title: String, tint: String, clothes: Array) -> Node3D:
	var actor := Merchant.new()
	actor.tint = Color(tint,0.45)
	actor.extras = false
	parent.add_child(actor)
	var look := Vestidor.new()
	look.setup(actor)
	look.wear(clothes)
	actor.set_meta("mano",look.parts[0][0])
	var tag := Label3D.new()
	tag.text = title
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 48
	tag.pixel_size = 0.0075
	tag.outline_size = 14
	tag.modulate = Color("ffda8b")
	tag.outline_modulate = Color("16282c")
	tag.no_depth_test = true
	tag.position.y = 2.75
	actor.add_child(tag)
	return actor
