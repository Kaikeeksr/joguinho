extends SceneTree
## Roda todos os testes:
##   godot --headless --path . --import
##   godot --headless --path . --script res://testes/rodar_testes.gd

const ARQUIVOS: Array[String] = [
	"res://testes/teste_valores.gd",
	"res://testes/teste_ajudas.gd",
	"res://testes/teste_sorteio.gd",
	"res://testes/teste_salvamento.gd",
	"res://testes/teste_banco.gd",
]


func _initialize() -> void:
	var total := 0
	var falharam := 0
	var inicio := Time.get_ticks_msec()
	for caminho in ARQUIVOS:
		var script: GDScript = load(caminho)
		if script == null or not script.can_instantiate():
			print("ERRO  não carregou %s" % caminho)
			falharam += 1
			continue
		for metodo: Dictionary in script.get_script_method_list():
			var nome: String = metodo["name"]
			if not nome.begins_with("teste_"):
				continue
			var caso: Caso = script.new()
			caso.call(nome)
			total += 1
			var arquivo := caminho.get_file().get_basename()
			if caso.falhas.is_empty():
				print("ok    %s.%s" % [arquivo, nome])
			else:
				falharam += 1
				print("FALHA %s.%s" % [arquivo, nome])
				for f in caso.falhas.slice(0, 10):
					print("        %s" % f)
				if caso.falhas.size() > 10:
					print("        ... e mais %d" % (caso.falhas.size() - 10))
	var segundos := (Time.get_ticks_msec() - inicio) / 1000.0
	print("\n%d testes, %d falharam (%.1f s)" % [total, falharam, segundos])
	quit(1 if falharam > 0 else 0)
