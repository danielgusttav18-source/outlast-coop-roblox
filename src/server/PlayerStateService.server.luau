--!strict

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ServerBus = require(script.Parent.ServerBus)

local net = Remotes.Get()

type PlayerState = {
    Status: "Alive" | "Downed" | "Dead",
    BleedoutRemaining: number,
    Battery: number,
    Sanity: number,
    NightVision: boolean,
    HideInfo: ServerBus.HideInfo,
    LastSpottedAt: number,
    RevivePrompt: ProximityPrompt?,
    ReviveHoldStart: { [Player]: number },
}

local states: { [Player]: PlayerState } = {}
local spotOccupant: { [Model]: Player? } = {}
local doorTweens: { [Model]: boolean } = {}
local doorClosedCFrames: { [Model]: CFrame } = {}
local lastWhistleAt: { [Player]: number } = {}
local boundWorldObjects: { [Instance]: boolean } = {}

local function getRootAndHumanoid(player: Player): (BasePart?, Humanoid?)
    local char = player.Character
    if not char then
        return nil, nil
    end
    local root = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if root and root:IsA("BasePart") and hum then
        return root, hum
    end
    return nil, nil
end

local function disableJumping(hum: Humanoid)
    hum.UseJumpPower = true
    hum.JumpPower = 0
    hum.JumpHeight = 0
end

local function syncPlayerAttributes(player: Player, st: PlayerState)
    player:SetAttribute("Status", st.Status)
    player:SetAttribute("IsHidden", st.HideInfo.IsHidden)
    player:SetAttribute("Battery", math.floor(st.Battery + 0.5))
    player:SetAttribute("Sanity", math.floor(st.Sanity + 0.5))
    player:SetAttribute("NightVision", st.NightVision)
end

local function killPlayerPermanently(player: Player)
    local st = states[player]
    if not st or st.Status == "Dead" then
        return
    end
    st.Status = "Dead"
    st.NightVision = false
    if st.RevivePrompt then
        st.RevivePrompt:Destroy()
        st.RevivePrompt = nil
    end

    local root, hum = getRootAndHumanoid(player)
    if root and hum then
        hum.WalkSpeed = 0
        disableJumping(hum)
        hum:SetStateEnabled(Enum.HumanoidStateType.Dead, true)
        net.ToggleDeathState:FireClient(player, true)
        hum.Health = 0
    end

    syncPlayerAttributes(player, st)
    net.BatteryUpdated:FireClient(player, st.Battery, false)
    net.PlayerStatusChanged:FireAllClients(player.UserId, "Dead", 0)
    if ServerBus.OnPlayerDied then
        ServerBus.OnPlayerDied(player)
    end
    if ServerBus.UpdateVoiceIsolation then
        ServerBus.UpdateVoiceIsolation()
    end
end

local function revivePlayer(target: Player)
    local st = states[target]
    if not st or st.Status ~= "Downed" then
        return
    end
    st.Status = "Alive"
    st.BleedoutRemaining = Config.BLEEDOUT_SECONDS
    if st.RevivePrompt then
        st.RevivePrompt:Destroy()
        st.RevivePrompt = nil
    end

    local _, hum = getRootAndHumanoid(target)
    if hum then
        hum.Health = Config.REVIVE_RESTORE_HEALTH
        hum.WalkSpeed = Config.WALK_SPEED
        disableJumping(hum)
    end

    syncPlayerAttributes(target, st)
    net.PlayerStatusChanged:FireAllClients(target.UserId, "Alive", nil)
    ServerBus.BroadcastAudioCue("PlayerRevived", nil, target, nil)
end

local function setPlayerDowned(player: Player)
    local st = states[player]
    if not st or st.Status ~= "Alive" then
        return
    end

    if st.HideInfo.IsHidden and ServerBus.ForceExitLocker then
        ServerBus.ForceExitLocker(player, true)
    end

    st.Status = "Downed"
    st.BleedoutRemaining = Config.BLEEDOUT_SECONDS
    st.NightVision = false
    player:SetAttribute("IsCrouched", false)

    local root, hum = getRootAndHumanoid(player)
    if root and hum then
        hum.Health = 5
        hum.WalkSpeed = Config.DOWNED_SPEED
        disableJumping(hum)

        local prompt = Instance.new("ProximityPrompt")
        prompt.Name = "RevivePrompt"
        prompt.ActionText = "Reanimar Aliado"
        prompt.ObjectText = player.DisplayName
        prompt.HoldDuration = Config.REVIVE_HOLD_SECONDS
        prompt.MaxActivationDistance = Config.REVIVE_MAX_DISTANCE
        prompt.RequiresLineOfSight = false
        prompt.Parent = root
        st.RevivePrompt = prompt
        st.ReviveHoldStart = {}

        prompt.PromptButtonHoldBegan:Connect(function(reviver: Player)
            if reviver == player then
                return
            end
            local revState = states[reviver]
            if not revState or revState.Status ~= "Alive" then
                return
            end
            local revRoot = getRootAndHumanoid(reviver)
            if
                not revRoot
                or (revRoot.Position - root.Position).Magnitude > (Config.REVIVE_MAX_DISTANCE + 2)
            then
                return
            end
            st.ReviveHoldStart[reviver] = os.clock()
        end)

        prompt.PromptButtonHoldEnded:Connect(function(reviver: Player)
            local stamp = st.ReviveHoldStart[reviver]
            task.delay(0.3, function()
                if st.ReviveHoldStart[reviver] == stamp then
                    st.ReviveHoldStart[reviver] = nil
                end
            end)
        end)

        prompt.Triggered:Connect(function(reviver: Player)
            if reviver == player or (st.Status :: string) ~= "Downed" then
                return
            end
            local revState = states[reviver]
            if not revState or revState.Status ~= "Alive" then
                return
            end
            local revRoot = getRootAndHumanoid(reviver)
            if
                not revRoot
                or (revRoot.Position - root.Position).Magnitude > (Config.REVIVE_MAX_DISTANCE + 3)
            then
                return
            end
            local beganAt = st.ReviveHoldStart[reviver]
            if not beganAt or (os.clock() - beganAt) < (Config.REVIVE_HOLD_SECONDS - 0.35) then
                return
            end
            st.ReviveHoldStart[reviver] = nil
            revivePlayer(player)
        end)
    end

    syncPlayerAttributes(player, st)
    net.BatteryUpdated:FireClient(player, st.Battery, false)
    net.PlayerStatusChanged:FireAllClients(player.UserId, "Downed", st.BleedoutRemaining)
    ServerBus.BroadcastAudioCue("PlayerDowned", nil, player, nil)
end

-- === SISTEMA DE ARMÁRIOS (HIDING SPOTS) ===
local function exitLocker(player: Player, pulledByStalker: boolean)
    local st = states[player]
    if not st or not st.HideInfo.IsHidden then
        return
    end

    local spot = st.HideInfo.SpotModel
    st.HideInfo.IsHidden = false
    st.HideInfo.SpotModel = nil
    st.HideInfo.EnteredInSight = false

    if spot then
        spotOccupant[spot] = nil
        local prompt = spot:FindFirstChildWhichIsA("ProximityPrompt", true)
        if prompt then
            prompt.Enabled = true
        end
    end

    local root, hum = getRootAndHumanoid(player)
    if root and hum then
        root.Anchored = false
        if spot then
            local exitPart = spot:FindFirstChild("ExitPart")
            if exitPart and exitPart:IsA("BasePart") then
                root.CFrame = exitPart.CFrame + Vector3.new(0, 2.5, 0)
            end
        end
        hum.WalkSpeed = if st.Status == "Downed" then Config.DOWNED_SPEED else Config.WALK_SPEED
    end

    syncPlayerAttributes(player, st)
    net.HidingStateChanged:FireClient(player, false, nil)

    if pulledByStalker and root then
        net.StalkerEventFx:FireClient(player, "PulledFromLocker")
        ServerBus.EmitNoise(root.Position, Config.NOISE_RADIUS.DoorSlam, "LockerPull", player)
        ServerBus.BroadcastAudioCue("LockerPull", root.Position, nil, nil)
    elseif root then
        ServerBus.BroadcastAudioCue("LockerExit", root.Position, nil, nil)
    end
end

local function enterLocker(player: Player, spot: Model)
    local st = states[player]
    if not st or st.Status ~= "Alive" or st.HideInfo.IsHidden then
        return
    end
    if spotOccupant[spot] ~= nil then
        return
    end

    local root, hum = getRootAndHumanoid(player)
    local camPart = spot:FindFirstChild("LockerCam")
    if not root or not hum or not camPart or not camPart:IsA("BasePart") then
        return
    end

    if (root.Position - camPart.Position).Magnitude > (Config.INTERACT_MAX_DISTANCE + 3) then
        return
    end

    spotOccupant[spot] = player
    local spottedRecently = (os.clock() - st.LastSpottedAt) <= Config.STALKER.LockerCheckSightWindow
    st.HideInfo = {
        IsHidden = true,
        SpotModel = spot,
        EnteredAt = os.clock(),
        EnteredInSight = spottedRecently,
    }

    local prompt = spot:FindFirstChildWhichIsA("ProximityPrompt", true)
    if prompt then
        prompt.Enabled = false
    end

    hum.WalkSpeed = 0
    root.Anchored = true
    root.CFrame = camPart.CFrame * CFrame.new(0, -1.6, 0.5)

    syncPlayerAttributes(player, st)
    net.HidingStateChanged:FireClient(player, true, camPart.CFrame)
    ServerBus.EmitNoise(camPart.Position, Config.NOISE_RADIUS.Walk, "LockerEnter", player)
    ServerBus.BroadcastAudioCue("LockerEnter", camPart.Position, nil, nil)
end

local function bindHidingSpot(inst: Instance)
    if boundWorldObjects[inst] or not inst:IsA("Model") then
        return
    end
    local prompt = inst:FindFirstChildWhichIsA("ProximityPrompt", true)
    if not prompt then
        return
    end
    boundWorldObjects[inst] = true
    prompt.Triggered:Connect(function(player: Player)
        enterLocker(player, inst)
    end)
end

-- === SISTEMA DE PORTAS INTERATIVAS (SUPORTA BATENTE FIXO + WELD E PIVOTTO) ===
local STATIC_DOOR_PARTS: { [string]: boolean } = {
    Hinge = true,
    FrameLeft = true,
    FrameRight = true,
    FrameTop = true,
    DoorSocket = true,
}

local function setDoorLeafCollide(doorModel: Model, canCollide: boolean)
    for _, desc in doorModel:GetDescendants() do
        if
            desc:IsA("BasePart")
            and not STATIC_DOOR_PARTS[desc.Name]
            and desc.Name ~= "DoorWindow"
            and desc.Name ~= "Handle"
            and desc:GetAttribute("NoCollide") ~= true
        then
            desc.CanCollide = canCollide
        end
    end
end

local function toggleDoor(doorModel: Model, forceOpen: boolean?, actorPlayer: Player?)
    if doorTweens[doorModel] then
        return
    end

    local hinge = doorModel:FindFirstChild("Hinge")
    if not hinge or not hinge:IsA("BasePart") then
        return
    end

    local hasBuiltInFrame = doorModel:FindFirstChild("FrameLeft") ~= nil
    if not hasBuiltInFrame and doorModel.PrimaryPart ~= hinge then
        doorModel.PrimaryPart = hinge
    end

    if not doorClosedCFrames[doorModel] then
        doorClosedCFrames[doorModel] = if hasBuiltInFrame then hinge.CFrame else doorModel:GetPivot()
    end

    local isOpen = doorModel:GetAttribute("DoorOpen") == true
    local targetOpen = if forceOpen ~= nil then forceOpen else not isOpen
    if targetOpen == isOpen then
        return
    end

    doorTweens[doorModel] = true
    doorModel:SetAttribute("DoorOpen", targetOpen)

    local openAngle = (doorModel:GetAttribute("OpenAngle") :: number?) or 95
    local targetCFrame = if targetOpen
        then doorClosedCFrames[doorModel] * CFrame.Angles(0, math.rad(openAngle), 0)
        else doorClosedCFrames[doorModel]

    local prompt = doorModel:FindFirstChildWhichIsA("ProximityPrompt", true)
    if prompt then
        prompt.ActionText = if targetOpen then "Fechar Porta" else "Abrir Porta"
    end

    local duration = if forceOpen then 0.26 else 0.50
    setDoorLeafCollide(doorModel, false)

    if hasBuiltInFrame then
        local tween = TweenService:Create(
            hinge,
            TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            { CFrame = targetCFrame }
        )
        tween:Play()
        tween.Completed:Once(function()
            if doorModel.Parent then
                hinge.CFrame = targetCFrame
                setDoorLeafCollide(doorModel, true)
            end
            doorTweens[doorModel] = nil
        end)
    else
        local startCFrame = doorModel:GetPivot()
        local cfVal = Instance.new("CFrameValue")
        cfVal.Value = startCFrame
        local conn = cfVal.Changed:Connect(function(newCF: CFrame)
            if doorModel.Parent then
                doorModel:PivotTo(newCF)
            end
        end)

        local tween = TweenService:Create(
            cfVal,
            TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            { Value = targetCFrame }
        )
        tween:Play()
        tween.Completed:Once(function()
            conn:Disconnect()
            cfVal:Destroy()
            if doorModel.Parent then
                doorModel:PivotTo(targetCFrame)
                setDoorLeafCollide(doorModel, true)
            end
            doorTweens[doorModel] = nil
        end)
    end

    local radius = if forceOpen then Config.NOISE_RADIUS.DoorSlam else Config.NOISE_RADIUS.Door
    local doorCue = if forceOpen then "DoorBash" else "DoorToggle"
    ServerBus.EmitNoise(hinge.Position, radius, doorCue, actorPlayer)
    ServerBus.BroadcastAudioCue(doorCue, hinge.Position, nil, nil)
end

local function bindDoor(inst: Instance)
    if boundWorldObjects[inst] or not inst:IsA("Model") then
        return
    end
    local prompt = inst:FindFirstChildWhichIsA("ProximityPrompt", true)
    if not prompt then
        return
    end
    boundWorldObjects[inst] = true
    prompt.Triggered:Connect(function(player: Player)
        local st = states[player]
        if not st or st.Status ~= "Alive" or st.HideInfo.IsHidden then
            return
        end
        local root = getRootAndHumanoid(player)
        local hinge = inst:FindFirstChild("Hinge")
        if not root or not hinge or not hinge:IsA("BasePart") then
            return
        end
        if (root.Position - hinge.Position).Magnitude > (Config.INTERACT_MAX_DISTANCE + 5) then
            return
        end
        toggleDoor(inst, nil, player)
    end)
end

-- === CONEXÕES NO SERVERBUS ===
ServerBus.DamagePlayer = function(player: Player, amount: number)
    local st = states[player]
    if not st or st.Status == "Dead" then
        return
    end
    if amount <= 0 or amount ~= amount or amount == math.huge then
        return
    end

    local _, hum = getRootAndHumanoid(player)
    if not hum then
        return
    end

    if st.Status == "Downed" then
        killPlayerPermanently(player)
        return
    end

    local nextHealth = hum.Health - amount
    if nextHealth <= 5 then
        setPlayerDowned(player)
    else
        hum.Health = nextHealth
        net.StalkerEventFx:FireClient(player, "HitImpact")
    end
end

ServerBus.ForceExitLocker = exitLocker

ServerBus.GetHideInfo = function(player: Player): ServerBus.HideInfo
    local st = states[player]
    if st then
        return st.HideInfo
    end
    return { IsHidden = false, SpotModel = nil, EnteredAt = 0, EnteredInSight = false }
end

ServerBus.MarkPlayerSpotted = function(player: Player)
    local st = states[player]
    if st then
        st.LastSpottedAt = os.clock()
    end
end

ServerBus.WasRecentlySpotted = function(player: Player, windowSeconds: number): boolean
    local st = states[player]
    return st ~= nil and (os.clock() - st.LastSpottedAt) <= windowSeconds
end

ServerBus.IsPlayerAlive = function(player: Player): boolean
    local st = states[player]
    return st ~= nil and st.Status ~= "Dead"
end

ServerBus.IsPlayerDowned = function(player: Player): boolean
    local st = states[player]
    return st ~= nil and st.Status == "Downed"
end

ServerBus.OpenDoorByAI = function(doorModel: Model)
    toggleDoor(doorModel, true, nil)
end

ServerBus.GetAliveAndActivePlayers = function(): { Player }
    local result: { Player } = {}
    for player, st in states do
        if player.Parent == Players and st.Status == "Alive" then
            table.insert(result, player)
        end
    end
    return result
end

ServerBus.DrainPlayerSanity = function(player: Player, amount: number)
    local st = states[player]
    if not st or st.Status ~= "Alive" then
        return
    end
    if amount <= 0 or amount ~= amount or amount == math.huge then
        return
    end
    st.Sanity = math.max(0, st.Sanity - amount)
    player:SetAttribute("Sanity", math.floor(st.Sanity + 0.5))
end

-- === REMOTES DE CLIENTE (VISÃO NOTURNA, BATERIA, REMÉDIO, BANDANA, COFRES) ===
net.ToggleNightVision.OnServerEvent:Connect(function(player: Player, wantEnabled: unknown)
    if typeof(wantEnabled) ~= "boolean" then
        return
    end
    local st = states[player]
    if not st or st.Status ~= "Alive" then
        return
    end
    if wantEnabled and st.Battery <= 0.5 then
        st.NightVision = false
    else
        st.NightVision = wantEnabled
    end
    syncPlayerAttributes(player, st)
    net.BatteryUpdated:FireClient(player, st.Battery, st.NightVision)
end)

net.InteractRequest.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown)
    if typeof(action) ~= "string" then
        return
    end
    local st = states[player]
    if not st then
        return
    end

    if action == "ExitLocker" and st.HideInfo.IsHidden then
        exitLocker(player, false)
    elseif action == "SetCrouch" then
        if st.Status == "Alive" and typeof(value) == "boolean" then
            player:SetAttribute("IsCrouched", value)
        end
    elseif action == "ReloadBattery" then
        if st.Status == "Alive" then
            local spare = (player:GetAttribute("SpareBatteries") :: number?) or 0
            if spare > 0 and st.Battery < (Config.BATTERY_MAX - 5) then
                player:SetAttribute("SpareBatteries", spare - 1)
                st.Battery = math.min(Config.BATTERY_MAX, st.Battery + Config.BATTERY_REFILL_AMOUNT)
                syncPlayerAttributes(player, st)
                net.BatteryUpdated:FireClient(player, st.Battery, st.NightVision)
                ServerBus.BroadcastAudioCue("BatteryReload", nil, player, nil)
            end
        end
    elseif action == "UseMedicine" then
        if st.Status == "Alive" then
            local meds = (player:GetAttribute("Medicines") :: number?) or 0
            if meds > 0 and st.Sanity < (Config.MAX_SANITY - 3) then
                player:SetAttribute("Medicines", meds - 1)
                st.Sanity = math.min(Config.MAX_SANITY, st.Sanity + Config.MEDICINE_RESTORE_SANITY)
                syncPlayerAttributes(player, st)
            end
        end
    elseif action == "UseBandage" then
        if st.Status == "Alive" then
            local bandages = (player:GetAttribute("Bandages") :: number?) or 0
            local _, hum = getRootAndHumanoid(player)
            if bandages > 0 and hum and hum.Health < (hum.MaxHealth - 3) then
                player:SetAttribute("Bandages", bandages - 1)
                hum.Health = math.min(hum.MaxHealth, hum.Health + Config.BANDAGE_HEAL_AMOUNT)
            end
        end
    elseif action == "DistractionWhistle" then
        if st.Status == "Alive" then
            local now = os.clock()
            if (now - (lastWhistleAt[player] or 0)) < 2.5 then
                return
            end
            lastWhistleAt[player] = now
            local root = getRootAndHumanoid(player)
            if root then
                ServerBus.EmitNoise(root.Position, Config.NOISE_RADIUS.Distraction, "Distraction", player)
                ServerBus.BroadcastAudioCue("DistractionWhistle", root.Position, nil, nil)
            end
        end
    end
end)

-- === COFRES INTERATIVOS COM SENHA ===
local function setModelVisible(inst: Instance, visible: boolean)
    local t = if visible then 0 else 1
    if inst:IsA("BasePart") then
        inst.Transparency = t
        inst.CanCollide = visible
    end
    for _, d in inst:GetDescendants() do
        if d:IsA("BasePart") then
            d.Transparency = t
            d.CanCollide = visible
        end
    end
end

local function bindMedicinePickup(inst: Instance)
    if boundWorldObjects[inst] then
        return
    end
    local prompt = inst:FindFirstChildWhichIsA("ProximityPrompt", true)
    if not prompt then
        return
    end
    boundWorldObjects[inst] = true
    prompt.Triggered:Connect(function(player: Player)
        local st = states[player]
        if not st or st.Status ~= "Alive" then
            return
        end
        local meds = (player:GetAttribute("Medicines") :: number?) or 0
        if meds >= Config.MAX_MEDICINES then
            return
        end
        prompt:SetAttribute("AlreadyCollected", true)
        prompt.Enabled = false
        player:SetAttribute("Medicines", meds + 1)
        setModelVisible(inst, false)
        ServerBus.BroadcastAudioCue("BatteryPickup", nil, player, nil)
    end)
end

local function bindBandagePickup(inst: Instance)
    if boundWorldObjects[inst] then
        return
    end
    local prompt = inst:FindFirstChildWhichIsA("ProximityPrompt", true)
    if not prompt then
        return
    end
    boundWorldObjects[inst] = true
    prompt.Triggered:Connect(function(player: Player)
        local st = states[player]
        if not st or st.Status ~= "Alive" then
            return
        end
        local bands = (player:GetAttribute("Bandages") :: number?) or 0
        if bands >= Config.MAX_BANDAGES then
            local _, hum = getRootAndHumanoid(player)
            if hum and hum.Health < (hum.MaxHealth - 3) then
                prompt:SetAttribute("AlreadyCollected", true)
                prompt.Enabled = false
                hum.Health = math.min(hum.MaxHealth, hum.Health + Config.BANDAGE_HEAL_AMOUNT)
                setModelVisible(inst, false)
                ServerBus.BroadcastAudioCue("PlayerRevived", nil, player, nil)
            end
            return
        end
        prompt:SetAttribute("AlreadyCollected", true)
        prompt.Enabled = false
        player:SetAttribute("Bandages", bands + 1)
        setModelVisible(inst, false)
        ServerBus.BroadcastAudioCue("BatteryPickup", nil, player, nil)
    end)
end

local function bindSafe(inst: Instance)
    if boundWorldObjects[inst] or not inst:IsA("Model") then
        return
    end
    local prompt = inst:FindFirstChildWhichIsA("ProximityPrompt", true)
    if not prompt then
        return
    end
    boundWorldObjects[inst] = true
    prompt.Triggered:Connect(function(player: Player)
        local st = states[player]
        if not st or st.Status ~= "Alive" or inst:GetAttribute("Unlocked") == true then
            return
        end
        local safeId = (inst:GetAttribute("SafeId") :: string?) or inst.Name
        local hint = (inst:GetAttribute("CodeHint") :: string?) or "Procure a senha nos bilhetes próximos."
        net.SafePromptOpened:FireClient(player, safeId, hint)
    end)
end

net.SafeUnlockRequest.OnServerEvent:Connect(function(player: Player, safeId: unknown, code: unknown)
    if typeof(safeId) ~= "string" or typeof(code) ~= "string" then
        return
    end
    local st = states[player]
    if not st or st.Status ~= "Alive" then
        return
    end
    local expected = (Config.SAFE_CODES :: { [string]: string })[safeId]
    if not expected then
        return
    end

    for _, inst in CollectionService:GetTagged(Config.TAGS.Safe) do
        if inst:IsA("Model") and ((inst:GetAttribute("SafeId") :: string?) or inst.Name) == safeId then
            if inst:GetAttribute("Unlocked") == true then
                return
            end
            local root = getRootAndHumanoid(player)
            if not root or (root.Position - inst:GetPivot().Position).Magnitude > 14 then
                return
            end
            local cleanCode = string.gsub(code, "%s+", "")
            if cleanCode == expected then
                inst:SetAttribute("Unlocked", true)
                local door = inst:FindFirstChild("SafeDoor")
                if door and door:IsA("BasePart") then
                    door.Transparency = 0.85
                    door.CanCollide = false
                end
                local prompt = inst:FindFirstChildWhichIsA("ProximityPrompt", true)
                if prompt then
                    prompt.Enabled = false
                end
                -- Recompensa do cofre: pilha + remédio + bandana + libera itens internos
                local spare = (player:GetAttribute("SpareBatteries") :: number?) or 0
                player:SetAttribute("SpareBatteries", math.min(Config.MAX_SPARE_BATTERIES, spare + 1))
                local meds = (player:GetAttribute("Medicines") :: number?) or 0
                player:SetAttribute("Medicines", math.min(Config.MAX_MEDICINES, meds + 1))
                local bands = (player:GetAttribute("Bandages") :: number?) or 0
                player:SetAttribute("Bandages", math.min(Config.MAX_BANDAGES, bands + 1))
                ServerBus.BroadcastAudioCue("DoorToggle", inst:GetPivot().Position, nil, nil)
                ServerBus.BroadcastAudioCue("FusePickup", nil, player, nil)
                net.SafePromptOpened:FireClient(player, safeId, "UNLOCKED")
            else
                net.SafePromptOpened:FireClient(player, safeId, "WRONG")
            end
            return
        end
    end
end)

-- === CICLO DE VIDA DO PERSONAGEM ===
local function setupCharacter(player: Player, character: Model)
    local hum = character:WaitForChild("Humanoid") :: Humanoid
    hum.MaxHealth = Config.MAX_HEALTH
    hum.Health = Config.MAX_HEALTH
    hum.WalkSpeed = Config.WALK_SPEED
    disableJumping(hum)
    hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)

    local defaultHealth = character:FindFirstChild("Health")
    if defaultHealth and defaultHealth:IsA("Script") then
        defaultHealth.Disabled = true
    end

    net.ToggleDeathState:FireClient(player, false)
end

local function onPlayerAdded(player: Player)
    if states[player] then
        return
    end
    player:SetAttribute("SpareBatteries", Config.SPARE_BATTERIES_START)
    player:SetAttribute("Medicines", Config.START_MEDICINES)
    player:SetAttribute("Bandages", Config.START_BANDAGES)
    player:SetAttribute("CarriedFuses", 0)
    player:SetAttribute("IsCrouched", false)
    states[player] = {
        Status = "Alive",
        BleedoutRemaining = Config.BLEEDOUT_SECONDS,
        Battery = Config.BATTERY_START,
        Sanity = Config.MAX_SANITY,
        NightVision = false,
        HideInfo = { IsHidden = false, SpotModel = nil, EnteredAt = 0, EnteredInSight = false },
        LastSpottedAt = -999,
        RevivePrompt = nil,
        ReviveHoldStart = {},
    }
    syncPlayerAttributes(player, states[player])

    player.CharacterAdded:Connect(function(char: Model)
        setupCharacter(player, char)
    end)
    if player.Character then
        setupCharacter(player, player.Character)
    end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, existingPlayer in Players:GetPlayers() do
    task.spawn(onPlayerAdded, existingPlayer)
end

Players.PlayerRemoving:Connect(function(player: Player)
    local st = states[player]
    if st and st.HideInfo.SpotModel then
        local spot = st.HideInfo.SpotModel
        spotOccupant[spot] = nil
        local prompt = spot:FindFirstChildWhichIsA("ProximityPrompt", true)
        if prompt then
            prompt.Enabled = true
        end
    end
    lastWhistleAt[player] = nil
    states[player] = nil
end)

-- Loop de 0.5s: dreno de bateria da visão noturna, sanidade e sangramento (Downed)
task.spawn(function()
    local STEP = 0.5
    while true do
        task.wait(STEP)
        for player, st in states do
            if player.Parent ~= Players then
                continue
            end

            if st.Status == "Alive" then
                if st.NightVision then
                    st.Battery = math.max(0, st.Battery - Config.NV_DRAIN_PER_SEC * STEP)
                    if st.Battery <= 0 then
                        st.NightVision = false
                    end
                    net.BatteryUpdated:FireClient(player, st.Battery, st.NightVision)
                end

                -- Dreno lento de sanidade no escuro (diminui se estiver com visão noturna ou escondido lá fora)
                local root = getRootAndHumanoid(player)
                if root and root.Position.X > -112 then
                    local drain = if st.NightVision
                        then Config.SANITY_DRAIN_DARK_PER_SEC * 0.35
                        else Config.SANITY_DRAIN_DARK_PER_SEC
                    st.Sanity = math.max(0, st.Sanity - drain * STEP)
                else
                    st.Sanity =
                        math.min(Config.MAX_SANITY, st.Sanity + Config.SANITY_REGEN_SAFE_PER_SEC * STEP)
                end
                syncPlayerAttributes(player, st)
            end

            if st.Status == "Downed" then
                st.BleedoutRemaining = math.max(0, st.BleedoutRemaining - STEP)
                if st.BleedoutRemaining <= 0 then
                    killPlayerPermanently(player)
                end
            end
        end
    end
end)

for _, inst in CollectionService:GetTagged(Config.TAGS.HidingSpot) do
    bindHidingSpot(inst)
end
for _, inst in CollectionService:GetTagged(Config.TAGS.Door) do
    bindDoor(inst)
end
for _, inst in CollectionService:GetTagged(Config.TAGS.Medicine) do
    bindMedicinePickup(inst)
end
for _, inst in CollectionService:GetTagged(Config.TAGS.Bandage) do
    bindBandagePickup(inst)
end
for _, inst in CollectionService:GetTagged(Config.TAGS.Safe) do
    bindSafe(inst)
end
CollectionService:GetInstanceAddedSignal(Config.TAGS.HidingSpot):Connect(bindHidingSpot)
CollectionService:GetInstanceAddedSignal(Config.TAGS.Door):Connect(bindDoor)
CollectionService:GetInstanceAddedSignal(Config.TAGS.Medicine):Connect(bindMedicinePickup)
CollectionService:GetInstanceAddedSignal(Config.TAGS.Bandage):Connect(bindBandagePickup)
CollectionService:GetInstanceAddedSignal(Config.TAGS.Safe):Connect(bindSafe)
