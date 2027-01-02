extends StyleBox
# Marco de nueve partes dibujado a media escala, para que se vea nítido en pantallas densas.

const SCALE := 0.5
var texture: Texture2D
var edge := 26.0
var spread := 0.0
var tint := Color.WHITE

func _draw(item: RID, rect: Rect2) -> void:
	var area := rect.grow(spread)
	RenderingServer.canvas_item_add_set_transform(item,Transform2D(0,Vector2.ONE*SCALE,0,area.position))
	RenderingServer.canvas_item_add_nine_patch(item,Rect2(Vector2.ZERO,area.size/SCALE),Rect2(Vector2.ZERO,texture.get_size()),texture.get_rid(),
		Vector2.ONE*edge,Vector2.ONE*edge,RenderingServer.NINE_PATCH_STRETCH,RenderingServer.NINE_PATCH_STRETCH,true,tint)
	RenderingServer.canvas_item_add_set_transform(item,Transform2D())
