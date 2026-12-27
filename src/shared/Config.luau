--!strict

local Config = {
    -- Partida e Matchmaking (2 a 4 jogadores)
    MIN_PLAYERS = 2,
    MAX_PLAYERS = 4,
    LOBBY_COUNTDOWN = 8,
    -- Substitua pelo PlaceId do subplace da partida ao publicar; 0 inicia na mesma place (ideal para testes no Studio)
    GAME_PLACE_ID = 0,

    -- Movimento e Stamina
    WALK_SPEED = 11,
    CROUCH_SPEED = 6,
    SPRINT_SPEED = 19,
    DOWNED_SPEED = 4,
    MAX_STAMINA = 100,
    STAMINA_DRAIN_PER_SEC = 24,
    STAMINA_REGEN_PER_SEC = 14,
    STAMINA_EXHAUST_THRESHOLD = 18,

    -- Filmadora e Visão Noturna
    BATTERY_MAX = 100,
    BATTERY_START = 85,
    SPARE_BATTERIES_START = 1,
    MAX_SPARE_BATTERIES = 4,
    NV_DRAIN_PER_SEC = 2.6,
    BATTERY_REFILL_AMOUNT = 55,
    DEFAULT_FOV = 72,
    ZOOM_FOV = 36,

    -- Saúde, Downed e Revive
    MAX_HEALTH = 100,
    BLEEDOUT_SECONDS = 45,
    REVIVE_HOLD_SECONDS = 4.0,
    REVIVE_MAX_DISTANCE = 9,
    REVIVE_RESTORE_HEALTH = 45,

    -- Objetivos Co-op
    FUSES_REQUIRED = 3,
    GENERATOR_HOLD_SECONDS = 3.5,
    INTERACT_MAX_DISTANCE = 10,

    -- Raios de Ruído (em studs) percebidos pelo Stalker
    NOISE_RADIUS = {
        Walk = 12,
        Sprint = 36,
        Door = 28,
        DoorSlam = 44,
        Generator = 50,
        VoiceMin = 18,
        VoiceMax = 52,
        Distraction = 40,
    },

    -- Voz / Microfone (Cliente -> Servidor)
    VOICE_RMS_THRESHOLD = 0.08,
    VOICE_SEND_INTERVAL = 0.25,

    -- Parâmetros da IA Stalker
    STALKER = {
        PatrolSpeed = 9.5,
        InvestigateSpeed = 13.5,
        ChaseSpeed = 17.6,
        VisionRange = 58,
        CrouchVisionRange = 36,
        VisionHalfAngleCos = math.cos(math.rad(42)), -- Cone total de 84 graus
        AttackRange = 5.4,
        AttackDamage = 55,
        AttackCooldown = 2.2,
        LoseSightSeconds = 5.5,
        InvestigateWaitSeconds = 4.0,
        WaypointReachRadius = 3.4,
        PathRecomputeInterval = 0.45,
        ProximityStaticRange = 48,
        LockerCheckSightWindow = 3.0, -- Se entrou no armário até 3s após ser visto, o Stalker sabe
    },

    -- Tags padronizadas do CollectionService
    TAGS = {
        Fuse = "ObjectiveFuse",
        Generator = "Generator",
        ExitGate = "ExitGate",
        HidingSpot = "HidingSpot",
        Door = "HorrorDoor",
        Battery = "BatteryPickup",
        PatrolNode = "PatrolNode",
        LobbyZone = "LobbyZone",
    },
}

return table.freeze(Config)
