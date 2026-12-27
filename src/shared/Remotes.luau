--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

export type RemoteMap = {
    -- Confiáveis (RemoteEvent)
    ToggleDeathState: RemoteEvent,
    MatchStateChanged: RemoteEvent,
    HidingStateChanged: RemoteEvent,
    ToggleNightVision: RemoteEvent,
    BatteryUpdated: RemoteEvent,
    PlayerStatusChanged: RemoteEvent,
    InteractRequest: RemoteEvent,
    StalkerEventFx: RemoteEvent,
    SafePromptOpened: RemoteEvent,
    SafeUnlockRequest: RemoteEvent,
    WalriderStateChanged: RemoteEvent,
    AudioCue: RemoteEvent,

    -- Alta frequência / Telemetria (UnreliableRemoteEvent)
    NoiseTelemetry: UnreliableRemoteEvent,
    StalkerProximity: UnreliableRemoteEvent,
}

local cachedRemotes: RemoteMap? = nil

local function getOrCreateFolder(): Folder
    local existing = ReplicatedStorage:FindFirstChild("Net")
    if existing and existing:IsA("Folder") then
        return existing
    end

    if RunService:IsServer() then
        local folder = Instance.new("Folder")
        folder.Name = "Net"
        folder.Parent = ReplicatedStorage
        return folder
    end

    return ReplicatedStorage:WaitForChild("Net") :: Folder
end

local function ensureReliable(folder: Folder, name: string): RemoteEvent
    local found = folder:FindFirstChild(name)
    if found and found:IsA("RemoteEvent") then
        return found
    end
    if RunService:IsServer() then
        local inst = Instance.new("RemoteEvent")
        inst.Name = name
        inst.Parent = folder
        return inst
    end
    return folder:WaitForChild(name) :: RemoteEvent
end

local function ensureUnreliable(folder: Folder, name: string): UnreliableRemoteEvent
    local found = folder:FindFirstChild(name)
    if found and found:IsA("UnreliableRemoteEvent") then
        return found
    end
    if RunService:IsServer() then
        local inst = Instance.new("UnreliableRemoteEvent")
        inst.Name = name
        inst.Parent = folder
        return inst
    end
    return folder:WaitForChild(name) :: UnreliableRemoteEvent
end

local Remotes = {}

function Remotes.Get(): RemoteMap
    if cachedRemotes then
        return cachedRemotes
    end

    local folder = getOrCreateFolder()
    local map: RemoteMap = {
        ToggleDeathState = ensureReliable(folder, "ToggleDeathState"),
        MatchStateChanged = ensureReliable(folder, "MatchStateChanged"),
        HidingStateChanged = ensureReliable(folder, "HidingStateChanged"),
        ToggleNightVision = ensureReliable(folder, "ToggleNightVision"),
        BatteryUpdated = ensureReliable(folder, "BatteryUpdated"),
        PlayerStatusChanged = ensureReliable(folder, "PlayerStatusChanged"),
        InteractRequest = ensureReliable(folder, "InteractRequest"),
        StalkerEventFx = ensureReliable(folder, "StalkerEventFx"),
        SafePromptOpened = ensureReliable(folder, "SafePromptOpened"),
        SafeUnlockRequest = ensureReliable(folder, "SafeUnlockRequest"),
        WalriderStateChanged = ensureReliable(folder, "WalriderStateChanged"),
        AudioCue = ensureReliable(folder, "AudioCue"),
        NoiseTelemetry = ensureUnreliable(folder, "NoiseTelemetry"),
        StalkerProximity = ensureUnreliable(folder, "StalkerProximity"),
    }

    cachedRemotes = map
    return map
end

return Remotes
