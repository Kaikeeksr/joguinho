class_name TelaEscada
extends Control
## Escada de prêmios entre uma pergunta e outra (e antes da 1), com subida animada.

const DURACAO_SUBIDA := 0.55

var principal: Principal
var numero: int
var _marcador: float
var _escada: Control
var _saindo := false


func _init(p_principal: Principal, p_numero: int) -> void:
	principal = p_principal
	numero = p_numero
	_marcador = maxf(0.0, numero - 1)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var modo := principal.partida.modo
	var nivel := Partida.nivel_da(numero, modo)
	var cor_texto := Tema.cor_texto_nivel(nivel)

	var esquerda := VBoxContainer.new()
	esquerda.position = Vector2(Tema.MARGEM, 0)
	esquerda.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	esquerda.offset_left = Tema.MARGEM
	esquerda.offset_right = Tema.MARGEM + 560
	esquerda.alignment = BoxContainer.ALIGNMENT_CENTER
	esquerda.add_theme_constant_override("separation", 10)
	add_child(esquerda)
	esquerda.add_child(Tema.rotulo("Pergunta %d de %d" % [numero, Partida.total_de(modo)], Tema.TAM_ALTERNATIVA, cor_texto))
	var valor := Tema.rotulo("Valendo " + Tema.dinheiro(Partida.premio(numero, modo)), 52,
		Tema.TINTA if nivel == "milhao" else Tema.AMARELO, true)
	Tema.sombra_texto(valor, 5, Tema.TINTA if nivel != "milhao" else Tema.BRANCO)
	valor.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	esquerda.add_child(valor)
	var espaco := Control.new()
	espaco.custom_minimum_size = Vector2(0, 24)
	esquerda.add_child(espaco)
	var seguir := Tema.botao("Continuar", "branco", Tema.TAM_ALTERNATIVA)
	seguir.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	seguir.pressed.connect(_seguir)
	esquerda.add_child(seguir)
	seguir.call_deferred("grab_focus")

	_escada = Control.new()
	_escada.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_escada.offset_left = -Tema.MARGEM - 420
	_escada.offset_right = -Tema.MARGEM
	_escada.offset_top = 40
	_escada.offset_bottom = -40
	_escada.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_escada.draw.connect(_desenhar_escada)
	add_child(_escada)

	if numero > 1:
		var t := create_tween()
		t.tween_interval(0.15)
		t.tween_method(_mover, float(numero - 1), float(numero), DURACAO_SUBIDA) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_marcador = 1.0


func _mover(v: float) -> void:
	_marcador = v
	_escada.queue_redraw()


func _desenhar_escada() -> void:
	var modo := principal.partida.modo
	var total := Partida.total_de(modo)
	var h := _escada.size.y
	var passo := h / total
	var altura := minf(passo - 4, 44)
	var f := Tema.fonte_texto()
	var tam := Tema.TAM_TEXTO if total > 10 else Tema.TAM_ALTERNATIVA
	var w := _escada.size.x
	var cor_texto := Tema.cor_texto_nivel(Partida.nivel_da(numero, modo))
	for i in total:
		var n := i + 1
		var y := h - n * passo + (passo - altura) / 2.0
		var r := Rect2(0, y, w, altura)
		var cor := Color(cor_texto, 0.6) if n < numero else Tema.BRANCO
		if n >= numero:
			draw_rect_em(r, Tema.TINTA)
			draw_rect_em(Rect2(0, y, 6, altura), Tema.cor_nivel(Partida.nivel_da(n, modo)).lightened(0.15))
		var base := y + (altura + f.get_ascent(tam) - f.get_descent(tam)) / 2.0
		_escada.draw_string(f, Vector2(18, base), str(n), HORIZONTAL_ALIGNMENT_LEFT, 60, tam, cor)
		var cor_valor := Tema.AMARELO if n == total and n >= numero else cor
		_escada.draw_string(f, Vector2(80, base), Tema.dinheiro(Partida.premio(n, modo)),
			HORIZONTAL_ALIGNMENT_RIGHT, w - 100, tam, cor_valor)
	# Marcador da pergunta atual, que sobe da anterior.
	if _marcador >= 1.0:
		var ym := h - _marcador * passo + (passo - altura) / 2.0
		var rm := Rect2(-12, ym - 4, w + 24, altura + 8)
		_escada.draw_rect(Rect2(rm.position + Tema.SOMBRA_DESLOCAMENTO, rm.size), Tema.SOMBRA)
		_escada.draw_rect(rm, Tema.AMARELO)
		var tam_m := tam + 4
		var base_m := ym + (altura + f.get_ascent(tam_m) - f.get_descent(tam_m)) / 2.0
		_escada.draw_string(f, Vector2(18 - 12, base_m), str(numero), HORIZONTAL_ALIGNMENT_LEFT, 60, tam_m, Tema.TINTA)
		_escada.draw_string(f, Vector2(80, base_m), Tema.dinheiro(Partida.premio(numero, modo)),
			HORIZONTAL_ALIGNMENT_RIGHT, w - 100 + 12, tam_m, Tema.TINTA)


func draw_rect_em(r: Rect2, cor: Color) -> void:
	_escada.draw_rect(r, cor)


func _gui_input(evento: InputEvent) -> void:
	# Só o clique avança; a roda do mouse não.
	if evento is InputEventMouseButton and evento.pressed \
			and (evento as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_seguir()


func _unhandled_key_input(evento: InputEvent) -> void:
	if not evento.is_pressed() or evento.is_echo():
		return
	# Teclas modificadoras sozinhas (Alt+Tab, por exemplo) não avançam.
	if (evento as InputEventKey).keycode in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]:
		return
	if evento.is_action("ui_cancel"):
		get_viewport().set_input_as_handled()
		principal.ir_inicio()
		return
	get_viewport().set_input_as_handled()
	_seguir()


func _seguir() -> void:
	if _saindo:
		return
	_saindo = true
	principal.sair_da_escada(numero)
