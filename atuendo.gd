extends RefCounted
# Modelos visibles de cascos, botas y amuletos. Cada fila corresponde a la
# posición de la pieza dentro de su ranura en equipo.gd.

const HEAD := [
	["gorro","b64a3c","f2e0c0"],["ala","e8c76a","b5502f"],["capucha","7d6f55","4d4538"],["panuelo","c23b30","fff0c4"],
	["casco","8a5a34","5d3a22"],["casco","e9dcc0","a98c63"],["casco","8e98a0","5f686f"],["capucha","3f7a3a","2b4a2a"],
	["gorra","2a4f86","f1c04d"],["yelmo","a7b0b5","4a6e9c"],["diadema","dfe6ea","58c7d9"],["yelmo","c6d2da","55636e"],
	["mascara","74727f","35333f"],["minero","d9a53a","fff2a8"],["cresta","7c5339","fff3d2"],["penacho","e4e9ef","9d54d6"],
	["capucha","4a3570","b06cff"],["corona","f3c443","2f8f6a"],["corona","ffd35a","e0423a"],["ogro","6f6a60","ffb13d"]
]
const FEET := [
	["sandalia","e69561","8a5a34",0.0],["zueco","d79a4e","f0e2bd",0.0],["bota","6b5a3a","4b3d28",0.2],["zapato","f0e2bd","c23b30",0.0],
	["bota","a05f34","5a3320",0.27],["bota","d8c9a4","7a6a48",0.3],["bota","7b8f4b","e8d7a0",0.27],["bota","3d5f8c","c8d2da",0.3],
	["bota","2a4f86","f1c04d",0.22],["bota","3b3b45","7b7b88",0.2],["espuela","6b3a24","ffd066",0.28],["alas","c98240","fff7e3",0.26],
	["greba","c6d2da","6a7a86",0.3],["bota","352a48","8c5be0",0.32],["bota","b5892f","3f6b3a",0.32],["greba","9a7bc0","f0e2ff",0.32],
	["alas","3e63b8","ffe25a",0.3],["bota","8a2432","ffcf5a",0.33],["alas","f4f8ff","ffb13d",0.32],["greba","ffb13d","7a3420",0.33]
]
const NECK := [
	["disco","b98a4e"],["trebol","5fb33f"],["diente","fff3d2"],["cuenta","4fb3d9"],["disco","a9a391"],
	["concha","ffc9b0"],["anillo","d98443"],["herradura","b4bdc6"],["ojo","8d3bd6"],["gota","f2a92c"],
	["pluma","f6f6f6"],["sello","c0392b"],["corazon","6fa03e"],["monedas","ffd066"],["runa","e9e0c8"],
	["gema","ff9a2e"],["ojo","3f7bff"],["brujula","ffd066"],["gota","4fd8ff"],["estrella","ffe25a"]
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
		"casco","yelmo","penacho","minero","cresta","ogro":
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
		"corona":
			dome(node,Vector3(0,0.28,-0.02),Vector3(0.48,0.22,0.47),HAIR)
			var royal: bool = index==18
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
	if style in ["yelmo","penacho","ogro"]:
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
	var glow := 0.7 if index>=15 else 0.0
	for side in [-1,1]:
		box(node,Vector3(side*0.065,0.27,0.232),Vector3(0.02,0.22,0.02),"ffd066" if index>=11 else "6b4630").rotation.z = -side*0.55
	var hub := Node3D.new()
	node.add_child(hub)
	hub.position = Vector3(0,0.13,0.25)
	hub.scale = Vector3.ONE*(1.0 if index<6 else 1.15 if index<11 else 1.3)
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
				ball(hub,Vector3(side*0.038,0.025,0),Vector3(0.1,0.1,0.06),c)
			drum(hub,Vector3(0,-0.045,0),Vector3(0.14,0.11,0.05),c,0.05).rotation.z = PI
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
