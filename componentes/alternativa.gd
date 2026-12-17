class_name Alternativa
extends Button
## Uma faixa de alternativa: letra num quadrado e texto.
## Estados: normal, escolhida, certa, errada (escolhida e errada) e eliminada.

const NORMAL := "normal"
const ESCOLHIDA := "escolhida"
const CERTA := "certa"
const ERRADA := "errada"
const ELIMINADA := "eliminada"

const LETRAS := ["A", "B", "C", "D"]

var indice: int = 0
var texto: String = ""
var situacao: String = NORMAL
var no_milhao: bool = false
var _brilho := Color.TRANSPARENT
var _piscar: Tween


func _init(p_indice: int = 0) -> void:
	indice = p_indice
	custom_minimum_size = Vector2(Tema.FAIXA_LARGURA, Tema.FAIXA_ALTURA)
	size = custom_minimum_size
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var vazio := StyleBoxEmpty.new()
	for nome in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(nome, vazio)


func definir(p_texto: String, p_situacao: String, p_milhao: bool) -> void:
	texto = p_texto
	situacao = p_situacao
	no_milhao = p_milhao
	disabled = situacao == ELIMINADA
	mouse_default_cursor_shape = Control.CURSOR_ARROW if disabled else Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_NONE if disabled else Control.FOCUS_ALL
	queue_redraw()


## Pisca a faixa na cor dada: três vezes, a 2,5 por segundo (nunca mais de 3 por segundo).
func piscar(cor: Color) -> void:
	if _piscar != null and _piscar.is_valid():
		_piscar.kill()
	_piscar = create_tween()
	for i in 3:
		_piscar.tween_callback(func() -> void:
			_brilho = cor
			queue_redraw())
		_piscar.tween_interval(0.2)
		_piscar.tween_callback(func() -> void:
			_brilho = Color.TRANSPARENT
			queue_redraw())
		_piscar.tween_interval(0.2)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_MOUSE_ENTER, NOTIFICATION_MOUSE_EXIT, NOTIFICATION_FOCUS_ENTER,
			NOTIFICATION_FOCUS_EXIT]:
		queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var fundo := Tema.TINTA
	var cor_texto := Tema.BRANCO
	var quadrado := Tema.BRANCO
	var cor_letra := Tema.TINTA
	match situacao:
		ESCOLHIDA, ERRADA:
			fundo = Tema.BRANCO if no_milhao else Tema.AMARELO
			cor_texto = Tema.TINTA
			quadrado = Tema.TINTA
			cor_letra = Tema.AMARELO
		CERTA:
			fundo = Tema.BRANCO
			cor_texto = Tema.TINTA
			quadrado = Tema.TINTA
			cor_letra = Tema.BRANCO

	if situacao == ELIMINADA:
		var contorno := Color(Tema.TINTA, 0.55) if not no_milhao else Color(Tema.TINTA, 0.45)
		draw_rect(r.grow(-1.5), contorno, false, 3.0)
		cor_texto = Color(Tema.BRANCO if not no_milhao else Tema.TINTA, 0.4)
		quadrado = Color(contorno, 0.0)
		cor_letra = cor_texto
	else:
		draw_rect(Rect2(r.position + Tema.SOMBRA_DESLOCAMENTO, r.size), Tema.SOMBRA)
		if is_hovered() and situacao == NORMAL:
			fundo = fundo.lerp(Tema.BRANCO, 0.12)
		draw_rect(r, fundo)

	if _brilho.a > 0.0:
		draw_rect(r, _brilho)
		fundo = _brilho
		cor_texto = Tema.BRANCO

	# Letra no quadrado.
	var lado := size.y
	var q := Rect2(0, 0, lado, lado)
	if situacao != ELIMINADA:
		draw_rect(q.grow(-8), quadrado)
	var f := Tema.fonte_texto()
	var tam := Tema.TAM_ALTERNATIVA
	var base := (size.y + f.get_ascent(tam) - f.get_descent(tam)) / 2.0
	draw_string(f, Vector2(0, base), LETRAS[indice], HORIZONTAL_ALIGNMENT_CENTER, lado, tam, cor_letra)

	# Texto.
	var x := lado + 14
	var largura_texto := f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_string(f, Vector2(x, base), texto, HORIZONTAL_ALIGNMENT_LEFT, size.x - x - 60, tam, cor_texto)

	# Sinais: visto na certa, X e risco na errada.
	var c := Vector2(size.x - 32, size.y / 2.0)
	if situacao == CERTA:
		draw_polyline(PackedVector2Array([c + Vector2(-13, 0), c + Vector2(-4, 10), c + Vector2(14, -11)]),
			Tema.TINTA, 6.0)
	elif situacao == ERRADA:
		draw_line(c + Vector2(-11, -11), c + Vector2(11, 11), Tema.TINTA, 6.0)
		draw_line(c + Vector2(-11, 11), c + Vector2(11, -11), Tema.TINTA, 6.0)
		var y := size.y / 2.0
		draw_line(Vector2(x - 4, y), Vector2(x + minf(largura_texto, size.x - x - 60) + 4, y), Tema.TINTA, 3.0)

	if has_focus():
		draw_rect(r.grow(5), Tema.AMARELO if not no_milhao else Tema.TINTA, false, 4.0)
