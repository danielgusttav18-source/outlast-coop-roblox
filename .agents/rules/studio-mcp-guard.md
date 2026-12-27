---
trigger: model_decision
description: "Use antes de chamar qualquer ferramenta do servidor MCP do Roblox Studio (execute_luau, playtest, search_game_tree)."
---

# Protocolo Econômico do Roblox Studio MCP

1. Comece com `list_roblox_studios` e passe explicitamente o `studio_id` em toda chamada.
2. Cheque `get_studio_state` antes de editar ou iniciar playtest. Nunca pare um playtest que você não iniciou.
3. Limite sempre o escopo de `search_game_tree` (caminho + profundidade máxima 2 ou 3) para não despejar milhares de instâncias no contexto.
4. Ao mutar o lugar com `execute_luau` (`datamodel_type = "Edit"`), agrupe mudanças em um único script envolvido por `ChangeHistoryService:TryBeginRecording` e `FinishRecording`.
5. Loteie múltiplas asserções em um único ciclo de playtest: `start_stop_play` (start) -> aguardar -> `get_console_output` -> `execute_luau` (`Server`/`Client`) -> `screen_capture` (apenas se precisar checar visual) -> `start_stop_play` (stop).
6. Sempre encerre o playtest antes de responder. Se o MCP cair (problema conhecido de desconexão a cada 5–15 min), informe o usuário para alternar o botão do servidor MCP no Studio em vez de repetir a mesma chamada em loop.
