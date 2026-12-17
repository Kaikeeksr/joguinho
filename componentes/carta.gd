class_name Carta
extends Button
## Carta de baralho da ajuda Cartas: verso próprio e frente com valor e naipe.

const TAMANHO := Vector2(126, 168)
## Valor da ajuda -> [letra na carta, naipe, vermelha]
const FACES := {
	"Rei": ["K", "copas", true],
	"Ás": ["A", "espadas", false],
	"2": ["2", "paus", false],
	"3": ["3", "ouros", true],
}

var valor: String = ""
var aberta: bool = false:
	set(v):
		aberta = v
		queue_redraw()
var _naipe: Texture2D


func _init(p_valor: String) -> void:
	valor = p_valor
	custom_minimum_size = TAMANHO
	pivot_offset = TAMANHO / 2.0
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var vazio := StyleBoxEmpty.new()
	for nome in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(nome, vazio)
	_naipe = load("res://icones/naipe_%s.svg" % FACES[valor][1])


func _notification(what: int) -> void:
	if what in [NOTIFICATION_MOUSE_ENTER, NOTIFICATION_MOUSE_EXIT, NOTIFICATION_FOCUS_ENTER,
			NOTIFICATION_FOCUS_EXIT]:
		queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if not disabled or aberta:
		draw_rect(Rect2(r.position + Tema.SOMBRA_DESLOCAMENTO, r.size), Tema.SOMBRA)
	var apagada := disabled and not aberta
	if aberta:
		_frente(r)
	else:
		_verso(r, apagada)
	if has_focus():
		draw_rect(r.grow(5), Tema.AMARELO, false, 4.0)


func _verso(r: Rect2, apagada: bool) -> void:
	var fundo := Tema.AMARELO if not (is_hovered() and not disabled) else Tema.AMARELO.lightened(0.25)
	draw_rect(r, fundo)
	# Listras diagonais tinta dentro de uma moldura.
	var dentro := r.grow(-12)
	var passo := 16.0
	var x := -dentro.size.y
	while x < dentro.size.x:
		var a := Vector2(maxf(x, 0), (maxf(x, 0) - x))
		var b := Vector2(minf(x + dentro.size.y, dentro.size.x), minf(x + dentro.size.y, dentro.size.x) - x)
		draw_line(dentro.position + a, dentro.position + b, Tema.TINTA, 5.0)
		x += passo
	draw_rect(dentro, Tema.TINTA, false, 4.0)
	draw_rect(r, Tema.TINTA, false, 3.0)
	if apagada:
		draw_rect(r, Color(Tema.TINTA, 0.6))


func _frente(r: Rect2) -> void:
	draw_rect(r, Tema.BRANCO)
	draw_rect(r, Tema.TINTA, false, 3.0)
	var face: Array = FACES[valor]
	var cor := Tema.VERMELHO if face[2] else Tema.TINTA
	var f := Tema.fonte_titulo()
	draw_string(f, Vector2(10, 38), face[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 30, cor)
	draw_texture_rect(_naipe, Rect2(12, 44, 22, 22), false, cor)
	var centro := Rect2(size.x / 2.0 - 30, size.y / 2.0 - 22, 60, 60)
	draw_texture_rect(_naipe, centro, false, cor)
	draw_string(Tema.fonte_texto(), Vector2(0, size.y - 14), valor, HORIZONTAL_ALIGNMENT_CENTER, size.x,
		Tema.TAM_PEQUENO, Tema.TINTA)
