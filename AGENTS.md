# AGENTS.md — outlast-coop-roblox

Jogo de terror cooperativo (2–4 jogadores) estilo Outlast para Roblox, escrito em Luau `--!strict`
e sincronizado com Rojo. Este arquivo é a fonte de verdade para agentes (Google Antigravity).

## Arquitetura
- `src/shared` → `ReplicatedStorage.Shared`: `Config` (constantes de jogo), `Remotes` (RemoteEvents tipados).
- `src/server` → `ServerScriptService.Server`:
  - `ServerBus` (ModuleScript): barramento de eventos e estado de partida compartilhado entre serviços.
  - `MatchLobbyService`: lobby, contagem regressiva, início/fim de partida.
  - `GameLoopAndObjectives`: objetivos (geradores/chaves), saída, condição de vitória/derrota.
  - `PlayerStateService`: vida, ferido/derrubado/reviver/morto, espectador.
  - `StalkerAIService`: IA do perseguidor (patrulha → investigar ruído → caçar), PathfindingService.
  - `VoiceAndAudioService`: valida relatos de ruído/voz dos clientes e alimenta a IA.
- `src/client` → `StarterPlayer.StarterPlayerScripts.Client`:
  - `FirstPersonCameraAndMovement`: câmera em 1ª pessoa, corrida com stamina, agachar, bob.
  - `CamcorderController`: câmera filmadora com visão noturna e bateria.
  - `VoiceNoiseReporter`: mede volume de voz / ações barulhentas e reporta ao servidor.

## Regras invioláveis
1. Todo arquivo Luau começa com `--!strict`. Sem `any` implícito em APIs públicas.
2. **O servidor é autoritativo.** Nunca confie em valores do cliente: valide tipo, faixa e taxa (rate limit).
3. Constantes de design ficam em `Config.luau`; nada de números mágicos espalhados.
4. Depois de **qualquer** edição em `src/`, rode `node scripts/post_edit_check.mjs` (também executado pelo hook).
5. Siga `.agents/rules/luau-standards.md` e `.agents/rules/studio-mcp-guard.md`.

## Comandos
```bash
rokit install                       # instala rojo, selene, stylua, luau-lsp fixados
stylua --check src                  # formatação
selene src                          # lint
rojo sourcemap default.project.json -o sourcemap.json
luau-lsp analyze --definitions=types/globalTypes.d.luau --sourcemap=sourcemap.json src
rojo build default.project.json -o build/game.rbxl
rojo serve                          # sincronizar com o Studio
```

## Fluxo para tarefas
Use a skill `.agents/skills/fix-and-verify` para corrigir erros: reproduzir → corrigir mínimo → verificar.
