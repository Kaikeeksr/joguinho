class_name Som
extends Node
## Som do jogo: trilha em loop e efeitos, com volumes separados. Uso estático
## (Som.efeito("acerto")); o nó com os players é criado na primeira chamada.
## Os arquivos vêm de ferramentas/gerar_audio.py.

const BARRA_TRILHA := "Trilha"
const BARRA_EFEITOS := "Efeitos"
const ABAIXADA_DB := -10.0
const CANAIS_EFEITOS := 6
const TRANSICAO := 0.35

static var _eu: Som

var _player_trilha: AudioStreamPlayer
var _nome_trilha := ""
var _efeitos: Array[AudioStreamPlayer] = []
var _proximo := 0
var _cache := {}
var _tween: Tween


static func _no() -> Som:
	if _eu == null or not is_instance_valid(_eu):
		_eu = Som.new()
		_eu.name = "Som"
		var raiz := (Engine.get_main_loop() as SceneTree).root
		raiz.add_child.call_deferred(_eu)
		_eu._montar()
	return _eu


func _montar() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for nome in [BARRA_TRILHA, BARRA_EFEITOS]:
		if AudioServer.get_bus_index(nome) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, nome)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	_player_trilha = AudioStreamPlayer.new()
	_player_trilha.bus = BARRA_TRILHA
	add_child(_player_trilha)
	for i in CANAIS_EFEITOS:
		var p := AudioStreamPlayer.new()
		p.bus = BARRA_EFEITOS
		add_child(p)
		_efeitos.append(p)


func _carregar(nome: String, loop: bool) -> AudioStream:
	if _cache.has(nome):
		return _cache[nome]
	var s: AudioStream = load("res://audio/%s.wav" % nome)
	if s is AudioStreamWAV and loop:
		var w := s as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(round(w.get_length() * w.mix_rate))
	_cache[nome] = s
	return s


## Volume de 0 a 1 em cada barra.
static func definir_volumes(trilha: float, efeitos: float) -> void:
	_no()._definir_volumes(trilha, efeitos)


func _definir_volumes(trilha: float, efeitos: float) -> void:
	_volume(BARRA_TRILHA, trilha)
	_volume(BARRA_EFEITOS, efeitos)


func _volume(barra: String, v: float) -> void:
	var i := AudioServer.get_bus_index(barra)
	AudioServer.set_bus_mute(i, v <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)))


## Troca a trilha ("" para). Não reinicia se já for a mesma.
static func trilha(nome: String) -> void:
	_no()._trilha(nome)


func _trilha(nome: String) -> void:
	if not is_inside_tree():
		_trilha.call_deferred(nome)
		return
	if nome == _nome_trilha:
		return
	_nome_trilha = nome
	_abaixar(false)
	if nome == "":
		_player_trilha.stop()
		return
	_player_trilha.stream = _carregar("trilha_" + nome, true)
	_player_trilha.volume_db = 0.0
	_player_trilha.play()


## Corta a trilha na hora (erro, tempo esgotado).
static func cortar_trilha() -> void:
	_no()._cortar_trilha()


func _cortar_trilha() -> void:
	_nome_trilha = ""
	_player_trilha.stop()


## A trilha abaixa durante o suspense e as ajudas.
static func abaixar(sim: bool) -> void:
	_no()._abaixar(sim)


func _abaixar(sim: bool) -> void:
	if not is_inside_tree():
		_player_trilha.volume_db = ABAIXADA_DB if sim else 0.0
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_player_trilha, "volume_db", ABAIXADA_DB if sim else 0.0, TRANSICAO)


static func efeito(nome: String) -> void:
	_no()._efeito(nome)


func _efeito(nome: String) -> void:
	if not is_inside_tree():
		_efeito.call_deferred(nome)
		return
	var p := _efeitos[_proximo]
	_proximo = (_proximo + 1) % _efeitos.size()
	p.stream = _carregar(nome, false)
	p.play()
