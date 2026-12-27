--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ServerBus = require(script.Parent.ServerBus)

local net = Remotes.Get()
local lastTelemetryAt: { [Player]: number } = {}

pcall(function()
    SoundService.AcousticSimulationEnabled = true
end)

local function updateVoiceIsolation()
    local aliveIds: { number } = {}
    local deadIds: { number } = {}

    for _, player in Players:GetPlayers() do
        local alive = if ServerBus.IsPlayerAlive then ServerBus.IsPlayerAlive(player) else true
        if alive then
            table.insert(aliveIds, player.UserId)
        else
            table.insert(deadIds, player.UserId)
        end
    end

    for _, player in Players:GetPlayers() do
        local audioIn = player:FindFirstChildOfClass("AudioDeviceInput")
        if not audioIn then
            continue
        end
        local alive = if ServerBus.IsPlayerAlive then ServerBus.IsPlayerAlive(player) else true
        audioIn.AccessType = Enum.AccessModifierType.Allow
        if alive then
            local everyone: { number } = {}
            for _, id in aliveIds do
                table.insert(everyone, id)
            end
            for _, id in deadIds do
                table.insert(everyone, id)
            end
            audioIn:SetUserIdAccessList(everyone)
        else
            audioIn:SetUserIdAccessList(deadIds)
        end
    end
end

ServerBus.UpdateVoiceIsolation = updateVoiceIsolation

local function onPlayerAdded(player: Player)
    player.ChildAdded:Connect(function(child: Instance)
        if child:IsA("AudioDeviceInput") then
            task.defer(updateVoiceIsolation)
        end
    end)
    task.delay(1.5, updateVoiceIsolation)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, existingPlayer in Players:GetPlayers() do
    task.spawn(onPlayerAdded, existingPlayer)
end

Players.PlayerRemoving:Connect(function(player: Player)
    lastTelemetryAt[player] = nil
    task.defer(updateVoiceIsolation)
end)

net.NoiseTelemetry.OnServerEvent:Connect(function(player: Player, kind: unknown, level: unknown)
    if typeof(kind) ~= "string" or typeof(level) ~= "number" then
        return
    end
    if level ~= level or level == math.huge or level == -math.huge then
        return
    end

    local now = os.clock()
    if (now - (lastTelemetryAt[player] or 0)) < 0.18 then
        return
    end
    lastTelemetryAt[player] = now

    if ServerBus.IsPlayerAlive and not ServerBus.IsPlayerAlive(player) then
        return
    end

    local char = player.Character
    local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
    if not root or not root:IsA("BasePart") then
        return
    end

    local clampedLevel = math.clamp(level, 0, 1)
    if kind == "Voice" then
        local radius = Config.NOISE_RADIUS.VoiceMin
            + (Config.NOISE_RADIUS.VoiceMax - Config.NOISE_RADIUS.VoiceMin) * clampedLevel
        ServerBus.EmitNoise(root.Position, radius, "Voice", player)
    elseif kind == "SprintStep" then
        ServerBus.EmitNoise(root.Position, Config.NOISE_RADIUS.Sprint, "SprintStep", player)
    elseif kind == "WalkStep" then
        ServerBus.EmitNoise(root.Position, Config.NOISE_RADIUS.Walk, "WalkStep", player)
    end
end)
