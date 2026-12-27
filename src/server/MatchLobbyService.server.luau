--!strict

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ServerBus = require(script.Parent.ServerBus)

local net = Remotes.Get()
local isReservedMatchServer = (game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0)

local queuePlayers: { Player } = {}
local isTeleporting = false
local matchStarted = false

local function isInQueue(player: Player): boolean
    return table.find(queuePlayers, player) ~= nil
end

local function broadcastLobbyStatus(message: string)
    net.MatchStateChanged:FireAllClients("Lobby", {
        queueCount = #queuePlayers,
        minPlayers = Config.MIN_PLAYERS,
        maxPlayers = Config.MAX_PLAYERS,
        message = message,
    })
end

local function removeFromQueue(player: Player)
    local idx = table.find(queuePlayers, player)
    if idx then
        table.remove(queuePlayers, idx)
        broadcastLobbyStatus(string.format("Grupo: %d/%d jogadores", #queuePlayers, Config.MAX_PLAYERS))
    end
end

local function teleportPartyToReservedServer(party: { Player })
    if #party == 0 then
        return
    end

    local reservedServerId = HttpService:GenerateGUID(false)
    local teleportOptions = Instance.new("TeleportOptions")
    teleportOptions.ReservedServerId = reservedServerId
    teleportOptions:SetTeleportData({
        matchId = reservedServerId,
        expectedPlayers = #party,
    })

    local ok, err = pcall(function()
        TeleportService:TeleportAsync(Config.GAME_PLACE_ID, party, teleportOptions)
    end)

    if not ok then
        warn("[MatchLobbyService] Falha ao iniciar TeleportAsync:", err)
        isTeleporting = false
        broadcastLobbyStatus("Falha ao criar sala reservada. Tentando novamente...")
    end
end

TeleportService.TeleportInitFailed:Connect(
    function(player, teleportResult, errorMessage, placeId, teleportOptions)
        warn(
            string.format(
                "[MatchLobbyService] TeleportInitFailed para %s (%s): %s",
                player.Name,
                tostring(teleportResult),
                errorMessage
            )
        )
        if teleportResult == Enum.TeleportResult.Flooded or teleportResult == Enum.TeleportResult.Failure then
            task.delay(2.5, function()
                if player.Parent == Players and teleportOptions then
                    pcall(function()
                        TeleportService:TeleportAsync(placeId, { player }, teleportOptions)
                    end)
                end
            end)
        end
    end
)

local function startCountdownIfReady()
    if isTeleporting or matchStarted then
        return
    end
    local required = if RunService:IsStudio() then 1 else Config.MIN_PLAYERS
    if #queuePlayers < required then
        return
    end

    isTeleporting = true
    task.spawn(function()
        local remaining = if RunService:IsStudio() then 2 else Config.LOBBY_COUNTDOWN
        while remaining > 0 do
            if #queuePlayers < required then
                isTeleporting = false
                broadcastLobbyStatus("Aguardando jogadores no grupo...")
                return
            end
            broadcastLobbyStatus(
                string.format(
                    "Iniciando incursão em %ds (%d/%d)",
                    remaining,
                    #queuePlayers,
                    Config.MAX_PLAYERS
                )
            )
            task.wait(1)
            remaining -= 1
        end

        local party = table.clone(queuePlayers)
        table.clear(queuePlayers)

        if Config.GAME_PLACE_ID > 0 and not RunService:IsStudio() then
            teleportPartyToReservedServer(party)
        else
            matchStarted = true
            ServerBus.FireMatchStart()
        end
    end)
end

local function addToQueue(player: Player)
    if isInQueue(player) or #queuePlayers >= Config.MAX_PLAYERS or isTeleporting or matchStarted then
        return
    end
    table.insert(queuePlayers, player)
    broadcastLobbyStatus(string.format("Grupo: %d/%d jogadores", #queuePlayers, Config.MAX_PLAYERS))
    startCountdownIfReady()
end

local function onPlayerAdded(player: Player)
    local hasLobbyZone = #CollectionService:GetTagged(Config.TAGS.LobbyZone) > 0
    if isReservedMatchServer or (not hasLobbyZone and Config.GAME_PLACE_ID == 0) then
        if not matchStarted then
            matchStarted = true
            task.delay(if RunService:IsStudio() then 1.5 else 4.0, function()
                ServerBus.FireMatchStart()
            end)
        end
    else
        task.delay(1, function()
            if player.Parent == Players then
                addToQueue(player)
            end
        end)
    end
end

net.InteractRequest.OnServerEvent:Connect(function(player: Player, action: unknown)
    if typeof(action) ~= "string" then
        return
    end
    if action == "ToggleQueue" then
        if isInQueue(player) then
            removeFromQueue(player)
        else
            addToQueue(player)
        end
    end
end)

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(removeFromQueue)
for _, existingPlayer in Players:GetPlayers() do
    task.spawn(onPlayerAdded, existingPlayer)
end
