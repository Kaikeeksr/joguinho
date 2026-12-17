class_name Arquivo
extends RefCounted
## Leitura e gravação segura de JSON.
## Grava num arquivo temporário e depois renomeia, mantendo o anterior como .bak.
## Se o principal estiver corrompido, usa o .bak.


## Grava `dados` em `caminho`. Retorna true se deu certo.
static func salvar_json(caminho: String, dados: Dictionary) -> bool:
	if not dados.has("versao"):
		push_error("Arquivo sem campo versao: %s" % caminho)
		return false
	var pasta := caminho.get_base_dir()
	if not DirAccess.dir_exists_absolute(pasta):
		DirAccess.make_dir_recursive_absolute(pasta)

	var temporario := caminho + ".tmp"
	var copia := caminho + ".bak"

	var arquivo := FileAccess.open(temporario, FileAccess.WRITE)
	if arquivo == null:
		push_error("Não foi possível gravar %s" % temporario)
		return false
	var gravou := arquivo.store_string(JSON.stringify(dados))  # sem indentação: menor e mais rápido
	arquivo.flush()
	gravou = gravou and arquivo.get_error() == OK
	arquivo.close()
	# Disco cheio, por exemplo: não troca o principal por um temporário pela metade.
	if not gravou:
		push_error("Falha ao gravar %s" % temporario)
		DirAccess.remove_absolute(temporario)
		return false

	# O principal atual vira o .bak; o temporário vira o principal.
	# Se o processo cair no meio, o .bak continua válido.
	# Um principal corrompido não pode substituir um .bak bom.
	if FileAccess.file_exists(caminho) and _ler(caminho).is_empty():
		DirAccess.remove_absolute(caminho)
	if FileAccess.file_exists(caminho):
		if FileAccess.file_exists(copia):
			DirAccess.remove_absolute(copia)
		if DirAccess.rename_absolute(caminho, copia) != OK:
			push_error("Não foi possível criar %s" % copia)
			return false
	if DirAccess.rename_absolute(temporario, caminho) != OK:
		push_error("Não foi possível renomear %s" % temporario)
		return false
	return true


## Lê `caminho`. Se estiver ausente ou corrompido, tenta o .bak.
## Retorna um dicionário vazio se nenhum dos dois servir.
static func carregar_json(caminho: String) -> Dictionary:
	var dados := _ler(caminho)
	if not dados.is_empty():
		return dados
	return _ler(caminho + ".bak")


## Apaga o arquivo e suas cópias.
static func apagar(caminho: String) -> void:
	for c in [caminho, caminho + ".bak", caminho + ".tmp"]:
		if FileAccess.file_exists(c):
			DirAccess.remove_absolute(c)


static func _ler(caminho: String) -> Dictionary:
	if not FileAccess.file_exists(caminho):
		return {}
	var texto := FileAccess.get_file_as_string(caminho)
	if texto.is_empty():
		return {}
	var json := JSON.new()
	if json.parse(texto) != OK:
		return {}
	var dados: Variant = json.data
	if typeof(dados) != TYPE_DICTIONARY or not (dados as Dictionary).has("versao"):
		return {}
	return dados
