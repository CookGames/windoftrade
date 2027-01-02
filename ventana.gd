extends Panel
# Base de todas las ventanas: marco, cabecera con título, secciones con icono y botón de cerrar.

const Look = preload("res://menus/estilo.gd")
const HEAD := 46.0
var world
var header: Panel
var title: Label
var back: Button
# Botones de las secciones generales, en el orden de world.SECTIONS. Vacío en las de un lugar.
var sections := []
var badges := []
# Pestañas propias, con texto.
var tabs := []

func build(scene, general: bool) -> void:
	world = scene
	set_meta("papel",true)
	add_theme_stylebox_override("panel",Look.window())
	header = Panel.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_stylebox_override("panel",Look.patch(Look.WOOD,Color("d9c3ae")))
	add_child(header)
	title = world.label(self,Rect2(),"",20,Look.CREAM)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.clip_text = true
	title.add_theme_font_override("font",Look.HEADLINE)
	title.add_theme_color_override("font_outline_color",Look.TEXT)
	title.add_theme_constant_override("outline_size",4)
	back = world.button(self,Rect2(),"×",world.close)
	Look.dress(back,Look.REDS,Look.RED,20.0)
	back.add_theme_font_size_override("font_size",26)
	if general:
		for i in world.SECTIONS.size():
			var b: Button = world.button(self,Rect2(),"",world.open_section.bind(i))
			b.icon = Look.icon(world.SECTIONS[i][1])
			b.tooltip_text = world.SECTIONS[i][0]
			b.expand_icon = true
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			sections.append(b)
			badges.append(Look.badge(b))

# Sección que representa esta ventana ahora mismo.
func section() -> int:
	return -1

func place(node: Control, rect: Rect2) -> void:
	node.position = rect.position
	node.size = rect.size

# Coloca y muestra la cabecera. Las ventanas la llaman después de esconder lo demás.
func crown(text: String, active := -1) -> void:
	var wide: bool = not world.portrait
	var w := size.x
	place(header,Rect2(0,0,w,HEAD))
	place(back,Rect2(w-48,4,44,38))
	title.text = text
	for node in [header,title,back]:
		node.show()
	var shown := []
	for i in sections.size():
		sections[i].visible = world.section_open(i) or i==section()
		if sections[i].visible:
			Look.mark(sections[i],i==section())
			var count: int = world.section_badge(i)
			badges[i].visible = count>0
			badges[i].text = str(count)
			shown.append(sections[i])
	for i in tabs.size():
		tabs[i].show()
		Look.mark(tabs[i],i==active)
		shown.append(tabs[i])
	var each := 92.0 if not tabs.is_empty() else 44.0
	var edge := w-54
	if wide:
		for i in range(shown.size()-1,-1,-1):
			edge -= each+2
			place(shown[i],Rect2(edge,4,each,38))
	elif not shown.is_empty():
		each = (w-16)/shown.size()
		for i in shown.size():
			place(shown[i],Rect2(8+i*each,48,each-4,38))
	place(title,Rect2(14,4,(edge if wide else w-54)-20,38))
	for i in badges.size():
		badges[i].position = Vector2(sections[i].size.x-17,-3)
