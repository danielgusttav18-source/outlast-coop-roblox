--!strict

local Config = {
    -- Partida e Matchmaking (2 a 4 jogadores)
    MIN_PLAYERS = 2,
    MAX_PLAYERS = 4,
    LOBBY_COUNTDOWN = 8,
    GAME_PLACE_ID = 0,

    -- Movimento e Stamina
    WALK_SPEED = 11.5,
    CROUCH_SPEED = 6.2,
    SPRINT_SPEED = 19.5,
    DOWNED_SPEED = 4.2,
    MAX_STAMINA = 100,
    STAMINA_DRAIN_PER_SEC = 22,
    STAMINA_REGEN_PER_SEC = 15,
    STAMINA_EXHAUST_THRESHOLD = 18,

    -- Filmadora, Lanterna e Visão Noturna
    BATTERY_MAX = 100,
    BATTERY_START = 90,
    SPARE_BATTERIES_START = 2,
    MAX_SPARE_BATTERIES = 6,
    NV_DRAIN_PER_SEC = 2.2,
    BATTERY_REFILL_AMOUNT = 55,
    DEFAULT_FOV = 72,
    ZOOM_FOV = 34,

    -- Saúde, Bandana (Cura), Sanidade e Remédios
    MAX_HEALTH = 100,
    BLEEDOUT_SECONDS = 45,
    REVIVE_HOLD_SECONDS = 4.0,
    REVIVE_MAX_DISTANCE = 9,
    REVIVE_RESTORE_HEALTH = 50,
    BANDAGE_HEAL_AMOUNT = 50,
    MAX_BANDAGES = 4,
    START_BANDAGES = 1,

    MAX_SANITY = 100,
    SANITY_DRAIN_DARK_PER_SEC = 0.55,
    SANITY_DRAIN_NEAR_MONSTER_PER_SEC = 2.8,
    SANITY_REGEN_SAFE_PER_SEC = 0.4,
    MEDICINE_RESTORE_SANITY = 60,
    MAX_MEDICINES = 4,
    START_MEDICINES = 1,

    -- Objetivos Co-op & Cofres
    FUSES_REQUIRED = 5,
    GENERATOR_HOLD_SECONDS = 3.2,
    INTERACT_MAX_DISTANCE = 10,
    SAFE_CODES = {
        GatehouseSafe = "0419",
        DirectorSafe = "1973",
        MorgueSafe = "6614",
    },

    -- Raios de Ruído (em studs) percebidos pelo Stalker
    NOISE_RADIUS = {
        Walk = 14,
        Sprint = 42,
        Door = 32,
        DoorSlam = 50,
        Generator = 75,
        VoiceMin = 20,
        VoiceMax = 56,
        Distraction = 46,
    },

    -- Voz / Microfone (Cliente -> Servidor)
    VOICE_RMS_THRESHOLD = 0.08,
    VOICE_SEND_INTERVAL = 0.25,

    -- Parâmetros da IA do Gordão (Chris Walker)
    STALKER = {
        PatrolSpeed = 10.2,
        InvestigateSpeed = 14.0,
        ChaseSpeed = 17.8,
        VisionRange = 64,
        CrouchVisionRange = 38,
        VisionHalfAngleCos = math.cos(math.rad(48)),
        AttackRange = 5.8,
        AttackDamage = 45,
        AttackCooldown = 2.0,
        LoseSightSeconds = 6.5,
        InvestigateWaitSeconds = 4.5,
        WaypointReachRadius = 3.6,
        PathRecomputeInterval = 0.4,
        ProximityStaticRange = 54,
        LockerCheckSightWindow = 3.5,
        CalloutCooldown = 8.5,
    },

    -- Parâmetros do Walrider (Chefe da Fuga Final)
    WALRIDER = {
        FloatSpeed = 19.5,
        ChaseRange = 90,
        AttackRange = 6.2,
        AttackDamage = 40,
        AttackCooldown = 1.8,
    },

    -- Áudio (cole aqui seus Asset IDs do Roblox Creator Store / áudios enviados no Studio)
    -- Ex: "rbxassetid://SEU_ID_AQUI" — vazio ("") fica silencioso até você escolher o som real
    AUDIO = {
        AmbientHorror = "", -- Trilha ambiente sombria estilo Outlast
        ChaseMusic = "", -- Música de perseguição tensa estilo Outlast
        Rain = "", -- Som de chuva noturna
        Thunder = "", -- Trovão
        Heartbeat = "", -- Batimento cardíaco
        ChainDrag = "", -- Correntes arrastando no chão
        LittlePigVoice = "", -- Áudio real da voz "Little pig!" (toca em 3D saindo da cabeça do Gordão)
        CamcorderClick = "", -- Clique de ligar/desligar filmadora
    },

    -- Tags padronizadas do CollectionService
    TAGS = {
        Fuse = "ObjectiveFuse",
        Generator = "Generator",
        ExitGate = "ExitGate",
        HidingSpot = "HidingSpot",
        Door = "HorrorDoor",
        Battery = "BatteryPickup",
        Medicine = "MedicinePickup",
        Bandage = "BandagePickup",
        Safe = "HorrorSafe",
        PatrolNode = "PatrolNode",
        LobbyZone = "LobbyZone",
        StoryNPC = "StoryNPC",
        FlickerLamp = "FlickerLamp",
        OccultProp = "OccultProp",
        SqueezeGap = "SqueezeGap",
    },
}

return table.freeze(Config)
