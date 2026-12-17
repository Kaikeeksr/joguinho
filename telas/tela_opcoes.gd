class_name TelaOpcoes
extends Control
## Opções: volumes, tempo por pergunta e tela cheia. A imagem de tubo entra com o shader.

var principal: Principal
var _ao_voltar: Callable
var _tempo: Button
var _tela_cheia: Button
var _trilha: Button
var _efeitos: Button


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

	_trilha = Tema.botao("", "branco", Tema.TAM_ALTERNATIVA)
	_trilha.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_trilha.pressed.connect(_trocar_volume.bind(true))
	caixa.add_child(_trilha)
	_efeitos = Tema.botao("", "branco", Tema.TAM_ALTERNATIVA)
	_efeitos.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_efeitos.pressed.connect(_trocar_volume.bind(false))
	caixa.add_child(_efeitos)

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
	_trilha.text = "Volume da trilha: %d%%" % roundi(principal.opcoes.volume_trilha * 100)
	_efeitos.text = "Volume dos efeitos: %d%%" % roundi(principal.opcoes.volume_efeitos * 100)
	var t := principal.opcoes.tempo
	_tempo.text = "Tempo por pergunta: " + ("desligado" if t == 0 else "%d s" % t)
	_tela_cheia.text = "Tela cheia: " + ("sim" if principal.opcoes.tela_cheia else "não")


## Sobe de 20 em 20%; depois de 100% volta a 0 (mudo).
func _trocar_volume(trilha: bool) -> void:
	var o := principal.opcoes
	var atual := o.volume_trilha if trilha else o.volume_efeitos
	var novo := 0.0 if atual >= 0.99 else minf(1.0, snappedf(atual, 0.2) + 0.2)
	if trilha:
		o.volume_trilha = novo
	else:
		o.volume_efeitos = novo
		Som.efeito("escolher")
	Som.definir_volumes(o.volume_trilha, o.volume_efeitos)
	o.salvar()
	_atualizar()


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
