--!strict

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ServerBus = require(script.Parent.ServerBus)

local net = Remotes.Get()

local matchPhase: "Waiting" | "Active" | "Escape" | "Victory" | "Defeat" = "Waiting"
local lastObjectiveMessage = "Aguardando início da incursão..."
local fusesCollected = 0
local fusesInstalled = 0
local playerCarriedFuses: { [Player]: { Instance } } = {}
local holdStarts: { [ProximityPrompt]: { [Player]: number } } = {}
local boundInstances: { [Instance]: boolean } = {}

local function getCharacterPosition(player: Player): Vector3?
    local char = player.Character
    if not char then
        return nil
    end
    local root = char:FindFirstChild("HumanoidRootPart")
    if root and root:IsA("BasePart") then
        return root.Position
    end
    return nil
end

local function getInstancePosition(inst: Instance): Vector3?
    if inst:IsA("BasePart") then
        return inst.Position
    elseif inst:IsA("Attachment") then
        return inst.WorldPosition
    elseif inst:IsA("Model") then
        return inst:GetPivot().Position
    end
    return nil
end

local function setObjectVisible(inst: Instance, visible: boolean)
    local transparency = if visible then 0 else 1
    if inst:IsA("BasePart") then
        inst.Transparency = transparency
        inst.CanCollide = visible
    end
    for _, d in inst:GetDescendants() do
        if d:IsA("BasePart") then
            d.Transparency = transparency
            d.CanCollide = visible
        end
    end
end

local function isValidPromptInteraction(
    prompt: ProximityPrompt,
    player: Player,
    requireHoldCheck: boolean
): boolean
    if ServerBus.IsPlayerAlive and not ServerBus.IsPlayerAlive(player) then
        return false
    end
    if ServerBus.IsPlayerDowned and ServerBus.IsPlayerDowned(player) then
        return false
    end

    local playerPos = getCharacterPosition(player)
    local parent = prompt.Parent
    if not playerPos or not parent then
        return false
    end

    local targetPos = getInstancePosition(parent)
    if not targetPos then
        return false
    end

    local maxAllowedDist = math.max(prompt.MaxActivationDistance, Config.INTERACT_MAX_DISTANCE) + 3.5
    if (playerPos - targetPos).Magnitude > maxAllowedDist then
        return false
    end

    if requireHoldCheck and prompt.HoldDuration > 0 then
        local map = holdStarts[prompt]
        local startedAt = if map then map[player] else nil
        if not startedAt then
            return false
        end
        local elapsed = os.clock() - startedAt
        if elapsed < (prompt.HoldDuration - 0.35) then
            return false
        end
        -- Consome o registro ao concluir
        map[player] = nil
    end

    return true
end

local function registerHoldTracking(prompt: ProximityPrompt)
    holdStarts[prompt] = {}
    prompt.PromptButtonHoldBegan:Connect(function(player: Player)
        if not isValidPromptInteraction(prompt, player, false) then
            return
        end
        local map = holdStarts[prompt]
        if map then
            map[player] = os.clock()
        end
    end)

    -- Limpa com breve atraso para não correr antes de Triggered no mesmo frame
    prompt.PromptButtonHoldEnded:Connect(function(player: Player)
        local map = holdStarts[prompt]
        if not map then
            return
        end
        local stamp = map[player]
        task.delay(0.3, function()
            if map[player] == stamp then
                map[player] = nil
            end
        end)
    end)
end

local function broadcastObjectiveState(message: string)
    lastObjectiveMessage = message
    net.MatchStateChanged:FireAllClients(matchPhase, {
        fusesCollected = fusesCollected,
        fusesInstalled = fusesInstalled,
        fusesRequired = Config.FUSES_REQUIRED,
        message = message,
    })
end

local function bindFusePickup(inst: Instance)
    if boundInstances[inst] then
        return
    end
    local prompt = inst:FindFirstChildWhichIsA("ProximityPrompt", true)
    if not prompt then
        return
    end
    boundInstances[inst] = true
    registerHoldTracking(prompt)

    prompt.Triggered:Connect(function(player: Player)
        if matchPhase ~= "Active" then
            return
        end
        if not isValidPromptInteraction(prompt, player, true) then
            return
        end

        prompt:SetAttribute("AlreadyCollected", true)
        prompt.Enabled = false
        fusesCollected += 1
        local bag = playerCarriedFuses[player]
        if not bag then
            bag = {}
            playerCarriedFuses[player] = bag
        end
        table.insert(bag, inst)
        player:SetAttribute("CarriedFuses", #bag)

        setObjectVisible(inst, false)
        ServerBus.BroadcastAudioCue("FusePickup", nil, player, nil)

        broadcastObjectiveState(
            string.format(
                "%s pegou um fusível (%d/%d instalados). Leve ao gerador!",
                player.DisplayName,
                fusesInstalled,
                Config.FUSES_REQUIRED
            )
        )
    end)
end

local function bindBatteryPickup(inst: Instance)
    if boundInstances[inst] then
        return
    end
    local prompt = inst:FindFirstChildWhichIsA("ProximityPrompt", true)
    if not prompt then
        return
    end
    boundInstances[inst] = true

    prompt.Triggered:Connect(function(player: Player)
        if not isValidPromptInteraction(prompt, player, false) then
            return
        end
        local currentSpare = (player:GetAttribute("SpareBatteries") :: number?) or 0
        if currentSpare >= Config.MAX_SPARE_BATTERIES then
            return
        end

        prompt:SetAttribute("AlreadyCollected", true)
        prompt.Enabled = false
        player:SetAttribute("SpareBatteries", currentSpare + 1)
        setObjectVisible(inst, false)
        ServerBus.BroadcastAudioCue("BatteryPickup", nil, player, nil)
    end)
end

local function unlockExitGates()
    matchPhase = "Escape"
    local alarmPos: Vector3? = nil
    for _, gate in CollectionService:GetTagged(Config.TAGS.ExitGate) do
        gate:SetAttribute("Unlocked", true)
        if not alarmPos then
            alarmPos = getInstancePosition(gate)
        end
        local prompt = gate:FindFirstChildWhichIsA("ProximityPrompt", true)
        if prompt then
            prompt.Enabled = true
            prompt.ActionText = "Escapar do Manicômio"
        end
        for _, beaconName in { "Lamp_ExitRed", "ExitBeacon" } do
            local beacon = gate:FindFirstChild(beaconName, true) or workspace:FindFirstChild(beaconName, true)
            if beacon and beacon:IsA("BasePart") then
                beacon.Color = Color3.fromRGB(70, 245, 110)
                local light = beacon:FindFirstChildWhichIsA("Light")
                if light then
                    light.Color = Color3.fromRGB(70, 245, 110)
                end
            end
        end
    end
    if alarmPos then
        ServerBus.BroadcastAudioCue("ExitUnlocked", alarmPos, nil, nil)
    end
    ServerBus.FirePowerRestored()
    broadcastObjectiveState(
        "O WALRIDER DESPERTOU E POSSUIU O GORDÃO! Use a câmera para vê-lo e corra para o Portão de Saída!"
    )
end

local function bindGenerator(inst: Instance)
    if boundInstances[inst] then
        return
    end
    local prompt = inst:FindFirstChildWhichIsA("ProximityPrompt", true)
    if not prompt then
        return
    end
    boundInstances[inst] = true
    prompt.HoldDuration = Config.GENERATOR_HOLD_SECONDS
    registerHoldTracking(prompt)

    prompt.Triggered:Connect(function(player: Player)
        if matchPhase ~= "Active" then
            return
        end
        if not isValidPromptInteraction(prompt, player, true) then
            return
        end

        local bag = playerCarriedFuses[player]
        if not bag or #bag <= 0 then
            broadcastObjectiveState(
                "Você precisa de um Fusível! Procure nas gavetas da Enfermaria, Eletrochoque (Térreo), Caldeiras (Porão), Cirurgia e Dormitório (2º Andar)."
            )
            return
        end

        table.remove(bag)
        player:SetAttribute("CarriedFuses", #bag)
        fusesInstalled += 1

        local led = inst:FindFirstChild("FuseLED_" .. tostring(fusesInstalled), true)
        if led and led:IsA("BasePart") then
            led.Color = Color3.fromRGB(80, 255, 120)
        end

        local pos = getInstancePosition(inst)
        if pos then
            ServerBus.EmitNoise(pos, Config.NOISE_RADIUS.Generator, "Generator", player)
            ServerBus.BroadcastAudioCue("GeneratorInstall", pos, nil, nil)
        end

        if fusesInstalled >= Config.FUSES_REQUIRED then
            prompt.Enabled = false
            unlockExitGates()
        else
            broadcastObjectiveState(
                string.format(
                    "Fusível instalado (%d/%d)! O barulho do gerador atraiu o Gordão — saiam daí!",
                    fusesInstalled,
                    Config.FUSES_REQUIRED
                )
            )
        end
    end)
end

local function bindExitGate(inst: Instance)
    if boundInstances[inst] then
        return
    end
    local prompt = inst:FindFirstChildWhichIsA("ProximityPrompt", true)
    if not prompt then
        return
    end
    boundInstances[inst] = true
    prompt.Enabled = false
    registerHoldTracking(prompt)

    prompt.Triggered:Connect(function(player: Player)
        if matchPhase ~= "Escape" then
            return
        end
        if not isValidPromptInteraction(prompt, player, true) then
            return
        end

        matchPhase = "Victory"
        prompt.Enabled = false
        broadcastObjectiveState("VITÓRIA! O grupo escapou da Ala Psiquiátrica!")
    end)
end

local function initializeMapObjectives()
    for _, inst in CollectionService:GetTagged(Config.TAGS.Fuse) do
        bindFusePickup(inst)
    end
    for _, inst in CollectionService:GetTagged(Config.TAGS.Battery) do
        bindBatteryPickup(inst)
    end
    for _, inst in CollectionService:GetTagged(Config.TAGS.Generator) do
        bindGenerator(inst)
    end
    for _, inst in CollectionService:GetTagged(Config.TAGS.ExitGate) do
        bindExitGate(inst)
    end
end

CollectionService:GetInstanceAddedSignal(Config.TAGS.Fuse):Connect(bindFusePickup)
CollectionService:GetInstanceAddedSignal(Config.TAGS.Battery):Connect(bindBatteryPickup)
CollectionService:GetInstanceAddedSignal(Config.TAGS.Generator):Connect(bindGenerator)
CollectionService:GetInstanceAddedSignal(Config.TAGS.ExitGate):Connect(bindExitGate)

ServerBus.OnMatchStart(function()
    matchPhase = "Active"
    fusesCollected = 0
    fusesInstalled = 0
    broadcastObjectiveState(
        string.format(
            "Encontrem %d fusíveis nos 3 andares, abram cofres para suprimentos e religuem o Gerador no Porão!",
            Config.FUSES_REQUIRED
        )
    )
end)

-- Se um jogador morrer ou sair carregando fusíveis, devolve-os ao mapa para evitar softlock
local function returnCarriedFuses(player: Player, reasonText: string)
    local bag = playerCarriedFuses[player]
    if bag and #bag > 0 then
        for _, fuseInst in bag do
            if fuseInst.Parent then
                setObjectVisible(fuseInst, true)
                local prompt = fuseInst:FindFirstChildWhichIsA("ProximityPrompt", true)
                if prompt then
                    prompt:SetAttribute("AlreadyCollected", false)
                    prompt.Enabled = true
                end
            end
        end
        fusesCollected = math.max(fusesInstalled, fusesCollected - #bag)
        player:SetAttribute("CarriedFuses", 0)
        broadcastObjectiveState(reasonText)
    end
    playerCarriedFuses[player] = nil
end

ServerBus.OnPlayerDied = function(player: Player)
    returnCarriedFuses(player, player.DisplayName .. " morreu: os fusíveis que carregava voltaram ao mapa.")
end

Players.PlayerRemoving:Connect(function(player: Player)
    returnCarriedFuses(player, "Um jogador desconectou: os fusíveis que ele carregava voltaram ao mapa.")
end)

task.spawn(function()
    while true do
        task.wait(1.5)
        if matchPhase == "Active" or matchPhase == "Escape" then
            local activePlayers = if ServerBus.GetAliveAndActivePlayers
                then ServerBus.GetAliveAndActivePlayers()
                else {}
            if #Players:GetPlayers() > 0 and #activePlayers == 0 then
                matchPhase = "Defeat"
                broadcastObjectiveState("TODOS CAÍRAM. Ninguém sobreviveu à Ala B.")
            end
        end
    end
end)

Players.PlayerAdded:Connect(function(player: Player)
    task.delay(1.0, function()
        if player.Parent == Players and matchPhase ~= "Waiting" then
            net.MatchStateChanged:FireClient(player, matchPhase, {
                fusesCollected = fusesCollected,
                fusesInstalled = fusesInstalled,
                fusesRequired = Config.FUSES_REQUIRED,
                message = lastObjectiveMessage,
            })
        end
    end)
end)

initializeMapObjectives()
