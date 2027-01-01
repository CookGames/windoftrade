extends Node2D
const Trade = preload("res://comercio.gd")
const GREEN := ["9cb85a","a3bc5e","a1b959","95b254"]
const SEA := ["247988","287f8c","257c89","297e89"]
const ROOF := ["c75b36","44627b","a43d2d","38726d","ce5935"]
var rng := RandomNumberGenerator.new()

func shape(p: Vector2, points: Array, color: String) -> void:
	var polygon := PackedVector2Array()
	for i in range(0,points.size(),2):
		polygon.append(p+Vector2(points[i],points[i+1]))
	draw_colored_polygon(polygon,Color(color))

func diamond(p: Vector2, w: float, color: String) -> void:
	shape(p,[0,-w/2,w,0,0,w/2,-w,0],color)

func house(p: Vector2, color: String) -> void:
	diamond(p+Vector2(3,3),32,"46533777")
	shape(p,[-24,-12,0,0,0,-24,-24,-36],"ffdea0")
	shape(p,[0,0,24,-12,24,-36,0,-24],"bf8453")
	shape(p,[-24,-36,-12,-56,0,-24],"ffedb5")
	shape(p,[-29,-34,-13,-60,14,-73,0,-47],"ffae61")
	shape(p,[-13,-60,14,-73,29,-35,1,-21],color)
	shape(p,[1,-21,29,-35,29,-31,1,-17],"723a31")
	for i in 4:
		draw_line(p+Vector2(-12+i*7,-58-i*3.5),p+Vector2(1+i*7,-24-i*3.5),Color("542b312e"),2)
	shape(p,[-18,-9,-9,-4.5,-9,-21,-18,-25],"694232")
	for x in [4,15]:
		shape(p+Vector2(x,-x*0.5),[0,-8,5,-10.5,5,-18,0,-15.5],"443740")
	draw_circle(p+Vector2(-12,-34),3,Color("553b34"))

func pine(p: Vector2) -> void:
	diamond(p,14,"3b602e88")
	draw_rect(Rect2(p-Vector2(2,15),Vector2(5,16)),Color("734a34"))
	for i in 3:
		var q := p-Vector2(0,7+i*10)
		var w := 13-i*2
		shape(q,[-w,0,0,-23,w,0,0,5],"205440")
		shape(q,[-w,0,0,-23,0,5],["397442","458443","589449"][i])

func _draw() -> void:
	rng.seed = 132
	draw_rect(Rect2(0,0,960,540),Color("247988"))
	for u in range(-13,21):
		for v in range(-23,13):
			var p := Trade.project(Vector2(u,v))
			if not Rect2(-35,-20,1030,580).has_point(p):
				continue
			var island := absi(u-13)<=2 and absi(v+7)<=2
			var land := u<=8 or island
			if land:
				diamond(p+Vector2(0,10),33,"996139")
				diamond(p+Vector2(0,6),33,"ebbb70")
			diamond(p,33,(GREEN if land else SEA)[rng.randi()%4])
			for j in 3:
				var q := p+Vector2(rng.randf_range(-15,15),rng.randf_range(-6,6))
				if land:
					draw_line(q,q+Vector2(2,-3),Color("79933d"),1.5)
					draw_line(q,q+Vector2(-2,-4),Color("dae278"),1.5)
				else:
					draw_line(q,q+Vector2(7,0),Color("6ebdb6aa"),1.5)
	for link in [[0,1],[0,2],[1,3],[2,3]]:
		var a: Vector2 = Trade.POINTS[link[0]]*2
		var b: Vector2 = Trade.POINTS[link[1]]*2
		draw_line(a,b,Color("b78b4b"),17)
		draw_line(a,b,Color("edc57d"),13)
		for j in 35:
			draw_circle(a.lerp(b,rng.randf())+Vector2(0,rng.randf_range(-4,4)),1.4,Color("c89c58"))
	for patch in [Vector2(95,180),Vector2(238,416),Vector2(526,144)]:
		diamond(patch,58,"af7037")
		for j in range(-6,7):
			var d := 55-absi(j)*8
			draw_line(patch+Vector2(j*8,-d/2),patch+Vector2(j*8,d/2),Color("f3bb46"),5)
	for y in range(70,520,19):
		for x in range(0,965,22):
			var p := Vector2(x+rng.randf_range(-8,8),y)
			var g := Trade.grid(p)
			if g.x>8 or (g.x>-1.6 and g.y>-8.5 and g.y<1.6):
				continue
			if rng.randf()<0.53 and (x<110 or y<122 or y>445 or x>640) and p.distance_to(Vector2(398,164))>110:
				pine(p)
	for i in 5:
		var p: Vector2 = Trade.POINTS[i]*2
		diamond(p,46,"eac078")
		house(p+Vector2(-22,-7),ROOF[i])
		house(p+Vector2(24,-6),ROOF[(i+1)%5])
		draw_line(p+Vector2(46,-26),p+Vector2(46,-74),Color("65442d"),3)
		shape(p,[46,-74,68,-68,46,-61],"ffdc6b")
	for j in 2:
		var p := Vector2(663,296) if j==0 else Vector2(767,348)
		for i in 8:
			var q := p+Vector2(5,2.5)*i*(1 if j==0 else -1)
			draw_line(q-Vector2(11,-5),q+Vector2(11,-5),Color("935235"),6)
			draw_line(q-Vector2(11,-5),q+Vector2(11,-5),Color("dc995a"),4)
	var boat := Vector2(719,324)
	shape(boat,[-23,-7,22,-7,11,4,-14,4],"733b2c")
	draw_line(boat+Vector2(0,-7),boat+Vector2(0,-53),Color("55372a"),3)
	shape(boat,[3,-49,21,-12,3,-12],"fff2c5")
	shape(boat,[-3,-39,-18,-12,-3,-12],"f1c57b")

