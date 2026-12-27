---
trigger: glob
globs: "src/**/*.luau, scripts/**/*.luau"
description: "Padrões Luau strict, segurança server-authoritative e APIs Roblox 2026."
---

# Padrões Luau & Roblox 2026

## Tipagem e Qualidade
- Todo arquivo deve iniciar com `--!strict`.
- Use `task.wait`, `task.spawn`, `task.delay` (nunca `wait`, `spawn`, `delay`).
- Use `workspace:Raycast` (nunca APIs depreciadas de raycast).

## APIs Proibidas (Depreciadas) vs. Substitutos Obrigatórios
- PROIBIDO: `TeleportService:ReserveServer`, `ReserveServerAsync`, `TeleportToPrivateServer`, `ReservedServerAccessCode`, `ShouldReserveServer`. USE: `HttpService:GenerateGUID(false)` + `TeleportOptions.ReservedServerId` + `TeleportService:TeleportAsync`.
- PROIBIDO: `Lighting.Technology` e tentar alterar `LightingStyle` ou `PrioritizeLightingQuality` em runtime (não são scriptáveis; oriente ajuste no painel Properties do Studio).
- PROIBIDO: `AudioPlayer.AssetId`. USE: `AudioPlayer.Asset`.
- PROIBIDO: `ContextActionService:BindAction` para novos controles. USE: Input Action System (`InputContext`, `InputAction`, `InputBinding`).

## Segurança e Redes
- Trate TODO dado vindo do cliente como malicioso: valide tipos, limites numéricos (rejeite `NaN`/`math.huge`), cooldowns e distância no servidor.
- Em `ProximityPrompt`, revalide distância e duração real do hold no servidor (`PromptButtonHoldBegan` não tem checagem de distância automática).
- `AudioAnalyzer.RmsLevel` e `PeakLevel` são sempre `0` no servidor; leia no cliente com `SpectrumEnabled = false` e envie pulso limitado via `UnreliableRemoteEvent` (< 1000 bytes).
- Compatibilidade com `StreamingEnabled`: modelos interativos usam `ModelStreamingMode = Atomic`; nunca assuma que uma referência de `Instance` enviada por Remote já existe no cliente.

## IA Sem Travamento (Zero Stutter)
- Aplique `:SetNetworkOwner(nil)` nas `BasePart`s do NPC Stalker.
- Nunca bloqueie em `Humanoid.MoveToFinished:Wait()` entre waypoints; avance por verificação de distância horizontal.
