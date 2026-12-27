--!strict
-- Execute via Studio MCP execute_luau com datamodel_type = "Edit" (ou Command Bar do Studio).
-- Troca automaticamente o Stalker e os props graybox por modelos 3D reais (.fbx/.glb/Toolbox)
-- colocados em ServerStorage/ImportedAssets/, preservando SurfaceAppearance PBR, tags e IA.

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local recording = ChangeHistoryService:TryBeginRecording(
    "ApplyImported3DAndPBR",
    "Integrar modelos 3D importados (.fbx/.glb) e texturas PBR SurfaceAppearance"
)

-- 1. Garante estrutura de pastas em ServerStorage/ImportedAssets
local function ensureFolder(parent: Instance, name: string): Folder
    local found = parent:FindFirstChild(name)
    if found and found:IsA("Folder") then
        return found
    end
    local f = Instance.new("Folder")
    f.Name = name
    f.Parent = parent
    return f
end

local assetsRoot = ensureFolder(ServerStorage, "ImportedAssets")
local propsFolder = ensureFolder(assetsRoot, "Props")
local pbrFolder = ensureFolder(assetsRoot, "PBR")

-- Carrega AssetCatalog de forma segura (funciona com ou sem Rojo sincronizado)
local catalog: any = nil
local sharedFolder = ReplicatedStorage:FindFirstChild("Shared")
if sharedFolder then
    local catMod = sharedFolder:FindFirstChild("AssetCatalog")
    if catMod and catMod:IsA("ModuleScript") then
        local ok, loaded = pcall(require, catMod)
        if ok then
            catalog = loaded
        end
    end
end

local function normalizeId(raw: any): string
    if catalog and typeof(catalog.NormalizeId) == "function" then
        return catalog.NormalizeId(raw)
    end
    if typeof(raw) ~= "string" then
        return ""
    end
    local trimmed = string.match(raw, "^%s*(.-)%s*$") or ""
    if trimmed == "" then
        return ""
    end
    if string.match(trimmed, "^%d+$") then
        return "rbxassetid://" .. trimmed
    end
    return trimmed
end

-- Remove scripts embutidos de modelos da Toolbox (evita conflitos e backdoors)
local function stripUntrustedScripts(root: Instance): number
    local removed = 0
    for _, desc in root:GetDescendants() do
        if desc:IsA("Script") or desc:IsA("LocalScript") or desc:IsA("ModuleScript") then
            desc:Destroy()
            removed += 1
        end
    end
    return removed
end

-- Aplica SurfaceAppearance PBR apenas em MeshParts que ainda nao tem textura propria
local function applyPBRPresetIfMissing(targetRoot: Instance, presetKey: string): number
    local applied = 0
    local templateSA = pbrFolder:FindFirstChild(presetKey)
    local cfgPreset = if catalog and catalog.PBRPresets then catalog.PBRPresets[presetKey] else nil

    local function applyToMesh(mesh: MeshPart)
        if mesh:FindFirstChildOfClass("SurfaceAppearance") then
            return
        end
        if templateSA and templateSA:IsA("SurfaceAppearance") then
            local cloneSA = templateSA:Clone()
            cloneSA.Parent = mesh
            applied += 1
            return
        end
        if cfgPreset then
            local colorId = normalizeId(cfgPreset.ColorMap)
            local normalId = normalizeId(cfgPreset.NormalMap)
            local roughId = normalizeId(cfgPreset.RoughnessMap)
            local metalId = normalizeId(cfgPreset.MetalnessMap)
            if colorId ~= "" or normalId ~= "" or roughId ~= "" or metalId ~= "" then
                local sa: any = Instance.new("SurfaceAppearance")
                local ok = pcall(function()
                    if colorId ~= "" then
                        sa.ColorMap = colorId
                    end
                    if normalId ~= "" then
                        sa.NormalMap = normalId
                    end
                    if roughId ~= "" then
                        sa.RoughnessMap = roughId
                    end
                    if metalId ~= "" then
                        sa.MetalnessMap = metalId
                    end
                end)
                if ok then
                    sa.Parent = mesh
                    applied += 1
                else
                    sa:Destroy()
                    warn(
                        "[ApplyAssets] Nao foi possivel escrever mapas PBR via script; arraste um SurfaceAppearance pronto para ServerStorage/ImportedAssets/PBR/"
                            .. presetKey
                    )
                end
            end
        end
    end

    if targetRoot:IsA("MeshPart") then
        applyToMesh(targetRoot)
    end
    for _, desc in targetRoot:GetDescendants() do
        if desc:IsA("MeshPart") then
            applyToMesh(desc)
        end
    end
    return applied
end

local function scaleModelToHeight(
    model: Model,
    targetHeight: number,
    minTolerance: number,
    maxTolerance: number
)
    local _, size = model:GetBoundingBox()
    if size.Y <= 0.01 then
        return
    end
    if size.Y < minTolerance or size.Y > maxTolerance then
        local factor = targetHeight / size.Y
        pcall(function()
            model:ScaleTo(model:GetScale() * factor)
        end)
    end
end

local function placeModelFeetOnY(model: Model, targetPosXZ: Vector3, floorY: number, yawCFrame: CFrame?)
    local cf, size = model:GetBoundingBox()
    local currentBottomY = cf.Position.Y - (size.Y * 0.5)
    local pivot = model:GetPivot()
    local pivotToBottom = pivot.Position.Y - currentBottomY
    local rot = if yawCFrame then yawCFrame.Rotation else CFrame.identity
    model:PivotTo(CFrame.new(targetPosXZ.X, floorY + pivotToBottom, targetPosXZ.Z) * rot)
end

-- =============================================================================
-- 2. TROCA DO STALKER (ServerStorage/ImportedAssets/Stalker)
-- =============================================================================
local summary: { string } = {}

local importedStalker = assetsRoot:FindFirstChild("Stalker")
if importedStalker and importedStalker:IsA("Model") then
    local oldStalker = workspace:FindFirstChild("Stalker")
    local isSealedAsylum = workspace:FindFirstChild("OutlastAsylumMap") ~= nil
    local defaultFloorY = if isSealedAsylum then 0.0 else 0.5
    local spawnPos = if isSealedAsylum
        then Vector3.new(18, defaultFloorY, 0)
        else Vector3.new(30, defaultFloorY, 0)
    local spawnRot = CFrame.identity
    if oldStalker and oldStalker:IsA("Model") then
        local oldPivot = oldStalker:GetPivot()
        spawnPos = Vector3.new(oldPivot.Position.X, defaultFloorY, oldPivot.Position.Z)
        spawnRot = oldPivot.Rotation
    end

    local newStalker = importedStalker:Clone()
    newStalker.Name = "Stalker"
    newStalker.ModelStreamingMode = Enum.ModelStreamingMode.Atomic

    local stripped = stripUntrustedScripts(newStalker)
    local pbrCount = applyPBRPresetIfMissing(newStalker, "Stalker")

    -- Garante HumanoidRootPart e PrimaryPart
    local hrp = newStalker:FindFirstChild("HumanoidRootPart")
    if not (hrp and hrp:IsA("BasePart")) then
        local fallbackRoot = newStalker.PrimaryPart
            or newStalker:FindFirstChild("UpperTorso")
            or newStalker:FindFirstChild("Torso")
            or newStalker:FindFirstChildWhichIsA("BasePart", true)

        if fallbackRoot and fallbackRoot:IsA("BasePart") then
            local createdHrp = Instance.new("Part")
            createdHrp.Name = "HumanoidRootPart"
            createdHrp.Size = Vector3.new(2.2, 2.0, 1.4)
            createdHrp.CFrame = fallbackRoot.CFrame
            createdHrp.Transparency = 1
            createdHrp.CanCollide = false
            createdHrp.Anchored = false
            createdHrp.Parent = newStalker

            local weld = Instance.new("WeldConstraint")
            weld.Part0 = createdHrp
            weld.Part1 = fallbackRoot
            weld.Parent = createdHrp
            hrp = createdHrp
            warn(
                "[ApplyAssets] Stalker importado nao tinha HumanoidRootPart; criado automaticamente. Para animacoes R15 reais em malha estatica, use Avatar Setup no Studio."
            )
        end
    end

    if hrp and hrp:IsA("BasePart") then
        newStalker.PrimaryPart = hrp
    end

    local targetH = if catalog and typeof(catalog.StalkerTargetHeight) == "number"
        then catalog.StalkerTargetHeight
        else 7.4
    scaleModelToHeight(newStalker, targetH, 5.8, 8.8)

    for _, desc in newStalker:GetDescendants() do
        if desc:IsA("BasePart") then
            desc.Anchored = false
            if desc.Name == "HumanoidRootPart" then
                desc.CanCollide = false
                desc.Transparency = 1
            elseif
                desc.Name ~= "UpperTorso"
                and desc.Name ~= "LowerTorso"
                and desc.Name ~= "Torso"
                and desc.Name ~= "Head"
            then
                desc.CanCollide = false
            end
        end
    end

    local hum = newStalker:FindFirstChildOfClass("Humanoid")
    if not hum then
        hum = Instance.new("Humanoid")
        hum.RigType = Enum.HumanoidRigType.R15
        hum.Parent = newStalker
    end
    if hum then
        if newStalker:FindFirstChild("UpperTorso") then
            hum.RigType = Enum.HumanoidRigType.R15
        end
        hum.WalkSpeed = 9.5
        hum.MaxHealth = 99999
        hum.Health = 99999
        hum.AutoRotate = true
        hum.RequiresNeck = false
        hum.PlatformStand = false
        hum.Sit = false
        hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
        hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
        hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
        hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
        hum:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
        hum:SetStateEnabled(Enum.HumanoidStateType.Swimming, false)

        if not hum:FindFirstChildOfClass("Animator") then
            local anim = Instance.new("Animator")
            anim.Parent = hum
        end
    end

    -- AudioEmitter 3D acustico no tronco para correntes, passos e falas ("Little pig!")
    local audioHost = newStalker:FindFirstChild("UpperTorso") or newStalker:FindFirstChild("Torso") or hrp
    if
        audioHost
        and audioHost:IsA("BasePart")
        and not newStalker:FindFirstChild("StalkerAudioEmitter", true)
    then
        local emitter = Instance.new("AudioEmitter")
        emitter.Name = "StalkerAudioEmitter"
        pcall(function()
            (emitter :: any).AcousticSimulationEnabled = true
        end)
        emitter.Parent = audioHost
    end

    -- Transfere animacoes R15 do AssetCatalog (se houver)
    local hasAnims = false
    local animCfg = if catalog and catalog.Animations then catalog.Animations.Stalker else nil
    local animIdle = normalizeId(if animCfg then animCfg.Idle else "")
    local animWalk = normalizeId(if animCfg then animCfg.Walk else "")
    local animChase = normalizeId(if animCfg then animCfg.Chase else "")
    local animAttack = normalizeId(if animCfg then animCfg.Attack else "")
    local animBash = normalizeId(if animCfg then animCfg.DoorBash else "")
    if animIdle ~= "" or animWalk ~= "" or animChase ~= "" or animAttack ~= "" then
        hasAnims = true
    end

    newStalker:SetAttribute("AIState", "Patrol")
    newStalker:SetAttribute("AttackSeq", 0)
    newStalker:SetAttribute("BashSeq", 0)
    newStalker:SetAttribute("UseAssetAnimations", hasAnims)
    newStalker:SetAttribute("AnimIdle", animIdle)
    newStalker:SetAttribute("AnimWalk", animWalk)
    newStalker:SetAttribute("AnimChase", animChase)
    newStalker:SetAttribute("AnimAttack", animAttack)
    newStalker:SetAttribute("AnimDoorBash", animBash)

    newStalker.Parent = workspace
    placeModelFeetOnY(newStalker, spawnPos, defaultFloorY, spawnRot)

    if oldStalker then
        oldStalker:Destroy()
    end

    table.insert(
        summary,
        string.format(
            "Stalker substituido pelo modelo 3D real (scripts removidos: %d, PBR aplicados: %d, animacoes reais: %s)",
            stripped,
            pbrCount,
            tostring(hasAnims)
        )
    )
else
    table.insert(
        summary,
        "Stalker: nenhum modelo encontrado em ServerStorage/ImportedAssets/Stalker (mantido o atual)."
    )
end

-- =============================================================================
-- 2B. TROCA DO WALRIDER (ServerStorage/ImportedAssets/Walrider)
-- =============================================================================
local importedWalrider = assetsRoot:FindFirstChild("Walrider")
if importedWalrider and importedWalrider:IsA("Model") then
    local oldWalrider = workspace:FindFirstChild("Walrider", true)
    local spawnCF = CFrame.new(30, -14, 0)
    local parentInst: Instance = workspace
    if oldWalrider and oldWalrider:IsA("Model") then
        spawnCF = oldWalrider:GetPivot()
        if oldWalrider.Parent then
            parentInst = oldWalrider.Parent
        end
    end

    local newWal = importedWalrider:Clone()
    newWal.Name = "Walrider"
    newWal.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    stripUntrustedScripts(newWal)
    applyPBRPresetIfMissing(newWal, "Walrider")
    scaleModelToHeight(newWal, 7.0, 5.0, 9.0)

    local hrp = newWal:FindFirstChild("HumanoidRootPart")
    if not (hrp and hrp:IsA("BasePart")) then
        local createdHrp = Instance.new("Part")
        createdHrp.Name = "HumanoidRootPart"
        createdHrp.Size = Vector3.new(2, 2, 2)
        createdHrp.CFrame = newWal:GetPivot()
        createdHrp.Transparency = 1
        createdHrp.CanCollide = false
        createdHrp.Anchored = true
        createdHrp.Parent = newWal
        hrp = createdHrp
    end

    for _, desc in newWal:GetDescendants() do
        if desc:IsA("BasePart") then
            desc.Anchored = true
            desc.CanCollide = false
        end
    end

    if hrp and hrp:IsA("BasePart") then
        newWal.PrimaryPart = hrp
    end
    newWal:SetAttribute("Active", false)
    newWal:PivotTo(spawnCF)
    newWal.Parent = parentInst

    if oldWalrider then
        oldWalrider:Destroy()
    end
    table.insert(
        summary,
        "Walrider substituido pelo modelo 3D real em ServerStorage/ImportedAssets/Walrider."
    )
end

-- =============================================================================
-- 3. TROCA DE PROPS DO MAPA (ServerStorage/ImportedAssets/Props/<TagName>)
-- =============================================================================
local function swapHorrorDoors(template: Model)
    local count = 0
    for _, inst in CollectionService:GetTagged("HorrorDoor") do
        if not inst:IsA("Model") then
            continue
        end
        local hinge = inst:FindFirstChild("Hinge")
        if not (hinge and hinge:IsA("BasePart")) then
            continue
        end

        local hasBuiltInFrame = inst:FindFirstChild("FrameLeft") ~= nil
        local doorSocket = inst:FindFirstChild("DoorSocket")
        local oldVisual: Instance? = inst:FindFirstChild("Panel") or inst:FindFirstChild("ImportedDoorMesh")
        local oldPrompt = inst:FindFirstChildWhichIsA("ProximityPrompt", true)
        local panelCF = hinge.CFrame * CFrame.new(3.0, 0, 0)
        local targetHeight = 9.0

        if doorSocket and doorSocket:IsA("BasePart") then
            panelCF = doorSocket.CFrame
            targetHeight = doorSocket.Size.Y
        elseif oldVisual and oldVisual:IsA("BasePart") then
            panelCF = oldVisual.CFrame
            targetHeight = oldVisual.Size.Y
        elseif oldVisual and oldVisual:IsA("Model") then
            local bbCF, bbSize = oldVisual:GetBoundingBox()
            panelCF = bbCF
            targetHeight = bbSize.Y
        end

        local visual = template:Clone()
        visual.Name = "ImportedDoorMesh"
        stripUntrustedScripts(visual)
        applyPBRPresetIfMissing(visual, "HorrorDoor")
        scaleModelToHeight(visual, targetHeight, targetHeight * 0.75, targetHeight * 1.15)
        visual:PivotTo(panelCF)

        local primaryVisual: BasePart? = visual.PrimaryPart or visual:FindFirstChildWhichIsA("BasePart", true)
        for _, desc in visual:GetDescendants() do
            if desc:IsA("BasePart") then
                if hasBuiltInFrame then
                    -- Portas seladas de OutlastAsylumMap giram pelo Hinge soldado enquanto o batente fica fixo
                    desc.Anchored = false
                    local w = Instance.new("WeldConstraint")
                    w.Part0 = hinge
                    w.Part1 = desc
                    w.Parent = desc
                else
                    -- Portas legadas sem batente interno giram via PivotTo com peças Anchored = true
                    desc.Anchored = true
                end
                local navMod = Instance.new("PathfindingModifier")
                navMod.Label = "HorrorDoor"
                navMod.PassThrough = true
                navMod.Parent = desc
            end
        end

        if oldPrompt and primaryVisual then
            oldPrompt.Parent = primaryVisual
        end

        local keepNames: { [string]: boolean } = {
            Hinge = true,
            FrameLeft = true,
            FrameRight = true,
            FrameTop = true,
            DoorSocket = true,
        }
        for _, child in inst:GetChildren() do
            if not keepNames[child.Name] then
                child:Destroy()
            end
        end

        visual.Parent = inst
        inst.PrimaryPart = hinge
        inst:SetAttribute("HasRealMesh", true)
        inst.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
        count += 1
    end
    table.insert(summary, string.format("HorrorDoor: %d portas atualizadas com modelo 3D real.", count))
end

local function swapHidingSpots(template: Model)
    local count = 0
    for _, inst in CollectionService:GetTagged("HidingSpot") do
        if not inst:IsA("Model") then
            continue
        end
        local camPart = inst:FindFirstChild("LockerCam")
        local exitPart = inst:FindFirstChild("ExitPart")
        local socketPart = inst:FindFirstChild("SocketBounds")
        local oldPrompt = inst:FindFirstChildWhichIsA("ProximityPrompt", true)
        if not (camPart and camPart:IsA("BasePart") and exitPart and exitPart:IsA("BasePart")) then
            continue
        end

        local pivot = if socketPart and socketPart:IsA("BasePart") then socketPart.CFrame else inst:GetPivot()
        local visual = template:Clone()
        visual.Name = "ImportedLockerMesh"
        stripUntrustedScripts(visual)
        applyPBRPresetIfMissing(visual, "HidingSpot")
        scaleModelToHeight(visual, 8.0, 6.2, 9.5)
        visual:PivotTo(pivot)

        local promptHost: BasePart? = visual.PrimaryPart or visual:FindFirstChildWhichIsA("BasePart", true)
        for _, desc in visual:GetDescendants() do
            if desc:IsA("BasePart") then
                desc.Anchored = true
            end
        end

        if oldPrompt and promptHost then
            oldPrompt.Parent = promptHost
        end

        for _, child in inst:GetChildren() do
            if child ~= camPart and child ~= exitPart and child ~= socketPart then
                child:Destroy()
            end
        end

        visual.Parent = inst
        if promptHost then
            inst.PrimaryPart = promptHost
        end
        inst:SetAttribute("HasRealMesh", true)
        inst.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
        count += 1
    end
    table.insert(summary, string.format("HidingSpot: %d armarios atualizados com modelo 3D real.", count))
end

local function copyAttributes(fromInst: Instance, toInst: Instance)
    for attrName, attrValue in fromInst:GetAttributes() do
        toInst:SetAttribute(attrName, attrValue)
    end
end

local function swapSimpleTaggedProp(tagName: string, template: Instance, targetHeight: number)
    local count = 0
    for _, inst in CollectionService:GetTagged(tagName) do
        local parentInst = inst.Parent
        if not parentInst then
            continue
        end
        local oldPrompt = inst:FindFirstChildWhichIsA("ProximityPrompt", true)
        local oldPivot = if inst:IsA("Model")
            then inst:GetPivot()
            elseif inst:IsA("BasePart") then inst.CFrame
            else nil
        if not oldPivot then
            continue
        end

        local replacement = template:Clone()
        replacement.Name = inst.Name
        stripUntrustedScripts(replacement)
        applyPBRPresetIfMissing(replacement, tagName)
        copyAttributes(inst, replacement)

        if replacement:IsA("Model") then
            replacement.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
            scaleModelToHeight(replacement, targetHeight, targetHeight * 0.5, targetHeight * 1.8)
            replacement:PivotTo(oldPivot)
            for _, desc in replacement:GetDescendants() do
                if desc:IsA("BasePart") then
                    desc.Anchored = true
                end
            end
            local host = replacement.PrimaryPart or replacement:FindFirstChildWhichIsA("BasePart", true)
            if oldPrompt and host then
                oldPrompt.Parent = host
            end
        elseif replacement:IsA("BasePart") then
            replacement.Anchored = true
            replacement.CFrame = oldPivot
            if oldPrompt then
                oldPrompt.Parent = replacement
            end
        end

        replacement.Parent = parentInst
        CollectionService:AddTag(replacement, tagName)
        inst:Destroy()
        count += 1
    end
    table.insert(summary, string.format("%s: %d instancias atualizadas com modelo 3D real.", tagName, count))
end

local function swapFurnitureSocketsByCategory()
    local asylum = workspace:FindFirstChild("OutlastAsylumMap")
    local furniture = if asylum then asylum:FindFirstChild("Furniture") else nil
    if not furniture then
        return
    end

    local swappedByCat: { [string]: number } = {}
    for _, model in furniture:GetChildren() do
        if not model:IsA("Model") then
            continue
        end
        local cat = model:GetAttribute("MeshCategory")
        if typeof(cat) ~= "string" or cat == "" or cat == "MetalLocker" then
            continue
        end
        local tpl = propsFolder:FindFirstChild(cat)
        if not (tpl and tpl:IsA("Model")) then
            continue
        end
        local sock = model:FindFirstChild("SocketBounds")
        if not (sock and sock:IsA("BasePart")) then
            continue
        end

        local visual = tpl:Clone()
        visual.Name = "RealMesh_" .. cat
        stripUntrustedScripts(visual)
        applyPBRPresetIfMissing(visual, cat)
        scaleModelToHeight(visual, sock.Size.Y, sock.Size.Y * 0.7, sock.Size.Y * 1.2)
        placeModelFeetOnY(visual, sock.Position, sock.Position.Y - (sock.Size.Y * 0.5), sock.CFrame)
        for _, desc in visual:GetDescendants() do
            if desc:IsA("BasePart") then
                desc.Anchored = true
            end
        end

        local oldPlaceholder = model:FindFirstChild("PlaceholderMesh")
        if oldPlaceholder then
            oldPlaceholder:Destroy()
        end
        local oldReal = model:FindFirstChild("RealMesh_" .. cat)
        if oldReal then
            oldReal:Destroy()
        end
        visual.Parent = model
        model:SetAttribute("HasRealMesh", true)
        swappedByCat[cat] = (swappedByCat[cat] or 0) + 1
    end

    for cat, cnt in swappedByCat do
        table.insert(summary, string.format("Socket %s: %d moveis substituidos por malha 3D real.", cat, cnt))
    end
end

local doorTpl = propsFolder:FindFirstChild("HorrorDoor")
if doorTpl and doorTpl:IsA("Model") then
    swapHorrorDoors(doorTpl)
end

local lockerTpl = propsFolder:FindFirstChild("HidingSpot")
if lockerTpl and lockerTpl:IsA("Model") then
    swapHidingSpots(lockerTpl)
end

local simpleSpecs = {
    { Tag = "ObjectiveFuse", Height = 1.2 },
    { Tag = "BatteryPickup", Height = 0.9 },
    { Tag = "MedicinePickup", Height = 0.9 },
    { Tag = "BandagePickup", Height = 0.8 },
    { Tag = "HorrorSafe", Height = 3.2 },
    { Tag = "Generator", Height = 4.6 },
    { Tag = "ExitGate", Height = 10.0 },
}
for _, spec in simpleSpecs do
    local tpl = propsFolder:FindFirstChild(spec.Tag)
    if tpl and (tpl:IsA("Model") or tpl:IsA("BasePart")) then
        swapSimpleTaggedProp(spec.Tag, tpl, spec.Height)
    end
end

swapFurnitureSocketsByCategory()

-- Troca opcional do carro do jornalista na entrada (ServerStorage/ImportedAssets/Props/JournalistCar)
local carTpl = propsFolder:FindFirstChild("JournalistCar")
if carTpl and carTpl:IsA("Model") then
    local oldCar = workspace:FindFirstChild("JournalistCar", true)
    if oldCar and oldCar:IsA("Model") and oldCar.Parent then
        local newCar = carTpl:Clone()
        newCar.Name = "JournalistCar"
        stripUntrustedScripts(newCar)
        applyPBRPresetIfMissing(newCar, "JournalistCar")
        scaleModelToHeight(newCar, 6.2, 4.5, 8.0)
        newCar:PivotTo(oldCar:GetPivot())
        for _, desc in newCar:GetDescendants() do
            if desc:IsA("BasePart") then
                desc.Anchored = true
            end
        end
        newCar.Parent = oldCar.Parent
        oldCar:Destroy()
        table.insert(summary, "JournalistCar substituido pelo modelo 3D real.")
    end
end

if recording then
    ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end

print("=== [ApplyImportedAssets] CONCLUIDO ===")
for _, line in summary do
    print(" - " .. line)
end
print(
    "Dica: arraste modelos .fbx/.glb importados para ServerStorage/ImportedAssets/Stalker, Walrider ou Props/<Tag ou MeshCategory> e rode este script novamente."
)
