class_name TelaOpcoes
extends Control
## Opções: volumes, tempo por pergunta e tela cheia. A imagem de tubo entra com o shader.

var principal: Principal
var _ao_voltar: Callable
var _tempo: Button
var _tela_cheia: Button
var _trilha: HSlider
var _efeitos: HSlider


func _init(p_principal: Principal, ao_voltar: Callable) -> void:
	principal = p_principal
	_ao_voltar = ao_voltar


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Tema.TINTA
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	var caixa := VBoxContainer.new()
	caixa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caixa.offset_left = Tema.MARGEM
	caixa.offset_right = -Tema.MARGEM
	caixa.offset_top = 48
	caixa.offset_bottom = -48
	caixa.add_theme_constant_override("separation", 22)
	add_child(caixa)
	caixa.add_child(Tema.rotulo("Opções", 44, Tema.AMARELO, true))

	_trilha = _slider(caixa, "Música", principal.opcoes.volume_trilha)
	_trilha.value_changed.connect(_mudar_volume.bind(true))
	_efeitos = _slider(caixa, "Efeitos", principal.opcoes.volume_efeitos)
	_efeitos.value_changed.connect(_mudar_volume.bind(false))
	_efeitos.drag_ended.connect(func(_mudou: bool) -> void: Som.efeito("escolher"))

	_tempo = Tema.botao("", "branco", Tema.TAM_ALTERNATIVA)
	_tempo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_tempo.pressed.connect(_trocar_tempo)
	caixa.add_child(_tempo)
	caixa.add_child(Tema.rotulo("Vale a partir da próxima partida.", Tema.TAM_PEQUENO, Tema.BRANCO, false, true))

	_tela_cheia = Tema.botao("", "branco", Tema.TAM_ALTERNATIVA)
	_tela_cheia.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_tela_cheia.pressed.connect(func() -> void:
		principal.definir_tela_cheia(not principal.opcoes.tela_cheia)
		_atualizar())
	caixa.add_child(_tela_cheia)

	var espaco := Control.new()
	espaco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	caixa.add_child(espaco)
	var voltar := Tema.botao("Voltar", "amarelo", Tema.TAM_ALTERNATIVA)
	voltar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	voltar.pressed.connect(_voltar)
	caixa.add_child(voltar)
	_atualizar()
	_trilha.call_deferred("grab_focus")


func _atualizar() -> void:
	var t := principal.opcoes.tempo
	_tempo.text = "Tempo por pergunta: " + ("desligado" if t == 0 else "%d s" % t)
	_tela_cheia.text = "Tela cheia: " + ("sim" if principal.opcoes.tela_cheia else "não")


func _slider(caixa: Container, nome: String, valor: float) -> HSlider:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 24)
	var rotulo := Tema.rotulo(nome, Tema.TAM_ALTERNATIVA)
	rotulo.custom_minimum_size = Vector2(140, 0)
	linha.add_child(rotulo)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = valor
	s.custom_minimum_size = Vector2(420, 40)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(s)
	caixa.add_child(linha)
	return s


func _mudar_volume(valor: float, trilha: bool) -> void:
	var o := principal.opcoes
	if trilha:
		o.volume_trilha = valor
	else:
		o.volume_efeitos = valor
	Som.definir_volumes(o.volume_trilha, o.volume_efeitos)
	o.salvar()


func _trocar_tempo() -> void:
	var lista := Opcoes.TEMPOS
	var i := lista.find(principal.opcoes.tempo)
	principal.opcoes.tempo = lista[(i + 1) % lista.size()]
	principal.opcoes.salvar()
	_atualizar()


func _voltar() -> void:
	principal.opcoes.salvar()
	_ao_voltar.call()


func _unhandled_key_input(evento: InputEvent) -> void:
	if evento.is_pressed() and not evento.is_echo() and evento.is_action("ui_cancel"):
		get_viewport().set_input_as_handled()
		_voltar()
