--!strict

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local DRAWER_TAG = "SearchableDrawer"
local CABINET_TAG = "GlassCabinet"

local MAX_INTERACT_DIST = 11.5
local activeTweens: { [Model]: boolean } = {}
local closedCFrames: { [Model]: CFrame } = {}
local boundInstances: { [Instance]: boolean } = {}

local function tryEmitNoise(position: Vector3, radius: number, kind: string, player: Player)
    local busMod = script.Parent:FindFirstChild("ServerBus")
    if busMod and busMod:IsA("ModuleScript") then
        local ok, bus = pcall(require, busMod)
        if ok and typeof(bus) == "table" and typeof((bus :: any).EmitNoise) == "function" then
            (bus :: any).EmitNoise(position, radius, kind, player)
        end
    end
end

local function tryBroadcastCue(cueName: string, pos: Vector3?, targetPlayer: Player?)
    local netFolder = ReplicatedStorage:FindFirstChild("Net")
    if not netFolder then
        return
    end
    local audioCue = netFolder:FindFirstChild("AudioCue")
    if audioCue and audioCue:IsA("RemoteEvent") then
        if targetPlayer then
            audioCue:FireClient(targetPlayer, cueName, pos)
        else
            audioCue:FireAllClients(cueName, pos)
        end
    end
end

local function getPlayerPosition(player: Player): Vector3?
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

local function isPlayerActionAllowed(player: Player, targetPos: Vector3): boolean
    local status = player:GetAttribute("Status")
    if status == "Dead" or status == "Downed" then
        return false
    end
    if player:GetAttribute("IsHidden") == true then
        return false
    end
    local pPos = getPlayerPosition(player)
    if not pPos then
        return false
    end
    return (pPos - targetPos).Magnitude <= MAX_INTERACT_DIST
end

-- Habilita ou oculta interacao dos itens escondidos dentro de gavetas/armarios de vidro
local function setHiddenLootPromptsEnabled(container: Model, enabled: boolean)
    local lootFolder = container:FindFirstChild("HiddenLoot")
    if not lootFolder then
        return
    end
    for _, desc in lootFolder:GetDescendants() do
        if desc:IsA("ProximityPrompt") then
            if desc:GetAttribute("AlreadyCollected") == true then
                desc.Enabled = false
            else
                desc.Enabled = enabled
            end
        end
    end
end

local function weldHiddenLootToMover(container: Model, moverPart: BasePart)
    local lootFolder = container:FindFirstChild("HiddenLoot")
    if not lootFolder then
        return
    end
    for _, desc in lootFolder:GetDescendants() do
        if desc:IsA("BasePart") then
            desc.Anchored = false
            local existingWeld = desc:FindFirstChild("DrawerLootWeld")
            if not existingWeld then
                local w = Instance.new("WeldConstraint")
                w.Name = "DrawerLootWeld"
                w.Part0 = moverPart
                w.Part1 = desc
                w.Parent = desc
            end
        end
    end
end

-- === GAVETAS DESLIZANTES (SearchableDrawer) ===
local function bindDrawer(inst: Instance)
    if boundInstances[inst] or not inst:IsA("Model") then
        return
    end
    local slideBase = inst:FindFirstChild("SlideBase")
    if not (slideBase and slideBase:IsA("BasePart")) then
        return
    end
    local prompt = slideBase:FindFirstChildWhichIsA("ProximityPrompt")
        or inst:FindFirstChild("DrawerPrompt", true)
    if not (prompt and prompt:IsA("ProximityPrompt")) then
        return
    end

    boundInstances[inst] = true
    closedCFrames[inst] = slideBase.CFrame
    inst:SetAttribute("IsOpen", false)
    weldHiddenLootToMover(inst, slideBase)
    setHiddenLootPromptsEnabled(inst, false)

    prompt.Triggered:Connect(function(player: Player)
        if activeTweens[inst] then
            return
        end
        if not isPlayerActionAllowed(player, slideBase.Position) then
            return
        end

        local currentlyOpen = inst:GetAttribute("IsOpen") == true
        local nextOpen = not currentlyOpen
        activeTweens[inst] = true
        inst:SetAttribute("IsOpen", nextOpen)

        local slideDist = (inst:GetAttribute("SlideDistance") :: number?) or 1.65
        local baseCF = closedCFrames[inst]
        local targetCF = if nextOpen then baseCF * CFrame.new(0, 0, -slideDist) else baseCF

        if not nextOpen then
            setHiddenLootPromptsEnabled(inst, false)
        end

        prompt.ActionText = if nextOpen then "Fechar Gaveta" else "Abrir Gaveta"
        local tween = TweenService:Create(
            slideBase,
            TweenInfo.new(0.38, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            { CFrame = targetCF }
        )
        tween:Play()
        tween.Completed:Once(function()
            activeTweens[inst] = nil
            if inst:GetAttribute("IsOpen") == true then
                setHiddenLootPromptsEnabled(inst, true)
            end
        end)

        tryEmitNoise(slideBase.Position, 16, "DrawerToggle", player)
        tryBroadcastCue("DoorToggle", slideBase.Position, nil)
    end)
end

-- === ARMARIOS DE VIDRO MEDICOS (GlassCabinet) ===
local function bindGlassCabinet(inst: Instance)
    if boundInstances[inst] or not inst:IsA("Model") then
        return
    end
    local hinge = inst:FindFirstChild("DoorHinge")
    if not (hinge and hinge:IsA("BasePart")) then
        return
    end
    local prompt = inst:FindFirstChild("CabinetPrompt", true)
        or hinge:FindFirstChildWhichIsA("ProximityPrompt")
    if not (prompt and prompt:IsA("ProximityPrompt")) then
        return
    end

    boundInstances[inst] = true
    closedCFrames[inst] = hinge.CFrame
    inst:SetAttribute("IsOpen", false)
    setHiddenLootPromptsEnabled(inst, false)

    prompt.Triggered:Connect(function(player: Player)
        if activeTweens[inst] then
            return
        end
        if not isPlayerActionAllowed(player, hinge.Position) then
            return
        end

        local currentlyOpen = inst:GetAttribute("IsOpen") == true
        local nextOpen = not currentlyOpen
        activeTweens[inst] = true
        inst:SetAttribute("IsOpen", nextOpen)

        local openAngle = (inst:GetAttribute("OpenAngle") :: number?) or 108
        local baseCF = closedCFrames[inst]
        local targetCF = if nextOpen then baseCF * CFrame.Angles(0, math.rad(openAngle), 0) else baseCF

        if not nextOpen then
            setHiddenLootPromptsEnabled(inst, false)
        end

        prompt.ActionText = if nextOpen then "Fechar Armário" else "Abrir Armário de Vidro"
        local tween = TweenService:Create(
            hinge,
            TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            { CFrame = targetCF }
        )
        tween:Play()
        tween.Completed:Once(function()
            activeTweens[inst] = nil
            if inst:GetAttribute("IsOpen") == true then
                setHiddenLootPromptsEnabled(inst, true)
            end
        end)

        tryEmitNoise(hinge.Position, 18, "CabinetToggle", player)
        tryBroadcastCue("LockerEnter", hinge.Position, nil)
    end)
end

for _, inst in CollectionService:GetTagged(DRAWER_TAG) do
    bindDrawer(inst)
end
for _, inst in CollectionService:GetTagged(CABINET_TAG) do
    bindGlassCabinet(inst)
end

CollectionService:GetInstanceAddedSignal(DRAWER_TAG):Connect(bindDrawer)
CollectionService:GetInstanceAddedSignal(CABINET_TAG):Connect(bindGlassCabinet)

-- Garante que nenhum jogador comece com lixo de estado
Players.PlayerAdded:Connect(function() end)
