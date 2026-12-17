class_name Opcoes
extends RefCounted
## Opções por computador, salvas em user://opcoes.json.

const VERSAO := 1
const CAMINHO_PADRAO := "user://opcoes.json"
const TEMPOS: Array[int] = [0, 30, 45, 60]  # 0 = desligado

var volume_trilha: float = 0.8
var volume_efeitos: float = 0.8
var tempo: int = 45
var tubo: bool = true
var tela_cheia: bool = false
var ultimo_perfil: String = ""


func para_dict() -> Dictionary:
	return {
		"versao": VERSAO,
		"volume_trilha": volume_trilha,
		"volume_efeitos": volume_efeitos,
		"tempo": tempo,
		"tubo": tubo,
		"tela_cheia": tela_cheia,
		"ultimo_perfil": ultimo_perfil,
	}


static func de_dict(d: Dictionary) -> Opcoes:
	var o := Opcoes.new()
	o.volume_trilha = clampf(float(d.get("volume_trilha", o.volume_trilha)), 0.0, 1.0)
	o.volume_efeitos = clampf(float(d.get("volume_efeitos", o.volume_efeitos)), 0.0, 1.0)
	var t := int(d.get("tempo", o.tempo))
	o.tempo = t if TEMPOS.has(t) else 45
	o.tubo = bool(d.get("tubo", o.tubo))
	o.tela_cheia = bool(d.get("tela_cheia", o.tela_cheia))
	o.ultimo_perfil = str(d.get("ultimo_perfil", ""))
	return o


static func carregar(caminho: String = CAMINHO_PADRAO) -> Opcoes:
	return de_dict(Arquivo.carregar_json(caminho))


func salvar(caminho: String = CAMINHO_PADRAO) -> bool:
	return Arquivo.salvar_json(caminho, para_dict())
