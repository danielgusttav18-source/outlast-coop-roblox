--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Shared.Remotes)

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
type PowerRestoredListener = () -> ()

local noiseListeners: { NoiseListener } = {}
local matchStartListeners: { MatchStartListener } = {}
local powerRestoredListeners: { PowerRestoredListener } = {}

local ServerBus = {
    DamagePlayer = nil :: ((player: Player, amount: number, reason: string?) -> ())?,
    DrainPlayerSanity = nil :: ((player: Player, amount: number) -> ())?,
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
    SetStalkerPossessed = nil :: ((possessed: boolean) -> ())?,
    GetStalkerPosition = nil :: (() -> Vector3?)?,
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

function ServerBus.OnPowerRestored(listener: PowerRestoredListener)
    table.insert(powerRestoredListeners, listener)
end

function ServerBus.FirePowerRestored()
    for _, listener in powerRestoredListeners do
        task.spawn(listener)
    end
end

function ServerBus.BroadcastAudioCue(
    cueName: string,
    worldPosition: Vector3?,
    targetPlayer: Player?,
    extra: any?
)
    local net = Remotes.Get()
    if targetPlayer then
        net.AudioCue:FireClient(targetPlayer, cueName, worldPosition, extra)
    else
        net.AudioCue:FireAllClients(cueName, worldPosition, extra)
    end
end

return ServerBus
