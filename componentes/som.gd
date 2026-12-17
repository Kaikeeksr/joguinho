extends Node
## Som do jogo (autoload "Som"): trilha em loop e efeitos, com volumes separados.
## Os arquivos vêm de ferramentas/gerar_audio.py.

const BARRA_TRILHA := "Trilha"
const BARRA_EFEITOS := "Efeitos"
const ABAIXADA_DB := -10.0
const CANAIS_EFEITOS := 6
const TRANSICAO := 0.35

var _trilha: AudioStreamPlayer
var _nome_trilha := ""
var _efeitos: Array[AudioStreamPlayer] = []
var _proximo := 0
var _cache := {}
var _tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for nome in [BARRA_TRILHA, BARRA_EFEITOS]:
		if AudioServer.get_bus_index(nome) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, nome)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	_trilha = AudioStreamPlayer.new()
	_trilha.bus = BARRA_TRILHA
	add_child(_trilha)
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
func definir_volumes(trilha: float, efeitos: float) -> void:
	_volume(BARRA_TRILHA, trilha)
	_volume(BARRA_EFEITOS, efeitos)


func _volume(barra: String, v: float) -> void:
	var i := AudioServer.get_bus_index(barra)
	AudioServer.set_bus_mute(i, v <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)))


## Troca a trilha ("" para). Não reinicia se já for a mesma.
func trilha(nome: String) -> void:
	if nome == _nome_trilha:
		return
	_nome_trilha = nome
	abaixar(false)
	if nome == "":
		_trilha.stop()
		return
	_trilha.stream = _carregar("trilha_" + nome, true)
	_trilha.volume_db = 0.0
	_trilha.play()


## Corta a trilha na hora (erro, tempo esgotado).
func cortar_trilha() -> void:
	_nome_trilha = ""
	_trilha.stop()


## A trilha abaixa durante o suspense e as ajudas.
func abaixar(sim: bool) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_trilha, "volume_db", ABAIXADA_DB if sim else 0.0, TRANSICAO)


func efeito(nome: String) -> void:
	var p := _efeitos[_proximo]
	_proximo = (_proximo + 1) % _efeitos.size()
	p.stream = _carregar(nome, false)
	p.play()
