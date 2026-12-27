--!strict
-- =============================================================================
-- COLE AQUI SEUS IDS DE AUDIO (.mp3 / .ogg), ANIMACOES R15 E TEXTURAS PBR
-- Aceita tanto "rbxassetid://123456789" quanto apenas os numeros "123456789".
-- Campos deixados como "" sao ignorados com seguranca (sem erro no console).
-- =============================================================================

local AssetCatalog = {
    Audio = {
        -- 1. STALKER (3D posicional com eco/oclusao saindo do corpo do brutamontes)
        Stalker = {
            ChainsLoop = "", -- Loop de correntes arrastando (volume/velocidade escala com o movimento)
            BreathingLoop = "", -- Loop de respiracao pesada / gutural
            FootstepHeavy = "", -- Passo pesado unico (tocado no ritmo da caminhada/corrida)
            SpotScream = "", -- Grito / rugido quando o Stalker avista um jogador
            AttackHit = "", -- Som violento de golpe / impacto
            LockerRip = "", -- Som metalico do Stalker arrancando voce do armario

            -- Cole quantas falas reais (.mp3/.ogg) quiser (ex.: "Little pig!", risadas, provocacoes)
            VoiceLines = {
                "", -- Ex.: "rbxassetid://SEU_ID_LITTLE_PIG"
                "", -- Ex.: "rbxassetid://SEU_ID_PROVOCACAO_2"
                "", -- Ex.: "rbxassetid://SEU_ID_PROVOCACAO_3"
            },

            -- Fallback automatico: se VoiceLines acima estiver vazio, usa AudioTextToSpeech grave
            -- com eco 3D para ja testar falas no mapa antes de subir .mp3/.ogg.
            TextToSpeechFallback = {
                Enabled = true,
                VoiceId = "1", -- "1" = British male | "3" = US male #1
                Pitch = -7.5, -- Semitons (-12 a 12): bem grave e sinistro
                Speed = 0.78, -- Velocidade (0.5 a 2.0): lento e ameacador
                Volume = 2.8, -- Volume (0 a 3)
                AutoLocalize = false, -- false mantem a fala exata em ingles ("Little pig!")
                Lines = {
                    "Little pig!",
                    "Come out, little pig...",
                    "I can hear you breathing.",
                    "Nowhere to hide, little pig!",
                },
            },
        },

        -- 2. TRILHA E TENSAO (2D com crossfade automatico conforme estado da IA)
        Music = {
            AmbientDrone = "", -- Ambiente sombrio do hospicio em loop
            InvestigateTension = "", -- Trilha tensa quando o Stalker esta investigando/perto
            ChaseTheme = "", -- Trilha frenetica de perseguicao estilo Outlast
            HeartbeatLoop = "", -- Batimento cardiaco quando o Stalker chega perto ou voce cai (Downed)
            ChaseStinger = "", -- Acorde agudo de susto no segundo em que o Stalker te ve
        },

        -- 3. MUNDO E OBJETOS (3D posicional com oclusao acustica)
        World = {
            DoorCreak = "", -- Porta pesada abrindo/fechando
            DoorBash = "", -- Stalker arrombando porta
            LockerEnter = "", -- Entrando e fechando porta metalica do armario
            LockerExit = "", -- Saindo do armario
            GeneratorInstall = "", -- Instalando fusivel / faisca eletrica
            GeneratorHumLoop = "", -- Zumbido do gerador ligado
            ExitGateAlarm = "", -- Sirene / destrava do portao de saida
            FusePickup = "", -- Som de pegar fusivel
            BatteryPickup = "", -- Som de pegar pilha
        },

        -- 4. FILMADORA E JOGADOR (2D na tela / camera)
        Player = {
            NightVisionOn = "", -- Clique + zumbido infravermelho ligando
            NightVisionOff = "", -- Visao noturna desligando
            NightVisionHumLoop = "", -- Chiado eletrico sutil enquanto NV esta ligada
            BatteryReload = "", -- Troca de pilha da filmadora
            CamcorderStaticLoop = "", -- Estatica quando o Stalker se aproxima
            DistractionWhistle = "", -- Assobio / barulho de distracao (tecla G)
            DownedImpact = "", -- Som ao cair ferido
            RevivedCue = "", -- Som ao ser reanimado por aliado
        },
    },

    -- Volumes padrao (ajuste livremente)
    Volumes = {
        AmbientDrone = 0.40,
        InvestigateTension = 0.55,
        ChaseTheme = 0.78,
        HeartbeatMax = 0.85,
        NightVisionHum = 0.22,
        CamcorderStaticMax = 0.45,
        ChainsMax = 1.15,
        BreathingMax = 0.80,
        FootstepHeavy = 1.10,
        VoiceLine = 1.65,
        WorldSfx = 1.10,
        PlayerSfx = 0.75,
    },

    -- 5. ANIMACOES R15 DO STALKER (Mixamo / Studio / generate_animation)
    -- Se preencher ao menos Walk ou Chase, o jogo troca do animador procedural para suas animacoes reais.
    Animations = {
        Stalker = {
            Idle = "",
            Walk = "",
            Chase = "",
            Attack = "",
            DoorBash = "",
        },
    },

    -- 6. PRESETS PBR OPCIONAIS (aplicados em MeshParts pelo script scripts/apply_imported_assets.luau no modo Edit)
    -- Dica: modelos .fbx/.glb importados pelo 3D Importer JA vem com SurfaceAppearance proprio.
    -- Use esta tabela apenas se importar malhas sem textura e quiser aplicar mapas PBR por ID no modo Edit.
    PBRPresets = {
        -- Exemplo:
        -- Stalker = {
        --     ColorMap = "",
        --     NormalMap = "",
        --     RoughnessMap = "",
        --     MetalnessMap = "",
        -- },
        Stalker = { ColorMap = "", NormalMap = "", RoughnessMap = "", MetalnessMap = "" },
        HorrorDoor = { ColorMap = "", NormalMap = "", RoughnessMap = "", MetalnessMap = "" },
        HidingSpot = { ColorMap = "", NormalMap = "", RoughnessMap = "", MetalnessMap = "" },
        Generator = { ColorMap = "", NormalMap = "", RoughnessMap = "", MetalnessMap = "" },
    },

    -- Altura alvo em studs ao substituir o Stalker por um .fbx/.glb importado (portas tem 9 studs)
    StalkerTargetHeight = 7.4,
}

function AssetCatalog.NormalizeId(raw: string?): string
    if typeof(raw) ~= "string" then
        return ""
    end
    local trimmed = string.match(raw, "^%s*(.-)%s*$") or ""
    if trimmed == "" then
        return ""
    end
    if string.match(trimmed, "^%d+$") then
        return "rbxassetid://" .. trimmed
    end
    return trimmed
end

function AssetCatalog.GetValidVoiceLines(): { string }
    local list: { string } = {}
    for _, raw in AssetCatalog.Audio.Stalker.VoiceLines do
        local norm = AssetCatalog.NormalizeId(raw)
        if norm ~= "" then
            table.insert(list, norm)
        end
    end
    return list
end

return AssetCatalog
