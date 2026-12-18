# Tudo ou Metade

Jogo de perguntas para Windows, feito em Godot. A especificação completa está em `CLAUDE.md`.

## Versão da Godot

Godot **4.8-stable** (padrão, sem .NET).

## Testes

```sh
godot --headless --path . --import
godot --headless --path . --script res://testes/rodar_testes.gd
```

O segundo comando termina com código 1 se algum teste falhar.

## Banco de perguntas

```sh
python3 ferramentas/validar_banco.py
```

Valida `dados/perguntas.json` (ou o caminho passado), mostra a contagem por nível e tema e termina com código 1 se houver erro.

## Avatares e ícones

```sh
cd ferramentas && npm install && npm run recursos
```

Gera `avatares/` e `icones/`. Créditos e licenças em `CREDITOS.md`.
