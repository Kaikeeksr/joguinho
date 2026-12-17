class_name Escadinha
extends Control
## Barra fina com um bloco por pergunta: passadas em branco, atual em amarelo
## e mais alta, futuras em tinta com filete da cor do nível.

const ALTURA_BLOCO := 10
const ALTURA_ATUAL := 20
const ESPACO := 4

var numero: int = 1
var modo: String = Partida.DIFICIL
var _rotulos: Array[Label] = []


func _ready() -> void:
	custom_minimum_size = Vector2(0, ALTURA_ATUAL + 34)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for alinhamento in [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_RIGHT]:
		var l := Tema.rotulo("", Tema.TAM_PEQUENO)
		l.horizontal_alignment = alinhamento
		l.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		l.offset_top = -26
		l.offset_bottom = 0
		add_child(l)
		_rotulos.append(l)


func definir(p_numero: int, p_modo: String, cor_texto: Color) -> void:
	numero = p_numero
	modo = p_modo
	var total := Partida.total_de(modo)
	_rotulos[0].text = Tema.dinheiro(Partida.premio(1, modo))
	_rotulos[1].text = "Pergunta %d de %d" % [numero, total]
	_rotulos[2].text = Tema.dinheiro(Partida.premio(total, modo))
	for l in _rotulos:
		l.add_theme_color_override("font_color", cor_texto)
	queue_redraw()


func _draw() -> void:
	var total := Partida.total_de(modo)
	var largura := (size.x - ESPACO * (total - 1)) / total
	for i in total:
		var n := i + 1
		var x := i * (largura + ESPACO)
		if n == numero:
			var r := Rect2(x, 0, largura, ALTURA_ATUAL)
			draw_rect(Rect2(r.position + Vector2(3, 3), r.size), Tema.SOMBRA)
			draw_rect(r, Tema.AMARELO)
			draw_rect(r, Tema.TINTA, false, 2.0)
		else:
			var y := (ALTURA_ATUAL - ALTURA_BLOCO) / 2.0
			var r := Rect2(x, y, largura, ALTURA_BLOCO)
			if n < numero:
				draw_rect(r, Tema.BRANCO)
			else:
				draw_rect(r, Tema.TINTA)
				draw_rect(Rect2(x, y + ALTURA_BLOCO - 3, largura, 3),
					Tema.cor_nivel(Partida.nivel_da(n, modo)).lightened(0.15))
