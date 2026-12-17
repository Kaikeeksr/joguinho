class_name TelaResultado
extends Control
## Fim da partida: valor levado, o que aconteceu, a certa com explicação.

const CONFETES := 90

var principal: Principal
var partida: Partida
var _confetes: Array = []  # [posição, velocidade, cor, tamanho, giro]


func _init(p_principal: Principal) -> void:
	principal = p_principal
	partida = p_principal.partida


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var ganhou := partida.motivo == "ganhou"
	var nivel := "milhao" if ganhou else partida.nivel()
	var cor_texto := Tema.cor_texto_nivel(nivel)

	var caixa := VBoxContainer.new()
	caixa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caixa.offset_left = Tema.MARGEM
	caixa.offset_right = -Tema.MARGEM
	caixa.offset_top = Tema.MARGEM
	caixa.offset_bottom = -Tema.MARGEM
	caixa.alignment = BoxContainer.ALIGNMENT_CENTER
	caixa.add_theme_constant_override("separation", 14)
	add_child(caixa)

	caixa.add_child(Tema.rotulo(_o_que_aconteceu(), Tema.TAM_ALTERNATIVA, cor_texto))
	var valor := Tema.rotulo("Você leva " + Tema.dinheiro(partida.valor_final), 64,
		Tema.TINTA if ganhou else Tema.AMARELO, true)
	Tema.sombra_texto(valor, 6, Tema.BRANCO if ganhou else Tema.TINTA)
	valor.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caixa.add_child(valor)

	var espaco := Control.new()
	espaco.custom_minimum_size = Vector2(0, 18)
	caixa.add_child(espaco)

	var p := partida.pergunta()
	var bloco := PanelContainer.new()
	bloco.add_theme_stylebox_override("panel", Tema.caixa(Tema.TINTA, true, Color.TRANSPARENT, 0, 28, 22))
	bloco.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	bloco.custom_minimum_size = Vector2(900, 0)
	var dentro := VBoxContainer.new()
	dentro.add_theme_constant_override("separation", 10)
	bloco.add_child(dentro)
	var pergunta := Tema.rotulo(str(p.get("pergunta", "")), Tema.TAM_TEXTO, Tema.BRANCO, false, true)
	pergunta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dentro.add_child(pergunta)
	dentro.add_child(Tema.rotulo("Resposta certa: " + str(p.get("certa", "")), Tema.TAM_ALTERNATIVA, Tema.AMARELO))
	var explicacao := Tema.rotulo(str(p.get("explicacao", "")), Tema.TAM_TEXTO, Tema.BRANCO, false, true)
	explicacao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dentro.add_child(explicacao)
	caixa.add_child(bloco)

	var espaco2 := Control.new()
	espaco2.custom_minimum_size = Vector2(0, 18)
	caixa.add_child(espaco2)

	var botoes := HBoxContainer.new()
	botoes.add_theme_constant_override("separation", 20)
	caixa.add_child(botoes)
	var de_novo := Tema.botao("Jogar de novo", "branco", Tema.TAM_ALTERNATIVA)
	de_novo.pressed.connect(func() -> void: principal.nova_partida(partida.modo))
	botoes.add_child(de_novo)
	var inicio := Tema.botao("Início", "tinta", Tema.TAM_ALTERNATIVA)
	inicio.pressed.connect(principal.ir_inicio)
	botoes.add_child(inicio)
	de_novo.call_deferred("grab_focus")

	if ganhou:
		_soltar_confetes()


func _o_que_aconteceu() -> String:
	var n := partida.numero
	match partida.motivo:
		"errou":
			return "Você errou a pergunta %d." % n
		"tempo":
			return "O tempo acabou na pergunta %d." % n
		"parou":
			return "Você parou na pergunta %d." % n
		"ganhou":
			return "Você acertou as %d perguntas." % partida.total()
	return ""


func _unhandled_key_input(evento: InputEvent) -> void:
	if evento.is_pressed() and not evento.is_echo() and evento.is_action("ui_cancel"):
		get_viewport().set_input_as_handled()
		principal.ir_inicio()


# --- Confete do prêmio máximo: blocos de cor chapada ----------------------

func _soltar_confetes() -> void:
	var cores := [Tema.FACIL, Tema.MEDIO, Tema.DIFICIL, Tema.TINTA, Tema.BRANCO]
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in CONFETES:
		_confetes.append([
			Vector2(rng.randf_range(0, size.x if size.x > 0 else Tema.LARGURA), rng.randf_range(-700, -10)),
			Vector2(rng.randf_range(-40, 40), rng.randf_range(160, 320)),
			cores[i % cores.size()],
			rng.randf_range(10, 22),
			rng.randf_range(0, TAU),
		])
	set_process(true)


func _process(delta: float) -> void:
	if _confetes.is_empty():
		set_process(false)
		return
	var vivos := false
	for c: Array in _confetes:
		c[0] += (c[1] as Vector2) * delta
		c[4] += delta * 3.0
		if (c[0] as Vector2).y < size.y + 30:
			vivos = true
	if not vivos:
		_confetes.clear()
	queue_redraw()


func _draw() -> void:
	for c: Array in _confetes:
		var lado: float = c[3]
		draw_set_transform(c[0], c[4], Vector2.ONE)
		draw_rect(Rect2(-lado / 2.0, -lado / 4.0, lado, lado / 2.0), c[2])
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
