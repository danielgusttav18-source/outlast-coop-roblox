# Outlast Co-op Horror (Roblox 2–4 Jogadores)

Jogo de terror cooperativo estilo *Outlast* para 2 a 4 jogadores no Roblox, escrito em **Luau `--!strict`**, sincronizado via **Rojo** e preparado para desenvolvimento com **Google Antigravity 2.0 + Roblox Studio MCP**.

## Sistemas Inclusos
- **Stalker Brutamontes ("Gordão" estilo Chris Walker):** rig articulado via `Motor6D` com tronco largo, cicatrizes, olhos brilhantes no escuro, algemas com correntes nos pulsos, animador procedural 60 FPS (`StalkerAnimator.client.luau`) e tremor de câmera nas pisadas próximas.
- **IA Stalker Reativa (`StalkerAIService`):** patrulha, investigação de ruídos (corrida, portas, gerador, assobio e microfone), perseguição sem travamentos (`SetNetworkOwner(nil)`), arrombamento automático de portas e emboscada em armários (`CheckLocker`).
- **Filmadora & Visão Noturna (`CamcorderController`):** lente infravermelha verde, bateria com dreno no servidor, pilhas extras (`R`), zoom suave (`RMB`), HUD com REC/timecode e interferência estática por proximidade do Stalker.
- **1ª Pessoa & Movimento (`FirstPersonCameraAndMovement`):** corpo visível, stamina, corrida (`Shift`), agachar (`C`/`Ctrl`), inclinar lateral anti-wallclip (`Z`/`X`), olhar para trás (`Q`), assobio de distração (`G`) e esconderijo em armários (`E`/`Space`).
- **Co-op, Downed/Revive & Voz Espacial (`PlayerStateService`, `GameLoopAndObjectives`, `VoiceAndAudioService`, `MatchLobbyService`):** coletar 3 fusíveis, ligar o gerador e escapar pelo portão; sangramento/reanimação; isolamento de chat de voz para jogadores mortos; e matchmaking com servidor reservado (`TeleportAsync` + `ReservedServerId`).

## Como Rodar no Roblox Studio

### 1. Instalar a toolchain local
```bash
rokit install
selene generate-roblox-std
node ./scripts/post_edit_check.mjs
```

### 2. Conectar via Rojo
1. Abra uma place nova no Roblox Studio e salve-a uma vez.
2. No terminal, execute:
   ```bash
   rojo serve
   ```
3. Clique em **Connect** no plugin do Rojo dentro do Studio.

### 3. Montar o mapa e o Stalker Brutamontes
Execute `scripts/studio_bootstrap.luau` uma única vez no modo **Edit** (pela Command Bar do Studio ou via Studio MCP `execute_luau`).

### 4. Propriedades manuais obrigatórias no Explorer do Studio
| Serviço | Propriedade | Valor |
| --- | --- | --- |
| `Lighting` | `LightingStyle` / `PrioritizeLightingQuality` | `Realistic` / `true` |
| `Workspace` | `StreamingEnabled` / `ModelStreamingBehavior` / `StreamingIntegrityMode` | `true` / `Improved` / `PauseOutsideLoadedArea` |
| `Workspace` | `PlayerScriptsUseInputActionSystem` | `Enabled` |
| `VoiceChatService` | `UseAudioApi` | `Enabled` |
| `StarterPlayer` | `CameraMode` / `EnableMouseLockOption` | `LockFirstPerson` / `false` |
| `SoundService` | `AcousticSimulationEnabled` | `true` |

Depois disso, clique em **Play** (ou **Local Server — 2 Players**) e jogue!
