---
trigger: always_on
description: Padrões de código Luau para o projeto
---

# Padrões Luau

- Primeira linha de todo script: `--!strict`.
- Use `local Players = game:GetService("Players")` (nunca `game.Players`).
- Tipos explícitos em parâmetros e retornos de funções públicas; use `export type` em módulos compartilhados.
- Não use `wait()`, `spawn()` ou `delay()` legados — use `task.wait`, `task.spawn`, `task.delay`.
- Desconecte `RBXScriptConnection`s quando o objeto/jogador sair (`Players.PlayerRemoving`, `Destroying`).
- RemoteEvents só são criados pelo servidor (via `Remotes.luau`); clientes usam `WaitForChild`.
- Todo `OnServerEvent` valida: `typeof` de cada argumento, faixa numérica, `NaN`, e rate limit por jogador.
- Formatação: StyLua (`stylua.toml`). Lint: selene (`selene.toml`, std `roblox`). Zero warnings.
- Nomes: `PascalCase` para serviços/módulos/tipos, `camelCase` para locais e funções, `UPPER_SNAKE` para constantes do Config.
