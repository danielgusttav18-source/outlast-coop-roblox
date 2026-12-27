--!strict

export type NoiseEvent = {
    Position: Vector3,
    Radius: number,
    Kind: string,
    SourcePlayer: Player?,
    Timestamp: number,
}

export type HideInfo = {
    IsHidden: boolean,
    SpotModel: Model?,
    EnteredAt: number,
    EnteredInSight: boolean,
}

type NoiseListener = (event: NoiseEvent) -> ()
type MatchStartListener = () -> ()

local noiseListeners: { NoiseListener } = {}
local matchStartListeners: { MatchStartListener } = {}

local ServerBus = {
    DamagePlayer = nil :: ((player: Player, amount: number, reason: string?) -> ())?,
    ForceExitLocker = nil :: ((player: Player, pulledByStalker: boolean) -> ())?,
    GetHideInfo = nil :: ((player: Player) -> HideInfo)?,
    MarkPlayerSpotted = nil :: ((player: Player) -> ())?,
    WasRecentlySpotted = nil :: ((player: Player, windowSeconds: number) -> boolean)?,
    IsPlayerAlive = nil :: ((player: Player) -> boolean)?,
    IsPlayerDowned = nil :: ((player: Player) -> boolean)?,
    OpenDoorByAI = nil :: ((doorModel: Model) -> ())?,
    UpdateVoiceIsolation = nil :: (() -> ())?,
    GetAliveAndActivePlayers = nil :: (() -> { Player })?,
    OnPlayerDied = nil :: ((player: Player) -> ())?,
}

function ServerBus.OnNoise(listener: NoiseListener)
    table.insert(noiseListeners, listener)
end

function ServerBus.EmitNoise(position: Vector3, radius: number, kind: string, sourcePlayer: Player?)
    local payload: NoiseEvent = {
        Position = position,
        Radius = radius,
        Kind = kind,
        SourcePlayer = sourcePlayer,
        Timestamp = os.clock(),
    }
    for _, listener in noiseListeners do
        task.spawn(listener, payload)
    end
end

function ServerBus.OnMatchStart(listener: MatchStartListener)
    table.insert(matchStartListeners, listener)
end

function ServerBus.FireMatchStart()
    for _, listener in matchStartListeners do
        task.spawn(listener)
    end
end

return ServerBus
