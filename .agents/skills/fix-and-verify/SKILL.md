---
name: fix-and-verify
description: Corrige erros de build/lint/tipos/runtime em scripts Luau e verifica com a toolchain fixada. Use quando algo quebrar ou após editar src/.
---

# Fix and Verify

1. **Reproduzir**: rode `node scripts/post_edit_check.mjs` e copie o erro exato (arquivo:linha).
   Para erros de runtime, peça a saída do Output do Studio (via MCP, apenas leitura).
2. **Localizar**: leia o arquivo afetado inteiro antes de editar. Verifique quem o requer (`grep -rn "require" src`).
3. **Corrigir o mínimo**: altere só o necessário; mantenha `--!strict`; não silencie o analisador com `any`
   ou casts `:: any` salvo quando a API do Roblox exigir, e comente o motivo.
4. **Verificar**, em ordem:
   - `stylua src` (formatar) e `stylua --check src`
   - `selene src`
   - `rojo sourcemap default.project.json -o sourcemap.json`
   - `luau-lsp analyze --definitions=types/globalTypes.d.luau --sourcemap=sourcemap.json src`
   - `rojo build default.project.json -o build/game.rbxl`
5. **Relatar**: liste arquivos alterados, a causa raiz e a saída final dos comandos. Nunca declare sucesso sem
   ter rodado os comandos.
