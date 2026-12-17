class_name Avatar
extends Control
## Avatar do perfil sobre quadrado de cor, com sombra dura.

var indice: int = 0:
	set(v):
		indice = v
		_textura = Tema.avatar(v)
		queue_redraw()
var lado: float = 64.0:
	set(v):
		lado = v
		custom_minimum_size = Vector2(v, v)
		queue_redraw()
var sombra: float = 6.0
var _textura: Texture2D


func _init(p_indice: int = 0, p_lado: float = 64.0) -> void:
	indice = p_indice
	lado = p_lado
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, Vector2(lado, lado))
	if sombra > 0:
		draw_rect(Rect2(r.position + Vector2(sombra, sombra), r.size), Tema.SOMBRA)
	if _textura != null:
		draw_texture_rect(_textura, r, false)
