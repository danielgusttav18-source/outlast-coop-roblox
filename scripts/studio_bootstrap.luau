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

-- 7. Rig Brutamontes do Stalker ("Gordão" estilo Chris Walker — articulado via Motor6D)
local oldStalker = workspace:FindFirstChild("Stalker")
if oldStalker then
    oldStalker:Destroy()
end

local stalker = Instance.new("Model")
stalker.Name = "Stalker"
stalker.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
stalker:SetAttribute("StalkerRigVersion", "BruteV2")
stalker.Parent = workspace

local hrp = makePart({
    Name = "HumanoidRootPart",
    Size = Vector3.new(2.8, 3.0, 2.0),
    CFrame = CFrame.new(30, 5.4, 0),
    Transparency = 1,
    Anchored = false,
    CanCollide = true,
    Parent = stalker,
})
stalker.PrimaryPart = hrp

local skinPale = Color3.fromRGB(178, 166, 152)
local skinShadow = Color3.fromRGB(146, 134, 122)
local scarDark = Color3.fromRGB(102, 38, 34)
local pantsDark = Color3.fromRGB(36, 40, 42)
local pantsTrim = Color3.fromRGB(48, 52, 54)
local ironRust = Color3.fromRGB(64, 52, 44)
local ironDark = Color3.fromRGB(44, 38, 34)

local function makeRigPart(
    name: string,
    size: Vector3,
    cf: CFrame,
    color: Color3,
    material: Enum.Material?,
    shape: Enum.PartType?
): Part
    local p = makePart({
        Name = name,
        Size = size,
        CFrame = cf,
        Color = color,
        Material = material or Enum.Material.Concrete,
        Anchored = false,
        CanCollide = false,
        Parent = stalker,
    })
    if shape then
        p.Shape = shape
    end
    p.Massless = true
    return p
end

local function weldDetail(
    parentPart: BasePart,
    name: string,
    size: Vector3,
    offset: CFrame,
    color: Color3,
    material: Enum.Material?,
    shape: Enum.PartType?
): Part
    local p = makeRigPart(name, size, parentPart.CFrame * offset, color, material, shape)
    local w = Instance.new("WeldConstraint")
    w.Part0 = parentPart
    w.Part1 = p
    w.Parent = p
    return p
end

local function createMotor(name: string, part0: BasePart, part1: BasePart, c0: CFrame, c1: CFrame): Motor6D
    part1.CFrame = part0.CFrame * c0 * c1:Inverse()
    local m = Instance.new("Motor6D")
    m.Name = name
    m.Part0 = part0
    m.Part1 = part1
    m.C0 = c0
    m.C1 = c1
    m.Parent = part0
    return m
end

-- === QUADRIL / PELVE (calça rasgada + cinto) ===
local lowerTorso = makeRigPart(
    "LowerTorso",
    Vector3.new(3.1, 1.3, 2.05),
    hrp.CFrame * CFrame.new(0, -1.0, 0),
    pantsDark,
    Enum.Material.Fabric
)
createMotor("RootJoint", hrp, lowerTorso, CFrame.new(0, -1.0, 0), CFrame.new(0, 0, 0))
-- Cinto e cós da calça
weldDetail(
    lowerTorso,
    "Belt",
    Vector3.new(3.22, 0.28, 2.16),
    CFrame.new(0, 0.50, 0),
    ironDark,
    Enum.Material.Leather
)
weldDetail(
    lowerTorso,
    "BeltBuckle",
    Vector3.new(0.55, 0.34, 0.14),
    CFrame.new(0, 0.50, -1.08),
    ironRust,
    Enum.Material.CorrodedMetal
)

-- === TRONCO LARGO, BARRIGA FORTE, PEITORAL E CORCUNDA ===
local upperTorso = makeRigPart(
    "UpperTorso",
    Vector3.new(3.7, 2.4, 2.25),
    lowerTorso.CFrame * CFrame.new(0, 1.7, -0.08),
    skinPale,
    Enum.Material.Concrete
)
createMotor("Waist", lowerTorso, upperTorso, CFrame.new(0, 0.6, 0), CFrame.new(0, -1.1, 0.08))

-- Peitorais esculpidos + abdômen largo + trapézio/corcunda enorme
weldDetail(upperTorso, "PecLeft", Vector3.new(1.55, 1.05, 0.45), CFrame.new(-0.88, 0.48, -1.05), skinPale)
weldDetail(upperTorso, "PecRight", Vector3.new(1.55, 1.05, 0.45), CFrame.new(0.88, 0.48, -1.05), skinPale)
weldDetail(upperTorso, "BellyUpper", Vector3.new(2.75, 0.72, 0.48), CFrame.new(0, -0.35, -1.02), skinPale)
weldDetail(upperTorso, "BellyLower", Vector3.new(2.85, 0.68, 0.52), CFrame.new(0, -0.95, -0.98), skinShadow)
weldDetail(
    upperTorso,
    "TrapsHunch",
    Vector3.new(3.25, 1.12, 2.05),
    CFrame.new(0, 1.38, 0.22) * CFrame.Angles(math.rad(16), 0, 0),
    skinPale
)
weldDetail(upperTorso, "SpineRidge", Vector3.new(0.6, 1.9, 0.38), CFrame.new(0, 0.2, 1.12), skinShadow)

-- Cicatrizes profundas no peito, abdômen e ombro
weldDetail(
    upperTorso,
    "ScarChest1",
    Vector3.new(1.65, 0.11, 0.09),
    CFrame.new(-0.72, 0.65, -1.28) * CFrame.Angles(0, 0, math.rad(-28)),
    scarDark,
    Enum.Material.SmoothPlastic
)
weldDetail(
    upperTorso,
    "ScarChest2",
    Vector3.new(1.35, 0.10, 0.09),
    CFrame.new(0.85, 0.35, -1.28) * CFrame.Angles(0, 0, math.rad(34)),
    scarDark,
    Enum.Material.SmoothPlastic
)
weldDetail(
    upperTorso,
    "ScarChest3",
    Vector3.new(0.95, 0.09, 0.09),
    CFrame.new(-0.25, -0.35, -1.27) * CFrame.Angles(0, 0, math.rad(18)),
    scarDark,
    Enum.Material.SmoothPlastic
)
weldDetail(
    upperTorso,
    "ScarTrap",
    Vector3.new(1.1, 0.09, 0.09),
    CFrame.new(0.9, 1.4, -0.82) * CFrame.Angles(0, 0, math.rad(-40)),
    scarDark,
    Enum.Material.SmoothPlastic
)

-- === CABEÇA ESCULPIDA (SOBRANCELHA CARREGADA, OLHOS BRILHANTES E BOCA COM DENTES) ===
local head = makeRigPart(
    "Head",
    Vector3.new(1.68, 1.74, 1.68),
    upperTorso.CFrame * CFrame.new(0, 2.1, -0.32),
    skinPale,
    Enum.Material.Concrete
)
createMotor("Neck", upperTorso, head, CFrame.new(0, 1.32, -0.22), CFrame.new(0, -0.78, 0.1))

-- Crânio, maxilar largo, sobrancelha furiosa, cavidades oculares escuras e olhos Neon
weldDetail(
    head,
    "BrowRidge",
    Vector3.new(1.62, 0.32, 0.42),
    CFrame.new(0, 0.34, -0.78) * CFrame.Angles(math.rad(10), 0, 0),
    skinShadow
)
weldDetail(head, "JawHeavy", Vector3.new(1.48, 0.56, 1.42), CFrame.new(0, -0.56, -0.14), skinPale)
weldDetail(head, "CheekLeft", Vector3.new(0.45, 0.42, 0.36), CFrame.new(-0.56, -0.05, -0.74), skinPale)
weldDetail(head, "CheekRight", Vector3.new(0.45, 0.42, 0.36), CFrame.new(0.56, -0.05, -0.74), skinPale)
weldDetail(head, "NoseBridge", Vector3.new(0.28, 0.38, 0.34), CFrame.new(0, 0.06, -0.84), skinShadow)

weldDetail(
    head,
    "EyeSocketL",
    Vector3.new(0.42, 0.26, 0.18),
    CFrame.new(-0.36, 0.16, -0.80),
    Color3.fromRGB(22, 18, 18),
    Enum.Material.SmoothPlastic
)
weldDetail(
    head,
    "EyeSocketR",
    Vector3.new(0.42, 0.26, 0.18),
    CFrame.new(0.36, 0.16, -0.80),
    Color3.fromRGB(22, 18, 18),
    Enum.Material.SmoothPlastic
)
local eyeL = weldDetail(
    head,
    "EyeLeft",
    Vector3.new(0.20, 0.13, 0.10),
    CFrame.new(-0.36, 0.16, -0.88),
    Color3.fromRGB(235, 248, 240),
    Enum.Material.Neon
)
weldDetail(
    head,
    "EyeRight",
    Vector3.new(0.20, 0.13, 0.10),
    CFrame.new(0.36, 0.16, -0.88),
    Color3.fromRGB(235, 248, 240),
    Enum.Material.Neon
)

-- Brilho sutil nos olhos para destacar na escuridão sem estourar o orçamento de sombras
local eyeGlow = Instance.new("PointLight")
eyeGlow.Name = "EyeEerieGlow"
eyeGlow.Color = Color3.fromRGB(200, 230, 210)
eyeGlow.Brightness = 0.45
eyeGlow.Range = 5.5
eyeGlow.Shadows = false
eyeGlow.Parent = eyeL

-- Boca aberta rosnando com arcadas de dentes
weldDetail(
    head,
    "MouthCavity",
    Vector3.new(0.84, 0.38, 0.22),
    CFrame.new(0, -0.38, -0.80),
    Color3.fromRGB(32, 10, 10),
    Enum.Material.SmoothPlastic
)
weldDetail(
    head,
    "TeethUpper",
    Vector3.new(0.70, 0.12, 0.16),
    CFrame.new(0, -0.26, -0.84),
    Color3.fromRGB(215, 206, 184),
    Enum.Material.SmoothPlastic
)
weldDetail(
    head,
    "TeethLower",
    Vector3.new(0.66, 0.10, 0.16),
    CFrame.new(0, -0.49, -0.84),
    Color3.fromRGB(205, 195, 172),
    Enum.Material.SmoothPlastic
)
-- Cicatrizes faciais (testa e bochechas, marca registrada do Chris Walker)
weldDetail(
    head,
    "ScarForeheadL",
    Vector3.new(0.08, 0.52, 0.08),
    CFrame.new(-0.34, 0.56, -0.83) * CFrame.Angles(0, 0, math.rad(-14)),
    scarDark,
    Enum.Material.SmoothPlastic
)
weldDetail(
    head,
    "ScarForeheadR",
    Vector3.new(0.08, 0.46, 0.08),
    CFrame.new(0.38, 0.54, -0.83) * CFrame.Angles(0, 0, math.rad(16)),
    scarDark,
    Enum.Material.SmoothPlastic
)
weldDetail(
    head,
    "ScarCheekL",
    Vector3.new(0.45, 0.08, 0.08),
    CFrame.new(-0.56, -0.28, -0.83) * CFrame.Angles(0, 0, math.rad(25)),
    scarDark,
    Enum.Material.SmoothPlastic
)
weldDetail(
    head,
    "ScarCheekR",
    Vector3.new(0.45, 0.08, 0.08),
    CFrame.new(0.56, -0.28, -0.83) * CFrame.Angles(0, 0, math.rad(-25)),
    scarDark,
    Enum.Material.SmoothPlastic
)

-- === BRAÇOS ENORMES ARTICULADOS + PUNHOS COM DEDOS + ALGEMAS E CORRENTES PENDURADAS ===
for _, side in { -1, 1 } do
    local tag = if side == -1 then "Left" else "Right"

    local upperArm = makeRigPart(
        tag .. "UpperArm",
        Vector3.new(1.48, 2.05, 1.48),
        upperTorso.CFrame * CFrame.new(side * 2.55, 0.35, -0.05),
        skinPale,
        Enum.Material.Concrete
    )
    createMotor(
        tag .. "Shoulder",
        upperTorso,
        upperArm,
        CFrame.new(side * 2.45, 0.85, -0.05) * CFrame.Angles(math.rad(-8), 0, math.rad(side * 8)),
        CFrame.new(0, 0.72, 0)
    )
    -- Deltoide gigante e cicatriz no braço
    weldDetail(
        upperArm,
        tag .. "Deltoid",
        Vector3.new(1.75, 1.42, 1.68),
        CFrame.new(side * 0.12, 0.55, 0),
        skinPale
    )
    weldDetail(
        upperArm,
        tag .. "ArmScar",
        Vector3.new(0.10, 0.85, 0.10),
        CFrame.new(side * 0.72, -0.1, -0.45) * CFrame.Angles(0, 0, math.rad(side * 22)),
        scarDark,
        Enum.Material.SmoothPlastic
    )

    local lowerArm = makeRigPart(
        tag .. "LowerArm",
        Vector3.new(1.32, 1.85, 1.32),
        upperArm.CFrame * CFrame.new(0, -1.75, -0.15),
        skinPale,
        Enum.Material.Concrete
    )
    createMotor(
        tag .. "Elbow",
        upperArm,
        lowerArm,
        CFrame.new(0, -0.95, 0) * CFrame.Angles(math.rad(18), 0, 0),
        CFrame.new(0, 0.85, 0)
    )

    -- Mão enorme com dedos curvados em garra/punho
    local hand = weldDetail(
        lowerArm,
        tag .. "Hand",
        Vector3.new(1.22, 0.92, 1.24),
        CFrame.new(0, -1.25, -0.12),
        skinPale
    )
    weldDetail(
        hand,
        tag .. "Thumb",
        Vector3.new(0.38, 0.62, 0.44),
        CFrame.new(-side * 0.55, -0.15, -0.42) * CFrame.Angles(math.rad(28), 0, math.rad(-side * 24)),
        skinShadow
    )
    for fingerIdx = 1, 3 do
        local fOffset = (fingerIdx - 2) * 0.34
        weldDetail(
            hand,
            tag .. "Finger_" .. tostring(fingerIdx),
            Vector3.new(0.28, 0.64, 0.42),
            CFrame.new(fOffset, -0.58, -0.22) * CFrame.Angles(math.rad(-25), 0, 0),
            skinShadow
        )
    end

    -- Algema grossa dupla no pulso + corrente articulada balançando
    weldDetail(
        lowerArm,
        tag .. "ShackleMain",
        Vector3.new(1.52, 0.44, 1.52),
        CFrame.new(0, -0.58, 0),
        ironRust,
        Enum.Material.CorrodedMetal
    )
    weldDetail(
        lowerArm,
        tag .. "ShackleRing",
        Vector3.new(1.58, 0.22, 1.58),
        CFrame.new(0, -0.28, 0),
        ironDark,
        Enum.Material.CorrodedMetal
    )

    local chainRoot = makeRigPart(
        tag .. "ChainRoot",
        Vector3.new(0.32, 0.52, 0.22),
        lowerArm.CFrame * CFrame.new(side * 0.78, -0.82, 0.1),
        ironRust,
        Enum.Material.CorrodedMetal
    )
    createMotor(
        tag .. "ChainJoint",
        lowerArm,
        chainRoot,
        CFrame.new(side * 0.78, -0.58, 0.05),
        CFrame.new(0, 0.26, 0)
    )
    for linkIdx = 1, 6 do
        local yDrop = -linkIdx * 0.42
        local curveBack = linkIdx * 0.14
        local curveOut = side * (0.08 * linkIdx)
        weldDetail(
            chainRoot,
            tag .. "ChainLink_" .. tostring(linkIdx),
            Vector3.new(0.30, 0.54, 0.20),
            CFrame.new(curveOut, yDrop, curveBack)
                * CFrame.Angles(math.rad(12), math.rad(if linkIdx % 2 == 0 then 90 else 0), 0),
            if linkIdx % 2 == 0 then ironRust else ironDark,
            Enum.Material.CorrodedMetal
        )
    end
end

-- === PERNAS ARTICULADAS COM CALÇA RASGADA, JOELHOS EXPOSTOS E PÉS PESADOS ===
for _, side in { -1, 1 } do
    local tag = if side == -1 then "Left" else "Right"

    local upperLeg = makeRigPart(
        tag .. "UpperLeg",
        Vector3.new(1.42, 1.6, 1.48),
        lowerTorso.CFrame * CFrame.new(side * 0.92, -1.22, 0),
        pantsDark,
        Enum.Material.Fabric
    )
    createMotor(tag .. "Hip", lowerTorso, upperLeg, CFrame.new(side * 0.92, -0.5, 0), CFrame.new(0, 0.72, 0))
    -- Rasgo expondo pele/joelho pálido
    weldDetail(
        upperLeg,
        tag .. "KneeExposed",
        Vector3.new(0.95, 0.62, 0.45),
        CFrame.new(0, -0.72, -0.58),
        skinShadow
    )

    local lowerLeg = makeRigPart(
        tag .. "LowerLeg",
        Vector3.new(1.32, 1.45, 1.36),
        upperLeg.CFrame * CFrame.new(0, -1.44, 0.05),
        pantsDark,
        Enum.Material.Fabric
    )
    createMotor(tag .. "Knee", upperLeg, lowerLeg, CFrame.new(0, -0.78, 0), CFrame.new(0, 0.66, -0.04))
    -- Barra rasgada da calça + tornozelo e pé descalço robusto
    weldDetail(
        lowerLeg,
        tag .. "PantCuff",
        Vector3.new(1.42, 0.30, 1.46),
        CFrame.new(0, -0.46, 0),
        pantsTrim,
        Enum.Material.Fabric
    )
    weldDetail(lowerLeg, tag .. "Ankle", Vector3.new(1.02, 0.38, 1.04), CFrame.new(0, -0.74, 0), skinShadow)
    weldDetail(lowerLeg, tag .. "Foot", Vector3.new(1.26, 0.52, 1.76), CFrame.new(0, -0.98, -0.24), skinPale)
end

local hum = Instance.new("Humanoid")
hum.WalkSpeed = 9.5
hum.HipHeight = 3.4
hum.RequiresNeck = false
hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
hum.MaxHealth = 99999
hum.Health = 99999
hum.Parent = stalker

if recording then
    ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end

print(
    "[Bootstrap] Mapa graybox Outlast + Stalker Brutamontes articulado criado! Confira no painel Properties: Lighting.LightingStyle = Realistic, Lighting.PrioritizeLightingQuality = true, Workspace.StreamingEnabled = true e VoiceChatService.UseAudioApi = Enabled."
)
