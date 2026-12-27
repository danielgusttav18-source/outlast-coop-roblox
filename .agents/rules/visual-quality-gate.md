---
trigger: always_on
description: "Proibe monstros/moveis de primitivas, exige ferramentas 3D reais do MCP, PBR MaterialVariant e prova visual."
---

# Gate de Qualidade Visual 3D (INVIOLÁVEL)

## 1. PROIBIÇÃO DE ESCULTURA COM PRIMITIVAS
- NUNCA monte personagens/monstros (Stalker), cadeiras de rodas, macas hospitalares, armários de vidro, portas detalhadas, geradores ou móveis empilhando `Part`, `Ball` ou `Cylinder` via Luau.
- Para **personagem/monstro R15** (`Workspace.Stalker`): use `generate_avatar` (ou `search_asset` + `insert_asset` de rig R15 real).
- Para **móveis e props realistas** (maca, cadeira de rodas, armário de vidro, gaveteiro, porta pesada, gerador diesel, caldeira, armário metálico): use `generate_mesh` (Roblox Cube) ou `search_asset` + `insert_asset` (sempre removendo TODOS os `Script`/`LocalScript`/`ModuleScript` internos de assets da Creator Store).
- Para **pisos, paredes e tetos**: use `generate_material` para criar `MaterialVariant` PBR real em `MaterialService` e aplique `BasePart.Material` + `BasePart.MaterialVariant`.

## 2. PROMPTS SEGUROS PARA MODERAÇÃO DA ROBLOX
- Ao chamar `generate_avatar` ou `generate_mesh`, NUNCA use palavras de gore explícito (`blood`, `gore`, `mutilated`, `corpse`, `naked`, `guts`).
- Use vocabulário sombrio/industrial aprovado: `heavy-set scarred asylum brute`, `weathered`, `grimy`, `rusted iron shackles`, `peeling hospital paint`, `vintage stainless steel medical gurney`, `aged rusty wheelchair`.

## 3. ENCAIXE EXATO EM SOCKETS (PROIBIDO INVENTAR COORDENADAS)
- Nunca mova paredes, escadas ou portas no improviso.
- Todo móvel 3D gerado/inserido deve ser escalado e encaixado exatamente no `CFrame` e `Size` dos marcadores `SocketBounds` (em `OutlastAsylumMap.Furniture`) ou `DoorSocket` (dentro de cada `HorrorDoor`), mantendo a base encostada no piso (`Y` exato).
- Em `SearchableDrawer` e `GlassCabinet`, preserve `SlideBase`/`DoorHinge`, `ProximityPrompt` e a pasta `HiddenLoot` com os itens dentro.

## 4. VERIFICAÇÃO OBRIGATÓRIA
- Depois de alterar mapa, PBR ou 3D, SEMPRE rode `scripts/audit_map_geometry.luau` em `Edit` e tire `screen_capture` mirando os alvos alterados antes de responder.
