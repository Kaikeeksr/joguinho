# Tudo ou Metade

Jogo de perguntas para Windows, em Godot. Especificação completa em `CLAUDE.md`.

**Godot 4.8-stable** (padrão, sem .NET).

## Testes

```sh
godot --headless --path . --import
godot --headless --path . --script res://testes/rodar_testes.gd
```

O segundo comando sai com código 1 se algum teste falhar.

Capturas de tela (joga uma partida por script e salva PNGs na pasta indicada):

```sh
xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
  --script res://testes/capturas.gd -- <pasta> [LxA]
```

## Banco de perguntas

```sh
python3 ferramentas/validar_banco.py
```

Valida `dados/perguntas.json` (ou o caminho passado), mostra a contagem por nível e tema e termina com código 1 se houver erro.

## Avatares e ícones

```sh
cd ferramentas && npm install && npm run recursos
```

Gera `avatares/` e `icones/`. Créditos em `CREDITOS.md`.

## Exportar

Instale os modelos de exportação da 4.8-stable em `~/.local/share/godot/export_templates/4.8.stable/` e rode:

```sh
godot --headless --path . --export-release "Windows" exportar/TudoOuMetade.exe
```

Sai um `.exe` único de 64 bits, com o PCK embutido. Há também o preset "Linux (conferência)".

O `.exe` não tem assinatura digital: na primeira vez, o Windows pode mostrar o aviso do SmartScreen. Clique em "Mais informações" e depois em "Executar assim mesmo".
