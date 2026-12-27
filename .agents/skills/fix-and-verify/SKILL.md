---
name: fix-and-verify
description: "Diagnostica, corrige e verifica erros de Luau ou runtime no Roblox usando checagem local antes do Studio MCP. Não use para criar assets 3D ou planejamento geral."
---

# Fix and Verify (Escada Zero-Desperdício)

Siga esta ordem estrita para economizar tokens:

1. **Reprodução Estática Local**: Execute `node ./scripts/post_edit_check.mjs` no terminal.
   - Se houver erros de `selene` ou `luau-lsp`, corrija-os primeiro nos arquivos em `src/` antes de tocar no Roblox Studio.
2. **Inspeção Cirúrgica**: Leia apenas os trechos citados no stack trace ou diagnóstico. Consulte `src/shared/Config.luau` e `src/shared/Remotes.luau` apenas se houver divergência de contrato.
3. **Correção Mínima**: Aplique `edit_file` pontual mantendo `--!strict` e validação server-side. Reexecute `node ./scripts/post_edit_check.mjs` até sair com código `0`.
4. **Verificação no Studio (somente se o erro for de runtime/física/visual)**:
   - Confirme `studio_id` e estado `Edit`.
   - Rode `start_stop_play` (start), aguarde 3 segundos, leia `get_console_output`.
   - Se necessário, valide o estado via `execute_luau` em `Server` ou `Client` e faça `screen_capture`.
   - Sempre finalize com `start_stop_play` (stop).
5. **Relatório Curto**: Liste causa raiz (1 frase), diff aplicado, saída do check estático e resultado do console no playtest.
