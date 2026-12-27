---
trigger: always_on
description: Proteções ao usar o MCP do Roblox Studio
---

# Guarda do MCP do Studio

- O código-fonte vive em `src/` e é sincronizado pelo Rojo. **Nunca** edite scripts diretamente no Studio via MCP:
  as mudanças seriam sobrescritas pelo `rojo serve`. Edite os arquivos `.luau` no repositório.
- Use o MCP do Studio apenas para: inspecionar a hierarquia, ler a saída (Output), rodar playtests e criar
  assets de mapa (Parts, modelos, `Workspace.Objectives`, `Workspace.StalkerSpawn`, `Workspace.Exit`).
- Proibido via MCP sem confirmação explícita do usuário: apagar instâncias em massa, publicar o place,
  alterar configurações do jogo (Game Settings), executar código que faça requisições HTTP.
- Antes de rodar `scripts/studio_bootstrap.luau` no Studio, confirme que o place aberto é o de desenvolvimento.
- Após qualquer ação via MCP, relate exatamente o que foi alterado.
