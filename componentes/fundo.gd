class_name Fundo
extends Control
## Cor chapada da tela inteira com linhas de varredura.
## A troca de cor varre a tela na diagonal.

const DURACAO_VARREDURA := 0.45

var cor: Color = Tema.FACIL
var _cor_nova: Color = Tema.FACIL
var _progresso: float = 1.0
var _tween: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func mudar(nova: Color, animar: bool = true) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
		cor = _cor_nova
	if nova.is_equal_approx(cor):
		_cor_nova = nova
		_progresso = 1.0
		queue_redraw()
		return
	_cor_nova = nova
	if not animar:
		cor = nova
		_progresso = 1.0
		queue_redraw()
		return
	_progresso = 0.0
	_tween = create_tween()
	_tween.tween_method(_passo, 0.0, 1.0, DURACAO_VARREDURA).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(func() -> void: cor = _cor_nova)


func _passo(v: float) -> void:
	_progresso = v
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, cor)
	if _progresso < 1.0:
		# A cor nova entra pela esquerda, com a borda em diagonal.
		var inclinacao := size.y * 0.6
		var x := (size.x + inclinacao) * _progresso
		if x > 0.5:
			var pontos: PackedVector2Array
			if x >= inclinacao:
				pontos = PackedVector2Array([
					Vector2(0, 0), Vector2(x, 0), Vector2(x - inclinacao, size.y), Vector2(0, size.y)])
			else:
				pontos = PackedVector2Array([Vector2(0, 0), Vector2(x, 0), Vector2(0, size.y * x / inclinacao)])
			draw_colored_polygon(pontos, _cor_nova)
	elif not _cor_nova.is_equal_approx(cor):
		draw_rect(r, _cor_nova)
	desenhar_varredura(self, r)


static func desenhar_varredura(no: CanvasItem, r: Rect2) -> void:
	var y := r.position.y
	while y < r.end.y:
		no.draw_rect(Rect2(r.position.x, y, r.size.x, Tema.VARREDURA_ALTURA), Tema.VARREDURA)
		y += Tema.VARREDURA_PASSO
