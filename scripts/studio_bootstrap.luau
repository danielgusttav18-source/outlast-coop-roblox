--!strict
-- Execute via Command Bar (Ctrl+Enter / Correr) ou MCP execute_luau em datamodel_type = "Edit"

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local recording = ChangeHistoryService:TryBeginRecording(
    "BootstrapOutlastAsylum",
    "Montar Ala Psiquiátrica completa Outlast Co-op + Stalker Brutamontes"
)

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
    p.Color = props.Color or Color3.fromRGB(72, 76, 74)
    p.Material = props.Material or Enum.Material.Concrete
    p.Anchored = if props.Anchored ~= nil then props.Anchored else true
    p.CanCollide = if props.CanCollide ~= nil then props.CanCollide else true
    p.Transparency = props.Transparency or 0
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Parent = props.Parent
    return p
end

-- 1. Iluminação cinematográfica de terror (escura e opressiva, mas legível sem breu total)
Lighting.ClockTime = 0
Lighting.Brightness = 0.45
Lighting.Ambient = Color3.fromRGB(24, 28, 30)
Lighting.OutdoorAmbient = Color3.fromRGB(16, 20, 22)
Lighting.GlobalShadows = true
Lighting.ShadowSoftness = 0.25
Lighting.EnvironmentDiffuseScale = 0.28
Lighting.EnvironmentSpecularScale = 0.85
Lighting.ExposureCompensation = 0.15

local oldAtm = Lighting:FindFirstChildOfClass("Atmosphere")
if oldAtm then
    oldAtm:Destroy()
end
local atm = Instance.new("Atmosphere")
atm.Density = 0.30
atm.Offset = 0.18
atm.Color = Color3.fromRGB(24, 32, 28)
atm.Decay = Color3.fromRGB(10, 14, 14)
atm.Haze = 1.35
atm.Glare = 0
atm.Parent = Lighting

-- 2. Limpa versão anterior e cria a Ala Psiquiátrica completa (240 x 180 studs, pé-direito 14)
local existingMap = workspace:FindFirstChild("OutlastGrayboxMap")
if existingMap then
    existingMap:Destroy()
end

local mapFolder = Instance.new("Folder")
mapFolder.Name = "OutlastGrayboxMap"
mapFolder.Parent = workspace

local WALL_H = 14
local WALL_Y = WALL_H / 2
local COLOR_WALL = Color3.fromRGB(68, 72, 70)
local COLOR_TRIM = Color3.fromRGB(48, 56, 52)
local COLOR_FLOOR = Color3.fromRGB(46, 48, 46)
local COLOR_CEILING = Color3.fromRGB(36, 38, 38)

-- Chão e teto da ala inteira (240 x 180 studs)
makePart({
    Name = "Floor",
    Size = Vector3.new(240, 1, 180),
    CFrame = CFrame.new(0, 0, 0),
    Color = COLOR_FLOOR,
    Material = Enum.Material.Concrete,
    Parent = mapFolder,
})
makePart({
    Name = "Ceiling",
    Size = Vector3.new(240, 1, 180),
    CFrame = CFrame.new(0, WALL_H + 0.5, 0),
    Color = COLOR_CEILING,
    Material = Enum.Material.Concrete,
    Parent = mapFolder,
})

local function wallX(name: string, x1: number, x2: number, z: number, color: Color3?)
    local len = math.abs(x2 - x1)
    if len < 0.1 then
        return
    end
    local mid = (x1 + x2) / 2
    makePart({
        Name = name,
        Size = Vector3.new(len, WALL_H, 1),
        CFrame = CFrame.new(mid, WALL_Y, z),
        Color = color or COLOR_WALL,
        Parent = mapFolder,
    })
end

local function wallZ(name: string, z1: number, z2: number, x: number, color: Color3?)
    local len = math.abs(z2 - z1)
    if len < 0.1 then
        return
    end
    local mid = (z1 + z2) / 2
    makePart({
        Name = name,
        Size = Vector3.new(1, WALL_H, len),
        CFrame = CFrame.new(x, WALL_Y, mid),
        Color = color or COLOR_WALL,
        Parent = mapFolder,
    })
end

local function addDoorHeader(name: string, pos: Vector3, alongX: boolean, gapWidth: number)
    local headerH = WALL_H - 9.5
    local size = if alongX then Vector3.new(gapWidth, headerH, 1) else Vector3.new(1, headerH, gapWidth)
    makePart({
        Name = name,
        Size = size,
        CFrame = CFrame.new(pos.X, 9.5 + headerH / 2, pos.Z),
        Color = COLOR_TRIM,
        Parent = mapFolder,
    })
end

-- Paredes externas do complexo
wallX("OuterNorth", -120, 120, -90)
wallX("OuterSouth", -120, 120, 90)
wallZ("OuterWest", -90, 90, -120)
wallZ("OuterEast", -90, 90, 120)

-- === RECEPÇÃO / ENTRADA (X: -120 a -90, Z: -30 a +30) ===
wallX("ReceptionNorth", -120, -90, -30)
wallX("ReceptionSouth", -120, -90, 30)
wallZ("ReceptionDivTop", -90, -4, -90)
wallZ("ReceptionDivBot", 4, 90, -90)
addDoorHeader("ReceptionArch", Vector3.new(-90, 0, 0), false, 8)

-- Balcão da recepção e detalhe de hospital
makePart({
    Name = "ReceptionDesk",
    Size = Vector3.new(3.5, 3.6, 16),
    CFrame = CFrame.new(-100, 2.3, -14),
    Color = Color3.fromRGB(64, 52, 44),
    Material = Enum.Material.Wood,
    Parent = mapFolder,
})

-- === CORREDOR PRINCIPAL (Z: -10 a +10, X: -90 a +120) ===
-- Parede Norte do corredor (vãos de 6 studs em X = -58, +8, +76)
wallX("SpineN1", -90, -61, -10)
wallX("SpineN2", -55, 5, -10)
wallX("SpineN3", 11, 73, -10)
wallX("SpineN4", 79, 120, -10)
addDoorHeader("Hdr_N1", Vector3.new(-58, 0, -10), true, 6)
addDoorHeader("Hdr_N2", Vector3.new(8, 0, -10), true, 6)
addDoorHeader("Hdr_N3", Vector3.new(76, 0, -10), true, 6)

-- Parede Sul do corredor (vãos de 6 studs em X = -52, +18, +84)
wallX("SpineS1", -90, -55, 10)
wallX("SpineS2", -49, 15, 10)
wallX("SpineS3", 21, 81, 10)
wallX("SpineS4", 87, 120, 10)
addDoorHeader("Hdr_S1", Vector3.new(-52, 0, 10), true, 6)
addDoorHeader("Hdr_S2", Vector3.new(18, 0, 10), true, 6)
addDoorHeader("Hdr_S3", Vector3.new(84, 0, 10), true, 6)

-- Pilastras ao longo do corredor principal (atmosfera e cobertura visual)
for _, px in { -72, -32, 2, 42, 66, 98 } do
    for _, pz in { -9.2, 9.2 } do
        makePart({
            Name = "Pillar_" .. tostring(px) .. "_" .. tostring(pz),
            Size = Vector3.new(1.4, WALL_H, 1.4),
            CFrame = CFrame.new(px, WALL_Y, pz),
            Color = COLOR_TRIM,
            Parent = mapFolder,
        })
    end
end

-- === CORREDOR DE SERVIÇO NORTE (Z: -90 a -76) E DIVISÓRIAS DA ALA NORTE ===
wallX("ServN1", -90, -61, -76)
wallX("ServN2", -55, 5, -76)
wallX("ServN3", 11, 73, -76)
wallX("ServN4", 79, 120, -76)
addDoorHeader("Hdr_SN1", Vector3.new(-58, 0, -76), true, 6)
addDoorHeader("Hdr_SN2", Vector3.new(8, 0, -76), true, 6)
addDoorHeader("Hdr_SN3", Vector3.new(76, 0, -76), true, 6)

-- Divisórias entre Celas (-25) e Enfermaria/Arquivos (+40)
wallZ("DivNorth_1", -76, -10, -25)
wallZ("DivNorth_2", -76, -10, 40)

-- === CORREDOR DE SERVIÇO SUL (Z: +76 a +90) E DIVISÓRIAS DA ALA SUL ===
wallX("ServS1", -90, -55, 76)
wallX("ServS2", -49, 14, 76)
wallX("ServS3", 22, 80, 76)
wallX("ServS4", 88, 120, 76)
addDoorHeader("Hdr_SS1", Vector3.new(-52, 0, 76), true, 6)
addDoorHeader("Hdr_SS2", Vector3.new(18, 0, 76), true, 8)
addDoorHeader("Hdr_SS3", Vector3.new(84, 0, 76), true, 8)

-- Divisórias entre Refeitório (-15) e Casa de Máquinas/Necrotério (+50)
wallZ("DivSouth_1", 10, 76, -15)
wallZ("DivSouth_2", 10, 76, 50)

-- === PROPS AMBIENTAIS (CELAS, ENFERMARIA, ARQUIVOS, REFEITÓRIO, GERADOR, NECROTÉRIO) ===
-- Bloco de Celas (NW: X -90..-25, Z -76..-10)
for _, cellZ in { -32, -54 } do
    wallX("CellWall_" .. tostring(cellZ), -90, -72, cellZ, COLOR_TRIM)
end
-- Grades nas celas (com abertura para entrar)
for _, barZ in { -22, -42, -62 } do
    for b = 0, 3 do
        makePart({
            Name = "CellBar_" .. tostring(barZ) .. "_" .. tostring(b),
            Size = Vector3.new(0.28, WALL_H, 0.28),
            CFrame = CFrame.new(-72, WALL_Y, barZ - 6 + b * 1.4),
            Color = Color3.fromRGB(48, 50, 52),
            Material = Enum.Material.Metal,
            Parent = mapFolder,
        })
    end
end

-- Enfermaria (North Center: X -25..+40, Z -76..-10) — camas hospitalares e mesa cirúrgica
for _, bedX in { -14, -2, 22, 32 } do
    makePart({
        Name = "HospitalBed_" .. tostring(bedX),
        Size = Vector3.new(4.2, 2.4, 8.2),
        CFrame = CFrame.new(bedX, 1.7, -28),
        Color = Color3.fromRGB(130, 138, 134),
        Material = Enum.Material.Metal,
        Parent = mapFolder,
    })
end
makePart({
    Name = "SurgeryTable",
    Size = Vector3.new(4.5, 3.0, 9.5),
    CFrame = CFrame.new(8, 2.0, -52),
    Color = Color3.fromRGB(115, 128, 126),
    Material = Enum.Material.Metal,
    Parent = mapFolder,
})

-- Arquivos / Escritório (NE: X +40..+120, Z -76..-10) — estantes de stealth
for _, shelfX in { 56, 72, 90, 106 } do
    makePart({
        Name = "ArchiveShelf_" .. tostring(shelfX),
        Size = Vector3.new(2.4, 8.5, 22),
        CFrame = CFrame.new(shelfX, 4.75, -42),
        Color = Color3.fromRGB(56, 62, 58),
        Material = Enum.Material.Metal,
        Parent = mapFolder,
    })
end

-- Refeitório (SW: X -90..-15, Z +10..+76) — mesas longas + uma mesa tombada para cobertura
for _, tblZ in { 28, 44, 60 } do
    makePart({
        Name = "CafeteriaTable_" .. tostring(tblZ),
        Size = Vector3.new(14, 2.8, 4.2),
        CFrame = CFrame.new(-68, 1.9, tblZ),
        Color = Color3.fromRGB(82, 72, 62),
        Material = Enum.Material.Wood,
        Parent = mapFolder,
    })
end
makePart({
    Name = "TippedTableCover",
    Size = Vector3.new(12, 4.0, 0.8),
    CFrame = CFrame.new(-34, 2.5, 42) * CFrame.Angles(0, math.rad(18), 0),
    Color = Color3.fromRGB(78, 68, 58),
    Material = Enum.Material.Wood,
    Parent = mapFolder,
})

-- Necrotério (SE: X +50..+120, Z +10..+76) — mesas metálicas
for _, mX in { 68, 92 } do
    for _, mZ in { 32, 54 } do
        makePart({
            Name = "MorgueTable_" .. tostring(mX) .. "_" .. tostring(mZ),
            Size = Vector3.new(4.2, 3.0, 8.5),
            CFrame = CFrame.new(mX, 2.0, mZ),
            Color = Color3.fromRGB(108, 118, 118),
            Material = Enum.Material.Metal,
            Parent = mapFolder,
        })
    end
end

-- === ILUMINAÇÃO CINEMATOGRÁFICA (teto seguro <= 10 luzes com sombra + fill suave nas alas) ===
local function addCeilingLamp(
    name: string,
    pos: Vector3,
    color: Color3,
    brightness: number,
    range: number,
    castShadows: boolean
)
    local lamp = makePart({
        Name = name,
        Size = Vector3.new(3.2, 0.35, 1.0),
        CFrame = CFrame.new(pos),
        Color = color,
        Material = Enum.Material.Neon,
        Parent = mapFolder,
    })
    if castShadows then
        local spot = Instance.new("SpotLight")
        spot.Face = Enum.NormalId.Bottom
        spot.Brightness = brightness
        spot.Range = range
        spot.Angle = 115
        spot.Color = color
        spot.Shadows = true
        spot.Parent = lamp
    else
        local pt = Instance.new("PointLight")
        pt.Brightness = brightness
        pt.Range = range
        pt.Color = color
        pt.Shadows = false
        pt.Parent = lamp
    end
end

-- Luzes principais com sombra no corredor + recepção + cirurgia + gerador + saída (9 no total)
addCeilingLamp(
    "Lamp_Reception",
    Vector3.new(-105, WALL_H - 0.3, 0),
    Color3.fromRGB(205, 225, 210),
    1.8,
    36,
    true
)
addCeilingLamp("Lamp_Spine1", Vector3.new(-74, WALL_H - 0.3, 0), Color3.fromRGB(185, 215, 195), 1.6, 34, true)
addCeilingLamp("Lamp_Spine2", Vector3.new(-24, WALL_H - 0.3, 0), Color3.fromRGB(185, 215, 195), 1.5, 34, true)
addCeilingLamp("Lamp_Spine3", Vector3.new(26, WALL_H - 0.3, 0), Color3.fromRGB(185, 215, 195), 1.5, 34, true)
addCeilingLamp("Lamp_Spine4", Vector3.new(76, WALL_H - 0.3, 0), Color3.fromRGB(185, 215, 195), 1.6, 34, true)
addCeilingLamp("Lamp_ExitRed", Vector3.new(112, WALL_H - 0.3, 0), Color3.fromRGB(235, 75, 65), 1.8, 30, true)
addCeilingLamp(
    "Lamp_Surgery",
    Vector3.new(8, WALL_H - 0.3, -52),
    Color3.fromRGB(185, 235, 215),
    1.7,
    36,
    true
)
addCeilingLamp(
    "Lamp_GeneratorRed",
    Vector3.new(18, WALL_H - 0.3, 46),
    Color3.fromRGB(240, 95, 70),
    1.7,
    38,
    true
)

-- Luzes suaves de preenchimento nas salas e corredores de serviço (sem sombra = zero flicker)
addCeilingLamp(
    "Fill_Cells",
    Vector3.new(-58, WALL_H - 0.3, -42),
    Color3.fromRGB(150, 175, 165),
    0.85,
    44,
    false
)
addCeilingLamp(
    "Fill_Archives",
    Vector3.new(80, WALL_H - 0.3, -42),
    Color3.fromRGB(165, 170, 150),
    0.75,
    44,
    false
)
addCeilingLamp(
    "Fill_Cafeteria",
    Vector3.new(-52, WALL_H - 0.3, 44),
    Color3.fromRGB(175, 180, 165),
    0.85,
    46,
    false
)
addCeilingLamp(
    "Fill_Morgue",
    Vector3.new(84, WALL_H - 0.3, 44),
    Color3.fromRGB(145, 185, 185),
    0.8,
    44,
    false
)
addCeilingLamp(
    "Fill_ServN_W",
    Vector3.new(-42, WALL_H - 0.3, -83),
    Color3.fromRGB(155, 175, 165),
    0.7,
    38,
    false
)
addCeilingLamp(
    "Fill_ServN_E",
    Vector3.new(54, WALL_H - 0.3, -83),
    Color3.fromRGB(155, 175, 165),
    0.7,
    38,
    false
)
addCeilingLamp(
    "Fill_ServS_W",
    Vector3.new(-42, WALL_H - 0.3, 83),
    Color3.fromRGB(155, 175, 165),
    0.7,
    38,
    false
)
addCeilingLamp(
    "Fill_ServS_E",
    Vector3.new(54, WALL_H - 0.3, 83),
    Color3.fromRGB(155, 175, 165),
    0.7,
    38,
    false
)

-- Spawn dos jogadores na Recepção olhando para o corredor principal (+X)
local spawnLoc = Instance.new("SpawnLocation")
spawnLoc.Name = "MatchSpawn"
spawnLoc.Size = Vector3.new(10, 1, 10)
spawnLoc.CFrame = CFrame.new(-108, 0.6, 0) * CFrame.Angles(0, math.rad(-90), 0)
spawnLoc.Anchored = true
spawnLoc.Neutral = true
spawnLoc.Color = Color3.fromRGB(45, 50, 48)
spawnLoc.Parent = mapFolder

-- 3. Portas Pesadas com Pivô + PathfindingModifier (PassThrough)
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
        Color = Color3.fromRGB(84, 62, 48),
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
    prompt.MaxActivationDistance = 8.5
    prompt.RequiresLineOfSight = false
    prompt.Parent = panel

    model:SetAttribute("OpenAngle", 95)
    CollectionService:AddTag(model, "HorrorDoor")
end

-- 10 Portas conectando corredor principal, salas e corredores de serviço
buildDoor("Door_Cells_Main", Vector3.new(-58, 0.5, -10))
buildDoor("Door_Infirmary_Main", Vector3.new(8, 0.5, -10))
buildDoor("Door_Archives_Main", Vector3.new(76, 0.5, -10))
buildDoor("Door_Cells_ServN", Vector3.new(-58, 0.5, -76))
buildDoor("Door_Infirmary_ServN", Vector3.new(8, 0.5, -76))
buildDoor("Door_Archives_ServN", Vector3.new(76, 0.5, -76))
buildDoor("Door_Cafeteria_Main", Vector3.new(-52, 0.5, 10))
buildDoor("Door_Generator_Main", Vector3.new(18, 0.5, 10))
buildDoor("Door_Morgue_Main", Vector3.new(84, 0.5, 10))
buildDoor("Door_Cafeteria_ServS", Vector3.new(-52, 0.5, 76))

-- 4. Armários ocos (8 HidingSpots distribuídos pela ala)
local function buildLocker(name: string, cf: CFrame)
    local model = Instance.new("Model")
    model.Name = name
    model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    model.Parent = mapFolder

    local metalColor = Color3.fromRGB(54, 68, 66)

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
        Color = Color3.fromRGB(46, 58, 56),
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

buildLocker("Locker_Cells1", CFrame.new(-30, 0.5, -24) * CFrame.Angles(0, math.rad(-90), 0))
buildLocker("Locker_Cells2", CFrame.new(-30, 0.5, -62) * CFrame.Angles(0, math.rad(-90), 0))
buildLocker("Locker_Infirmary1", CFrame.new(-21, 0.5, -64) * CFrame.Angles(0, math.rad(90), 0))
buildLocker("Locker_Infirmary2", CFrame.new(36, 0.5, -64) * CFrame.Angles(0, math.rad(-90), 0))
buildLocker("Locker_Archives", CFrame.new(116, 0.5, -24) * CFrame.Angles(0, math.rad(-90), 0))
buildLocker("Locker_Cafeteria", CFrame.new(-86, 0.5, 68) * CFrame.Angles(0, math.rad(90), 0))
buildLocker("Locker_Generator", CFrame.new(-11, 0.5, 62) * CFrame.Angles(0, math.rad(90), 0))
buildLocker("Locker_Morgue", CFrame.new(116, 0.5, 62) * CFrame.Angles(0, math.rad(-90), 0))

-- 5. Fusíveis (3 espalhados em alas diferentes), Pilhas (5), Gerador e Portão de Saída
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
        Size = Vector3.new(1.2, 0.75, 0.75),
        CFrame = CFrame.new(pos),
        Color = color,
        Material = Enum.Material.Neon,
        Parent = mapFolder,
    })
    local glow = Instance.new("PointLight")
    glow.Color = color
    glow.Brightness = 0.65
    glow.Range = 9
    glow.Shadows = false
    glow.Parent = p

    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = actionText
    prompt.ObjectText = objectText
    prompt.HoldDuration = if tag == "ObjectiveFuse" then 1.0 else 0
    prompt.MaxActivationDistance = 8.5
    prompt.Parent = p
    CollectionService:AddTag(p, tag)
end

-- 3 Fusíveis (Celas, Arquivos e Necrotério)
buildPickup(
    "Fuse_1_Cells",
    Vector3.new(-82, 1.4, -64),
    Color3.fromRGB(255, 195, 65),
    "ObjectiveFuse",
    "Pegar",
    "Fusível Industrial"
)
buildPickup(
    "Fuse_2_Archives",
    Vector3.new(100, 1.4, -56),
    Color3.fromRGB(255, 195, 65),
    "ObjectiveFuse",
    "Pegar",
    "Fusível Industrial"
)
buildPickup(
    "Fuse_3_Morgue",
    Vector3.new(104, 1.4, 48),
    Color3.fromRGB(255, 195, 65),
    "ObjectiveFuse",
    "Pegar",
    "Fusível Industrial"
)

-- 5 Pilhas extras distribuídas pelo complexo
buildPickup(
    "Battery_1_Reception",
    Vector3.new(-100, 4.5, -14),
    Color3.fromRGB(80, 235, 130),
    "BatteryPickup",
    "Pegar",
    "Pilha de Filmadora"
)
buildPickup(
    "Battery_2_Infirmary",
    Vector3.new(8, 3.9, -52),
    Color3.fromRGB(80, 235, 130),
    "BatteryPickup",
    "Pegar",
    "Pilha de Filmadora"
)
buildPickup(
    "Battery_3_Cafeteria",
    Vector3.new(-68, 3.7, 44),
    Color3.fromRGB(80, 235, 130),
    "BatteryPickup",
    "Pegar",
    "Pilha de Filmadora"
)
buildPickup(
    "Battery_4_ServN",
    Vector3.new(26, 1.2, -83),
    Color3.fromRGB(80, 235, 130),
    "BatteryPickup",
    "Pegar",
    "Pilha de Filmadora"
)
buildPickup(
    "Battery_5_Morgue",
    Vector3.new(68, 3.9, 32),
    Color3.fromRGB(80, 235, 130),
    "BatteryPickup",
    "Pegar",
    "Pilha de Filmadora"
)

-- Gerador Principal na Casa de Máquinas (Sul Central)
local genModel = Instance.new("Model")
genModel.Name = "MainGenerator"
genModel.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
genModel.Parent = mapFolder
local genBody = makePart({
    Name = "GeneratorBody",
    Size = Vector3.new(7, 5.2, 4.5),
    CFrame = CFrame.new(18, 3.1, 46),
    Color = Color3.fromRGB(115, 52, 42),
    Material = Enum.Material.DiamondPlate,
    Parent = genModel,
})
genModel.PrimaryPart = genBody
local genPrompt = Instance.new("ProximityPrompt")
genPrompt.ActionText = "Instalar Fusível"
genPrompt.ObjectText = "Gerador Principal"
genPrompt.HoldDuration = 3.5
genPrompt.MaxActivationDistance = 9.5
genPrompt.Parent = genBody
CollectionService:AddTag(genModel, "Generator")

-- Portão Blindado de Saída (extremo Leste do corredor principal)
local exitGate = makePart({
    Name = "ExitGateDoor",
    Size = Vector3.new(1.2, 11, 12),
    CFrame = CFrame.new(118.5, 6.0, 0),
    Color = Color3.fromRGB(48, 78, 58),
    Material = Enum.Material.Metal,
    Parent = mapFolder,
})
local exitPrompt = Instance.new("ProximityPrompt")
exitPrompt.ActionText = "Sem Energia"
exitPrompt.ObjectText = "Portão Blindado de Saída"
exitPrompt.HoldDuration = 2.0
exitPrompt.Enabled = false
exitPrompt.MaxActivationDistance = 9.5
exitPrompt.Parent = exitGate
CollectionService:AddTag(exitGate, "ExitGate")

-- 6. 12 Nós de Patrulha cobrindo todo o manicômio
local patrolPositions = {
    Vector3.new(62, 1.5, 0),
    Vector3.new(8, 1.5, 0),
    Vector3.new(-54, 1.5, 0),
    Vector3.new(-58, 1.5, -42),
    Vector3.new(-58, 1.5, -83),
    Vector3.new(8, 1.5, -83),
    Vector3.new(8, 1.5, -36),
    Vector3.new(76, 1.5, -36),
    Vector3.new(84, 1.5, 36),
    Vector3.new(84, 1.5, 83),
    Vector3.new(18, 1.5, 32),
    Vector3.new(-52, 1.5, 38),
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
    CFrame = CFrame.new(62, 5.4, 0) * CFrame.Angles(0, math.rad(90), 0),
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

local eyeGlow = Instance.new("PointLight")
eyeGlow.Name = "EyeEerieGlow"
eyeGlow.Color = Color3.fromRGB(200, 230, 210)
eyeGlow.Brightness = 0.55
eyeGlow.Range = 6.5
eyeGlow.Shadows = false
eyeGlow.Parent = eyeL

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

-- === BRAÇOS ENORMES ARTICULADOS + PUNHOS COM DEDOS + ALGEMAS E CORRENTES ===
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
    "[Bootstrap] Ala Psiquiátrica completa (240x180 studs, 7 alas, 10 portas, 8 armários, 12 nós de patrulha) + Stalker Brutamontes criado!"
)
