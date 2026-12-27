---
description: "Arquitetura core e regras invioláveis do jogo de terror co-op Roblox (Rojo + Studio MCP)."
---

# Outlast Co-op Horror (Roblox 2–4 Jogadores)

## Divisão Estrita de Ferramentas (NÃO VIOLE)
- **Código Luau (`src/**/*.luau`)**: Edite EXCLUSIVAMENTE no disco. O Rojo sincroniza para o Studio. NUNCA use `multi_edit` do Studio MCP em scripts sob `src/` (o Rojo sobrescreverá).
- **Studio MCP (`Roblox_Studio`)**: Use APENAS para inspecionar árvore 3D (`search_game_tree` com profundidade limitada), criar/ajustar instâncias no mapa (`execute_luau` em `Edit`), rodar playtest (`start_stop_play`), ler erros (`get_console_output`) e capturar tela (`screen_capture`).
- **Validação antes de testar**: Rode `node ./scripts/post_edit_check.mjs` antes de abrir playtest no Studio.

## Mapa do Projeto
- `src/shared/Config.luau`: Único arquivo de constantes e balanceamento.
- `src/shared/Remotes.luau`: Contratos de `RemoteEvent` e `UnreliableRemoteEvent`.
- `src/server/`: Lógica autoritativa em `ServerScriptService.GameServer` (Lobby, Objetivos, Estados/Armários/Portas, IA Stalker, Voz/Áudio). Nunca mova segredos ou lógica de servidor para `ReplicatedStorage`.
- `src/client/`: Scripts em `StarterPlayerScripts.GameClient` (1ª Pessoa/Movimento/Input, Filmadora/Visão Noturna, Sensor de Microfone, Animador Procedural do Stalker).
- `scripts/studio_bootstrap.luau`: Script one-shot para montar o mapa graybox, efeitos e o Stalker Brutamontes articulado no contexto `Edit`.

## Regras de Economia de Tokens
- Leia apenas os arquivos diretamente envolvidos no erro ou tarefa.
- Não reescreva arquivos inteiros se um `edit_file` cirúrgico resolver.
- Ao concluir uma tarefa, reporte: arquivos alterados, resultado do check estático e evidência do console/playtest.
