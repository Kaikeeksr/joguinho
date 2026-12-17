class_name TelaJogo
extends Control
## Tela da pergunta: valor, escadinha, pergunta, alternativas, ajudas e painéis.

const TOPO_ESCADINHA := 112
const TOPO_PERGUNTA := 184
const TOPO_ALTERNATIVAS := 316
const TOPO_AJUDAS := 604
const ALTURA_PERGUNTA := 120
const ESPACO_ALTERNATIVAS := 10
const ENTRADA_PERGUNTA := 0.25
const ENTRADA_ALTERNATIVA := 0.1
const PAINEL_DESLIZE := 0.25
const ATRASO_CERTA := 0.5

var principal: Principal
var partida: Partida

var _valor: Label
var _cronometro: PanelContainer
var _cronometro_texto: Label
var _escadinha: Escadinha
var _pergunta: Label
var _faixas: Array[Alternativa] = []
var _confirmar: Button
var _ajudas: HBoxContainer
var _botoes_ajuda: Dictionary = {}
var _parar: Button
var _parar_info: PanelContainer
var _parar_info_texto: Label
var _rodape: HBoxContainer
var _explicacao: Label
var _avancar: Button
var _painel: PanelContainer
var _painel_conteudo: VBoxContainer
var _menu: Control
## Nós escondidos pelo menu de pausa, para mostrar de novo ao fechar.
var _escondidos: Array[Control] = []

var _ocupado := false  # animação de entrada ou suspense em andamento
var _ultimo_segundo := -1
var _cor_texto := Tema.BRANCO


func _init(p_principal: Principal) -> void:
	principal = p_principal
	partida = p_principal.partida


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_construir()
	Som.trilha(trilha_do_nivel(partida.nivel()))
	match partida.estado:
		Partida.SUSPENSE:
			_mostrar_pergunta(false)
			_suspense(true)
		Partida.ACERTOU:
			_mostrar_pergunta(false)
			_mostrar_acerto(false)
		_:
			_mostrar_pergunta(true)
			if partida.estado == Partida.AJUDA:
				_abrir_painel_da_ajuda(false)
			elif partida.estado == Partida.CONFIRMANDO_PARADA:
				_abrir_painel_parada(false)


# --- Construção -----------------------------------------------------------

func _construir() -> void:
	var nivel := partida.nivel()
	_cor_texto = Tema.cor_texto_nivel(nivel)

	_valor = Tema.rotulo("", Tema.TAM_VALOR, Tema.TINTA if nivel == "milhao" else Tema.AMARELO, true)
	Tema.sombra_texto(_valor, 4, Tema.TINTA if nivel != "milhao" else Tema.BRANCO)
	_valor.position = Vector2(Tema.MARGEM, 52)
	add_child(_valor)

	_cronometro = PanelContainer.new()
	_cronometro.add_theme_stylebox_override("panel", Tema.caixa(Tema.TINTA, true, Color.TRANSPARENT, 0, 16, 4))
	_cronometro.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_cronometro.offset_left = -Tema.MARGEM - 92
	_cronometro.offset_right = -Tema.MARGEM
	_cronometro.offset_top = 44
	_cronometro.offset_bottom = 100
	_cronometro.pivot_offset = Vector2(46, 28)
	_cronometro_texto = Tema.rotulo("", Tema.TAM_CRONOMETRO, Tema.BRANCO, true)
	_cronometro_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cronometro_texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cronometro.add_child(_cronometro_texto)
	_cronometro.visible = partida.tempo_total > 0
	add_child(_cronometro)

	_escadinha = Escadinha.new()
	_escadinha.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_escadinha.offset_left = Tema.MARGEM
	_escadinha.offset_right = -Tema.MARGEM
	_escadinha.offset_top = TOPO_ESCADINHA
	_escadinha.offset_bottom = TOPO_ESCADINHA + 54
	add_child(_escadinha)

	_pergunta = Tema.rotulo("", Tema.TAM_PERGUNTA, _cor_texto)
	_pergunta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pergunta.position = Vector2(Tema.MARGEM, TOPO_PERGUNTA)
	_pergunta.size = Vector2(_largura_pergunta(), ALTURA_PERGUNTA)
	_pergunta.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	add_child(_pergunta)

	for i in 4:
		var f := Alternativa.new(i)
		f.position = Vector2(Tema.MARGEM, TOPO_ALTERNATIVAS + i * (Tema.FAIXA_ALTURA + ESPACO_ALTERNATIVAS))
		f.pressed.connect(_escolher.bind(i))
		add_child(f)
		_faixas.append(f)

	_confirmar = Tema.botao("Confirmar", "branco", Tema.TAM_ALTERNATIVA)
	_confirmar.position = Vector2(Tema.MARGEM + Tema.FAIXA_LARGURA + 28,
		TOPO_ALTERNATIVAS + 3 * (Tema.FAIXA_ALTURA + ESPACO_ALTERNATIVAS))
	_confirmar.custom_minimum_size = Vector2(0, Tema.FAIXA_ALTURA)
	_confirmar.pressed.connect(_confirmar_resposta)
	_confirmar.visible = false
	add_child(_confirmar)

	# Linha de baixo: ajudas e Parar; depois do acerto, explicação e Próxima.
	_ajudas = HBoxContainer.new()
	_ajudas.add_theme_constant_override("separation", 16)
	_ajudas.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_ajudas.offset_left = Tema.MARGEM
	_ajudas.offset_right = -Tema.MARGEM
	_ajudas.offset_top = -(720 - TOPO_AJUDAS)
	_ajudas.offset_bottom = -Tema.MARGEM
	add_child(_ajudas)
	for item: Array in [["pular", "Pular"], ["cartas", "Cartas"], ["placas", "Placas"],
			["universitarios", "Universitários"]]:
		var b := Tema.botao(item[1])
		b.icon = load("res://icones/%s.svg" % item[0])
		b.add_theme_constant_override("icon_max_width", 30)
		b.pressed.connect(_usar_ajuda.bind(item[0]))
		_ajudas.add_child(b)
		_botoes_ajuda[item[0]] = b
	var vao := Control.new()
	vao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ajudas.add_child(vao)
	_parar = Tema.botao("Parar", "branco")
	_parar.pressed.connect(_pedir_parada)
	_parar.mouse_entered.connect(_mostrar_parar_info.bind(true))
	_parar.mouse_exited.connect(_mostrar_parar_info.bind(false))
	_parar.focus_entered.connect(_mostrar_parar_info.bind(true))
	_parar.focus_exited.connect(_mostrar_parar_info.bind(false))
	_parar.visible = partida.modo == Partida.NORMAL
	_ajudas.add_child(_parar)

	_parar_info = PanelContainer.new()
	_parar_info.add_theme_stylebox_override("panel", Tema.caixa(Tema.TINTA, true, Color.TRANSPARENT, 0, 16, 10))
	_parar_info.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_parar_info.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_parar_info.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_parar_info.offset_right = -Tema.MARGEM
	_parar_info.offset_bottom = -(720 - TOPO_AJUDAS) - 14
	_parar_info_texto = Tema.rotulo("", Tema.TAM_PEQUENO)
	_parar_info.add_child(_parar_info_texto)
	_parar_info.visible = false
	add_child(_parar_info)

	_rodape = HBoxContainer.new()
	_rodape.add_theme_constant_override("separation", 28)
	_rodape.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_rodape.offset_left = Tema.MARGEM
	_rodape.offset_right = -Tema.MARGEM
	_rodape.offset_top = -(720 - TOPO_AJUDAS) - 8
	_rodape.offset_bottom = -Tema.MARGEM + 4
	_explicacao = Tema.rotulo("", Tema.TAM_TEXTO, _cor_texto, false, true)
	_explicacao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_explicacao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_explicacao.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rodape.add_child(_explicacao)
	_avancar = Tema.botao("Próxima pergunta", "branco", Tema.TAM_TEXTO)
	_avancar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_avancar.pressed.connect(_avancar_tela)
	_rodape.add_child(_avancar)
	_rodape.visible = false
	add_child(_rodape)

	_painel = PanelContainer.new()
	_painel.add_theme_stylebox_override("panel", Tema.caixa(Tema.TINTA, true, Color.TRANSPARENT, 0, 28, 28))
	_painel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_painel.offset_top = TOPO_PERGUNTA - 16
	_painel.offset_bottom = 0
	_painel.offset_left = 0
	_painel.offset_right = Tema.PAINEL_LARGURA
	_painel.visible = false
	_painel_conteudo = VBoxContainer.new()
	_painel_conteudo.add_theme_constant_override("separation", 16)
	_painel.add_child(_painel_conteudo)
	add_child(_painel)


func _largura_pergunta() -> float:
	return Tema.LARGURA - Tema.MARGEM - Tema.PAINEL_LARGURA - 40 - Tema.MARGEM + 40


# --- Pergunta -------------------------------------------------------------

func _mostrar_pergunta(animar: bool) -> void:
	var p := partida.pergunta()
	_valor.text = "Valendo " + Tema.dinheiro(partida.valendo())
	_escadinha.definir(partida.numero, partida.modo, _cor_texto)
	_pergunta.text = str(p.get("pergunta", ""))
	_pergunta.add_theme_font_size_override("font_size", _tamanho_pergunta(_pergunta.text))
	_atualizar_faixas()
	_atualizar_ajudas()
	_atualizar_cronometro()
	_confirmar.visible = false
	if not animar:
		_ocupado = false
		if partida.estado in [Partida.PERGUNTANDO, Partida.AJUDA, Partida.CONFIRMANDO_PARADA]:
			partida.iniciar_tempo()
		return
	_ocupado = true
	_pergunta.modulate.a = 0.0
	_pergunta.position.x = Tema.MARGEM - 30
	for f in _faixas:
		f.modulate.a = 0.0
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(_pergunta, "modulate:a", 1.0, ENTRADA_PERGUNTA)
	t.tween_property(_pergunta, "position:x", float(Tema.MARGEM), ENTRADA_PERGUNTA) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for i in 4:
		t.tween_property(_faixas[i], "modulate:a", 1.0, ENTRADA_ALTERNATIVA) \
			.set_delay(ENTRADA_PERGUNTA + i * ENTRADA_ALTERNATIVA)
	t.chain().tween_callback(_fim_da_entrada)


func _fim_da_entrada() -> void:
	_ocupado = false
	partida.iniciar_tempo()
	_atualizar_ajudas()
	if partida.estado == Partida.PERGUNTANDO and partida.escolhida >= 0:
		# Partida retomada com uma escolha ainda não confirmada.
		_confirmar.visible = true
		_confirmar.grab_focus()
	else:
		_focar_primeira()


func _focar_primeira() -> void:
	if partida.estado != Partida.PERGUNTANDO:
		return
	for f in _faixas:
		if not f.disabled:
			f.grab_focus()
			return


## 40 px; reduz até 32 para caber em três linhas.
func _tamanho_pergunta(texto: String) -> int:
	var f := Tema.fonte_texto()
	var largura := _largura_pergunta()
	var tam := Tema.TAM_PERGUNTA
	while tam > Tema.TAM_PERGUNTA_MIN:
		var altura := f.get_multiline_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, largura, tam).y
		if altura <= ALTURA_PERGUNTA:
			break
		tam -= 2
	return tam


func _atualizar_faixas() -> void:
	var textos := partida.textos()
	var milhao := partida.nivel() == "milhao"
	for i in 4:
		var situacao := Alternativa.NORMAL
		if partida.eliminadas.has(i):
			situacao = Alternativa.ELIMINADA
		elif i == partida.escolhida:
			situacao = Alternativa.ESCOLHIDA
		_faixas[i].definir(str(textos[i]), situacao, milhao)


func _atualizar_ajudas() -> void:
	var perguntando := partida.estado == Partida.PERGUNTANDO and not _ocupado
	for nome: String in _botoes_ajuda:
		var b: Button = _botoes_ajuda[nome]
		var restam := int(partida.ajudas.get(nome, 0))
		if nome == "pular":
			b.text = "Pular %d" % restam
		b.disabled = not partida.pode_usar(nome) or _ocupado
		b.focus_mode = Control.FOCUS_NONE if b.disabled else Control.FOCUS_ALL
	_parar.disabled = not partida.pode_parar() or not perguntando
	_parar.focus_mode = Control.FOCUS_NONE if _parar.disabled else Control.FOCUS_ALL


func _atualizar_cronometro() -> void:
	if partida.tempo_total <= 0:
		return
	var s := ceili(partida.tempo_restante)
	var final := s <= 10 and partida.tempo_rodando
	if s != _ultimo_segundo:
		_ultimo_segundo = s
		_cronometro_texto.text = str(s)
		_cronometro_texto.add_theme_color_override("font_color", Tema.AMARELO if final else Tema.BRANCO)
		if final and s > 0:
			Som.efeito("tique")
		if final:
			_cronometro.scale = Vector2(1.25, 1.25)
			create_tween().tween_property(_cronometro, "scale", Vector2(1.12, 1.12), 0.3)
		elif s > 10:
			_cronometro.scale = Vector2.ONE


func _process(delta: float) -> void:
	if _menu != null or not partida.tempo_rodando:
		return
	partida.avancar_tempo(delta)
	_atualizar_cronometro()
	if partida.estado == Partida.FIM:
		_tempo_esgotado()


# --- Ações ----------------------------------------------------------------

func _escolher(i: int) -> void:
	if _ocupado or not partida.escolher(i):
		return
	Som.efeito("escolher")
	_atualizar_faixas()
	_confirmar.visible = true
	_confirmar.grab_focus()


func _confirmar_resposta() -> void:
	if _ocupado or not partida.confirmar():
		return
	Som.efeito("confirmar")
	_suspense(false)


func _suspense(retomado: bool) -> void:
	_ocupado = true
	_confirmar.visible = false
	_fechar_painel()
	_atualizar_ajudas()
	for f in _faixas:
		f.focus_mode = Control.FOCUS_NONE
		f.release_focus()
	Som.abaixar(true)
	var espera: float = 0.6 if retomado else Tema.SUSPENSE.get(partida.nivel(), 1.2)
	await get_tree().create_timer(espera).timeout
	if not is_inside_tree():
		return
	partida.revelar()
	if partida.resposta_certa:
		_mostrar_acerto(true)
	else:
		_mostrar_erro("Você errou.")


func _mostrar_acerto(animar: bool) -> void:
	_ocupado = false
	_ajudas.visible = false
	_parar_info.visible = false
	var certa := partida.indice_certa()
	var textos := partida.textos()
	for i in 4:
		var s := Alternativa.ELIMINADA if partida.eliminadas.has(i) else Alternativa.NORMAL
		if i == certa:
			s = Alternativa.CERTA
		_faixas[i].definir(str(textos[i]), s, partida.nivel() == "milhao")
		_faixas[i].focus_mode = Control.FOCUS_NONE
	if animar:
		Som.abaixar(false)
		Som.efeito("acerto")
		_faixas[certa].piscar(Tema.VERDE)
		var t := create_tween()
		t.tween_method(func(v: int) -> void: _valor.text = Tema.dinheiro(v),
			partida.acumulado / 2, partida.acumulado, 0.5)
	else:
		_valor.text = Tema.dinheiro(partida.acumulado)
	if partida.estado == Partida.FIM:
		_mostrar_rodape("Você acertou a última!", "Ver resultado")
	else:
		_mostrar_rodape(str(partida.pergunta().get("explicacao", "")), "Próxima pergunta")


func _mostrar_erro(titulo: String, efeito: String = "erro") -> void:
	_ocupado = true
	Som.cortar_trilha()
	Som.efeito(efeito)
	_ajudas.visible = false
	_parar_info.visible = false
	_confirmar.visible = false
	_fechar_painel()
	var textos := partida.textos()
	var milhao := partida.nivel() == "milhao"
	for i in 4:
		var s := Alternativa.ELIMINADA if partida.eliminadas.has(i) else Alternativa.NORMAL
		if i == partida.escolhida:
			s = Alternativa.ERRADA
		_faixas[i].definir(str(textos[i]), s, milhao)
		_faixas[i].focus_mode = Control.FOCUS_NONE
	if partida.escolhida >= 0:
		_faixas[partida.escolhida].piscar(Tema.VERMELHO)
	await get_tree().create_timer(ATRASO_CERTA).timeout
	if not is_inside_tree():
		return
	var certa := partida.indice_certa()
	_faixas[certa].definir(str(textos[certa]), Alternativa.CERTA, milhao)
	_ocupado = false
	_mostrar_rodape(titulo + " " + str(partida.pergunta().get("explicacao", "")), "Ver resultado")


func _tempo_esgotado() -> void:
	set_process(false)
	_atualizar_cronometro()
	_mostrar_erro("O tempo acabou.", "tempo_esgotado")


func _mostrar_rodape(texto: String, botao: String) -> void:
	_explicacao.text = texto
	_avancar.text = botao
	_rodape.visible = true
	_avancar.grab_focus()


func _avancar_tela() -> void:
	if _ocupado:
		return
	if partida.estado == Partida.ACERTOU:
		principal.ir_escada(partida.numero + 1)
	elif partida.estado == Partida.FIM:
		principal.ir_resultado()


# --- Ajudas ---------------------------------------------------------------

func _usar_ajuda(nome: String) -> void:
	if _ocupado:
		return
	match nome:
		"pular":
			if partida.pular():
				_ultimo_segundo = -1
				_mostrar_pergunta(true)
		"cartas":
			if partida.abrir_cartas():
				_abrir_painel_da_ajuda(true)
		"placas":
			if partida.abrir_placas():
				_abrir_painel_da_ajuda(true)
		"universitarios":
			if partida.abrir_universitarios():
				_abrir_painel_da_ajuda(true)
	_atualizar_ajudas()


func _abrir_painel_da_ajuda(animar: bool) -> void:
	match partida.ajuda_atual:
		"cartas":
			_painel_cartas()
		"placas":
			_painel_placas(animar)
		"universitarios":
			_painel_universitarios(animar)
	_abrir_painel(animar)


func _limpar_painel(titulo: String) -> void:
	for c in _painel_conteudo.get_children():
		c.queue_free()
	_painel_conteudo.add_child(Tema.rotulo(titulo, Tema.TAM_ALTERNATIVA, Tema.AMARELO))


func _abrir_painel(animar: bool) -> void:
	Som.abaixar(true)
	_confirmar.visible = false
	_painel.visible = true
	if animar:
		_painel.offset_left = 0
		_painel.offset_right = Tema.PAINEL_LARGURA
		var t := create_tween().set_parallel(true)
		t.tween_property(_painel, "offset_left", -float(Tema.PAINEL_LARGURA), PAINEL_DESLIZE) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(_painel, "offset_right", 0.0, PAINEL_DESLIZE) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_painel.offset_left = -Tema.PAINEL_LARGURA
		_painel.offset_right = 0
	_atualizar_ajudas()


func _fechar_painel() -> void:
	_painel.visible = false
	if partida.estado != Partida.SUSPENSE:
		Som.abaixar(false)


func _focar_painel() -> void:
	for b in _painel.find_children("*", "Button", true, false):
		if not (b as Button).disabled:
			(b as Button).grab_focus()
			return


func _botao_voltar(acao: Callable) -> Button:
	var b := Tema.botao("Voltar", "branco")
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(acao)
	return b


func _voltar_da_ajuda() -> void:
	if partida.fechar_ajuda():
		_fechar_painel()
		_atualizar_faixas()
		_atualizar_ajudas()
		if partida.escolhida >= 0:
			_confirmar.visible = true
			_confirmar.grab_focus()
		else:
			_focar_primeira()


func _painel_cartas() -> void:
	_limpar_painel("Cartas")
	var virada := partida.carta_virada
	var dica := Tema.rotulo("Escolha uma carta." if virada < 0 else _texto_carta(), Tema.TAM_TEXTO, Tema.BRANCO, false, true)
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_painel_conteudo.add_child(dica)
	var grade := GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 18)
	grade.add_theme_constant_override("v_separation", 18)
	_painel_conteudo.add_child(grade)
	for i in 4:
		var b := Carta.new(str(partida.cartas[i]))
		b.aberta = i == virada
		b.disabled = virada >= 0 and i != virada
		b.pressed.connect(_virar_carta.bind(i, b))
		grade.add_child(b)
		if virada < 0 and i == 0:
			b.call_deferred("grab_focus")
	if virada >= 0:
		var voltar := _botao_voltar(_voltar_da_ajuda)
		_painel_conteudo.add_child(voltar)
		voltar.call_deferred("grab_focus")


func _texto_carta() -> String:
	var carta: String = partida.cartas[partida.carta_virada]
	var n: int = Ajudas.ELIMINA[carta]
	match n:
		0:
			return "%s: nenhuma eliminada." % carta
		1:
			return "%s: uma errada eliminada." % carta
	return "%s: %d erradas eliminadas." % [carta, n]


func _virar_carta(i: int, b: Button) -> void:
	if partida.carta_virada >= 0:
		return
	partida.virar_carta(i)
	Som.efeito("virar_carta")
	var t := create_tween()
	t.tween_property(b, "scale:x", 0.0, 0.15)
	t.tween_callback(func() -> void:
		if b is Carta:
			(b as Carta).aberta = true
		_atualizar_faixas())
	t.tween_property(b, "scale:x", 1.0, 0.15)
	t.tween_callback(func() -> void:
		# Se o jogador já voltou da ajuda durante o giro, o painel fica fechado.
		if partida.estado == Partida.AJUDA:
			_painel_cartas())


func _painel_placas(animar: bool) -> void:
	_limpar_painel("Placas")
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 22)
	linha.custom_minimum_size = Vector2(0, 260)
	_painel_conteudo.add_child(linha)
	var barras: Array[ColorRect] = []
	var alvos: Array[float] = []
	for i in 4:
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_END
		col.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.custom_minimum_size = Vector2(50, 0)
		var voto: int = partida.placas[i] if i < partida.placas.size() else -1
		var pct := Tema.rotulo("—" if voto < 0 else "%d%%" % voto, Tema.TAM_TEXTO)
		pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(pct)
		var barra := ColorRect.new()
		barra.color = Tema.AMARELO if voto >= 0 else Color(Tema.BRANCO, 0.2)
		barra.custom_minimum_size = Vector2(50, 0 if animar else maxf(4.0, voto * 1.8))
		col.add_child(barra)
		var letra := Tema.rotulo(Alternativa.LETRAS[i], Tema.TAM_ALTERNATIVA)
		letra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(letra)
		linha.add_child(col)
		barras.append(barra)
		alvos.append(maxf(4.0, voto * 1.8))
	if animar:
		Som.efeito("votacao")
		var t := create_tween().set_parallel(true)
		for i in 4:
			t.tween_property(barras[i], "custom_minimum_size:y", alvos[i], 0.8) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var voltar := _botao_voltar(_voltar_da_ajuda)
	_painel_conteudo.add_child(voltar)
	voltar.call_deferred("grab_focus")


func _painel_universitarios(animar: bool) -> void:
	_limpar_painel("Universitários")
	var linhas: Array[Label] = []
	for i in partida.universitarios.size():
		var letra: String = Alternativa.LETRAS[int(partida.universitarios[i])]
		var l := Tema.rotulo("Universitário %d: %s" % [i + 1, letra], Tema.TAM_ALTERNATIVA)
		if animar:
			l.modulate.a = 0.0
		_painel_conteudo.add_child(l)
		linhas.append(l)
	if animar:
		var t := create_tween()
		for l in linhas:
			t.tween_interval(0.45)
			t.tween_property(l, "modulate:a", 1.0, 0.15)
	var voltar := _botao_voltar(_voltar_da_ajuda)
	_painel_conteudo.add_child(voltar)
	voltar.call_deferred("grab_focus")


# --- Parar ----------------------------------------------------------------

func _mostrar_parar_info(mostrar: bool) -> void:
	if mostrar and partida.pode_parar():
		_parar_info_texto.text = "Parando, você leva %s. Errando, %s." % [
			Tema.dinheiro(partida.valor_parando()), Tema.dinheiro(partida.valor_errando())]
	_parar_info.visible = mostrar and partida.pode_parar() and _ajudas.visible


func _pedir_parada() -> void:
	if _ocupado or not partida.pedir_parada():
		return
	_parar_info.visible = false
	_abrir_painel_parada(true)


func _abrir_painel_parada(animar: bool) -> void:
	_limpar_painel("Parar agora?")
	var t := Tema.rotulo("Você leva %s." % Tema.dinheiro(partida.valor_parando()), Tema.TAM_ALTERNATIVA)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_painel_conteudo.add_child(t)
	var sim := Tema.botao("Parar", "branco")
	sim.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	sim.pressed.connect(_confirmar_parada)
	_painel_conteudo.add_child(sim)
	_painel_conteudo.add_child(_botao_voltar(_cancelar_parada))
	sim.call_deferred("grab_focus")
	_abrir_painel(animar)


func _confirmar_parada() -> void:
	if partida.confirmar_parada():
		Som.efeito("parar")
		principal.ir_resultado()


func _cancelar_parada() -> void:
	if partida.cancelar_parada():
		_fechar_painel()
		_atualizar_ajudas()
		if partida.escolhida >= 0:
			_confirmar.visible = true
			_confirmar.grab_focus()
		else:
			_focar_primeira()


# --- Teclado e menu -------------------------------------------------------

func _unhandled_key_input(evento: InputEvent) -> void:
	var k := evento as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_esc()
		return
	if _menu != null:
		return
	var letra := -1
	match k.keycode:
		KEY_1, KEY_KP_1, KEY_A:
			letra = 0
		KEY_2, KEY_KP_2, KEY_B:
			letra = 1
		KEY_3, KEY_KP_3, KEY_C:
			letra = 2
		KEY_4, KEY_KP_4, KEY_D:
			letra = 3
		KEY_ENTER, KEY_KP_ENTER:
			get_viewport().set_input_as_handled()
			if _rodape.visible:
				_avancar_tela()
			elif _confirmar.visible:
				_confirmar_resposta()
			return
	if letra >= 0 and partida.estado == Partida.PERGUNTANDO:
		get_viewport().set_input_as_handled()
		_escolher(letra)


func _esc() -> void:
	if _menu != null:
		_fechar_menu()
		return
	if partida.estado == Partida.SUSPENSE or _ocupado:
		return
	# Cartas ainda não viradas não têm Voltar: aí o Esc abre o menu.
	if partida.estado == Partida.AJUDA \
			and not (partida.ajuda_atual == "cartas" and partida.carta_virada < 0):
		_voltar_da_ajuda()
		return
	if partida.estado == Partida.CONFIRMANDO_PARADA:
		_cancelar_parada()
		return
	_abrir_menu()


func _abrir_menu() -> void:
	principal.salvar_perfil()
	_menu = ColorRect.new()
	(_menu as ColorRect).color = Tema.TINTA
	_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var caixa := VBoxContainer.new()
	caixa.set_anchors_preset(Control.PRESET_CENTER)
	caixa.grow_horizontal = Control.GROW_DIRECTION_BOTH
	caixa.grow_vertical = Control.GROW_DIRECTION_BOTH
	caixa.add_theme_constant_override("separation", 18)
	_menu.add_child(caixa)
	var titulo := Tema.rotulo("Pausa", 48, Tema.AMARELO, true)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa.add_child(titulo)
	var continuar := Tema.botao("Continuar", "branco", Tema.TAM_ALTERNATIVA)
	continuar.pressed.connect(_fechar_menu)
	caixa.add_child(continuar)
	var opcoes := Tema.botao("Opções", "tinta", Tema.TAM_ALTERNATIVA)
	opcoes.add_theme_stylebox_override("normal", Tema.caixa(Tema.TINTA, false, Tema.BRANCO, 3, 20, 12))
	opcoes.pressed.connect(func() -> void:
		# O menu some enquanto as opções estão abertas, para o foco não chegar nele.
		_menu.visible = false
		principal.abrir_opcoes_sobre(func() -> void:
			if is_inside_tree() and _menu != null:
				_menu.visible = true
				continuar.grab_focus()))
	caixa.add_child(opcoes)
	var inicio := Tema.botao("Voltar ao início", "tinta", Tema.TAM_ALTERNATIVA)
	inicio.add_theme_stylebox_override("normal", Tema.caixa(Tema.TINTA, false, Tema.BRANCO, 3, 20, 12))
	inicio.pressed.connect(func() -> void:
		principal.salvar_perfil()
		principal.ir_inicio())
	caixa.add_child(inicio)
	# A pausa esconde a pergunta; escondida, ela também não recebe foco nem clique.
	_escondidos.clear()
	for c in get_children():
		if c is Control and (c as Control).visible:
			(c as Control).visible = false
			_escondidos.append(c)
	add_child(_menu)
	continuar.grab_focus()


func _fechar_menu() -> void:
	if _menu != null:
		_menu.queue_free()
		_menu = null
	for c in _escondidos:
		c.visible = true
	_escondidos.clear()
	if partida.estado == Partida.AJUDA:
		_focar_painel()
	elif _confirmar.visible:
		_confirmar.grab_focus()
	elif _rodape.visible:
		_avancar.grab_focus()
	else:
		_focar_primeira()


static func trilha_do_nivel(nivel: String) -> String:
	match nivel:
		"dificil":
			return "dificil"
		"milhao":
			return "milhao"
		"medio":
			return "medio"
	return "facil"
