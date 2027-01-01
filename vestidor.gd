extends RefCounted
# Viste a un personaje de mercader.gd con las piezas equipadas.

const Gear = preload("res://equipo.gd")
const Outfit = preload("res://atuendo.gd")
# Huesos que usa cada hueco: 0 cadera, 1 pecho, 2 cabeza, 3-5 pierna, 6-8 brazo
# izquierdo, 9-11 otra pierna, 12-14 brazo derecho.
const JOINTS := [[14],[2],[1,0,6,12],[4,5,10,11],[1],[7,8,13,14],[3,4,9,10,0],[8],[14]]
var actor
var parts := []
var worn := []

func setup(character) -> void:
	actor = character
	for slot in JOINTS.size():
		var nodes := []
		for id in JOINTS[slot]:
			var joint := BoneAttachment3D.new()
			actor.rig.add_child(joint)
			joint.bone_idx = id
			nodes.append(joint)
		parts.append(nodes)
		worn.append(-2)

func wear(equipped: Array) -> void:
	for slot in JOINTS.size():
		if worn[slot]==equipped[slot]:
			continue
		worn[slot] = equipped[slot]
		for node in parts[slot]:
			Outfit.clear(node)
		if slot==1 and actor.hat:
			actor.hat.visible = equipped[slot]<0
		if equipped[slot]>=0:
			Outfit.dress(mini(slot,Gear.RING),parts[slot],Gear.index_of(equipped[slot]))
