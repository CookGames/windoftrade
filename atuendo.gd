extends RefCounted
# Modelos visibles del equipo. Cada fila corresponde a la posición de la pieza
# dentro de su clase (index_of en equipo.gd).

const HEAD := [
	["gorro","b64a3c","f2e0c0"],["ala","e8c76a","b5502f"],["capucha","7d6f55","4d4538"],["panuelo","c23b30","fff0c4"],
	["casco","8a5a34","5d3a22"],["casco","e9dcc0","a98c63"],["casco","8e98a0","5f686f"],["capucha","3f7a3a","2b4a2a"],
	["gorra","2a4f86","f1c04d"],["yelmo","a7b0b5","4a6e9c"],["diadema","dfe6ea","58c7d9"],["yelmo","c6d2da","55636e"],
	["mascara","74727f","35333f"],["minero","d9a53a","fff2a8"],["cresta","7c5339","fff3d2"],["penacho","e4e9ef","9d54d6"],
	["capucha","4a3570","b06cff"],["corona","f3c443","2f8f6a"],["corona","ffd35a","e0423a"],["ogro","6f6a60","ffb13d"],
	["cocinero","fbf8ee","d8dde0"],["flores","5f9a4a","ff8fb0"],["turbante","e9d9b0","2f8fa0"],["tricornio","2b2530","f1c04d"],
	["vikingo","9a8a74","f2e6c4"],["mago","3a3f9a","ffd75e"],["cubo","b9c3c9","5d666c"],["alado","e9eef2","ffd066"],
	["mascara","a32a33","ffb13d"],["halo","fff2cf","ffc83d"]
]
const FEET := [
	["sandalia","e69561","8a5a34",0.0],["zueco","d79a4e","f0e2bd",0.0],["bota","6b5a3a","4b3d28",0.2],["zapato","f0e2bd","c23b30",0.0],
	["bota","a05f34","5a3320",0.27],["bota","d8c9a4","7a6a48",0.3],["bota","7b8f4b","e8d7a0",0.27],["bota","3d5f8c","c8d2da",0.3],
	["bota","2a4f86","f1c04d",0.22],["bota","3b3b45","7b7b88",0.2],["espuela","6b3a24","ffd066",0.28],["alas","c98240","fff7e3",0.26],
	["greba","c6d2da","6a7a86",0.3],["bota","352a48","8c5be0",0.32],["bota","b5892f","3f6b3a",0.32],["greba","9a7bc0","f0e2ff",0.32],
	["alas","3e63b8","ffe25a",0.3],["bota","8a2432","ffcf5a",0.33],["alas","f4f8ff","ffb13d",0.32],["greba","ffb13d","7a3420",0.33],
	["bota","e8c02f","2f2f35",0.3],["zapato","a8703f","6a4226",0.0],["bota","59636b","d9552f",0.28],["bota","8a5a3c","fff4e0",0.31],
	["zapato","1f1c24","e0637a",0.0],["greba","3f8a6a","8fd6b0",0.3],["bota","24242c","c9d2d6",0.34],["greba","bfeaf5","5fb8e0",0.32],
	["greba","3a2a2a","ff6a2b",0.33],["alas","f1c04d","ffffff",0.24]
]
const NECK := [
	["disco","b98a4e"],["trebol","5fb33f"],["diente","fff3d2"],["cuenta","4fb3d9"],["disco","a9a391"],
	["concha","ffc9b0"],["anillo","d98443"],["herradura","b4bdc6"],["ojo","8d3bd6"],["gota","f2a92c"],
	["pluma","f6f6f6"],["sello","c0392b"],["corazon","6fa03e"],["monedas","ffd066"],["runa","e9e0c8"],
	["gema","ff9a2e"],["ojo","3f7bff"],["brujula","ffd066"],["gota","4fd8ff"],["estrella","ffe25a"],
	["cuenta","fdf6ee"],["campana","ffc83d"],["llave","a8703f"],["sello","4a6e9c"],["colmillos","fff3d2"],
	["ojo","9be32b"],["gema","dff4ff"],["luna","dfe9ff"],["sol","e8953a"],["corazon","ffb52e"]
]
const SKIN := "f8b379"
const HAIR := "603127"

static func add(parent: Node3D, mesh: Mesh, p: Vector3, size: Vector3, color: String, glow := 0.0) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mat.roughness = 0.8
	if glow>0:
		mat.emission_enabled = true
		mat.emission = Color(color)
		mat.emission_energy_multiplier = glow
	item.material_override = mat
	item.position = p
	item.scale = size
	parent.add_child(item)
	return item

static func box(parent: Node3D, p: Vector3, size: Vector3, color: String, glow := 0.0) -> MeshInstance3D:
	return add(parent,BoxMesh.new(),p,size,color,glow)

static func drum(parent: Node3D, p: Vector3, size: Vector3, color: String, top := 1.0, glow := 0.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.height = 1
	mesh.bottom_radius = 0.5
	mesh.top_radius = 0.5*top
	mesh.radial_segments = 12
	mesh.rings = 1
	return add(parent,mesh,p,size,color,glow)

static func ball(parent: Node3D, p: Vector3, size: Vector3, color: String, glow := 0.0) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 12
	mesh.rings = 6
	return add(parent,mesh,p,size,color,glow)

static func dome(parent: Node3D, p: Vector3, size: Vector3, color: String) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.is_hemisphere = true
	mesh.height = 1
	mesh.radial_segments = 14
	mesh.rings = 5
	return add(parent,mesh,p,size,color)

static func ring(parent: Node3D, p: Vector3, size: Vector3, color: String, glow := 0.0) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.34
	mesh.outer_radius = 0.5
	mesh.rings = 16
	mesh.ring_segments = 6
	return add(parent,mesh,p,size,color,glow)

static func clear(node: Node3D) -> void:
	for part in node.get_children():
		part.queue_free()

# El hueso de la cabeza está a 1,53 m; los ojos quedan en y=0,19.
static func helmet(node: Node3D, index: int) -> void:
	var a: String = HEAD[index][1]
	var b: String = HEAD[index][2]
	match HEAD[index][0]:
		"gorro":
			dome(node,Vector3(0,0.3,-0.01),Vector3(0.5,0.27,0.5),a)
			drum(node,Vector3(0,0.31,-0.01),Vector3(0.54,0.09,0.54),b)
			ball(node,Vector3(0,0.6,-0.01),Vector3.ONE*0.15,b)
		"ala":
			drum(node,Vector3(0,0.35,0),Vector3(1.02,0.04,1.02),a)
			drum(node,Vector3(0,0.45,0),Vector3(0.52,0.2,0.52),a,0.8)
			drum(node,Vector3(0,0.39,0),Vector3(0.54,0.07,0.54),b)
		"capucha":
			ball(node,Vector3(0,0.24,-0.1),Vector3(0.56,0.66,0.56),a)
			dome(node,Vector3(0,0.3,-0.02),Vector3(0.53,0.28,0.55),a)
			drum(node,Vector3(0,0.0,-0.02),Vector3(0.66,0.15,0.56),b,0.75)
			drum(node,Vector3(0,0.49,-0.28),Vector3(0.2,0.24,0.2),a,0.1).rotation.x = -1.0
		"panuelo":
			dome(node,Vector3(0,0.3,-0.01),Vector3(0.49,0.19,0.49),a)
			drum(node,Vector3(0,0.3,-0.01),Vector3(0.51,0.07,0.51),b)
			for side in [-1,1]:
				box(node,Vector3(side*0.07,0.22,-0.29),Vector3(0.09,0.2,0.04),a).rotation.z = side*0.4
		"casco","yelmo","penacho","minero","cresta","ogro","vikingo","alado":
			helm(node,HEAD[index][0],a,b)
		"gorra":
			drum(node,Vector3(0,0.36,0),Vector3(0.5,0.13,0.5),a)
			drum(node,Vector3(0,0.46,-0.01),Vector3(0.52,0.09,0.52),a,1.15)
			drum(node,Vector3(0,0.33,0),Vector3(0.52,0.05,0.52),b)
			box(node,Vector3(0,0.31,0.28),Vector3(0.36,0.03,0.2),"20222b").rotation.x = 0.2
			ball(node,Vector3(0,0.41,0.25),Vector3(0.1,0.1,0.05),b)
		"diadema":
			dome(node,Vector3(0,0.28,-0.02),Vector3(0.48,0.22,0.47),HAIR)
			drum(node,Vector3(0,0.31,0),Vector3(0.49,0.045,0.49),a)
			box(node,Vector3(0,0.34,0.25),Vector3(0.09,0.09,0.04),b,0.5).rotation.z = PI/4
		"mascara":
			ball(node,Vector3(0,0.26,-0.09),Vector3(0.55,0.62,0.54),a)
			dome(node,Vector3(0,0.28,0),Vector3(0.53,0.28,0.54),a)
			box(node,Vector3(0,0.33,0.29),Vector3(0.2,0.12,0.22),"dad4c2")
			box(node,Vector3(0,0.37,0.41),Vector3(0.09,0.06,0.05),b)
			for side in [-1,1]:
				drum(node,Vector3(side*0.17,0.6,0),Vector3(0.17,0.24,0.1),b,0.05)
				box(node,Vector3(side*0.13,0.42,0.24),Vector3(0.07,0.04,0.04),"ff9027",0.7)
		"cocinero":
			drum(node,Vector3(0,0.36,0),Vector3(0.5,0.16,0.5),b)
			for i in 6:
				ball(node,Vector3(sin(i*TAU/6)*0.15,0.54,cos(i*TAU/6)*0.15),Vector3(0.3,0.26,0.3),a)
			ball(node,Vector3(0,0.6,0),Vector3(0.36,0.26,0.36),a)
		"flores":
			dome(node,Vector3(0,0.28,-0.02),Vector3(0.48,0.22,0.47),HAIR)
			ring(node,Vector3(0,0.34,0),Vector3(0.6,0.4,0.6),a)
			for i in 9:
				var spot := Vector3(sin(i*TAU/9)*0.26,0.37,cos(i*TAU/9)*0.26)
				ball(node,spot,Vector3(0.13,0.09,0.13),[b,"fff7ce","c58bff"][i%3])
				ball(node,spot*1.08+Vector3(0,0.02,0),Vector3.ONE*0.05,"ffb63d")
		"turbante":
			for i in 3:
				ball(node,Vector3(0,0.34+i*0.08,-0.01),Vector3(0.6-i*0.1,0.2,0.58-i*0.1),a if i%2==0 else "d6c08c")
			ball(node,Vector3(0,0.4,0.27),Vector3(0.1,0.12,0.06),b,0.5)
			drum(node,Vector3(0,0.55,0.24),Vector3(0.07,0.26,0.03),b,0.2)
		"tricornio":
			drum(node,Vector3(0,0.44,0),Vector3(0.5,0.22,0.5),a,0.8)
			for i in 3:
				var turn := i*TAU/3+PI/3
				var flap := box(node,Vector3(sin(turn)*0.27,0.41,cos(turn)*0.27),Vector3(0.62,0.2,0.05),a)
				flap.rotation = Vector3(0.25,turn,0)
				var trim := box(node,Vector3(sin(turn)*0.3,0.51,cos(turn)*0.3),Vector3(0.64,0.035,0.06),b)
				trim.rotation = Vector3(0.25,turn,0)
		"mago":
			drum(node,Vector3(0,0.34,0),Vector3(0.98,0.04,0.98),a)
			drum(node,Vector3(0,0.56,-0.02),Vector3(0.5,0.44,0.5),a,0.5)
			drum(node,Vector3(0.03,0.88,-0.07),Vector3(0.25,0.3,0.25),a,0.1).rotation = Vector3(-0.35,0,-0.25)
			drum(node,Vector3(0,0.39,0),Vector3(0.52,0.07,0.52),b)
			for i in 3:
				box(node,Vector3((i-1)*0.11,0.55+i%2*0.1,0.21-i%2*0.04),Vector3(0.06,0.06,0.03),b,0.6).rotation.z = PI/4
		"cubo":
			drum(node,Vector3(0,0.22,0),Vector3(0.55,0.5,0.55),a)
			drum(node,Vector3(0,0.49,0),Vector3(0.55,0.06,0.55),b,0.8)
			box(node,Vector3(0,0.24,0.27),Vector3(0.4,0.05,0.03),"14161a")
			box(node,Vector3(0,0.18,0.28),Vector3(0.06,0.44,0.03),"d6b25a")
			for i in 6:
				ball(node,Vector3((i%3-1)*0.06+0.13,0.1+int(i/3)*0.06,0.25),Vector3.ONE*0.025,"14161a")
		"halo":
			dome(node,Vector3(0,0.28,-0.02),Vector3(0.48,0.22,0.47),HAIR)
			drum(node,Vector3(0,0.33,0),Vector3(0.5,0.06,0.5),b,1.0,0.5)
			ring(node,Vector3(0,0.5,-0.24),Vector3(0.66,0.5,0.66),b,1.2).rotation.x = PI/2
			for i in 12:
				var angle := TAU*i/12
				box(node,Vector3(sin(angle)*0.4,0.5+cos(angle)*0.4,-0.24),Vector3(0.035,0.14,0.03),a,0.9).rotation.z = -angle
		"corona":
			dome(node,Vector3(0,0.28,-0.02),Vector3(0.48,0.22,0.47),HAIR)
			var royal: bool = index>=18
			drum(node,Vector3(0,0.38,0),Vector3(0.52,0.12,0.52),a,1.06,0.15)
			for i in 8:
				var angle := TAU*i/8
				var tall := 0.24 if royal else 0.15
				var spot := Vector3(sin(angle),0,cos(angle))*0.26
				drum(node,spot+Vector3.UP*(0.43+tall/2),Vector3(0.1,tall,0.1),a,0.1,0.15)
				if i%2==0:
					ball(node,spot*1.06+Vector3.UP*0.38,Vector3.ONE*0.08,b,0.6)

static func helm(node: Node3D, style: String, a: String, b: String) -> void:
	dome(node,Vector3(0,0.29,-0.01),Vector3(0.54,0.29,0.54),a)
	drum(node,Vector3(0,0.3,-0.01),Vector3(0.57,0.06,0.57),b)
	if style in ["yelmo","penacho","ogro","alado"]:
		box(node,Vector3(0,0.21,0.27),Vector3(0.055,0.2,0.04),b)
		box(node,Vector3(0,0.14,-0.23),Vector3(0.42,0.3,0.08),a)
		for side in [-1,1]:
			box(node,Vector3(side*0.245,0.14,0.05),Vector3(0.05,0.3,0.28),a)
	match style:
		"casco":
			box(node,Vector3(0,0.45,-0.01),Vector3(0.06,0.29,0.5),b)
		"yelmo":
			ball(node,Vector3(0,0.59,-0.01),Vector3.ONE*0.09,b)
		"penacho":
			for i in 5:
				box(node,Vector3(0,0.66-absf(i-1.5)*0.05,0.14-i*0.11),Vector3(0.08,0.24,0.12),b).rotation.x = -0.25*i
		"minero":
			drum(node,Vector3(0,0.42,0.27),Vector3(0.17,0.09,0.17),"6a5426").rotation.x = PI/2
			ball(node,Vector3(0,0.42,0.32),Vector3(0.13,0.13,0.06),b,1.6)
		"cresta":
			for i in 6:
				box(node,Vector3(0,0.58-absf(i-2)*0.04,0.2-i*0.09),Vector3(0.05,0.2,0.07),"33241f")
			for side in [-1,1]:
				drum(node,Vector3(side*0.28,0.24,0.2),Vector3(0.08,0.24,0.08),b,0.1).rotation.x = 0.6
		"vikingo","alado":
			for side in [-1,1]:
				if style=="vikingo":
					drum(node,Vector3(side*0.32,0.4,0),Vector3(0.13,0.2,0.13),b,0.75).rotation.z = -side*1.2
					drum(node,Vector3(side*0.44,0.54,0),Vector3(0.1,0.28,0.1),b,0.1).rotation.z = -side*0.25
				else:
					for i in 4:
						box(node,Vector3(side*(0.29+i*0.02),0.36+i*0.08,-0.08-i*0.06),Vector3(0.035,0.1,0.36-i*0.06),"ffffff" if i%2==0 else b,0.2).rotation.x = 0.55
		"ogro":
			for side in [-1,1]:
				drum(node,Vector3(side*0.33,0.43,0),Vector3(0.14,0.26,0.14),"f2e6c4",0.6).rotation.z = -side*1.1
				drum(node,Vector3(side*0.45,0.59,0),Vector3(0.085,0.28,0.085),"f2e6c4",0.1).rotation.z = -side*0.1
			for i in 3:
				ball(node,Vector3((i-1)*0.17,0.36,0.24-absf(i-1)*0.06),Vector3.ONE*0.07,b,0.6)

# leg está en la rodilla (0,47 m) y foot en el tobillo (0,13 m).
static func boot(leg: Node3D, foot: Node3D, side: int, index: int) -> void:
	var a: String = FEET[index][1]
	var b: String = FEET[index][2]
	var height: float = FEET[index][3]
	match FEET[index][0]:
		"sandalia","zapato","zueco":
			var bare: bool = FEET[index][0]!="zueco"
			drum(leg,Vector3(0,-0.2,0),Vector3(0.27,0.36,0.285),SKIN if bare else b)
			if FEET[index][0]=="sandalia":
				box(foot,Vector3(0,-0.03,0.05),Vector3(0.252,0.14,0.41),SKIN)
				box(foot,Vector3(0,-0.105,0.05),Vector3(0.258,0.05,0.44),b)
				for z in [-0.02,0.14]:
					box(foot,Vector3(0,-0.02,z),Vector3(0.258,0.16,0.05),b)
				drum(leg,Vector3(0,-0.25,0),Vector3(0.29,0.04,0.3),b)
			else:
				box(foot,Vector3(0,-0.04,0.05),Vector3(0.254,0.16,0.42),a)
				box(foot,Vector3(0,-0.11,0.05),Vector3(0.258,0.04,0.44),b)
				if not bare:
					ball(foot,Vector3(0,0.0,0.24),Vector3(0.25,0.2,0.22),a)
				else:
					drum(leg,Vector3(0,-0.29,0),Vector3(0.285,0.04,0.3),b)
		_:
			# Cubre la bota base aunque la pieza sea corta.
			drum(leg,Vector3(0,-0.2,0),Vector3(0.25,0.36,0.27),"4a3a44")
			drum(leg,Vector3(0,-0.38+height/2+0.03,0),Vector3(0.265,height+0.06,0.3),a)
			drum(leg,Vector3(0,-0.35+height+0.03,0),Vector3(0.285,0.07,0.33),b)
			box(foot,Vector3(0,-0.035,0.055),Vector3(0.254,0.17,0.42),a)
			box(foot,Vector3(0,-0.11,0.055),Vector3(0.258,0.04,0.44),b if FEET[index][0]!="alas" else "5a3320")
	match FEET[index][0]:
		"espuela":
			box(foot,Vector3(0,0.0,-0.2),Vector3(0.05,0.05,0.1),b)
			drum(foot,Vector3(0,0.0,-0.28),Vector3(0.16,0.03,0.16),b).rotation.z = PI/2
		"greba":
			box(leg,Vector3(0,-0.17,0.15),Vector3(0.18,0.32,0.05),b)
			ball(leg,Vector3(0,0.03,0.1),Vector3(0.25,0.2,0.2),a)
			box(foot,Vector3(0,0.04,0.15),Vector3(0.24,0.05,0.2),b)
		"alas":
			for i in 3:
				var feather := box(leg,Vector3(side*(0.19+i*0.02),-0.2+i*0.08,-0.1-i*0.05),Vector3(0.035,0.09,0.3-i*0.05),b,0.25)
				feather.rotation.x = 0.5+i*0.15

# Cuelga del pecho (hueso a 1,08 m), delante de la ropa.
static func amulet(node: Node3D, index: int) -> void:
	var style: String = NECK[index][0]
	var c: String = NECK[index][1]
	var glow := 0.7 if index in range(15,20) or index>=25 else 0.0
	for side in [-1,1]:
		box(node,Vector3(side*0.065,0.27,0.232),Vector3(0.02,0.22,0.02),"ffd066" if index>=11 and index!=20 and index!=21 else "6b4630").rotation.z = -side*0.55
	var hub := Node3D.new()
	node.add_child(hub)
	hub.position = Vector3(0,0.13,0.25)
	hub.scale = Vector3.ONE*(1.0 if index<6 else 1.15 if index<11 or index in [20,21,22] else 1.3)
	var flat := Vector3(0.17,0.035,0.17)
	match style:
		"disco","sello","brujula":
			drum(hub,Vector3.ZERO,flat,c,1.0,glow*0.3).rotation.x = PI/2
			if style=="sello":
				box(hub,Vector3(0,0,0.025),Vector3(0.07,0.07,0.02),"ffd066").rotation.z = PI/4
			elif style=="brujula":
				drum(hub,Vector3(0,0,0.01),Vector3(0.12,0.035,0.12),"fffbe8").rotation.x = PI/2
				box(hub,Vector3(0,0,0.035),Vector3(0.025,0.11,0.015),"e0423a",0.6).rotation.z = 0.6
		"trebol":
			for i in 4:
				var angle := TAU*i/4+PI/4
				ball(hub,Vector3(sin(angle),cos(angle),0)*0.05,Vector3(0.085,0.085,0.04),c)
		"campana":
			drum(hub,Vector3.ZERO,Vector3(0.14,0.13,0.14),c,0.45)
			ball(hub,Vector3(0,-0.08,0),Vector3.ONE*0.05,"7a5a24")
		"llave":
			ring(hub,Vector3(0,0.05,0),Vector3(0.12,0.12,0.12),c).rotation.x = PI/2
			box(hub,Vector3(0,-0.06,0),Vector3(0.03,0.16,0.03),c)
			box(hub,Vector3(0.03,-0.11,0),Vector3(0.06,0.03,0.03),c)
		"colmillos":
			for side in [-1,1]:
				drum(hub,Vector3(side*0.05,0,0),Vector3(0.07,0.17,0.06),c,0.1).rotation.z = PI+side*0.3
		"luna":
			for i in 7:
				var angle := 0.6+i*0.55
				ball(hub,Vector3(sin(angle),cos(angle),0)*0.075,Vector3.ONE*(0.075-absf(i-3)*0.012),c,0.7)
		"sol":
			drum(hub,Vector3.ZERO,Vector3(0.13,0.04,0.13),c,1.0,0.3).rotation.x = PI/2
			for i in 8:
				box(hub,Vector3(sin(i*TAU/8),cos(i*TAU/8),0)*0.1,Vector3(0.025,0.07,0.025),c,0.6).rotation.z = -i*TAU/8
		"diente":
			drum(hub,Vector3.ZERO,Vector3(0.08,0.18,0.06),c,0.1).rotation.z = PI
		"cuenta":
			ball(hub,Vector3.ZERO,Vector3.ONE*0.13,c)
		"concha":
			for i in 5:
				box(hub,Vector3((i-2)*0.03,-absf(i-2)*0.012,0),Vector3(0.03,0.14-absf(i-2)*0.025,0.04),c if i%2==0 else "ff9f86").rotation.z = -(i-2)*0.2
		"anillo":
			ring(hub,Vector3.ZERO,Vector3(0.17,0.17,0.17),c).rotation.x = PI/2
		"herradura":
			for side in [-1,1]:
				box(hub,Vector3(side*0.06,0.02,0),Vector3(0.04,0.14,0.035),c)
			box(hub,Vector3(0,-0.06,0),Vector3(0.13,0.045,0.035),c)
		"ojo":
			ball(hub,Vector3.ZERO,Vector3(0.18,0.13,0.07),"fff8e8")
			ball(hub,Vector3(0,0,0.03),Vector3(0.09,0.09,0.04),c,maxf(0.3,glow))
		"gota":
			ball(hub,Vector3(0,-0.03,0),Vector3(0.13,0.13,0.08),c,glow)
			drum(hub,Vector3(0,0.055,0),Vector3(0.1,0.12,0.06),c,0.05,glow)
		"pluma":
			box(hub,Vector3(0,-0.03,0),Vector3(0.07,0.24,0.02),c).rotation.z = 0.2
			box(hub,Vector3(0.02,-0.13,0.002),Vector3(0.05,0.06,0.022),"4d5566").rotation.z = 0.2
		"corazon":
			for side in [-1,1]:
				ball(hub,Vector3(side*0.038,0.025,0),Vector3(0.1,0.1,0.06),c,glow)
			drum(hub,Vector3(0,-0.045,0),Vector3(0.14,0.11,0.05),c,0.05,glow).rotation.z = PI
		"monedas":
			drum(hub,Vector3(-0.04,0.02,0),flat*0.85,c).rotation.x = PI/2
			drum(hub,Vector3(0.045,-0.03,0.025),flat*0.85,"e8953a").rotation.x = PI/2
		"runa":
			box(hub,Vector3.ZERO,Vector3(0.13,0.18,0.03),c)
			for side in [-1,1]:
				box(hub,Vector3(side*0.02,0.02*side,0.02),Vector3(0.018,0.1,0.01),"3a8f8a",0.6).rotation.z = side*0.6
		"gema":
			box(hub,Vector3.ZERO,Vector3(0.13,0.13,0.07),c,glow).rotation.z = PI/4
		"estrella":
			for i in 4:
				box(hub,Vector3.ZERO,Vector3(0.05,0.24 if i%2==0 else 0.17,0.03),c,glow).rotation.z = PI*i/4
			ball(hub,Vector3.ZERO,Vector3(0.1,0.1,0.07),"ffffff",0.7)

# ---------- Armaduras, guantes, pantalones, anillos y armas ----------
# Cada fila: [estilo, color principal, color secundario, brillo].
const BODY := [
	["tela","f2ead6","b98a4e",0.0],["chaleco","8a5a34","e8d7a0",0.0],["tunica","6b6f8a","c9a25a",0.0],["delantal","5d4a3c","d8c9a4",0.0],
	["tela","b0764a","5f7a4a",0.0],["cuero","8f5730","5a3320",0.0],["tachon","6d4128","d6c18a",0.0],["chaleco","27436e","f1c04d",0.0],
	["cuero","4d6b36","2f3f22",0.0],["tunica","c9b58a","8a3b2e",0.0],["placas","a9b4ba","6f4a2c",0.0],["malla","9aa6ae","6d7880",0.0],
	["pieles","6a5646","d9cdb8",0.0],["manto","8d4fa8","f0d9f5",0.0],["tachon","3a3038","c0392b",0.0],["placas","d3dde3","5f7f9e",0.0],
	["manto","3b2f63","9f7bff",0.5],["placas","b6a387","7d6b54",0.0],["solar","f0c64a","2f8f6a",0.25],["escamas","a32a33","ffb13d",0.35],
	["tunica","7a5a3c","e9dcc0",0.0],["chaleco","d9b23a","2f6f8f",0.0],["tachon","7b2f38","cfd6da",0.0],["cuero","24242c","c9d2d6",0.0],
	["tunica","2b4fa0","ffd75e",0.0],["escamas","3f8a6a","8fd6b0",0.0],["arnes","a8672f","d6b25a",0.0],["placas","2a2533","b14cff",0.6],
	["solar","fff2cf","ffb13d",0.5],["escamas","ff7a2b","ffe25a",0.7]]
const HANDS := [
	["miton","c94f4f","f2e0c0",0.0],["guante","b08a52","6a4a2a",0.0],["venda","efe6d0","c9b58a",0.0],["guante","f4f1e6","c9d2d6",0.0],
	["miton","e0637a","fff7e3",0.0],["guante","6f9a4a","3f5f2c",0.0],["brazal","8f5730","5a3320",0.0],["guante","3f7fa0","d8e6ea",0.0],
	["miton","9a8a5a","6b7f9a",0.0],["brazal","5f7a3a","d8c07a",0.0],["brazal","c98a3f","7a4a24",0.0],["guante","2b2b33","7b7b88",0.0],
	["guante","7a4a2a","e8d7a0",0.0],["guantelete","7f898f","4f585e",0.0],["guante","4a3a34","c8632f",0.0],["guante","f3c9dc","c0637f",0.0],
	["brazal","4d6b36","ffb13d",0.0],["guantelete","c9d4da","5f7f9e",0.0],["garra","6a5f5a","f6f1e4",0.0],["guante","1f5f46","ffd75e",0.0],
	["garra","5b4030","2b1a12",0.0],["guante","2d2440","8c5be0",0.0],["brazal","2f8f5a","c9f5bd",0.0],["guantelete","d9a53a","6a5426",0.0],
	["guantelete","4d525c","ff8a2b",0.6],["garra","4a3570","b06cff",0.8],["guante","2f9a8f","b9ff7a",0.5],["puno","7e8288","ffb52e",0.5],
	["puno","ffb13d","a32a33",0.4],["guantelete","ffd35a","fff7c9",0.5]]
const LEGS := [
	["liso","efe6d0","c9b58a",0.0],["liso","6f7f9a","4a5568",0.0],["bombacho","b0503f","e8c76a",0.0],["liso","6b5a4a","3f342b",0.0],
	["falda","8a3b4e","e8d2a3",0.0],["corto","c9a25a","7a5a2c",0.0],["rayas","f4ead2","3f6fa0",0.0],["liso","8a6a3a","5a4324",0.0],
	["peto","3f5f8f","d9a53a",0.0],["liso","6d4128","3f2618",0.0],["rodilla","c9b58a","5a3320",0.0],["bombacho","f2f4f6","27436e",0.0],
	["rodilla","a98c63","6f5a3a",0.0],["rodilla","4d6b36","2f3f22",0.0],["quijote","c98a3f","7a4a24",0.0],["falda","7a3a2a","d6b25a",0.0],
	["bolsillos","7d8a5a","4d5a34",0.0],["quijote","c9d4da","6a7a86",0.0],["pieles","6a5646","d9cdb8",0.0],["liso","2d2440","6b4fb0",0.0],
	["escamas","3f8a6a","8fd6b0",0.0],["rayas","7b2f38","1f1a22",0.0],["malla","9aa6ae","6d7880",0.0],["bombacho","8fd0e0","ffffff",0.0],
	["quijote","e4e9ef","9d54d6",0.0],["rayas","4a3570","b06cff",0.6],["bolsillos","5a2444","ffd35a",0.2],["quijote","2a2533","b14cff",0.6],
	["escamas","a32a33","ffb13d",0.5],["rayas","6fe0d0","ffb0e0",0.7]]
const BANDS := [
	["aro","a8672f","6a4a2a",0.0],["aro","f1ead2","c9b58a",0.0],["trenza","d8c07a","8a6a3a",0.0],["gema","cfe6ee","ffffff",0.2],
	["aro","c9a23f","8a6a24",0.0],["gema","6f9a4a","5fd33f",0.1],["gema","f0e0d0","ff7f6a",0.1],["trenza","b0603a","7a3a24",0.0],
	["sello","6b7078","8b9098",0.0],["aro","dfe6ea","a9b4ba",0.0],["gema","d9e0d0","2fae6a",0.3],["gema","dfc060","e0303a",0.4],
	["gema","dfe6ea","2f6fff",0.4],["gema","dfc060","ffd23f",0.4],["gema","a9b4ba","1a1a22",0.0],["gema","c98a3f","ff9a2e",0.4],
	["sello","b4bdc6","3f6fa0",0.0],["sello","f1c04d","27436e",0.1],["garras","4f8f5b","c9ff3a",0.5],["doble","ffd35a","f0a030",0.1],
	["trenza","7a5a34","6fa03e",0.0],["alado","dfc9a0","8a5a34",0.0],["garras","8e98a0","fff3d2",0.2],["corona","f4f4f4","ffe27a",0.8],
	["corona","2a2533","ff5a2b",0.9],["doble","4fb3d9","bff4ff",0.6],["alado","3f4f8a","ffe25a",0.9],["doble","6fd03e","ffd35a",0.6],
	["corona","ffd35a","e0303a",0.7],["doble","ffffff","b06cff",1.0]]
static var blades := {}
static var steel: StandardMaterial3D

# nodes sigue el orden de vestidor.gd. kind es la clase de la pieza.
static func dress(kind: int, nodes: Array, index: int) -> void:
	match kind:
		0: weapon(nodes[0],index)
		1: helmet(nodes[0],index)
		2: armor(nodes[0],nodes[1],[nodes[2],nodes[3]],index)
		3:
			boot(nodes[0],nodes[1],-1,index)
			boot(nodes[2],nodes[3],1,index)
		4: amulet(nodes[0],index)
		5:
			glove(nodes[0],nodes[1],-1,index)
			glove(nodes[2],nodes[3],1,index)
		6:
			trouser(nodes[0],nodes[1],-1,index)
			trouser(nodes[2],nodes[3],1,index)
			waist(nodes[4],index)
		7: band(nodes[0],index)

# Modelos CC0 de Quaternius y KayKit. La empuñadura está en el origen.
static func weapon(node: Node3D, index: int) -> void:
	if steel==null:
		steel = StandardMaterial3D.new()
		steel.vertex_color_use_as_albedo = true
		steel.vertex_color_is_srgb = true
		steel.roughness = 0.34
		steel.metallic = 0.3
		steel.metallic_specular = 0.7
		steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	if not blades.has(index):
		blades[index] = load("res://armas/%02d.res" % index)
	var item := MeshInstance3D.new()
	item.mesh = blades[index]
	item.material_override = steel
	item.position = Vector3(0,-0.04,0.02)
	node.add_child(item)

# El pecho está a 1,08 m, la cadera a 0,87 m y los hombros a 1,39 m.
static func armor(chest: Node3D, hips: Node3D, arms: Array, index: int) -> void:
	var style: String = BODY[index][0]
	var a: String = BODY[index][1]
	var b: String = BODY[index][2]
	var glow: float = BODY[index][3]
	var bare := style=="arnes"
	var main := SKIN if bare else a
	drum(chest,Vector3(0,0.15,0),Vector3(0.56,0.38,0.43),main,1.14)
	drum(chest,Vector3(0,0.375,0),Vector3(0.635,0.08,0.49),main,0.62)
	var length := 0.52 if style in ["tunica","manto"] else 0.3
	drum(hips,Vector3(0,0.2-length/2,0),Vector3(0.68+length*0.12,length,0.49+length*0.1),a,0.8 if length<0.4 else 0.74)
	drum(hips,Vector3(0,0.14,0),Vector3(0.58,0.08,0.43),b)
	box(hips,Vector3(0,0.14,0.215),Vector3(0.13,0.1,0.04),"ffd066")
	match style:
		"tela":
			for y in 4:
				ball(chest,Vector3(0,0.03+y*0.09,0.225),Vector3.ONE*0.035,b)
			for side in [-1,1]:
				box(chest,Vector3(side*0.08,0.33,0.2),Vector3(0.1,0.1,0.06),b).rotation.z = side*0.5
		"chaleco":
			box(chest,Vector3(0,0.15,0.2),Vector3(0.16,0.36,0.05),b)
			for side in [-1,1]:
				box(chest,Vector3(side*0.17,0.06,0.215),Vector3(0.12,0.09,0.04),b)
		"tunica":
			box(hips,Vector3(0,-0.06,0.25),Vector3(0.14,0.44,0.05),b)
			drum(hips,Vector3(0,-0.3,0),Vector3(0.755,0.05,0.555),b)
		"delantal":
			box(chest,Vector3(0,0.13,0.215),Vector3(0.34,0.38,0.04),b)
			box(hips,Vector3(0,-0.08,0.255),Vector3(0.4,0.42,0.04),b)
		"cuero","tachon","arnes":
			for side in [-1,1]:
				box(chest,Vector3(0,0.16,0.222),Vector3(0.07,0.44,0.035),b if not bare else a).rotation.z = side*0.7
			if style=="tachon":
				for x in 3:
					for y in 3:
						ball(chest,Vector3((x-1)*0.15,0.04+y*0.12,0.225-absf(x-1)*0.02),Vector3.ONE*0.05,b)
			for side in 2:
				if not bare or side==1:
					dome(arms[side],Vector3(0,0.0,0),Vector3(0.31,0.17,0.31),a if not bare else b)
			if bare:
				drum(chest,Vector3(0,0.16,0.215),Vector3(0.14,0.05,0.14),b).rotation.x = PI/2
		"malla":
			for y in 5:
				drum(chest,Vector3(0,0.0+y*0.08,0),Vector3(0.575+y*0.016,0.03,0.445+y*0.01),b)
			for y in 3:
				drum(hips,Vector3(0,-0.06+y*0.07,0),Vector3(0.7-y*0.04,0.025,0.51-y*0.02),b)
			for arm in arms:
				dome(arm,Vector3(0,-0.02,0),Vector3(0.3,0.16,0.3),a)
		"pieles":
			for i in 11:
				var angle := TAU*i/11
				ball(chest,Vector3(sin(angle)*0.27,0.37,cos(angle)*0.2),Vector3(0.19,0.15,0.17),b)
			for arm in arms:
				ball(arm,Vector3(0,0.0,0),Vector3(0.33,0.22,0.32),b)
		"manto","solar","placas":
			if style!="manto":
				ball(chest,Vector3(0,0.18,0.1),Vector3(0.54,0.44,0.36),a,glow*0.4)
				box(chest,Vector3(0,0.16,0.27),Vector3(0.035,0.36,0.04),b,glow)
				for side in [-1,1]:
					box(hips,Vector3(side*0.16,-0.02,0.24),Vector3(0.22,0.24,0.05),b if style=="placas" else a,glow*0.4)
			for side in 2:
				dome(arms[side],Vector3((side*2-1)*0.02,-0.01,0),Vector3(0.36,0.2,0.34),a)
				drum(arms[side],Vector3((side*2-1)*0.02,-0.02,0),Vector3(0.37,0.04,0.35),b)
			if style=="manto":
				box(chest,Vector3(0,-0.12,-0.37),Vector3(0.62,1.05,0.05),a).rotation.x = 0.06
				box(chest,Vector3(0,-0.62,-0.4),Vector3(0.64,0.06,0.06),b,glow)
				ball(chest,Vector3(0,0.34,0.22),Vector3(0.12,0.12,0.07),b,glow)
			elif style=="solar":
				for i in 8:
					box(chest,Vector3(0,0.19,0.29),Vector3(0.03,0.27,0.02),b,glow).rotation.z = TAU*i/16
				ball(chest,Vector3(0,0.19,0.29),Vector3(0.14,0.14,0.07),"fff7c9",0.6)
		"escamas":
			for row in 4:
				for x in 5:
					var bend := (x-2)*0.34+(0.17 if row%2 else 0.0)
					drum(chest,Vector3(sin(bend)*0.3,0.01+row*0.1,cos(bend)*0.215),Vector3(0.13,0.12,0.05),b if (x+row)%2 else a,0.1,glow if (x+row)%2 else 0.0).rotation = Vector3(PI,bend,0)
			for side in 2:
				dome(arms[side],Vector3(0,-0.01,0),Vector3(0.35,0.19,0.34),a)
				for i in 2:
					drum(arms[side],Vector3((side*2-1)*(0.07+i*0.08),0.14-i*0.05,0),Vector3(0.09,0.2,0.09),b,0.05,glow).rotation.z = -(side*2-1)*(0.4+i*0.4)
	# Púas de las armaduras encantadas.
	if glow>0.3 and style=="placas":
		for side in 2:
			drum(arms[side],Vector3((side*2-1)*0.08,0.14,0),Vector3(0.1,0.24,0.1),b,0.05,glow).rotation.z = -(side*2-1)*0.5

# El codo está a 1,09 m y la mano a 0,84 m.
static func glove(elbow: Node3D, hand: Node3D, side: int, index: int) -> void:
	var style: String = HANDS[index][0]
	var a: String = HANDS[index][1]
	var b: String = HANDS[index][2]
	var glow: float = HANDS[index][3]
	match style:
		"miton":
			drum(hand,Vector3(0,0.0,0.01),Vector3(0.2,0.09,0.2),a)
			drum(elbow,Vector3(0,-0.17,0),Vector3(0.235,0.13,0.235),a)
			drum(elbow,Vector3(0,-0.11,0),Vector3(0.25,0.045,0.25),b)
		"venda":
			for i in 4:
				drum(elbow,Vector3(0,-0.08-i*0.045,0),Vector3(0.222+i%2*0.012,0.03,0.222+i%2*0.012),a if i%2==0 else b).rotation.z = 0.12
			drum(hand,Vector3(0,-0.02,0.01),Vector3(0.195,0.05,0.195),a)
		"guante":
			drum(hand,Vector3(0,-0.035,0.015),Vector3(0.195,0.16,0.195),a,1.0,glow*0.3)
			ball(hand,Vector3(-side*0.09,-0.02,0.06),Vector3(0.07,0.11,0.08),a)
			drum(elbow,Vector3(0,-0.18,0),Vector3(0.225,0.12,0.225),a,1.14)
			drum(elbow,Vector3(0,-0.115,0),Vector3(0.265,0.035,0.265),b,1.0,glow)
		"brazal":
			drum(elbow,Vector3(0,-0.13,0),Vector3(0.22,0.24,0.22),a,1.16)
			for y in [-0.04,-0.13,-0.22]:
				drum(elbow,Vector3(0,y,0),Vector3(0.262+y*0.1,0.03,0.262+y*0.1),b)
		"guantelete","garra","puno":
			var big := 1.35 if style=="puno" else 1.0
			box(hand,Vector3(0,-0.04,0.015),Vector3(0.2,0.17,0.21)*big,a,glow*0.25)
			drum(elbow,Vector3(0,-0.13,0),Vector3(0.23,0.22,0.23)*Vector3(big,1,big),a,1.28)
			drum(elbow,Vector3(0,-0.03,0),Vector3(0.3,0.04,0.3)*Vector3(big,1,big),b,1.0,glow)
			for i in 3:
				if style=="garra":
					drum(hand,Vector3((i-1)*0.065,-0.06,0.2),Vector3(0.045,0.22,0.045),b,0.05,glow).rotation.x = PI/2
				else:
					box(hand,Vector3((i-1)*0.07*big,0.02,0.11*big),Vector3(0.05,0.05,0.05)*big,b,glow)

# La cadera de la pierna está a 0,88 m y la rodilla a 0,47 m.
static func trouser(thigh: Node3D, knee: Node3D, side: int, index: int) -> void:
	var style: String = LEGS[index][0]
	var a: String = LEGS[index][1]
	var b: String = LEGS[index][2]
	var glow: float = LEGS[index][3]
	if style=="corto":
		drum(thigh,Vector3(0,-0.13,0),Vector3(0.29,0.28,0.31),a)
		drum(thigh,Vector3(0,-0.26,0),Vector3(0.3,0.04,0.32),b)
		drum(thigh,Vector3(0,-0.34,0),Vector3(0.225,0.2,0.235),SKIN)
		drum(knee,Vector3(0,-0.08,0),Vector3(0.22,0.22,0.235),SKIN)
		return
	drum(thigh,Vector3(0,-0.2,0),Vector3(0.235,0.45,0.25),a,1.24)
	ball(knee,Vector3(0,0.0,0),Vector3(0.24,0.2,0.25),a)
	drum(knee,Vector3(0,-0.1,0),Vector3(0.225,0.2,0.24),a,1.04)
	match style:
		"bombacho":
			ball(thigh,Vector3(side*0.01,-0.24,0),Vector3(0.36,0.44,0.38),a)
			drum(knee,Vector3(0,-0.05,0),Vector3(0.265,0.05,0.28),b)
		"rayas":
			for i in 5:
				drum(thigh,Vector3(0,-0.04-i*0.085,0),Vector3(0.298-i*0.012,0.035,0.314-i*0.013),b,1.0,glow)
			drum(knee,Vector3(0,-0.1,0),Vector3(0.245,0.04,0.26),b,1.0,glow)
		"rodilla","bolsillos":
			box(knee,Vector3(0,0.0,0.12),Vector3(0.17,0.17,0.05),b)
			if style=="bolsillos":
				box(thigh,Vector3(side*0.14,-0.2,0.02),Vector3(0.06,0.17,0.19),b)
				ball(thigh,Vector3(side*0.175,-0.17,0.02),Vector3.ONE*0.04,"ffd066",glow)
		"quijote":
			box(thigh,Vector3(0,-0.16,0.125),Vector3(0.22,0.3,0.07),b)
			box(thigh,Vector3(0,-0.16,0.165),Vector3(0.035,0.28,0.03),a,glow)
			box(thigh,Vector3(side*0.14,-0.16,0.0),Vector3(0.05,0.3,0.2),b)
			ball(knee,Vector3(0,0.01,0.07),Vector3(0.25,0.22,0.22),b,glow*0.5)
		"malla":
			for i in 6:
				drum(thigh,Vector3(0,-0.03-i*0.07,0),Vector3(0.3-i*0.01,0.022,0.316-i*0.011),b)
		"escamas":
			for row in 4:
				for x in 3:
					var bend := (x-1)*0.7+(0.3 if row%2 else 0.0)
					drum(thigh,Vector3(sin(bend)*0.14,-0.06-row*0.1,cos(bend)*0.145),Vector3(0.12,0.12,0.045),b if (x+row)%2 else a,0.1,glow if (x+row)%2 else 0.0).rotation = Vector3(PI,bend,0)
		"pieles":
			for i in 5:
				ball(thigh,Vector3(sin(i*2.4)*0.07,-0.06-i*0.08,cos(i*2.4)*0.07),Vector3(0.27,0.15,0.27),a if i%2==0 else b)

static func waist(hips: Node3D, index: int) -> void:
	var a: String = LEGS[index][1]
	var b: String = LEGS[index][2]
	drum(hips,Vector3(0,0.01,0),Vector3(0.63,0.14,0.44),a,0.86)
	match LEGS[index][0]:
		"falda":
			drum(hips,Vector3(0,-0.16,0),Vector3(0.8,0.4,0.6),a,0.76)
			drum(hips,Vector3(0,-0.34,0),Vector3(0.815,0.05,0.615),b)
		"peto":
			box(hips,Vector3(0,0.3,0.205),Vector3(0.36,0.34,0.05),a)
			for side in [-1,1]:
				ball(hips,Vector3(side*0.14,0.43,0.235),Vector3.ONE*0.05,b)

static func band(hand: Node3D, index: int) -> void:
	var style: String = BANDS[index][0]
	var a: String = BANDS[index][1]
	var b: String = BANDS[index][2]
	var glow: float = BANDS[index][3]
	var hub := Node3D.new()
	hub.position = Vector3(0,-0.055,0.01)
	hand.add_child(hub)
	ring(hub,Vector3.ZERO,Vector3(0.27,0.2,0.27),a,glow*0.15)
	var front := Vector3(0,0,0.13)
	match style:
		"aro":
			for i in 6:
				ball(hub,Vector3(sin(i*TAU/6),0,cos(i*TAU/6))*0.13,Vector3.ONE*0.03,b)
		"trenza":
			for i in 10:
				ball(hub,Vector3(sin(i*TAU/10)*0.118,(i%2-0.5)*0.025,cos(i*TAU/10)*0.118),Vector3.ONE*0.055,b if i%2 else a)
		"gema":
			box(hub,front,Vector3(0.075,0.075,0.055),b,glow).rotation.z = PI/4
		"sello":
			drum(hub,front,Vector3(0.11,0.04,0.11),a).rotation.x = PI/2
			box(hub,front+Vector3(0,0,0.022),Vector3(0.05,0.05,0.02),b,glow).rotation.z = PI/4
		"garras":
			ball(hub,front,Vector3(0.08,0.08,0.06),b,glow)
			for side in [-1,1]:
				drum(hub,front+Vector3(side*0.055,0.02,0),Vector3(0.035,0.12,0.035),a,0.1).rotation.z = side*0.35
		"doble":
			ring(hub,Vector3(0,0.05,0),Vector3(0.265,0.2,0.265),b,glow*0.3)
			for side in [-1,1]:
				ball(hub,front+Vector3(side*0.035,0.025,0),Vector3(0.065,0.065,0.05),b,glow)
		"alado":
			ball(hub,front,Vector3(0.07,0.07,0.05),b,glow)
			for side in [-1,1]:
				for i in 2:
					box(hub,front+Vector3(side*(0.06+i*0.03),0.02+i*0.03,-0.01),Vector3(0.08,0.025,0.02),b,glow*0.6).rotation.z = side*(0.4+i*0.3)
		"corona":
			ball(hub,front,Vector3(0.1,0.1,0.07),b,glow)
			for i in 7:
				var angle := (i-3)*0.45
				drum(hub,Vector3(sin(angle)*0.13,0.045,cos(angle)*0.13),Vector3(0.03,0.07,0.03),a,0.1,glow*0.3)
