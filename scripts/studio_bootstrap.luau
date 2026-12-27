--!strict
-- Execute via MCP execute_luau com datamodel_type = "Edit"

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local recording =
    ChangeHistoryService:TryBeginRecording("BootstrapOutlastGraybox", "Montar mapa graybox Outlast Co-op")

local function makePart(props: {
    Name: string,
    Size: Vector3,
    CFrame: CFrame,
    Color: Color3?,
    Material: Enum.Material?,
    Anchored: boolean?,
    CanCollide: boolean?,
    Transparency: number?,
    Parent: Instance,
}): Part
    local p = Instance.new("Part")
    p.Name = props.Name
    p.Size = props.Size
    p.CFrame = props.CFrame
    p.Color = props.Color or Color3.fromRGB(58, 60, 62)
    p.Material = props.Material or Enum.Material.Concrete
    p.Anchored = if props.Anchored ~= nil then props.Anchored else true
    p.CanCollide = if props.CanCollide ~= nil then props.CanCollide else true
    p.Transparency = props.Transparency or 0
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Parent = props.Parent
    return p
end

-- 1. Iluminação base escura (apenas propriedades scriptáveis)
Lighting.ClockTime = 0
Lighting.Brightness = 0.25
Lighting.Ambient = Color3.fromRGB(4, 5, 7)
Lighting.OutdoorAmbient = Color3.fromRGB(3, 4, 6)
Lighting.GlobalShadows = true
Lighting.ShadowSoftness = 0.25
Lighting.EnvironmentDiffuseScale = 0.15
Lighting.EnvironmentSpecularScale = 1
Lighting.ExposureCompensation = -0.35

local oldAtm = Lighting:FindFirstChildOfClass("Atmosphere")
if oldAtm then
    oldAtm:Destroy()
end
local atm = Instance.new("Atmosphere")
atm.Density = 0.58
atm.Offset = 0.15
atm.Color = Color3.fromRGB(16, 20, 18)
atm.Decay = Color3.fromRGB(6, 8, 8)
atm.Haze = 2.2
atm.Glare = 0
atm.Parent = Lighting

-- 2. Limpa versão anterior do graybox
local existingMap = workspace:FindFirstChild("OutlastGrayboxMap")
if existingMap then
    existingMap:Destroy()
end

local mapFolder = Instance.new("Folder")
mapFolder.Name = "OutlastGrayboxMap"
mapFolder.Parent = workspace

makePart({
    Name = "Floor",
    Size = Vector3.new(86, 1, 56),
    CFrame = CFrame.new(0, 0, 0),
    Color = Color3.fromRGB(42, 44, 42),
    Parent = mapFolder,
})
makePart({
    Name = "Ceiling",
    Size = Vector3.new(86, 1, 56),
    CFrame = CFrame.new(0, 12, 0),
    Color = Color3.fromRGB(32, 34, 34),
    Parent = mapFolder,
})

makePart({
    Name = "WallNorth",
    Size = Vector3.new(86, 12, 1),
    CFrame = CFrame.new(0, 6, -28),
    Parent = mapFolder,
})
makePart({
    Name = "WallSouth",
    Size = Vector3.new(86, 12, 1),
    CFrame = CFrame.new(0, 6, 28),
    Parent = mapFolder,
})
makePart({
    Name = "WallWest",
    Size = Vector3.new(1, 12, 56),
    CFrame = CFrame.new(-43, 6, 0),
    Parent = mapFolder,
})
makePart({
    Name = "WallEast",
    Size = Vector3.new(1, 12, 56),
    CFrame = CFrame.new(43, 6, 0),
    Parent = mapFolder,
})

local function makeHallWallSegment(name: string, xStart: number, xEnd: number, zPos: number)
    local len = math.abs(xEnd - xStart)
    local mid = (xStart + xStart + (xEnd - xStart)) / 2
    makePart({
        Name = name,
        Size = Vector3.new(len, 12, 1),
        CFrame = CFrame.new(mid, 6, zPos),
        Parent = mapFolder,
    })
end

-- Lado Norte (vãos de porta em X = -18 e X = +18)
makeHallWallSegment("HallN1", -43, -21, -8)
makeHallWallSegment("HallN2", -15, 15, -8)
makeHallWallSegment("HallN3", 21, 43, -8)

-- Lado Sul (vão de porta em X = 0)
makeHallWallSegment("HallS1", -43, -3, 8)
makeHallWallSegment("HallS2", 3, 43, 8)

-- Apenas 3 luminárias com sombra no corredor (preserva orçamento de sombras sem flicker)
for _, xPos in { -30, 0, 30 } do
    local lamp = makePart({
        Name = "EmergencyLamp_" .. tostring(xPos),
        Size = Vector3.new(2, 0.3, 0.8),
        CFrame = CFrame.new(xPos, 11.3, 0),
        Color = Color3.fromRGB(190, 210, 185),
        Material = Enum.Material.Neon,
        Parent = mapFolder,
    })
    local light = Instance.new("SpotLight")
    light.Face = Enum.NormalId.Bottom
    light.Brightness = 0.9
    light.Range = 22
    light.Angle = 95
    light.Color = Color3.fromRGB(195, 220, 195)
    light.Shadows = true
    light.Parent = lamp
end

local spawnLoc = Instance.new("SpawnLocation")
spawnLoc.Name = "MatchSpawn"
spawnLoc.Size = Vector3.new(8, 1, 8)
spawnLoc.CFrame = CFrame.new(-36, 0.6, 0)
spawnLoc.Anchored = true
spawnLoc.Neutral = true
spawnLoc.Color = Color3.fromRGB(35, 38, 36)
spawnLoc.Parent = mapFolder

-- 3. Portas com Pivô + PathfindingModifier (PassThrough)
local function buildDoor(name: string, pos: Vector3)
    local model = Instance.new("Model")
    model.Name = name
    model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    model.Parent = mapFolder

    local hinge = makePart({
        Name = "Hinge",
        Size = Vector3.new(0.4, 9, 0.4),
        CFrame = CFrame.new(pos + Vector3.new(-2.8, 4.5, 0)),
        Transparency = 1,
        CanCollide = false,
        Parent = model,
    })
    model.PrimaryPart = hinge

    local panel = makePart({
        Name = "Panel",
        Size = Vector3.new(5.6, 9, 0.45),
        CFrame = CFrame.new(pos + Vector3.new(0, 4.5, 0)),
        Color = Color3.fromRGB(82, 62, 48),
        Material = Enum.Material.WoodPlanks,
        Anchored = false,
        Parent = model,
    })

    local weld = Instance.new("WeldConstraint")
    weld.Part0 = hinge
    weld.Part1 = panel
    weld.Parent = panel

    local navMod = Instance.new("PathfindingModifier")
    navMod.Label = "HorrorDoor"
    navMod.PassThrough = true
    navMod.Parent = panel

    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = "Abrir / Fechar"
    prompt.ObjectText = "Porta Pesada"
    prompt.MaxActivationDistance = 8
    prompt.RequiresLineOfSight = false
    prompt.Parent = panel

    model:SetAttribute("OpenAngle", 95)
    CollectionService:AddTag(model, "HorrorDoor")
end

buildDoor("DoorNorthWest", Vector3.new(-18, 0.5, -8))
buildDoor("DoorNorthEast", Vector3.new(18, 0.5, -8))
buildDoor("DoorSouthCenter", Vector3.new(0, 0.5, 8))

-- 4. Armários ocos (HidingSpot) sem colisão interna no jogador escondido
local function buildLocker(name: string, cf: CFrame)
    local model = Instance.new("Model")
    model.Name = name
    model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    model.Parent = mapFolder

    local metalColor = Color3.fromRGB(52, 64, 62)

    local backWall = makePart({
        Name = "LockerBack",
        Size = Vector3.new(3.6, 8, 0.3),
        CFrame = cf * CFrame.new(0, 4, 1.45),
        Color = metalColor,
        Material = Enum.Material.Metal,
        Parent = model,
    })
    makePart({
        Name = "LockerLeft",
        Size = Vector3.new(0.3, 8, 3.2),
        CFrame = cf * CFrame.new(-1.65, 4, 0),
        Color = metalColor,
        Material = Enum.Material.Metal,
        Parent = model,
    })
    makePart({
        Name = "LockerRight",
        Size = Vector3.new(0.3, 8, 3.2),
        CFrame = cf * CFrame.new(1.65, 4, 0),
        Color = metalColor,
        Material = Enum.Material.Metal,
        Parent = model,
    })
    makePart({
        Name = "LockerTop",
        Size = Vector3.new(3.6, 0.3, 3.2),
        CFrame = cf * CFrame.new(0, 7.85, 0),
        Color = metalColor,
        Material = Enum.Material.Metal,
        Parent = model,
    })
    local frontDoor = makePart({
        Name = "LockerDoor",
        Size = Vector3.new(3.2, 7.6, 0.2),
        CFrame = cf * CFrame.new(0, 3.9, -1.5),
        Color = Color3.fromRGB(44, 54, 52),
        Material = Enum.Material.Metal,
        Transparency = 0.2,
        Parent = model,
    })
    model.PrimaryPart = backWall

    local camPart = makePart({
        Name = "LockerCam",
        Size = Vector3.new(0.5, 0.5, 0.5),
        CFrame = cf * CFrame.new(0, 5.2, -1.05),
        Transparency = 1,
        CanCollide = false,
        Parent = model,
    })
    camPart.CanQuery = false

    local exitPart = makePart({
        Name = "ExitPart",
        Size = Vector3.new(2, 0.5, 2),
        CFrame = cf * CFrame.new(0, 1, -3.4),
        Transparency = 1,
        CanCollide = false,
        Parent = model,
    })
    exitPart.CanQuery = false

    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = "Esconder"
    prompt.ObjectText = "Armário Metálico"
    prompt.MaxActivationDistance = 7.5
    prompt.Parent = frontDoor

    CollectionService:AddTag(model, "HidingSpot")
end

buildLocker("Locker_1", CFrame.new(-26, 0.5, -24) * CFrame.Angles(0, math.rad(180), 0))
buildLocker("Locker_2", CFrame.new(24, 0.5, -24) * CFrame.Angles(0, math.rad(180), 0))
buildLocker("Locker_3", CFrame.new(-10, 0.5, 24))
buildLocker("Locker_4", CFrame.new(12, 0.5, 24))

-- 5. Fusíveis (3), Pilhas (2), Gerador e Portão de Saída
local function buildPickup(
    name: string,
    pos: Vector3,
    color: Color3,
    tag: string,
    actionText: string,
    objectText: string
)
    local p = makePart({
        Name = name,
        Size = Vector3.new(1.1, 0.7, 0.7),
        CFrame = CFrame.new(pos),
        Color = color,
        Material = Enum.Material.Neon,
        Parent = mapFolder,
    })
    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = actionText
    prompt.ObjectText = objectText
    prompt.HoldDuration = if tag == "ObjectiveFuse" then 1.0 else 0
    prompt.MaxActivationDistance = 8
    prompt.Parent = p
    CollectionService:AddTag(p, tag)
end

buildPickup(
    "Fuse_1",
    Vector3.new(-32, 1.2, -18),
    Color3.fromRGB(255, 195, 65),
    "ObjectiveFuse",
    "Pegar",
    "Fusível Industrial"
)
buildPickup(
    "Fuse_2",
    Vector3.new(32, 1.2, -20),
    Color3.fromRGB(255, 195, 65),
    "ObjectiveFuse",
    "Pegar",
    "Fusível Industrial"
)
buildPickup(
    "Fuse_3",
    Vector3.new(22, 1.2, 20),
    Color3.fromRGB(255, 195, 65),
    "ObjectiveFuse",
    "Pegar",
    "Fusível Industrial"
)

buildPickup(
    "Battery_1",
    Vector3.new(-12, 1.1, -18),
    Color3.fromRGB(80, 235, 130),
    "BatteryPickup",
    "Pegar",
    "Pilha de Filmadora"
)
buildPickup(
    "Battery_2",
    Vector3.new(-22, 1.1, 18),
    Color3.fromRGB(80, 235, 130),
    "BatteryPickup",
    "Pegar",
    "Pilha de Filmadora"
)

local genModel = Instance.new("Model")
genModel.Name = "MainGenerator"
genModel.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
genModel.Parent = mapFolder
local genBody = makePart({
    Name = "GeneratorBody",
    Size = Vector3.new(5, 4.5, 3.5),
    CFrame = CFrame.new(-34, 2.75, 20),
    Color = Color3.fromRGB(110, 55, 45),
    Material = Enum.Material.DiamondPlate,
    Parent = genModel,
})
genModel.PrimaryPart = genBody
local genPrompt = Instance.new("ProximityPrompt")
genPrompt.ActionText = "Instalar Fusível"
genPrompt.ObjectText = "Gerador Principal"
genPrompt.HoldDuration = 3.5
genPrompt.MaxActivationDistance = 9
genPrompt.Parent = genBody
CollectionService:AddTag(genModel, "Generator")

local exitGate = makePart({
    Name = "ExitGateDoor",
    Size = Vector3.new(1, 10, 8),
    CFrame = CFrame.new(42, 5.5, 0),
    Color = Color3.fromRGB(45, 75, 55),
    Material = Enum.Material.Metal,
    Parent = mapFolder,
})
local exitPrompt = Instance.new("ProximityPrompt")
exitPrompt.ActionText = "Sem Energia"
exitPrompt.ObjectText = "Portão de Saída"
exitPrompt.HoldDuration = 2.0
exitPrompt.Enabled = false
exitPrompt.MaxActivationDistance = 9
exitPrompt.Parent = exitGate
CollectionService:AddTag(exitGate, "ExitGate")

-- 6. Nós de Patrulha do Stalker
local patrolPositions = {
    Vector3.new(28, 1.5, 0),
    Vector3.new(0, 1.5, 0),
    Vector3.new(-18, 1.5, -16),
    Vector3.new(18, 1.5, -16),
    Vector3.new(0, 1.5, 16),
}
for i, pos in patrolPositions do
    local node = makePart({
        Name = "PatrolNode_" .. tostring(i),
        Size = Vector3.new(1, 1, 1),
        CFrame = CFrame.new(pos),
        Transparency = 1,
        CanCollide = false,
        Parent = mapFolder,
    })
    node.CanQuery = false
    CollectionService:AddTag(node, "PatrolNode")
end

-- 7. Rig Brutamontes do Stalker (estilo Chris Walker — corpo musculoso, cicatrizes, olhos brilhantes e correntes)
local oldStalker = workspace:FindFirstChild("Stalker")
if oldStalker then
    oldStalker:Destroy()
end

local stalker = Instance.new("Model")
stalker.Name = "Stalker"
stalker.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
stalker.Parent = workspace

local hrp = makePart({
    Name = "HumanoidRootPart",
    Size = Vector3.new(2.6, 3.0, 1.8),
    CFrame = CFrame.new(30, 5.2, 0),
    Transparency = 1,
    Anchored = false,
    CanCollide = true,
    Parent = stalker,
})
stalker.PrimaryPart = hrp

local skinColor = Color3.fromRGB(168, 152, 142)
local scarColor = Color3.fromRGB(95, 32, 32)
local pantsColor = Color3.fromRGB(42, 44, 46)
local chainColor = Color3.fromRGB(68, 56, 48)

local function addLimb(
    name: string,
    size: Vector3,
    offset: CFrame,
    color: Color3,
    material: Enum.Material?,
    shape: Enum.PartType?
): Part
    local p = makePart({
        Name = name,
        Size = size,
        CFrame = hrp.CFrame * offset,
        Color = color,
        Material = material or Enum.Material.SmoothPlastic,
        Anchored = false,
        CanCollide = false,
        Parent = stalker,
    })
    if shape then
        p.Shape = shape
    end
    p.Massless = true
    local weld = Instance.new("WeldConstraint")
    weld.Part0 = hrp
    weld.Part1 = p
    weld.Parent = p
    return p
end

-- Tronco largo, corcunda e abdômen musculoso
addLimb("UpperTorso", Vector3.new(3.4, 2.2, 2.0), CFrame.new(0, 0.7, -0.1), skinColor, Enum.Material.Sand)
addLimb("LowerTorso", Vector3.new(2.8, 1.2, 1.7), CFrame.new(0, -0.75, 0), skinColor, Enum.Material.Sand)
addLimb(
    "Traps",
    Vector3.new(2.8, 0.9, 1.8),
    CFrame.new(0, 1.9, 0.15) * CFrame.Angles(math.rad(15), 0, 0),
    skinColor,
    Enum.Material.Sand
)
-- Cicatrizes no peito
addLimb(
    "ScarChest1",
    Vector3.new(1.5, 0.12, 0.08),
    CFrame.new(-0.4, 0.9, -1.02) * CFrame.Angles(0, 0, math.rad(-25)),
    scarColor
)
addLimb(
    "ScarChest2",
    Vector3.new(1.2, 0.1, 0.08),
    CFrame.new(0.55, 0.55, -1.02) * CFrame.Angles(0, 0, math.rad(30)),
    scarColor
)

-- Cabeça, rosto tenso, olhos pálidos brilhantes e boca
local head =
    addLimb("Head", Vector3.new(1.55, 1.65, 1.55), CFrame.new(0, 2.65, -0.25), skinColor, Enum.Material.Sand)
addLimb("Brow", Vector3.new(1.45, 0.28, 0.35), CFrame.new(0, 2.95, -0.95), skinColor, Enum.Material.Sand)
addLimb(
    "EyeLeft",
    Vector3.new(0.24, 0.16, 0.12),
    CFrame.new(-0.34, 2.74, -1.02),
    Color3.fromRGB(225, 240, 230),
    Enum.Material.Neon
)
addLimb(
    "EyeRight",
    Vector3.new(0.24, 0.16, 0.12),
    CFrame.new(0.34, 2.74, -1.02),
    Color3.fromRGB(225, 240, 230),
    Enum.Material.Neon
)
addLimb("MouthCavity", Vector3.new(0.75, 0.32, 0.15), CFrame.new(0, 2.22, -0.98), Color3.fromRGB(35, 14, 14))
addLimb("Teeth", Vector3.new(0.62, 0.12, 0.16), CFrame.new(0, 2.28, -1.0), Color3.fromRGB(205, 195, 175))
head.CanCollide = false

-- Braços enormes, punhos fechados e algemas + correntes enferrujadas
for _, side in { -1, 1 } do
    local tag = if side == -1 then "Left" else "Right"
    addLimb(
        tag .. "Shoulder",
        Vector3.new(1.35, 1.35, 1.35),
        CFrame.new(side * 2.25, 1.25, -0.05),
        skinColor,
        Enum.Material.Sand
    )
    addLimb(
        tag .. "UpperArm",
        Vector3.new(1.15, 1.7, 1.15),
        CFrame.new(side * 2.35, 0.05, -0.15) * CFrame.Angles(math.rad(-10), 0, math.rad(side * 6)),
        skinColor,
        Enum.Material.Sand
    )
    addLimb(
        tag .. "Forearm",
        Vector3.new(1.05, 1.6, 1.05),
        CFrame.new(side * 2.45, -1.3, -0.45) * CFrame.Angles(math.rad(-22), 0, 0),
        skinColor,
        Enum.Material.Sand
    )
    addLimb(
        tag .. "Fist",
        Vector3.new(1.1, 0.95, 1.1),
        CFrame.new(side * 2.45, -2.35, -0.7),
        skinColor,
        Enum.Material.Sand
    )

    -- Algema no pulso + elos de corrente pendurados
    addLimb(
        tag .. "Shackle",
        Vector3.new(1.22, 0.38, 1.22),
        CFrame.new(side * 2.45, -1.85, -0.6),
        chainColor,
        Enum.Material.CorrodedMetal
    )
    for linkIdx = 1, 4 do
        addLimb(
            tag .. "Chain_" .. tostring(linkIdx),
            Vector3.new(0.24, 0.48, 0.18),
            CFrame.new(side * (2.65 + linkIdx * 0.08), -2.1 - linkIdx * 0.38, -0.55 + linkIdx * 0.06)
                * CFrame.Angles(0, math.rad(if linkIdx % 2 == 0 then 90 else 0), 0),
            chainColor,
            Enum.Material.CorrodedMetal
        )
    end
end

-- Pernas com calça rasgada de manicômio e pés pesados
addLimb("Pelvis", Vector3.new(2.9, 0.85, 1.85), CFrame.new(0, -1.55, 0), pantsColor, Enum.Material.Fabric)
for _, side in { -1, 1 } do
    local tag = if side == -1 then "Left" else "Right"
    addLimb(
        tag .. "UpperLeg",
        Vector3.new(1.25, 1.6, 1.3),
        CFrame.new(side * 0.82, -2.55, 0),
        pantsColor,
        Enum.Material.Fabric
    )
    addLimb(
        tag .. "LowerLeg",
        Vector3.new(1.1, 1.3, 1.15),
        CFrame.new(side * 0.82, -3.75, 0.05),
        pantsColor,
        Enum.Material.Fabric
    )
    addLimb(
        tag .. "Foot",
        Vector3.new(1.15, 0.5, 1.55),
        CFrame.new(side * 0.82, -4.45, -0.15),
        skinColor,
        Enum.Material.Sand
    )
end

local hum = Instance.new("Humanoid")
hum.WalkSpeed = 9.5
hum.HipHeight = 3.2
hum.RequiresNeck = false
hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
hum.MaxHealth = 99999
hum.Health = 99999
hum.Parent = stalker

if recording then
    ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end

print(
    "[Bootstrap] Mapa graybox Outlast criado! Confira no painel Properties: Lighting.LightingStyle = Realistic, Lighting.PrioritizeLightingQuality = true, Workspace.StreamingEnabled = true e VoiceChatService.UseAudioApi = Enabled."
)
