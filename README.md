# Tudo ou Metade

Jogo de perguntas para jogar entre amigos no Windows, feito em Godot. São dois modos: o normal, com 10 perguntas, e o difícil, com 20. A escada de prêmios vai até R$ 1 milhão e há quatro ajudas. Quem erra leva metade do que juntou.

## Baixar a demo

Baixe `TudoOuMetade-demo.zip` na página [Releases](https://github.com/Kaikeeksr/joguinho/releases/latest), descompacte e abra `TudoOuMetade.exe`. Não precisa instalar nada.

O `.exe` não tem assinatura digital. Por isso, na primeira vez o Windows pode mostrar o aviso do SmartScreen: clique em "Mais informações" e depois em "Executar assim mesmo".

## Fotos

| | |
|---|---|
| ![Início](docs/capturas/inicio.jpg) | ![Pergunta no nível fácil](docs/capturas/jogo-facil.jpg) |
| ![Pergunta no nível médio](docs/capturas/jogo-medio.jpg) | ![Pergunta do milhão](docs/capturas/jogo-milhao.jpg) |
| ![Ajuda Cartas](docs/capturas/cartas.jpg) | ![Ajuda Placas](docs/capturas/placas.jpg) |
| ![Escada de prêmios](docs/capturas/escada.jpg) | ![Novo perfil](docs/capturas/perfil.jpg) |

![R$ 1 milhão](docs/capturas/ganhou.jpg)

## Desenvolvimento

A especificação completa está em `CLAUDE.md`. O jogo usa **Godot 4.8-stable** (padrão, sem .NET).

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

Para publicar uma nova demo, compacte o `.exe` num zip e anexe-o a uma release no GitHub.
