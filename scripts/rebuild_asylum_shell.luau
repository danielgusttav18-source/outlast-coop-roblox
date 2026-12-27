--!strict
-- Execute na Command Bar do Roblox Studio (modo Edit) ou via Studio MCP execute_luau (datamodel_type = "Edit").
-- Reconstroi o Manicomio Mount Massive com matematica 100% selada:
--  * 3 andares completos: Porao/Caldeiras (Y=-12), Terreo amplo (Y=0) e 2o Andar Superior (Y=+12)
--  * 2 caixas de escada 100% fechadas nas 4 paredes com 15 degraus macicos (ZERO buraco/limbo)
--  * Placas luminosas visiveis nos 2 sentidos ("↑ SUBIR PARA O TERREO", "↓ PORAO", "↑ 2o ANDAR")
--  * Iluminacao atmosferica estilo Outlast visivel (sem breu impossivel) com <= 14 luzes de sombra
--  * Pisos hospitalares quadriculados estilizados + SurfaceRole pronto para PBR MaterialVariant
--  * Gavetas deslizantes, Armarios de Vidro, 2 Cofres (0419 e 1973), Passagem Estreita, 4 NPCs de historia,
--    Stalker R15 funcional (pronto para troca por avatar 3D real) e Walrider dormente para o climax final.

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local recording = ChangeHistoryService:TryBeginRecording(
    "RebuildExpandedAsylum3Floors",
    "Reconstruir Manicomio 3 andares selado com iluminacao visivel, pisos detalhados, NPCs e sockets 3D"
)

local function makePart(props: {
    Name: string,
    Size: Vector3,
    CFrame: CFrame,
    Color: Color3?,
    Material: Enum.Material?,
    Anchored: boolean?,
    CanCollide: boolean?,
    CanQuery: boolean?,
    CanTouch: boolean?,
    Massless: boolean?,
    Transparency: number?,
    CastShadow: boolean?,
    Shape: Enum.PartType?,
    Parent: Instance,
}): Part
    local p = Instance.new("Part")
    p.Name = props.Name
    p.Size = props.Size
    p.CFrame = props.CFrame
    p.Color = props.Color or Color3.fromRGB(68, 72, 70)
    p.Material = props.Material or Enum.Material.Concrete
    p.Anchored = if props.Anchored ~= nil then props.Anchored else true
    p.CanCollide = if props.CanCollide ~= nil then props.CanCollide else true
    p.CanQuery = if props.CanQuery ~= nil then props.CanQuery else true
    p.CanTouch = if props.CanTouch ~= nil then props.CanTouch else true
    p.Massless = props.Massless or false
    p.Transparency = props.Transparency or 0
    if props.CastShadow ~= nil then
        p.CastShadow = props.CastShadow
    end
    if props.Shape then
        p.Shape = props.Shape
    end
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Parent = props.Parent
    return p
end

local function weldTo(p0: BasePart, p1: BasePart)
    local w = Instance.new("WeldConstraint")
    w.Part0 = p0
    w.Part1 = p1
    w.Parent = p1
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

-- =============================================================================
-- 1. ILUMINACAO DE TERROR VISIVEL ESTILO OUTLAST (SOMBRIA, MAS 100% JOGAVEL)
-- =============================================================================
Lighting.ClockTime = 0
Lighting.Brightness = 0.45
Lighting.Ambient = Color3.fromRGB(24, 29, 28)
Lighting.OutdoorAmbient = Color3.fromRGB(18, 22, 24)
Lighting.GlobalShadows = true
Lighting.ShadowSoftness = 0.25
Lighting.EnvironmentDiffuseScale = 0.30
Lighting.EnvironmentSpecularScale = 0.90
Lighting.ExposureCompensation = 0.08

for _, name in { "OutlastAtmosphere", "BaseHorrorColor", "HorrorBloom" } do
    local old = Lighting:FindFirstChild(name)
    if old then
        old:Destroy()
    end
end
local oldAtm = Lighting:FindFirstChildOfClass("Atmosphere")
if oldAtm then
    oldAtm:Destroy()
end

local atm = Instance.new("Atmosphere")
atm.Name = "OutlastAtmosphere"
atm.Density = 0.34
atm.Offset = 0.12
atm.Color = Color3.fromRGB(18, 24, 22)
atm.Decay = Color3.fromRGB(8, 12, 11)
atm.Haze = 1.1
atm.Glare = 0
atm.Parent = Lighting

local baseCC = Instance.new("ColorCorrectionEffect")
baseCC.Name = "BaseHorrorColor"
baseCC.Brightness = 0.02
baseCC.Contrast = 0.16
baseCC.Saturation = -0.28
baseCC.TintColor = Color3.fromRGB(224, 238, 230)
baseCC.Enabled = true
baseCC.Parent = Lighting

local bloom = Instance.new("BloomEffect")
bloom.Name = "HorrorBloom"
bloom.Intensity = 0.35
bloom.Size = 20
bloom.Threshold = 1.25
bloom.Enabled = true
bloom.Parent = Lighting

-- =============================================================================
-- 2. LIMPA MAPAS ANTERIORES
-- =============================================================================
for _, oldName in
    {
        "OutlastGrayboxMap",
        "OutlastAsylumMap",
        "MountMassiveMap",
        "AsylumMap",
        "HospitalMap",
        "ManicomioMap",
        "Baseplate",
        "SpawnLocation",
        "Walrider",
    }
do
    local found = workspace:FindFirstChild(oldName)
    if found then
        found:Destroy()
    end
end

local mapFolder = Instance.new("Folder")
mapFolder.Name = "OutlastAsylumMap"
mapFolder.Parent = workspace

local archFolder = Instance.new("Folder")
archFolder.Name = "Architecture"
archFolder.Parent = mapFolder

local doorsFolder = Instance.new("Folder")
doorsFolder.Name = "Doors"
doorsFolder.Parent = mapFolder

local furnitureFolder = Instance.new("Folder")
furnitureFolder.Name = "Furniture"
furnitureFolder.Parent = mapFolder

local npcsFolder = Instance.new("Folder")
npcsFolder.Name = "StoryNPCs"
npcsFolder.Parent = mapFolder

local lightsFolder = Instance.new("Folder")
lightsFolder.Name = "LightingFixtures"
lightsFolder.Parent = mapFolder

-- Paleta hospitalar realista (azulejos manchados, verde institucional, concreto umido)
local FLOOR_TILE_A = Color3.fromRGB(72, 78, 74)
local FLOOR_TILE_B = Color3.fromRGB(54, 62, 58)
local FLOOR_UPPER_A = Color3.fromRGB(76, 76, 70)
local FLOOR_UPPER_B = Color3.fromRGB(58, 60, 56)
local FLOOR_BASEMENT = Color3.fromRGB(48, 51, 50)
local WALL_LOWER = Color3.fromRGB(58, 78, 68)
local WALL_UPPER = Color3.fromRGB(112, 114, 104)
local WALL_BASEMENT = Color3.fromRGB(64, 67, 64)
local TRIM_DARK = Color3.fromRGB(32, 36, 34)
local CEILING_COL = Color3.fromRGB(56, 58, 56)
local STEEL_DARK = Color3.fromRGB(40, 44, 46)
local DOOR_STEEL = Color3.fromRGB(54, 60, 57)

local Y_BASEMENT = -12
local Y_GROUND = 0
local Y_UPPER = 12

-- =============================================================================
-- 3. LAJES DE PISO E TETO COM RECORTES EXATOS PARA AS 2 ESCADAS (ZERO LIMBO!)
-- Footprint: X in [-58, +58] (116 studs), Z in [-28, +34] (62 studs)
-- Escada Leste (Terreo <-> Porao): X in [48, 58], Z in [6, 34], degraus Z=10.0..24.25
-- Escada Oeste (Terreo <-> 2o Andar): X in [-58, -48], Z in [6, 34], degraus Z=10.0..24.25
-- =============================================================================
local function tagSurface(part: BasePart, role: string)
    part:SetAttribute("SurfaceRole", role)
    CollectionService:AddTag(part, "Surface_" .. role)
end

-- PORAO (laje continua sem buraco: X=-58.5..58.5, Z=-28.5..34.5)
local bFloor = makePart({
    Name = "BasementFloor",
    Size = Vector3.new(117.0, 1.0, 63.0),
    CFrame = CFrame.new(0, Y_BASEMENT - 0.5, 3.0),
    Color = FLOOR_BASEMENT,
    Material = Enum.Material.Concrete,
    Parent = archFolder,
})
tagSurface(bFloor, "BasementFloor")

-- TERREO (recorte exato na caixa da Escada Leste: X=48.5..58.5, Z=10.0..34.5)
local gSlabMain = makePart({
    Name = "GroundFloor_Main",
    Size = Vector3.new(107.0, 1.0, 63.0),
    CFrame = CFrame.new(-5.0, Y_GROUND - 0.5, 3.0), -- X: -58.5..48.5
    Color = FLOOR_TILE_A,
    Material = Enum.Material.Slate,
    Parent = archFolder,
})
tagSurface(gSlabMain, "HospitalFloor")

local gSlabEast = makePart({
    Name = "GroundFloor_EastLanding",
    Size = Vector3.new(10.0, 1.0, 38.5),
    CFrame = CFrame.new(53.5, Y_GROUND - 0.5, -9.25), -- X: 48.5..58.5, Z: -28.5..10.0 (termina exato no degrau 1!)
    Color = FLOOR_TILE_A,
    Material = Enum.Material.Slate,
    Parent = archFolder,
})
tagSurface(gSlabEast, "HospitalFloor")

-- 2o ANDAR (recorte exato na caixa da Escada Oeste: X=-58.5..-48.5, Z=6.5..24.25)
local uSlabMain = makePart({
    Name = "UpperFloor_Main",
    Size = Vector3.new(107.0, 1.0, 63.0),
    CFrame = CFrame.new(5.0, Y_UPPER - 0.5, 3.0), -- X: -48.5..58.5
    Color = FLOOR_UPPER_A,
    Material = Enum.Material.Slate,
    Parent = archFolder,
})
tagSurface(uSlabMain, "HospitalFloor")

local uSlabWestNorth = makePart({
    Name = "UpperFloor_WestNorth",
    Size = Vector3.new(10.0, 1.0, 35.0),
    CFrame = CFrame.new(-53.5, Y_UPPER - 0.5, -11.0), -- X: -58.5..-48.5, Z: -28.5..6.5
    Color = FLOOR_UPPER_A,
    Material = Enum.Material.Slate,
    Parent = archFolder,
})
tagSurface(uSlabWestNorth, "HospitalFloor")

local uSlabWestLanding = makePart({
    Name = "UpperFloor_WestLanding",
    Size = Vector3.new(10.0, 1.0, 10.25),
    CFrame = CFrame.new(-53.5, Y_UPPER - 0.5, 29.375), -- X: -58.5..-48.5, Z: 24.25..34.5 (comeca exato no degrau 15!)
    Color = FLOOR_UPPER_A,
    Material = Enum.Material.Slate,
    Parent = archFolder,
})
tagSurface(uSlabWestLanding, "HospitalFloor")

-- TETO DO 2o ANDAR / TELHADO (laje continua)
local roofSlab = makePart({
    Name = "AsylumRoofCeiling",
    Size = Vector3.new(117.0, 1.0, 63.0),
    CFrame = CFrame.new(0, Y_UPPER + 11.5, 3.0),
    Color = CEILING_COL,
    Material = Enum.Material.Concrete,
    Parent = archFolder,
})
tagSurface(roofSlab, "AsylumCeiling")

-- Acabamento quadriculado hospitalar nos corredores (visual limpo e realista mesmo antes de PBR!)
local floorDetailFolder = Instance.new("Folder")
floorDetailFolder.Name = "FloorTiles"
floorDetailFolder.Parent = archFolder

for tx = -54, 54, 6 do
    local isDark = (math.floor((tx + 60) / 6) % 2) == 0
    -- Corredor Principal do Terreo (Z = -5.4..+5.4)
    local tileG = makePart({
        Name = "HallTileG_" .. tostring(tx),
        Size = Vector3.new(5.85, 0.04, 10.8),
        CFrame = CFrame.new(tx, Y_GROUND + 0.02, 0),
        Color = if isDark then FLOOR_TILE_B else FLOOR_TILE_A,
        Material = Enum.Material.Marble,
        CanCollide = false,
        CanQuery = false,
        CastShadow = false,
        Parent = floorDetailFolder,
    })
    tagSurface(tileG, "HospitalFloor")

    -- Corredor Sul do 2o Andar (Z = 22.6..33.4)
    if tx >= -45 then
        local tileU = makePart({
            Name = "HallTileU_" .. tostring(tx),
            Size = Vector3.new(5.85, 0.04, 10.6),
            CFrame = CFrame.new(tx, Y_UPPER + 0.02, 28.0),
            Color = if isDark then FLOOR_UPPER_B else FLOOR_UPPER_A,
            Material = Enum.Material.Marble,
            CanCollide = false,
            CanQuery = false,
            CastShadow = false,
            Parent = floorDetailFolder,
        })
        tagSurface(tileU, "HospitalFloor")
    end
end

-- Manchas sutis de sangue e sujeira hospitalar (estilo Outlast)
local function addFloorStain(pos: Vector3, sx: number, sz: number, col: Color3)
    makePart({
        Name = "FloorStain",
        Size = Vector3.new(sx, 0.045, sz),
        CFrame = CFrame.new(pos) * CFrame.Angles(0, math.rad((pos.X * 13 + pos.Z * 7) % 180), 0),
        Color = col,
        Material = Enum.Material.SmoothPlastic,
        Transparency = 0.22,
        CanCollide = false,
        CanQuery = false,
        CastShadow = false,
        Parent = floorDetailFolder,
    })
end

addFloorStain(Vector3.new(-14, Y_GROUND + 0.03, 1.5), 3.6, 2.2, Color3.fromRGB(72, 14, 14))
addFloorStain(Vector3.new(18, Y_GROUND + 0.03, -2.0), 4.2, 1.9, Color3.fromRGB(65, 12, 12))
addFloorStain(Vector3.new(-4, Y_UPPER + 0.03, 6.0), 4.8, 3.2, Color3.fromRGB(78, 12, 12))
addFloorStain(Vector3.new(-36, Y_BASEMENT + 0.03, 4.0), 5.0, 2.8, Color3.fromRGB(68, 14, 14))

-- =============================================================================
-- 4. CONSTRUTOR MATEMATICO DE PAREDES + VAOS + PORTAS + PLACAS (ZERO PORTA TORTA)
-- =============================================================================
type DoorSpec = {
    Offset: number,
    Width: number,
    Height: number,
    DoorName: string,
    SignText: string,
    OpenArch: boolean?,
    FlipSign: boolean?,
    SignGlow: Color3?,
    BothSidesSign: string?,
}

local function addWallSign(parent: Instance, cf: CFrame, width: number, text: string, glowColor: Color3?)
    local textCol = glowColor or Color3.fromRGB(228, 240, 232)
    local plaque = makePart({
        Name = "SignPlaque_" .. text,
        Size = Vector3.new(width, 1.25, 0.16),
        CFrame = cf,
        Color = if glowColor then Color3.fromRGB(16, 36, 24) else Color3.fromRGB(22, 26, 24),
        Material = Enum.Material.Metal,
        CanCollide = false,
        CanQuery = false,
        CastShadow = false,
        Parent = parent,
    })
    local gui = Instance.new("SurfaceGui")
    gui.Face = Enum.NormalId.Front
    gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    gui.PixelsPerStud = 42
    gui.LightInfluence = if glowColor then 0 else 0.15
    gui.Brightness = if glowColor then 1.6 else 1.15
    gui.Parent = plaque

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.fromScale(1, 1)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamBold
    lbl.Text = text
    lbl.TextColor3 = textCol
    lbl.TextScaled = true
    lbl.Parent = gui

    if glowColor then
        local pt = Instance.new("PointLight")
        pt.Color = glowColor
        pt.Brightness = 0.85
        pt.Range = 14
        pt.Shadows = false
        pt.Parent = plaque
    end
end

local function buildExactDoorInOpening(
    doorName: string,
    openingCenterCF: CFrame,
    width: number,
    height: number,
    roomLabel: string
)
    local model = Instance.new("Model")
    model.Name = doorName
    model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    model.Parent = doorsFolder

    -- Batente de aco escuro flush dentro do vao exato
    makePart({
        Name = "FrameLeft",
        Size = Vector3.new(0.24, height, 1.14),
        CFrame = openingCenterCF * CFrame.new(-(width * 0.5) + 0.12, 0, 0),
        Color = STEEL_DARK,
        Material = Enum.Material.Metal,
        Parent = model,
    })
    makePart({
        Name = "FrameRight",
        Size = Vector3.new(0.24, height, 1.14),
        CFrame = openingCenterCF * CFrame.new((width * 0.5) - 0.12, 0, 0),
        Color = STEEL_DARK,
        Material = Enum.Material.Metal,
        Parent = model,
    })
    makePart({
        Name = "FrameTop",
        Size = Vector3.new(width, 0.24, 1.14),
        CFrame = openingCenterCF * CFrame.new(0, (height * 0.5) - 0.12, 0),
        Color = STEEL_DARK,
        Material = Enum.Material.Metal,
        Parent = model,
    })

    local leafW = width - 0.52
    local leafH = height - 0.28

    local hinge = makePart({
        Name = "Hinge",
        Size = Vector3.new(0.24, leafH, 0.24),
        CFrame = openingCenterCF * CFrame.new(-(width * 0.5) + 0.26, -0.10, 0),
        Transparency = 1,
        CanCollide = false,
        CanQuery = false,
        Parent = model,
    })
    model.PrimaryPart = hinge

    local socket = makePart({
        Name = "DoorSocket",
        Size = Vector3.new(leafW, leafH, 0.36),
        CFrame = openingCenterCF * CFrame.new(0, -0.10, 0),
        Transparency = 1,
        CanCollide = false,
        CanQuery = false,
        CastShadow = false,
        Parent = model,
    })
    socket:SetAttribute("MeshCategory", "AsylumDoor")

    local panel = makePart({
        Name = "Panel",
        Size = Vector3.new(leafW, leafH, 0.34),
        CFrame = openingCenterCF * CFrame.new(0, -0.10, 0),
        Color = DOOR_STEEL,
        Material = Enum.Material.Metal,
        Anchored = false,
        Parent = model,
    })
    weldTo(hinge, panel)

    local glass = makePart({
        Name = "DoorWindow",
        Size = Vector3.new(1.3, 1.9, 0.38),
        CFrame = panel.CFrame * CFrame.new(0, 1.75, 0),
        Color = Color3.fromRGB(130, 152, 146),
        Material = Enum.Material.Glass,
        Transparency = 0.50,
        Anchored = false,
        CanCollide = false,
        CanQuery = false,
        Massless = true,
        Parent = model,
    })
    weldTo(panel, glass)

    for _, sideZ in { -0.25, 0.25 } do
        local handle = makePart({
            Name = "Handle",
            Size = Vector3.new(0.68, 0.14, 0.16),
            CFrame = panel.CFrame * CFrame.new((leafW * 0.5) - 0.65, -0.25, sideZ),
            Color = Color3.fromRGB(175, 180, 178),
            Material = Enum.Material.Metal,
            Anchored = false,
            CanCollide = false,
            CanQuery = false,
            Massless = true,
            Parent = model,
        })
        weldTo(panel, handle)
    end

    local navMod = Instance.new("PathfindingModifier")
    navMod.Label = "HorrorDoor"
    navMod.PassThrough = true
    navMod.Parent = panel

    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = "Abrir / Fechar"
    prompt.ObjectText = roomLabel
    prompt.MaxActivationDistance = 8.5
    prompt.RequiresLineOfSight = false
    prompt.Parent = panel

    model:SetAttribute("OpenAngle", 95)
    model:SetAttribute("HasRealMesh", false)
    CollectionService:AddTag(model, "HorrorDoor")
end

local function buildWallSpan(
    name: string,
    p1: Vector3,
    p2: Vector3,
    floorY: number,
    wallHeight: number,
    isBasement: boolean,
    doors: { DoorSpec }?
)
    local delta = Vector3.new(p2.X - p1.X, 0, p2.Z - p1.Z)
    local totalLen = delta.Magnitude
    if totalLen < 0.1 then
        return
    end

    local dir = delta.Unit
    local baseBasis = CFrame.fromMatrix(Vector3.new(p1.X, floorY, p1.Z), dir, Vector3.new(0, 1, 0))

    local function placeSolidBlock(
        segName: string,
        startOff: number,
        segLen: number,
        yLow: number,
        yHigh: number
    )
        if segLen < 0.08 or (yHigh - yLow) < 0.08 then
            return
        end
        local midOff = startOff + segLen * 0.5
        if isBasement then
            local p = makePart({
                Name = segName,
                Size = Vector3.new(segLen, yHigh - yLow, 1.0),
                CFrame = baseBasis * CFrame.new(midOff, (yLow + yHigh) * 0.5, 0),
                Color = WALL_BASEMENT,
                Material = Enum.Material.Concrete,
                Parent = archFolder,
            })
            tagSurface(p, "BasementWall")
            return
        end

        local splitY = 4.2
        if yLow < splitY then
            local lowTop = math.min(yHigh, splitY)
            local pLow = makePart({
                Name = segName .. "_Lower",
                Size = Vector3.new(segLen, lowTop - yLow, 1.0),
                CFrame = baseBasis * CFrame.new(midOff, (yLow + lowTop) * 0.5, 0),
                Color = WALL_LOWER,
                Material = Enum.Material.Concrete,
                Parent = archFolder,
            })
            tagSurface(pLow, "HospitalWallLower")
        end
        if yHigh > splitY then
            local upBot = math.max(yLow, splitY)
            local pUp = makePart({
                Name = segName .. "_Upper",
                Size = Vector3.new(segLen, yHigh - upBot, 1.0),
                CFrame = baseBasis * CFrame.new(midOff, (upBot + yHigh) * 0.5, 0),
                Color = WALL_UPPER,
                Material = Enum.Material.Plaster,
                Parent = archFolder,
            })
            tagSurface(pUp, "HospitalWallUpper")
        end
        if yLow <= 0.1 then
            makePart({
                Name = segName .. "_Baseboard",
                Size = Vector3.new(segLen, 0.42, 1.12),
                CFrame = baseBasis * CFrame.new(midOff, 0.21, 0),
                Color = TRIM_DARK,
                Material = Enum.Material.Metal,
                CanCollide = false,
                CanQuery = false,
                Parent = archFolder,
            })
        end
        if yLow < splitY and yHigh > splitY then
            makePart({
                Name = segName .. "_Rail",
                Size = Vector3.new(segLen, 0.20, 1.14),
                CFrame = baseBasis * CFrame.new(midOff, splitY, 0),
                Color = TRIM_DARK,
                Material = Enum.Material.WoodPlanks,
                CanCollide = false,
                CanQuery = false,
                Parent = archFolder,
            })
        end
    end

    local sortedDoors: { DoorSpec } = if doors then table.clone(doors) else {}
    table.sort(sortedDoors, function(a, b)
        return a.Offset < b.Offset
    end)

    local cursor = 0
    for idx, d in sortedDoors do
        local openStart = d.Offset - d.Width * 0.5
        local openEnd = d.Offset + d.Width * 0.5
        placeSolidBlock(name .. "_Seg" .. tostring(idx), cursor, openStart - cursor, 0, wallHeight)
        placeSolidBlock(name .. "_Lintel" .. tostring(idx), openStart, d.Width, d.Height, wallHeight)

        local openingCF = baseBasis * CFrame.new(d.Offset, d.Height * 0.5, 0)
        if not d.OpenArch then
            buildExactDoorInOpening(d.DoorName, openingCF, d.Width, d.Height, d.SignText)
        else
            makePart({
                Name = d.DoorName .. "_ArchL",
                Size = Vector3.new(0.28, d.Height, 1.18),
                CFrame = openingCF * CFrame.new(-(d.Width * 0.5) + 0.14, 0, 0),
                Color = STEEL_DARK,
                Material = Enum.Material.Metal,
                Parent = archFolder,
            })
            makePart({
                Name = d.DoorName .. "_ArchR",
                Size = Vector3.new(0.28, d.Height, 1.18),
                CFrame = openingCF * CFrame.new((d.Width * 0.5) - 0.14, 0, 0),
                Color = STEEL_DARK,
                Material = Enum.Material.Metal,
                Parent = archFolder,
            })
            makePart({
                Name = d.DoorName .. "_ArchTop",
                Size = Vector3.new(d.Width, 0.28, 1.18),
                CFrame = openingCF * CFrame.new(0, (d.Height * 0.5) - 0.14, 0),
                Color = STEEL_DARK,
                Material = Enum.Material.Metal,
                Parent = archFolder,
            })
        end

        if d.SignText ~= "" then
            local zFace = if d.FlipSign then -0.60 else 0.60
            local rotY = if d.FlipSign then 0 else math.rad(180)
            local signCF = baseBasis * CFrame.new(d.Offset, d.Height + 0.9, zFace) * CFrame.Angles(0, rotY, 0)
            addWallSign(archFolder, signCF, math.min(d.Width + 0.8, 6.2), d.SignText, d.SignGlow)
        end
        if d.BothSidesSign and d.BothSidesSign ~= "" then
            local zFace2 = if d.FlipSign then 0.60 else -0.60
            local rotY2 = if d.FlipSign then math.rad(180) else 0
            local signCF2 = baseBasis
                * CFrame.new(d.Offset, d.Height + 0.9, zFace2)
                * CFrame.Angles(0, rotY2, 0)
            addWallSign(archFolder, signCF2, math.min(d.Width + 0.8, 6.2), d.BothSidesSign, d.SignGlow)
        end

        cursor = openEnd
    end

    placeSolidBlock(name .. "_Tail", cursor, totalLen - cursor, 0, wallHeight)
end

-- === PAREDES DO TERREO (Y = 0..11, X = -58..+58, Z = -28..+34) ===
buildWallSpan("G_OuterNorth", Vector3.new(-58, 0, -28), Vector3.new(58, 0, -28), Y_GROUND, 11, false, nil)
buildWallSpan("G_OuterSouth", Vector3.new(-58, 0, 34), Vector3.new(58, 0, 34), Y_GROUND, 11, false, nil)
buildWallSpan("G_OuterWest", Vector3.new(-58, 0, -28), Vector3.new(-58, 0, 34), Y_GROUND, 11, false, nil)
buildWallSpan("G_OuterEast", Vector3.new(58, 0, -28), Vector3.new(58, 0, 34), Y_GROUND, 11, false, nil)

-- Corredor Principal do Terreo (Z = -6 e Z = +6 -> 12 studs de largura)
buildWallSpan("G_HallNorth", Vector3.new(-58, 0, -6), Vector3.new(58, 0, -6), Y_GROUND, 11, false, {
    {
        Offset = 15,
        Width = 6,
        Height = 9,
        DoorName = "Door_Recepcao",
        SignText = "RECEPÇÃO",
        FlipSign = false,
    },
    {
        Offset = 44,
        Width = 6,
        Height = 9,
        DoorName = "Door_Enfermaria",
        SignText = "ENFERMARIA",
        FlipSign = false,
    },
    {
        Offset = 72,
        Width = 6,
        Height = 9,
        DoorName = "Door_Farmacia",
        SignText = "FARMÁCIA",
        FlipSign = false,
    },
    {
        Offset = 100,
        Width = 6,
        Height = 9,
        DoorName = "Door_Seguranca",
        SignText = "SEGURANÇA",
        FlipSign = false,
    },
})

buildWallSpan("G_HallSouth", Vector3.new(-58, 0, 6), Vector3.new(58, 0, 6), Y_GROUND, 11, false, {
    {
        Offset = 5,
        Width = 6,
        Height = 9,
        DoorName = "Arch_Escada2Andar",
        SignText = "↑ ESCADA — 2º ANDAR",
        OpenArch = true,
        FlipSign = true,
        SignGlow = Color3.fromRGB(100, 245, 165),
    },
    {
        Offset = 26,
        Width = 6,
        Height = 9,
        DoorName = "Door_Isolamento",
        SignText = "ISOLAMENTO",
        FlipSign = true,
    },
    {
        Offset = 58,
        Width = 6,
        Height = 9,
        DoorName = "Door_Refeitorio",
        SignText = "REFEITÓRIO",
        FlipSign = true,
    },
    {
        Offset = 90,
        Width = 6,
        Height = 9,
        DoorName = "Door_Arquivos",
        SignText = "ARQUIVOS",
        FlipSign = true,
    },
    {
        Offset = 111,
        Width = 6,
        Height = 9,
        DoorName = "Door_EscadaPorao",
        SignText = "↓ ESCADA — PORÃO",
        FlipSign = true,
        SignGlow = Color3.fromRGB(255, 195, 95),
    },
})

-- Divisorias internas das salas do Terreo
buildWallSpan("G_Div_Rec_Enf", Vector3.new(-28, 0, -28), Vector3.new(-28, 0, -6), Y_GROUND, 11, false, nil)
buildWallSpan("G_Div_Enf_Farm", Vector3.new(0, 0, -28), Vector3.new(0, 0, -6), Y_GROUND, 11, false, nil)
buildWallSpan("G_Div_Farm_Seg", Vector3.new(28, 0, -28), Vector3.new(28, 0, -6), Y_GROUND, 11, false, nil)
-- Caixa de Escada Oeste (parede Leste solida no Terreo)
buildWallSpan(
    "G_StairWest_EastWall",
    Vector3.new(-48, 0, 6),
    Vector3.new(-48, 0, 34),
    Y_GROUND,
    11,
    false,
    nil
)
buildWallSpan("G_Div_Iso_Ref", Vector3.new(-16, 0, 6), Vector3.new(-16, 0, 34), Y_GROUND, 11, false, nil)
buildWallSpan("G_Div_Ref_Arq", Vector3.new(16, 0, 6), Vector3.new(16, 0, 34), Y_GROUND, 11, false, nil)
-- Caixa de Escada Leste (parede Oeste solida no Terreo)
buildWallSpan("G_StairEast_WestWall", Vector3.new(48, 0, 6), Vector3.new(48, 0, 34), Y_GROUND, 11, false, nil)

-- === PAREDES DO PORAO / CALDEIRAS (Y = -12..-1) ===
buildWallSpan("B_OuterNorth", Vector3.new(-58, 0, -28), Vector3.new(58, 0, -28), Y_BASEMENT, 11, true, nil)
buildWallSpan("B_OuterSouth", Vector3.new(-58, 0, 34), Vector3.new(58, 0, 34), Y_BASEMENT, 11, true, nil)
buildWallSpan("B_OuterWest", Vector3.new(-58, 0, -28), Vector3.new(-58, 0, 34), Y_BASEMENT, 11, true, nil)
buildWallSpan("B_OuterEast", Vector3.new(58, 0, -28), Vector3.new(58, 0, 34), Y_BASEMENT, 11, true, nil)
buildWallSpan("B_StairEast_North", Vector3.new(48, 0, 6), Vector3.new(58, 0, 6), Y_BASEMENT, 11, true, nil)
buildWallSpan("B_EastBoilerWall", Vector3.new(48, 0, -28), Vector3.new(48, 0, 6), Y_BASEMENT, 11, true, nil)

-- Saida da Escada Leste no Porao (arco aberto + PLACA VERDE LUMINOSA "↑ SUBIR PARA O TERREO"!)
buildWallSpan("B_StairEast_West", Vector3.new(48, 0, 6), Vector3.new(48, 0, 34), Y_BASEMENT, 11, true, {
    {
        Offset = 23,
        Width = 6,
        Height = 9,
        DoorName = "Arch_SubirTerreo",
        SignText = "↑ SUBIR PARA O TÉRREO",
        BothSidesSign = "← GERADOR / CALDEIRAS",
        OpenArch = true,
        FlipSign = false,
        SignGlow = Color3.fromRGB(95, 255, 145),
    },
})

-- Corredor Sul do Porao (Z = 22) conectando Necroterio, Gerador e Caldeiras
buildWallSpan("B_HallNorth", Vector3.new(-58, 0, 22), Vector3.new(48, 0, 22), Y_BASEMENT, 11, true, {
    {
        Offset = 19,
        Width = 6,
        Height = 9,
        DoorName = "Door_Necroterio",
        SignText = "NECROTÉRIO",
        FlipSign = false,
    },
    {
        Offset = 55,
        Width = 6,
        Height = 9,
        DoorName = "Door_Gerador",
        SignText = "GERADOR PRINCIPAL",
        FlipSign = false,
        SignGlow = Color3.fromRGB(255, 195, 85),
    },
    {
        Offset = 89,
        Width = 6,
        Height = 9,
        DoorName = "Door_Caldeiras",
        SignText = "CALDEIRAS",
        FlipSign = false,
    },
})

-- Divisorias internas do Porao COM portas de loop de perseguicao
buildWallSpan("B_Div_Nec_Gen", Vector3.new(-20, 0, -28), Vector3.new(-20, 0, 22), Y_BASEMENT, 11, true, {
    {
        Offset = 25,
        Width = 6,
        Height = 9,
        DoorName = "Door_LoopNecGen",
        SignText = "ACESSO GERADOR",
        FlipSign = false,
    },
})
buildWallSpan("B_Div_Gen_Boil", Vector3.new(14, 0, -28), Vector3.new(14, 0, 22), Y_BASEMENT, 11, true, {
    {
        Offset = 25,
        Width = 6,
        Height = 9,
        DoorName = "Door_LoopGenBoil",
        SignText = "ACESSO CALDEIRAS",
        FlipSign = false,
    },
})

-- === PAREDES DO 2o ANDAR — ALA PSIQUIATRICA SUPERIOR (Y = +12..+23) ===
buildWallSpan("U_OuterNorth", Vector3.new(-58, 0, -28), Vector3.new(58, 0, -28), Y_UPPER, 11, false, nil)
buildWallSpan("U_OuterSouth", Vector3.new(-58, 0, 34), Vector3.new(58, 0, 34), Y_UPPER, 11, false, nil)
buildWallSpan("U_OuterWest", Vector3.new(-58, 0, -28), Vector3.new(-58, 0, 34), Y_UPPER, 11, false, nil)
buildWallSpan("U_OuterEast", Vector3.new(58, 0, -28), Vector3.new(58, 0, 34), Y_UPPER, 11, false, nil)
buildWallSpan("U_StairWest_North", Vector3.new(-58, 0, 6), Vector3.new(-48, 0, 6), Y_UPPER, 11, false, nil)

-- Saida da Escada Oeste no 2o Andar (arco aberto + PLACA LUMINOSA "↓ DESCER PARA O TERREO"!)
buildWallSpan("U_StairWest_East", Vector3.new(-48, 0, 6), Vector3.new(-48, 0, 34), Y_UPPER, 11, false, {
    {
        Offset = 23,
        Width = 6,
        Height = 9,
        DoorName = "Arch_DescerTerreo",
        SignText = "↓ DESCER PARA O TÉRREO",
        BothSidesSign = "ALA SUPERIOR →",
        OpenArch = true,
        FlipSign = true,
        SignGlow = Color3.fromRGB(100, 245, 165),
    },
})

-- Corredor Sul do 2o Andar (Z = 22)
buildWallSpan("U_HallNorth", Vector3.new(-48, 0, 22), Vector3.new(58, 0, 22), Y_UPPER, 11, false, {
    {
        Offset = 16,
        Width = 6,
        Height = 9,
        DoorName = "Door_Diretor",
        SignText = "SALA DO DIRETOR",
        FlipSign = false,
    },
    {
        Offset = 50,
        Width = 6,
        Height = 9,
        DoorName = "Door_Cirurgia",
        SignText = "CIRURGIA",
        FlipSign = false,
    },
    {
        Offset = 86,
        Width = 6,
        Height = 9,
        DoorName = "Door_Capela",
        SignText = "CAPELA / ALTAR",
        FlipSign = false,
    },
})

-- Divisorias do 2o Andar (com Passagem Estreita entre Cirurgia e Capela onde o Gordao NAO passa!)
buildWallSpan("U_Div_Dir_Cir", Vector3.new(-16, 0, -28), Vector3.new(-16, 0, 22), Y_UPPER, 11, false, {
    {
        Offset = 22,
        Width = 6,
        Height = 9,
        DoorName = "Door_DirCir",
        SignText = "ALA MÉDICA",
        FlipSign = false,
    },
})
-- Passagem estreita (2.35 studs de largura) entre X=20 em Z=-2..+0.35
buildWallSpan("U_Div_Cir_Cap_N", Vector3.new(20, 0, -28), Vector3.new(20, 0, -2.0), Y_UPPER, 11, false, nil)
buildWallSpan("U_Div_Cir_Cap_S", Vector3.new(20, 0, 0.35), Vector3.new(20, 0, 22), Y_UPPER, 11, false, nil)
local squeezeBlock = makePart({
    Name = "SqueezeGap_Upper",
    Size = Vector3.new(1.4, 9.0, 2.35),
    CFrame = CFrame.new(20, Y_UPPER + 4.5, -0.825),
    Transparency = 1,
    CanCollide = false,
    CanQuery = false,
    Parent = archFolder,
})
local squeezeMod = Instance.new("PathfindingModifier")
squeezeMod.Label = "RestrictedZone"
squeezeMod.PassThrough = false
squeezeMod.Parent = squeezeBlock
addWallSign(
    archFolder,
    CFrame.new(19.3, Y_UPPER + 9.4, -0.825) * CFrame.Angles(0, math.rad(90), 0),
    4.6,
    "FENDA ESTREITA",
    Color3.fromRGB(255, 220, 120)
)

-- =============================================================================
-- 5. AS 2 ESCADAS MACICAS SELADAS (15 DEGRAUS CADA — ZERO BURACO/ABISMO!)
-- =============================================================================
local stairsFolder = Instance.new("Folder")
stairsFolder.Name = "SealedStaircases"
stairsFolder.Parent = archFolder

-- 5A. ESCADA LESTE: Terreo (Y=0, Z=10.0) descendo para o Porao (Y=-12, Z=24.25), X=53.0
do
    local stepStartZ = 10.0
    local stepDepth = 0.95
    local stepRise = 0.75
    for i = 1, 15 do
        local topY = Y_GROUND - (i * stepRise)
        local h = topY - Y_BASEMENT
        local zCenter = stepStartZ + ((i - 0.5) * stepDepth)
        local step = makePart({
            Name = "EastStairStep_" .. tostring(i),
            Size = Vector3.new(9.0, h, stepDepth + 0.02),
            CFrame = CFrame.new(53.0, Y_BASEMENT + (h * 0.5), zCenter),
            Color = Color3.fromRGB(58, 60, 60),
            Material = Enum.Material.Concrete,
            Parent = stairsFolder,
        })
        tagSurface(step, "BasementFloor")
        makePart({
            Name = "EastStepNose_" .. tostring(i),
            Size = Vector3.new(8.9, 0.08, 0.14),
            CFrame = CFrame.new(53.0, topY + 0.02, zCenter - (stepDepth * 0.5) + 0.07),
            Color = Color3.fromRGB(160, 145, 90),
            Material = Enum.Material.Metal,
            CanCollide = false,
            CanQuery = false,
            Parent = stairsFolder,
        })
    end
    local slopeTop = Vector3.new(0, Y_GROUND + 2.8, stepStartZ)
    local slopeBot = Vector3.new(0, Y_BASEMENT + 2.8, stepStartZ + 15 * stepDepth)
    local railLen = (slopeBot - slopeTop).Magnitude
    local railMid = (slopeTop + slopeBot) * 0.5
    for _, rx in { 48.85, 57.15 } do
        makePart({
            Name = "EastHandrail_" .. tostring(rx),
            Size = Vector3.new(0.16, 0.16, railLen),
            CFrame = CFrame.lookAt(
                Vector3.new(rx, railMid.Y, railMid.Z),
                Vector3.new(rx, slopeBot.Y, slopeBot.Z)
            ),
            Color = STEEL_DARK,
            Material = Enum.Material.Metal,
            CanCollide = false,
            Parent = stairsFolder,
        })
    end
end

-- 5B. ESCADA OESTE: Terreo (Y=0, Z=10.0) subindo para o 2o Andar (Y=+12, Z=24.25), X=-53.0
do
    local stepStartZ = 10.0
    local stepDepth = 0.95
    local stepRise = 0.75
    for i = 1, 15 do
        local topY = Y_GROUND + (i * stepRise)
        local h = topY - Y_GROUND
        local zCenter = stepStartZ + ((i - 0.5) * stepDepth)
        local step = makePart({
            Name = "WestStairStep_" .. tostring(i),
            Size = Vector3.new(9.0, h, stepDepth + 0.02),
            CFrame = CFrame.new(-53.0, Y_GROUND + (h * 0.5), zCenter),
            Color = Color3.fromRGB(66, 70, 68),
            Material = Enum.Material.Concrete,
            Parent = stairsFolder,
        })
        tagSurface(step, "HospitalFloor")
        makePart({
            Name = "WestStepNose_" .. tostring(i),
            Size = Vector3.new(8.9, 0.08, 0.14),
            CFrame = CFrame.new(-53.0, topY + 0.02, zCenter - (stepDepth * 0.5) + 0.07),
            Color = Color3.fromRGB(160, 145, 90),
            Material = Enum.Material.Metal,
            CanCollide = false,
            CanQuery = false,
            Parent = stairsFolder,
        })
    end
    local slopeBot = Vector3.new(0, Y_GROUND + 2.8, stepStartZ)
    local slopeTop = Vector3.new(0, Y_UPPER + 2.8, stepStartZ + 15 * stepDepth)
    local railLen = (slopeTop - slopeBot).Magnitude
    local railMid = (slopeBot + slopeTop) * 0.5
    for _, rx in { -57.15, -48.85 } do
        makePart({
            Name = "WestHandrail_" .. tostring(rx),
            Size = Vector3.new(0.16, 0.16, railLen),
            CFrame = CFrame.lookAt(
                Vector3.new(rx, railMid.Y, railMid.Z),
                Vector3.new(rx, slopeTop.Y, slopeTop.Z)
            ),
            Color = STEEL_DARK,
            Material = Enum.Material.Metal,
            CanCollide = false,
            Parent = stairsFolder,
        })
    end
end

-- =============================================================================
-- 6. CONSTRUTORES DE MOVEIS INTERATIVOS, COFRES E NPCS DE HISTORIA
-- =============================================================================
local function createLootModel(
    kind: "Fuse" | "Battery" | "Bandage" | "Medicine",
    name: string,
    cf: CFrame,
    parent: Instance
): Model
    local m = Instance.new("Model")
    m.Name = name
    m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    m.Parent = parent

    local color = if kind == "Fuse"
        then Color3.fromRGB(245, 185, 55)
        elseif kind == "Battery" then Color3.fromRGB(70, 225, 115)
        elseif kind == "Medicine" then Color3.fromRGB(105, 185, 255)
        else Color3.fromRGB(235, 230, 220)
    local size = if kind == "Fuse"
        then Vector3.new(0.32, 0.32, 0.92)
        elseif kind == "Battery" then Vector3.new(0.28, 0.28, 0.62)
        elseif kind == "Medicine" then Vector3.new(0.34, 0.52, 0.34)
        else Vector3.new(0.75, 0.28, 0.55)

    local body = makePart({
        Name = "LootBody",
        Size = size,
        CFrame = cf,
        Color = color,
        Material = if kind == "Bandage" then Enum.Material.Fabric else Enum.Material.Neon,
        CanCollide = false,
        Parent = m,
    })
    m.PrimaryPart = body

    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = "Pegar"
    prompt.ObjectText = if kind == "Fuse"
        then "Fusível Industrial"
        elseif kind == "Battery" then "Pilha de Filmadora"
        elseif kind == "Medicine" then "Remédio (Sanidade [1])"
        else "Bandagem Médica ([2])"
    prompt.HoldDuration = if kind == "Fuse" then 0.8 else 0
    prompt.MaxActivationDistance = 7.5
    prompt.RequiresLineOfSight = false
    prompt.Enabled = false
    prompt.Parent = body

    local tag = if kind == "Fuse"
        then "ObjectiveFuse"
        elseif kind == "Battery" then "BatteryPickup"
        elseif kind == "Medicine" then "MedicinePickup"
        else "BandagePickup"
    CollectionService:AddTag(m, tag)
    return m
end

local function buildDrawerUnit(
    name: string,
    cf: CFrame,
    category: string,
    lootKind: ("Fuse" | "Battery" | "Bandage" | "Medicine")?,
    lootName: string?
)
    local model = Instance.new("Model")
    model.Name = name
    model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    model.Parent = furnitureFolder

    local sock = makePart({
        Name = "SocketBounds",
        Size = Vector3.new(4.2, 3.1, 2.4),
        CFrame = cf * CFrame.new(0, 1.55, 0),
        Transparency = 1,
        CanCollide = false,
        CanQuery = false,
        CastShadow = false,
        Parent = model,
    })
    sock:SetAttribute("MeshCategory", category)
    model:SetAttribute("MeshCategory", category)
    model:SetAttribute("HasRealMesh", false)
    model:SetAttribute("SlideDistance", 1.6)

    local shell = Instance.new("Folder")
    shell.Name = "VisualShell"
    shell.Parent = model

    makePart({
        Name = "Top",
        Size = Vector3.new(4.2, 0.22, 2.4),
        CFrame = cf * CFrame.new(0, 3.0, 0),
        Color = Color3.fromRGB(72, 58, 46),
        Material = Enum.Material.WoodPlanks,
        Parent = shell,
    })
    makePart({
        Name = "Back",
        Size = Vector3.new(4.0, 2.9, 0.18),
        CFrame = cf * CFrame.new(0, 1.45, 1.05),
        Color = Color3.fromRGB(54, 46, 40),
        Material = Enum.Material.Wood,
        Parent = shell,
    })
    makePart({
        Name = "SideL",
        Size = Vector3.new(0.2, 2.9, 2.2),
        CFrame = cf * CFrame.new(-1.95, 1.45, 0),
        Color = Color3.fromRGB(54, 46, 40),
        Material = Enum.Material.Wood,
        Parent = shell,
    })
    makePart({
        Name = "SideR",
        Size = Vector3.new(0.2, 2.9, 2.2),
        CFrame = cf * CFrame.new(1.95, 1.45, 0),
        Color = Color3.fromRGB(54, 46, 40),
        Material = Enum.Material.Wood,
        Parent = shell,
    })

    local slideBase = makePart({
        Name = "SlideBase",
        Size = Vector3.new(3.5, 0.16, 1.85),
        CFrame = cf * CFrame.new(0, 2.15, -0.05),
        Color = Color3.fromRGB(64, 54, 44),
        Material = Enum.Material.Wood,
        Anchored = true,
        Parent = model,
    })
    model.PrimaryPart = slideBase

    local drawerFront = makePart({
        Name = "DrawerFront",
        Size = Vector3.new(3.66, 0.78, 0.16),
        CFrame = slideBase.CFrame * CFrame.new(0, 0.34, -0.98),
        Color = Color3.fromRGB(80, 64, 52),
        Material = Enum.Material.WoodPlanks,
        Anchored = false,
        Parent = model,
    })
    weldTo(slideBase, drawerFront)

    local pullHandle = makePart({
        Name = "DrawerHandle",
        Size = Vector3.new(0.75, 0.12, 0.18),
        CFrame = drawerFront.CFrame * CFrame.new(0, 0, -0.14),
        Color = Color3.fromRGB(165, 165, 160),
        Material = Enum.Material.Metal,
        Anchored = false,
        CanCollide = false,
        Massless = true,
        Parent = model,
    })
    weldTo(slideBase, pullHandle)

    for _, sideX in { -1.68, 1.68 } do
        local wall = makePart({
            Name = "DrawerSide",
            Size = Vector3.new(0.14, 0.62, 1.85),
            CFrame = slideBase.CFrame * CFrame.new(sideX, 0.32, 0),
            Color = Color3.fromRGB(58, 48, 40),
            Material = Enum.Material.Wood,
            Anchored = false,
            CanCollide = false,
            Massless = true,
            Parent = model,
        })
        weldTo(slideBase, wall)
    end

    local dPrompt = Instance.new("ProximityPrompt")
    dPrompt.Name = "DrawerPrompt"
    dPrompt.ActionText = "Abrir Gaveta"
    dPrompt.ObjectText = "Gaveta"
    dPrompt.MaxActivationDistance = 7.5
    dPrompt.RequiresLineOfSight = false
    dPrompt.Parent = slideBase

    local lootFolder = Instance.new("Folder")
    lootFolder.Name = "HiddenLoot"
    lootFolder.Parent = model

    if lootKind and lootName then
        createLootModel(lootKind, lootName, slideBase.CFrame * CFrame.new(0, 0.28, -0.15), lootFolder)
    end

    CollectionService:AddTag(model, "SearchableDrawer")
end

local function buildGlassMedicineCabinet(
    name: string,
    cf: CFrame,
    lootKind: ("Fuse" | "Battery" | "Bandage" | "Medicine")?,
    lootName: string?
)
    local model = Instance.new("Model")
    model.Name = name
    model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    model.Parent = furnitureFolder

    local sock = makePart({
        Name = "SocketBounds",
        Size = Vector3.new(3.8, 7.0, 1.9),
        CFrame = cf * CFrame.new(0, 3.5, 0),
        Transparency = 1,
        CanCollide = false,
        CanQuery = false,
        CastShadow = false,
        Parent = model,
    })
    sock:SetAttribute("MeshCategory", "GlassMedicalCabinet")
    model:SetAttribute("MeshCategory", "GlassMedicalCabinet")
    model:SetAttribute("HasRealMesh", false)
    model:SetAttribute("OpenAngle", 108)

    local shell = Instance.new("Folder")
    shell.Name = "VisualShell"
    shell.Parent = model

    local frameCol = Color3.fromRGB(168, 174, 170)
    makePart({
        Name = "Back",
        Size = Vector3.new(3.8, 7.0, 0.16),
        CFrame = cf * CFrame.new(0, 3.5, 0.87),
        Color = frameCol,
        Material = Enum.Material.Metal,
        Parent = shell,
    })
    makePart({
        Name = "SideL",
        Size = Vector3.new(0.16, 7.0, 1.9),
        CFrame = cf * CFrame.new(-1.82, 3.5, 0),
        Color = frameCol,
        Material = Enum.Material.Metal,
        Parent = shell,
    })
    makePart({
        Name = "SideR",
        Size = Vector3.new(0.16, 7.0, 1.9),
        CFrame = cf * CFrame.new(1.82, 3.5, 0),
        Color = frameCol,
        Material = Enum.Material.Metal,
        Parent = shell,
    })
    makePart({
        Name = "Top",
        Size = Vector3.new(3.8, 0.18, 1.9),
        CFrame = cf * CFrame.new(0, 6.91, 0),
        Color = frameCol,
        Material = Enum.Material.Metal,
        Parent = shell,
    })
    makePart({
        Name = "Bottom",
        Size = Vector3.new(3.8, 0.35, 1.9),
        CFrame = cf * CFrame.new(0, 0.175, 0),
        Color = STEEL_DARK,
        Material = Enum.Material.Metal,
        Parent = shell,
    })

    for _, sy in { 2.0, 3.6, 5.2 } do
        makePart({
            Name = "GlassShelf_" .. tostring(sy),
            Size = Vector3.new(3.48, 0.10, 1.58),
            CFrame = cf * CFrame.new(0, sy, 0.05),
            Color = Color3.fromRGB(175, 205, 198),
            Material = Enum.Material.Glass,
            Transparency = 0.45,
            Parent = shell,
        })
    end

    local hinge = makePart({
        Name = "DoorHinge",
        Size = Vector3.new(0.18, 6.4, 0.18),
        CFrame = cf * CFrame.new(-1.72, 3.55, -0.88),
        Transparency = 1,
        CanCollide = false,
        CanQuery = false,
        Parent = model,
    })
    model.PrimaryPart = hinge

    local glassPane = makePart({
        Name = "GlassDoorPane",
        Size = Vector3.new(3.36, 6.2, 0.12),
        CFrame = cf * CFrame.new(0, 3.55, -0.88),
        Color = Color3.fromRGB(175, 210, 202),
        Material = Enum.Material.Glass,
        Transparency = 0.62,
        Anchored = false,
        Parent = model,
    })
    weldTo(hinge, glassPane)

    local handle = makePart({
        Name = "GlassDoorHandle",
        Size = Vector3.new(0.14, 0.9, 0.2),
        CFrame = glassPane.CFrame * CFrame.new(1.45, 0, -0.14),
        Color = STEEL_DARK,
        Material = Enum.Material.Metal,
        Anchored = false,
        CanCollide = false,
        Massless = true,
        Parent = model,
    })
    weldTo(hinge, handle)

    local cPrompt = Instance.new("ProximityPrompt")
    cPrompt.Name = "CabinetPrompt"
    cPrompt.ActionText = "Abrir Armário de Vidro"
    cPrompt.ObjectText = "Armário Médico"
    cPrompt.MaxActivationDistance = 7.5
    cPrompt.RequiresLineOfSight = false
    cPrompt.Parent = glassPane

    local lootFolder = Instance.new("Folder")
    lootFolder.Name = "HiddenLoot"
    lootFolder.Parent = model
    if lootKind and lootName then
        createLootModel(lootKind, lootName, cf * CFrame.new(0, 3.85, 0.05), lootFolder)
    end

    CollectionService:AddTag(model, "GlassCabinet")
end

local function buildMeshPropSocket(
    name: string,
    category: string,
    cf: CFrame,
    size: Vector3,
    labelColor: Color3
)
    local model = Instance.new("Model")
    model.Name = name
    model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    model.Parent = furnitureFolder

    local sock = makePart({
        Name = "SocketBounds",
        Size = size,
        CFrame = cf * CFrame.new(0, size.Y * 0.5, 0),
        Transparency = 1,
        CanCollide = false,
        CanQuery = false,
        CastShadow = false,
        Parent = model,
    })
    sock:SetAttribute("MeshCategory", category)
    model.PrimaryPart = sock
    model:SetAttribute("MeshCategory", category)
    model:SetAttribute("HasRealMesh", false)

    local placeholder = makePart({
        Name = "PlaceholderMesh",
        Size = size * Vector3.new(0.92, 0.85, 0.92),
        CFrame = cf * CFrame.new(0, size.Y * 0.425, 0),
        Color = labelColor,
        Material = Enum.Material.Metal,
        Parent = model,
    })
    placeholder:SetAttribute("IsPlaceholder", true)
end

local function buildHidingLocker(name: string, cf: CFrame)
    local model = Instance.new("Model")
    model.Name = name
    model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    model.Parent = furnitureFolder

    local sock = makePart({
        Name = "SocketBounds",
        Size = Vector3.new(3.6, 8.0, 3.0),
        CFrame = cf * CFrame.new(0, 4.0, 0),
        Transparency = 1,
        CanCollide = false,
        CanQuery = false,
        CastShadow = false,
        Parent = model,
    })
    sock:SetAttribute("MeshCategory", "MetalLocker")
    model:SetAttribute("MeshCategory", "MetalLocker")
    model:SetAttribute("HasRealMesh", false)

    local back = makePart({
        Name = "LockerBack",
        Size = Vector3.new(3.6, 8.0, 0.24),
        CFrame = cf * CFrame.new(0, 4.0, 1.38),
        Color = Color3.fromRGB(52, 64, 60),
        Material = Enum.Material.Metal,
        Parent = model,
    })
    makePart({
        Name = "LockerL",
        Size = Vector3.new(0.24, 8.0, 3.0),
        CFrame = cf * CFrame.new(-1.68, 4.0, 0),
        Color = Color3.fromRGB(52, 64, 60),
        Material = Enum.Material.Metal,
        Parent = model,
    })
    makePart({
        Name = "LockerR",
        Size = Vector3.new(0.24, 8.0, 3.0),
        CFrame = cf * CFrame.new(1.68, 4.0, 0),
        Color = Color3.fromRGB(52, 64, 60),
        Material = Enum.Material.Metal,
        Parent = model,
    })
    makePart({
        Name = "LockerTop",
        Size = Vector3.new(3.6, 0.24, 3.0),
        CFrame = cf * CFrame.new(0, 7.88, 0),
        Color = Color3.fromRGB(52, 64, 60),
        Material = Enum.Material.Metal,
        Parent = model,
    })
    local doorBot = makePart({
        Name = "LockerDoorBot",
        Size = Vector3.new(3.16, 4.2, 0.16),
        CFrame = cf * CFrame.new(0, 2.2, -1.42),
        Color = Color3.fromRGB(46, 58, 54),
        Material = Enum.Material.Metal,
        Parent = model,
    })
    makePart({
        Name = "LockerDoorTop",
        Size = Vector3.new(3.16, 2.0, 0.16),
        CFrame = cf * CFrame.new(0, 6.8, -1.42),
        Color = Color3.fromRGB(46, 58, 54),
        Material = Enum.Material.Metal,
        Parent = model,
    })
    for slat = 0, 4 do
        makePart({
            Name = "Louver_" .. tostring(slat + 1),
            Size = Vector3.new(2.5, 0.08, 0.22),
            CFrame = cf * CFrame.new(0, 4.55 + slat * 0.25, -1.42) * CFrame.Angles(math.rad(-24), 0, 0),
            Color = STEEL_DARK,
            Material = Enum.Material.Metal,
            CanCollide = false,
            Parent = model,
        })
    end
    model.PrimaryPart = back

    makePart({
        Name = "LockerCam",
        Size = Vector3.new(0.4, 0.4, 0.4),
        CFrame = cf * CFrame.new(0, 5.1, -0.95),
        Transparency = 1,
        CanCollide = false,
        CanQuery = false,
        Parent = model,
    })
    makePart({
        Name = "ExitPart",
        Size = Vector3.new(2, 0.4, 2),
        CFrame = cf * CFrame.new(0, 1.0, -3.3),
        Transparency = 1,
        CanCollide = false,
        CanQuery = false,
        Parent = model,
    })

    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = "Esconder"
    prompt.ObjectText = "Armário Metálico"
    prompt.MaxActivationDistance = 7.5
    prompt.Parent = doorBot

    CollectionService:AddTag(model, "HidingSpot")
end

-- Cofre interativo com senha (recompensa: pilha + remedio + bandana!)
local function buildHorrorSafe(safeId: string, cf: CFrame, codeHint: string)
    local model = Instance.new("Model")
    model.Name = safeId
    model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    model:SetAttribute("SafeId", safeId)
    model:SetAttribute("CodeHint", codeHint)
    model:SetAttribute("Unlocked", false)
    model.Parent = furnitureFolder

    local body = makePart({
        Name = "SafeBody",
        Size = Vector3.new(3.0, 3.2, 2.6),
        CFrame = cf * CFrame.new(0, 1.6, 0),
        Color = Color3.fromRGB(44, 48, 50),
        Material = Enum.Material.Metal,
        Parent = model,
    })
    model.PrimaryPart = body
    makePart({
        Name = "SafeDoor",
        Size = Vector3.new(2.6, 2.7, 0.22),
        CFrame = cf * CFrame.new(0, 1.6, -1.32),
        Color = Color3.fromRGB(58, 64, 66),
        Material = Enum.Material.Metal,
        Parent = model,
    })
    makePart({
        Name = "SafeDial",
        Size = Vector3.new(0.55, 0.55, 0.16),
        CFrame = cf * CFrame.new(0.55, 1.75, -1.46),
        Color = Color3.fromRGB(190, 195, 192),
        Material = Enum.Material.Metal,
        Shape = Enum.PartType.Cylinder,
        CanCollide = false,
        Parent = model,
    })

    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = "Abrir Cofre (Senha)"
    prompt.ObjectText = "Cofre Trancado"
    prompt.MaxActivationDistance = 8.0
    prompt.RequiresLineOfSight = false
    prompt.Parent = body

    CollectionService:AddTag(model, "HorrorSafe")
end

-- NPCs de Historia (pacientes inofensivos com dicas e corpo articulado completo + dialogo legivel!)
local function buildStoryPatientNPC(name: string, cf: CFrame, quote: string, phase: number)
    local model = Instance.new("Model")
    model.Name = name
    model:SetAttribute("AnimPhase", phase)
    model:SetAttribute("MeshCategory", "StoryPatientNPC")
    model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    model.Parent = npcsFolder

    local skinCol = Color3.fromRGB(174, 162, 148)
    local gownCol = Color3.fromRGB(152, 160, 152)
    local pantsCol = Color3.fromRGB(58, 62, 60)

    local pelvis = makePart({
        Name = "LowerTorso",
        Size = Vector3.new(1.5, 0.85, 1.0),
        CFrame = cf * CFrame.new(0, 0.55, 0),
        Color = pantsCol,
        Material = Enum.Material.Fabric,
        Anchored = true,
        Parent = model,
    })
    model.PrimaryPart = pelvis

    -- Pernas dobradas (sentado no chao contra a parede)
    for _, side in { -1, 1 } do
        makePart({
            Name = "Thigh_" .. tostring(side),
            Size = Vector3.new(0.56, 0.54, 1.55),
            CFrame = cf * CFrame.new(side * 0.44, 0.42, -0.95) * CFrame.Angles(0, math.rad(side * 12), 0),
            Color = pantsCol,
            Material = Enum.Material.Fabric,
            CanCollide = false,
            Parent = model,
        })
        makePart({
            Name = "Shin_" .. tostring(side),
            Size = Vector3.new(0.48, 1.15, 0.48),
            CFrame = cf * CFrame.new(side * 0.55, 0.56, -1.65),
            Color = skinCol,
            Material = Enum.Material.SmoothPlastic,
            CanCollide = false,
            Parent = model,
        })
    end

    local torso = makePart({
        Name = "UpperTorso",
        Size = Vector3.new(1.65, 1.75, 0.92),
        CFrame = cf * CFrame.new(0, 1.85, 0),
        Color = gownCol,
        Material = Enum.Material.Fabric,
        Anchored = false,
        CanCollide = false,
        Massless = true,
        Parent = model,
    })
    createMotor("StoryWaist", pelvis, torso, CFrame.new(0, 0.45, 0), CFrame.new(0, -0.82, 0))

    -- Bracos abracando os joelhos
    for _, side in { -1, 1 } do
        local arm = makePart({
            Name = "Arm_" .. tostring(side),
            Size = Vector3.new(0.46, 1.45, 0.46),
            CFrame = torso.CFrame
                * CFrame.new(side * 0.95, -0.15, -0.45)
                * CFrame.Angles(math.rad(-42), 0, math.rad(side * -14)),
            Color = gownCol,
            Material = Enum.Material.Fabric,
            Anchored = false,
            CanCollide = false,
            Massless = true,
            Parent = model,
        })
        weldTo(torso, arm)
    end

    local head = makePart({
        Name = "Head",
        Size = Vector3.new(1.12, 1.18, 1.12),
        CFrame = torso.CFrame * CFrame.new(0, 1.45, -0.12),
        Color = skinCol,
        Material = Enum.Material.SmoothPlastic,
        Anchored = false,
        CanCollide = false,
        Massless = true,
        Parent = model,
    })
    local headMesh = Instance.new("SpecialMesh")
    headMesh.MeshType = Enum.MeshType.Head
    headMesh.Parent = head
    weldTo(torso, head)

    -- Olhos fundos e cabelo baguncado (nao fica uma bola sem rosto!)
    for _, side in { -1, 1 } do
        local eye = makePart({
            Name = "Eye_" .. tostring(side),
            Size = Vector3.new(0.18, 0.14, 0.12),
            CFrame = head.CFrame * CFrame.new(side * 0.24, 0.12, -0.52),
            Color = Color3.fromRGB(16, 16, 18),
            Material = Enum.Material.SmoothPlastic,
            Anchored = false,
            CanCollide = false,
            Massless = true,
            Parent = model,
        })
        weldTo(head, eye)
    end
    local hair = makePart({
        Name = "Hair",
        Size = Vector3.new(1.18, 0.42, 1.18),
        CFrame = head.CFrame * CFrame.new(0, 0.44, 0.04),
        Color = Color3.fromRGB(36, 32, 28),
        Material = Enum.Material.Fabric,
        Anchored = false,
        CanCollide = false,
        Massless = true,
        Parent = model,
    })
    weldTo(head, hair)

    -- Balao de sussurro legivel (tamanho ajustado ao texto inteiro!)
    local bb = Instance.new("BillboardGui")
    bb.Size = UDim2.fromOffset(330, 44)
    bb.StudsOffset = Vector3.new(0, 2.0, 0)
    bb.MaxDistance = 24
    bb.AlwaysOnTop = false
    bb.Parent = head

    local bg = Instance.new("Frame")
    bg.Size = UDim2.fromScale(1, 1)
    bg.BackgroundColor3 = Color3.fromRGB(10, 12, 12)
    bg.BackgroundTransparency = 0.28
    bg.BorderSizePixel = 0
    bg.Parent = bb
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 6)
    corner.Parent = bg

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -14, 1, -6)
    lbl.Position = UDim2.fromOffset(7, 3)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 13
    lbl.TextWrapped = true
    lbl.TextColor3 = Color3.fromRGB(232, 238, 230)
    lbl.Text = quote
    lbl.Parent = bg

    CollectionService:AddTag(model, "StoryNPC")
end

-- =============================================================================
-- 7. POPULA OS 3 ANDARES (13 SALAS, GAVETAS, ARMARIOS, COFRES, NPCS, GERADOR)
-- =============================================================================
-- --- TERREO (Y = 0) ---
-- SALA 1: RECEPCAO (X: -58..-28, Z: -28..-6)
buildDrawerUnit(
    "Desk_Recepcao",
    CFrame.new(-42, Y_GROUND, -18) * CFrame.Angles(0, math.rad(180), 0),
    "ReceptionDesk",
    "Battery",
    "Battery_Rec"
)
buildMeshPropSocket(
    "Wheelchair_Recepcao",
    "Wheelchair",
    CFrame.new(-34, Y_GROUND, -12) * CFrame.Angles(0, math.rad(-140), 0),
    Vector3.new(2.6, 3.4, 3.1),
    Color3.fromRGB(58, 60, 60)
)
buildStoryPatientNPC(
    "Patient_Recepcao",
    CFrame.new(-54, Y_GROUND, -22) * CFrame.Angles(0, math.rad(145), 0),
    '"Encontre 3 Fusíveis nas gavetas e ligue o Gerador no Porão (escada no fim do corredor)!"',
    0.0
)

-- SALA 2: ENFERMARIA (X: -28..0, Z: -28..-6)
buildMeshPropSocket(
    "Gurney_Enf1",
    "HospitalGurney",
    CFrame.new(-22, Y_GROUND, -22) * CFrame.Angles(0, math.rad(90), 0),
    Vector3.new(3.4, 3.1, 7.2),
    Color3.fromRGB(128, 132, 128)
)
buildMeshPropSocket(
    "Gurney_Enf2",
    "HospitalGurney",
    CFrame.new(-22, Y_GROUND, -14) * CFrame.Angles(0, math.rad(90), 0),
    Vector3.new(3.4, 3.1, 7.2),
    Color3.fromRGB(128, 132, 128)
)
buildMeshPropSocket(
    "Gurney_Enf3",
    "HospitalGurney",
    CFrame.new(-6, Y_GROUND, -21) * CFrame.Angles(0, math.rad(180), 0),
    Vector3.new(3.4, 3.1, 7.2),
    Color3.fromRGB(128, 132, 128)
)
buildDrawerUnit(
    "Nightstand_Enf1",
    CFrame.new(-14, Y_GROUND, -26.0) * CFrame.Angles(0, math.rad(180), 0),
    "HospitalNightstand",
    "Fuse",
    "Fuse_1"
)
buildGlassMedicineCabinet(
    "GlassCab_Enf1",
    CFrame.new(-1.8, Y_GROUND, -15) * CFrame.Angles(0, math.rad(90), 0),
    "Bandage",
    "Bandage_1"
)
buildHidingLocker("Locker_Enf", CFrame.new(-25.8, Y_GROUND, -8.5) * CFrame.Angles(0, math.rad(-90), 0))

-- SALA 3: FARMACIA (X: 0..28, Z: -28..-6)
buildGlassMedicineCabinet(
    "GlassCab_Farm1",
    CFrame.new(8, Y_GROUND, -26.2) * CFrame.Angles(0, math.rad(180), 0),
    "Medicine",
    "Medicine_1"
)
buildGlassMedicineCabinet(
    "GlassCab_Farm2",
    CFrame.new(18, Y_GROUND, -26.2) * CFrame.Angles(0, math.rad(180), 0),
    "Bandage",
    "Bandage_2"
)
buildDrawerUnit(
    "Desk_Farm",
    CFrame.new(25.5, Y_GROUND, -16) * CFrame.Angles(0, math.rad(90), 0),
    "MedicalDesk",
    "Battery",
    "Battery_1"
)
buildHidingLocker("Locker_Farm", CFrame.new(2.4, Y_GROUND, -16) * CFrame.Angles(0, math.rad(-90), 0))

-- SALA 4: SEGURANCA (X: 28..58, Z: -28..-6)
buildDrawerUnit(
    "Desk_Security",
    CFrame.new(42, Y_GROUND, -25.0) * CFrame.Angles(0, math.rad(180), 0),
    "SecurityDesk",
    "Battery",
    "Battery_2"
)
buildHorrorSafe(
    "Safe_Gatehouse",
    CFrame.new(54.5, Y_GROUND, -24.5) * CFrame.Angles(0, math.rad(90), 0),
    "Dica: o paciente no Bloco de Isolamento sussurra os 4 dígitos (0419)."
)
buildMeshPropSocket(
    "Shelf_Sec",
    "MetalShelf",
    CFrame.new(30.4, Y_GROUND, -18) * CFrame.Angles(0, math.rad(-90), 0),
    Vector3.new(4.6, 7.2, 2.0),
    Color3.fromRGB(64, 68, 66)
)
buildHidingLocker("Locker_Sec", CFrame.new(55.6, Y_GROUND, -10) * CFrame.Angles(0, math.rad(90), 0))

-- SALA 5: ISOLAMENTO (X: -48..-16, Z: 6..34)
buildMeshPropSocket(
    "Gurney_Iso1",
    "HospitalGurney",
    CFrame.new(-42, Y_GROUND, 27),
    Vector3.new(3.4, 3.1, 7.2),
    Color3.fromRGB(122, 126, 122)
)
buildDrawerUnit(
    "Nightstand_Iso",
    CFrame.new(-30, Y_GROUND, 31.8),
    "HospitalNightstand",
    "Battery",
    "Battery_3"
)
buildGlassMedicineCabinet(
    "GlassCab_Iso",
    CFrame.new(-18.0, Y_GROUND, 18) * CFrame.Angles(0, math.rad(90), 0),
    "Medicine",
    "Medicine_2"
)
buildHidingLocker("Locker_Iso", CFrame.new(-45.8, Y_GROUND, 14) * CFrame.Angles(0, math.rad(-90), 0))
buildStoryPatientNPC(
    "Patient_Isolamento",
    CFrame.new(-21, Y_GROUND, 30) * CFrame.Angles(0, math.rad(-25), 0),
    '"A senha do cofre da Segurança é 0419... Ele chama a gente de porquinho!"',
    1.7
)

-- SALA 6: REFEITORIO (X: -16..16, Z: 6..34)
buildDrawerUnit("Desk_Refeitorio", CFrame.new(0, Y_GROUND, 31.5), "OfficeDesk", nil, nil)
buildMeshPropSocket(
    "Shelf_Ref1",
    "MetalShelf",
    CFrame.new(-13.8, Y_GROUND, 20) * CFrame.Angles(0, math.rad(-90), 0),
    Vector3.new(5.0, 7.2, 2.0),
    Color3.fromRGB(64, 68, 66)
)
buildHidingLocker("Locker_Ref", CFrame.new(13.8, Y_GROUND, 14) * CFrame.Angles(0, math.rad(90), 0))

-- SALA 7: ARQUIVOS (X: 16..48, Z: 6..34)
buildDrawerUnit("Desk_Arq", CFrame.new(32, Y_GROUND, 31.5), "FilingCabinet", nil, nil)
buildMeshPropSocket(
    "Shelf_Arq1",
    "MetalShelf",
    CFrame.new(18.2, Y_GROUND, 20) * CFrame.Angles(0, math.rad(-90), 0),
    Vector3.new(5.0, 7.2, 2.0),
    Color3.fromRGB(64, 68, 66)
)
buildMeshPropSocket(
    "Shelf_Arq2",
    "MetalShelf",
    CFrame.new(45.8, Y_GROUND, 20) * CFrame.Angles(0, math.rad(90), 0),
    Vector3.new(5.0, 7.2, 2.0),
    Color3.fromRGB(64, 68, 66)
)
buildMeshPropSocket(
    "Wheelchair_Corridor",
    "Wheelchair",
    CFrame.new(10, Y_GROUND, 3.2) * CFrame.Angles(0, math.rad(35), 0),
    Vector3.new(2.6, 3.4, 3.1),
    Color3.fromRGB(58, 60, 60)
)
buildHidingLocker("Locker_Arq", CFrame.new(45.8, Y_GROUND, 11) * CFrame.Angles(0, math.rad(90), 0))

-- --- PORAO / CALDEIRAS (Y = -12) ---
-- SALA 8: NECROTERIO (X: -58..-20, Z: -28..22)
buildMeshPropSocket(
    "Gurney_Morgue1",
    "HospitalGurney",
    CFrame.new(-46, Y_BASEMENT, -12),
    Vector3.new(3.4, 3.1, 7.2),
    Color3.fromRGB(130, 136, 136)
)
buildMeshPropSocket(
    "Gurney_Morgue2",
    "HospitalGurney",
    CFrame.new(-32, Y_BASEMENT, -12),
    Vector3.new(3.4, 3.1, 7.2),
    Color3.fromRGB(130, 136, 136)
)
buildGlassMedicineCabinet(
    "GlassCab_Morgue",
    CFrame.new(-55.6, Y_BASEMENT, 4) * CFrame.Angles(0, math.rad(-90), 0),
    "Bandage",
    "Bandage_3"
)
buildHidingLocker("Locker_Morgue", CFrame.new(-55.6, Y_BASEMENT, 16) * CFrame.Angles(0, math.rad(-90), 0))
buildStoryPatientNPC(
    "Patient_Necroterio",
    CFrame.new(-26, Y_BASEMENT, -22) * CFrame.Angles(0, math.rad(165), 0),
    '"Suba a escada verde para voltar ao Térreo! E no 2º Andar o cofre do Diretor é 1973..."',
    3.1
)

-- SALA 9: GERADOR PRINCIPAL (X: -20..14, Z: -28..22)
local genModel = Instance.new("Model")
genModel.Name = "MainGenerator"
genModel.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
genModel.Parent = furnitureFolder
genModel:SetAttribute("MeshCategory", "DieselGenerator")
genModel:SetAttribute("HasRealMesh", false)

local genSock = makePart({
    Name = "SocketBounds",
    Size = Vector3.new(7.4, 5.2, 4.4),
    CFrame = CFrame.new(-4, Y_BASEMENT + 2.6, -4),
    Transparency = 1,
    CanCollide = false,
    CanQuery = false,
    CastShadow = false,
    Parent = genModel,
})
genSock:SetAttribute("MeshCategory", "DieselGenerator")

local genBody = makePart({
    Name = "GeneratorBody",
    Size = Vector3.new(6.8, 4.4, 3.8),
    CFrame = CFrame.new(-4, Y_BASEMENT + 2.2, -4),
    Color = Color3.fromRGB(62, 70, 65),
    Material = Enum.Material.Metal,
    Parent = genModel,
})
genModel.PrimaryPart = genBody

for i = 1, 3 do
    makePart({
        Name = "FuseLED_" .. tostring(i),
        Size = Vector3.new(0.42, 0.42, 0.18),
        CFrame = genBody.CFrame * CFrame.new(-1.1 + (i - 1) * 1.1, 0.9, 1.98),
        Color = Color3.fromRGB(220, 35, 35),
        Material = Enum.Material.Neon,
        CanCollide = false,
        Parent = genModel,
    })
end

local genPrompt = Instance.new("ProximityPrompt")
genPrompt.ActionText = "Instalar Fusível"
genPrompt.ObjectText = "Gerador Principal"
genPrompt.HoldDuration = 3.5
genPrompt.MaxActivationDistance = 10.0
genPrompt.RequiresLineOfSight = false
genPrompt.Parent = genBody
CollectionService:AddTag(genModel, "Generator")

buildDrawerUnit(
    "Workbench_Gen",
    CFrame.new(-17.8, Y_BASEMENT, 10) * CFrame.Angles(0, math.rad(-90), 0),
    "IndustrialWorkbench",
    nil,
    nil
)
buildHidingLocker("Locker_Gen", CFrame.new(11.6, Y_BASEMENT, -16) * CFrame.Angles(0, math.rad(90), 0))

-- SALA 10: CALDEIRAS (X: 14..48, Z: -28..22)
buildMeshPropSocket(
    "Boiler_1",
    "IndustrialBoiler",
    CFrame.new(24, Y_BASEMENT, -16),
    Vector3.new(6.0, 8.6, 5.2),
    Color3.fromRGB(64, 56, 52)
)
buildMeshPropSocket(
    "Boiler_2",
    "IndustrialBoiler",
    CFrame.new(38, Y_BASEMENT, -16),
    Vector3.new(6.0, 8.6, 5.2),
    Color3.fromRGB(64, 56, 52)
)
buildDrawerUnit(
    "Workbench_Boiler",
    CFrame.new(45.5, Y_BASEMENT, 4) * CFrame.Angles(0, math.rad(90), 0),
    "IndustrialWorkbench",
    "Fuse",
    "Fuse_2"
)
buildHidingLocker("Locker_Boiler", CFrame.new(16.4, Y_BASEMENT, 14) * CFrame.Angles(0, math.rad(-90), 0))

-- --- 2o ANDAR — ALA PSIQUIATRICA SUPERIOR (Y = +12) ---
-- SALA 11: SALA DO DIRETOR (X: -58..-16, Z: -28..22)
buildDrawerUnit(
    "Desk_Director",
    CFrame.new(-38, Y_UPPER, -16) * CFrame.Angles(0, math.rad(180), 0),
    "OfficeDesk",
    "Battery",
    "Battery_4"
)
buildHorrorSafe(
    "Safe_Director",
    CFrame.new(-54.5, Y_UPPER, -22) * CFrame.Angles(0, math.rad(-90), 0),
    "Dica: o paciente no Necrotério do Porão sabe a senha (1973)."
)
buildMeshPropSocket(
    "Shelf_Dir",
    "MetalShelf",
    CFrame.new(-18.2, Y_UPPER, -14) * CFrame.Angles(0, math.rad(90), 0),
    Vector3.new(5.0, 7.2, 2.0),
    Color3.fromRGB(64, 68, 66)
)
buildHidingLocker("Locker_Dir", CFrame.new(-55.6, Y_UPPER, 2) * CFrame.Angles(0, math.rad(-90), 0))

-- SALA 12: CIRURGIA / ELETROCHOQUE (X: -16..20, Z: -28..22)
buildMeshPropSocket(
    "Gurney_Surg1",
    "HospitalGurney",
    CFrame.new(-2, Y_UPPER, -12),
    Vector3.new(3.4, 3.1, 7.2),
    Color3.fromRGB(132, 136, 132)
)
buildDrawerUnit(
    "Desk_Surg",
    CFrame.new(8, Y_UPPER, -25.8) * CFrame.Angles(0, math.rad(180), 0),
    "MedicalDesk",
    "Fuse",
    "Fuse_3"
)
buildGlassMedicineCabinet(
    "GlassCab_Surg",
    CFrame.new(-13.8, Y_UPPER, 6) * CFrame.Angles(0, math.rad(-90), 0),
    "Medicine",
    "Medicine_3"
)
buildHidingLocker("Locker_Surg", CFrame.new(17.6, Y_UPPER, 14) * CFrame.Angles(0, math.rad(90), 0))

-- SALA 13: CAPELA / ALTAR OCULTISTA (X: 20..58, Z: -28..22)
buildMeshPropSocket(
    "Altar_Capela",
    "MetalShelf",
    CFrame.new(40, Y_UPPER, -20),
    Vector3.new(6.0, 3.8, 3.2),
    Color3.fromRGB(58, 38, 38)
)
addWallSign(
    archFolder,
    CFrame.new(40, Y_UPPER + 7.2, -27.3) * CFrame.Angles(0, math.rad(180), 0),
    10.0,
    "⛧ O WALRIDER DESPERTA COM A ENERGIA ⛧",
    Color3.fromRGB(220, 45, 45)
)
buildHidingLocker("Locker_Capela", CFrame.new(55.6, Y_UPPER, 12) * CFrame.Angles(0, math.rad(90), 0))
buildStoryPatientNPC(
    "Patient_Capela",
    CFrame.new(52, Y_UPPER, -14) * CFrame.Angles(0, math.rad(90), 0),
    '"Quando ligar os 3 fusíveis no Gerador, o Walrider acorda... só dá pra ver ele pela câmera!"',
    4.6
)

-- PORTAO DE SAIDA NO FIM LESTE DO CORREDOR TERREO (X = +57.2, Z = 0)
local exitModel = Instance.new("Model")
exitModel.Name = "ExitGateDoor"
exitModel.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
exitModel.Parent = mapFolder

local exitCore = makePart({
    Name = "ExitPlate",
    Size = Vector3.new(0.6, 9.5, 10.6),
    CFrame = CFrame.new(57.2, Y_GROUND + 4.75, 0),
    Color = STEEL_DARK,
    Material = Enum.Material.Metal,
    Parent = exitModel,
})
local exitBeacon = makePart({
    Name = "ExitBeacon",
    Size = Vector3.new(0.75, 0.75, 0.75),
    CFrame = CFrame.new(56.4, Y_GROUND + 10.1, 0),
    Color = Color3.fromRGB(235, 38, 38),
    Material = Enum.Material.Neon,
    Shape = Enum.PartType.Ball,
    CanCollide = false,
    CastShadow = false,
    Parent = exitModel,
})
local beaconLight = Instance.new("PointLight")
beaconLight.Name = "ExitBeaconLight"
beaconLight.Color = Color3.fromRGB(235, 38, 38)
beaconLight.Brightness = 1.2
beaconLight.Range = 18
beaconLight.Shadows = false
beaconLight.Parent = exitBeacon

addWallSign(
    exitModel,
    CFrame.new(56.7, Y_GROUND + 9.2, 0) * CFrame.Angles(0, math.rad(90), 0),
    7.8,
    "PORTÃO DE SAÍDA",
    Color3.fromRGB(255, 95, 95)
)

exitModel.PrimaryPart = exitCore
local exitPrompt = Instance.new("ProximityPrompt")
exitPrompt.ActionText = "Sem Energia (0/3 Fusíveis)"
exitPrompt.ObjectText = "Portão de Saída"
exitPrompt.HoldDuration = 2.0
exitPrompt.Enabled = false
exitPrompt.MaxActivationDistance = 9.5
exitPrompt.Parent = exitCore
CollectionService:AddTag(exitModel, "ExitGate")

-- =============================================================================
-- 8. ILUMINACAO FLUORESCENTE VISIVEL (14 LUZES COM SOMBRA <= 16 + FILL SUAVE)
-- =============================================================================
local function addLamp(
    name: string,
    pos: Vector3,
    mode: string,
    brightness: number,
    shadows: boolean,
    tint: Color3?
)
    local m = Instance.new("Model")
    m.Name = name
    m.Parent = lightsFolder

    local c = tint or Color3.fromRGB(205, 232, 214)
    local housing = makePart({
        Name = "Housing",
        Size = Vector3.new(4.2, 0.24, 1.0),
        CFrame = CFrame.new(pos),
        Color = STEEL_DARK,
        Material = Enum.Material.Metal,
        CanCollide = false,
        CastShadow = false,
        Parent = m,
    })
    m.PrimaryPart = housing

    local tube = makePart({
        Name = "Tube",
        Size = Vector3.new(3.8, 0.14, 0.34),
        CFrame = CFrame.new(pos + Vector3.new(0, -0.15, 0)),
        Color = c,
        Material = Enum.Material.Neon,
        CanCollide = false,
        CastShadow = false,
        Parent = m,
    })

    local spot = Instance.new("SpotLight")
    spot.Face = Enum.NormalId.Bottom
    spot.Brightness = brightness
    spot.Range = 36
    spot.Angle = 122
    spot.Color = c
    spot.Shadows = shadows
    spot.Parent = tube

    -- Preenchimento suave sem sombra para o corredor nunca virar breu total
    local fill = Instance.new("PointLight")
    fill.Brightness = brightness * 0.36
    fill.Range = 24
    fill.Color = c
    fill.Shadows = false
    fill.Parent = tube

    m:SetAttribute("FlickerMode", mode)
    m:SetAttribute("BaseBrightness", brightness)
    CollectionService:AddTag(m, "FlickerLamp")
end

-- 14 luzes principais com Shadows = true (respeitando limite <= 16!)
-- Terreo (6 com sombra + preenchimento nas demais salas)
addLamp("Lamp_G_HallW", Vector3.new(-38, Y_GROUND + 10.85, 0), "Subtle", 1.75, true, nil)
addLamp(
    "Lamp_G_HallC",
    Vector3.new(0, Y_GROUND + 10.85, 0),
    "Broken",
    1.65,
    true,
    Color3.fromRGB(195, 230, 205)
)
addLamp("Lamp_G_HallE", Vector3.new(38, Y_GROUND + 10.85, 0), "Subtle", 1.75, true, nil)
addLamp("Lamp_G_Enf", Vector3.new(-14, Y_GROUND + 10.85, -17), "Subtle", 1.55, true, nil)
addLamp("Lamp_G_Sec", Vector3.new(43, Y_GROUND + 10.85, -17), "Subtle", 1.50, true, nil)
addLamp(
    "Lamp_G_Iso",
    Vector3.new(-32, Y_GROUND + 10.85, 20),
    "Broken",
    1.50,
    true,
    Color3.fromRGB(220, 205, 178)
)

-- Escadas (2 com sombra + cor quente/verde para destacar muito bem a subida/descida!)
addLamp(
    "Lamp_StairEast",
    Vector3.new(53, Y_GROUND + 10.85, 18),
    "Subtle",
    1.85,
    true,
    Color3.fromRGB(240, 205, 145)
)
addLamp(
    "Lamp_StairWest",
    Vector3.new(-53, Y_UPPER + 10.85, 18),
    "Subtle",
    1.85,
    true,
    Color3.fromRGB(160, 240, 190)
)

-- Porao (3 com sombra)
addLamp(
    "Lamp_B_Hall",
    Vector3.new(20, Y_BASEMENT + 10.85, 28),
    "Subtle",
    1.70,
    true,
    Color3.fromRGB(220, 200, 160)
)
addLamp(
    "Lamp_B_Gen",
    Vector3.new(-3, Y_BASEMENT + 10.85, 0),
    "Broken",
    1.85,
    true,
    Color3.fromRGB(245, 185, 125)
)
addLamp(
    "Lamp_B_Boil",
    Vector3.new(31, Y_BASEMENT + 10.85, 0),
    "Subtle",
    1.65,
    true,
    Color3.fromRGB(235, 175, 120)
)

-- 2o Andar (3 com sombra)
addLamp("Lamp_U_Hall", Vector3.new(4, Y_UPPER + 10.85, 28), "Subtle", 1.70, true, nil)
addLamp(
    "Lamp_U_Surg",
    Vector3.new(2, Y_UPPER + 10.85, -4),
    "Broken",
    1.75,
    true,
    Color3.fromRGB(205, 235, 225)
)
addLamp(
    "Lamp_U_Capela",
    Vector3.new(40, Y_UPPER + 10.85, -6),
    "Subtle",
    1.55,
    true,
    Color3.fromRGB(235, 130, 130)
)

-- Luzes secundarias (Shadows = false para visibilidade limpa sem estourar 16 sombras!)
addLamp("Lamp_G_Rec", Vector3.new(-43, Y_GROUND + 10.85, -17), "Subtle", 1.45, false, nil)
addLamp("Lamp_G_Farm", Vector3.new(14, Y_GROUND + 10.85, -17), "Subtle", 1.45, false, nil)
addLamp("Lamp_G_Ref", Vector3.new(0, Y_GROUND + 10.85, 20), "Subtle", 1.45, false, nil)
addLamp("Lamp_G_Arq", Vector3.new(32, Y_GROUND + 10.85, 20), "Subtle", 1.45, false, nil)
addLamp(
    "Lamp_B_HallW",
    Vector3.new(-28, Y_BASEMENT + 10.85, 28),
    "Subtle",
    1.55,
    false,
    Color3.fromRGB(215, 195, 155)
)
addLamp(
    "Lamp_B_Morgue",
    Vector3.new(-39, Y_BASEMENT + 10.85, -4),
    "Subtle",
    1.55,
    false,
    Color3.fromRGB(185, 215, 210)
)
addLamp(
    "Lamp_U_Dir",
    Vector3.new(-37, Y_UPPER + 10.85, -4),
    "Subtle",
    1.55,
    false,
    Color3.fromRGB(225, 210, 180)
)

-- Spawn limpo no extremo Oeste do corredor do Terreo olhando para Leste
local spawnLoc = Instance.new("SpawnLocation")
spawnLoc.Name = "MatchSpawn"
spawnLoc.Size = Vector3.new(5, 0.2, 5)
spawnLoc.CFrame = CFrame.lookAt(Vector3.new(-52, Y_GROUND + 0.1, 0), Vector3.new(0, Y_GROUND + 0.1, 0))
spawnLoc.Anchored = true
spawnLoc.CanCollide = false
spawnLoc.Transparency = 1
spawnLoc.Neutral = true
spawnLoc.Parent = mapFolder

-- =============================================================================
-- 9. NOS DE PATRULHA NOS 3 ANDARES (TERREO + PORAO + 2o ANDAR)
-- =============================================================================
local patrolPoints = {
    -- Terreo
    Vector3.new(26, Y_GROUND + 1.2, 0),
    Vector3.new(-10, Y_GROUND + 1.2, 0),
    Vector3.new(-36, Y_GROUND + 1.2, 0),
    Vector3.new(-14, Y_GROUND + 1.2, -16),
    Vector3.new(14, Y_GROUND + 1.2, -16),
    Vector3.new(42, Y_GROUND + 1.2, -16),
    Vector3.new(-30, Y_GROUND + 1.2, 18),
    Vector3.new(0, Y_GROUND + 1.2, 18),
    Vector3.new(32, Y_GROUND + 1.2, 18),
    Vector3.new(53, Y_GROUND + 1.2, 8.2),
    -- Porao
    Vector3.new(42, Y_BASEMENT + 1.2, 28),
    Vector3.new(10, Y_BASEMENT + 1.2, 28),
    Vector3.new(-28, Y_BASEMENT + 1.2, 28),
    Vector3.new(-4, Y_BASEMENT + 1.2, 8),
    Vector3.new(30, Y_BASEMENT + 1.2, 8),
    -- 2o Andar
    Vector3.new(-40, Y_UPPER + 1.2, 28),
    Vector3.new(0, Y_UPPER + 1.2, 28),
    Vector3.new(34, Y_UPPER + 1.2, 28),
    Vector3.new(-34, Y_UPPER + 1.2, 4),
    Vector3.new(4, Y_UPPER + 1.2, 6),
}
for idx, pt in patrolPoints do
    local node = makePart({
        Name = "PatrolNode_" .. tostring(idx),
        Size = Vector3.new(1, 1, 1),
        CFrame = CFrame.new(pt),
        Transparency = 1,
        CanCollide = false,
        CanQuery = false,
        CastShadow = false,
        Parent = mapFolder,
    })
    CollectionService:AddTag(node, "PatrolNode")
end

-- =============================================================================
-- 10. WALRIDER DORMENTE (SO DESPERTA AO LIGAR OS 3 FUSIVEIS NO GERADOR!)
-- =============================================================================
local walrider = Instance.new("Model")
walrider.Name = "Walrider"
walrider.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
walrider:SetAttribute("Active", false)
walrider.Parent = workspace

local wRoot = makePart({
    Name = "HumanoidRootPart",
    Size = Vector3.new(2.2, 5.2, 1.6),
    CFrame = CFrame.new(40, Y_UPPER + 4.5, -14),
    Transparency = 1,
    Anchored = true,
    CanCollide = false,
    Parent = walrider,
})
walrider.PrimaryPart = wRoot

local smoke = Instance.new("ParticleEmitter")
smoke.Name = "WalriderNaniteSmoke"
smoke.Color = ColorSequence.new(Color3.fromRGB(14, 18, 20), Color3.fromRGB(4, 6, 8))
smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.8), NumberSequenceKeypoint.new(1, 3.8) })
smoke.Transparency =
    NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
smoke.Lifetime = NumberRange.new(0.8, 1.4)
smoke.Rate = 45
smoke.Speed = NumberRange.new(1.5, 4.0)
smoke.SpreadAngle = Vector2.new(180, 180)
smoke.Enabled = false
smoke.Parent = wRoot

for _, seg in
    {
        { Name = "WalTorso", Size = Vector3.new(2.1, 2.8, 1.1), Off = CFrame.new(0, 0.4, 0) },
        { Name = "WalHead", Size = Vector3.new(1.2, 1.4, 1.2), Off = CFrame.new(0, 2.5, 0) },
        { Name = "WalArmL", Size = Vector3.new(0.65, 2.6, 0.65), Off = CFrame.new(-1.55, 0.3, -0.3) },
        { Name = "WalArmR", Size = Vector3.new(0.65, 2.6, 0.65), Off = CFrame.new(1.55, 0.3, -0.3) },
    }
do
    local p = makePart({
        Name = seg.Name,
        Size = seg.Size,
        CFrame = wRoot.CFrame * seg.Off,
        Color = Color3.fromRGB(180, 235, 255),
        Material = Enum.Material.ForceField,
        Transparency = 1,
        Anchored = true,
        CanCollide = false,
        Parent = walrider,
    })
    p:SetAttribute("WalriderVisualPart", true)
end

-- =============================================================================
-- 11. STALKER TEMPORARIO R15 FUNCIONAL (SE AINDA NAO HOUVER UM AVATAR 3D REAL)
-- Substitua por avatar R15 realista via generate_avatar ou apply_imported_assets.luau!
-- =============================================================================
local existingStalker = workspace:FindFirstChild("Stalker")
if not existingStalker then
    local stalker = Instance.new("Model")
    stalker.Name = "Stalker"
    stalker.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    stalker:SetAttribute("AIState", "Patrol")
    stalker:SetAttribute("UseAssetAnimations", false)
    stalker.Parent = workspace

    local hrp = makePart({
        Name = "HumanoidRootPart",
        Size = Vector3.new(2.4, 2.2, 1.6),
        CFrame = CFrame.new(28, Y_GROUND + 3.8, 0) * CFrame.Angles(0, math.rad(90), 0),
        Transparency = 1,
        Anchored = false,
        CanCollide = false,
        Parent = stalker,
    })
    stalker.PrimaryPart = hrp

    local skinCol = Color3.fromRGB(168, 152, 138)
    local darkPants = Color3.fromRGB(34, 36, 38)

    local lowerTorso = makePart({
        Name = "LowerTorso",
        Size = Vector3.new(2.6, 1.2, 1.8),
        CFrame = hrp.CFrame * CFrame.new(0, -0.7, 0),
        Color = darkPants,
        Material = Enum.Material.Fabric,
        Anchored = false,
        CanCollide = true,
        Massless = true,
        Parent = stalker,
    })
    createMotor("Root", hrp, lowerTorso, CFrame.new(0, -0.5, 0), CFrame.new(0, 0.2, 0))

    local upperTorso = makePart({
        Name = "UpperTorso",
        Size = Vector3.new(2.9, 2.2, 2.0),
        CFrame = lowerTorso.CFrame * CFrame.new(0, 1.6, 0),
        Color = skinCol,
        Material = Enum.Material.Concrete,
        Anchored = false,
        CanCollide = true,
        Massless = true,
        Parent = stalker,
    })
    createMotor("Waist", lowerTorso, upperTorso, CFrame.new(0, 0.6, 0), CFrame.new(0, -1.0, 0))

    local head = makePart({
        Name = "Head",
        Size = Vector3.new(1.35, 1.4, 1.35),
        CFrame = upperTorso.CFrame * CFrame.new(0, 1.85, 0),
        Color = skinCol,
        Material = Enum.Material.Concrete,
        Anchored = false,
        CanCollide = true,
        Massless = true,
        Parent = stalker,
    })
    local hm = Instance.new("SpecialMesh")
    hm.MeshType = Enum.MeshType.Head
    hm.Parent = head
    createMotor("Neck", upperTorso, head, CFrame.new(0, 1.15, 0), CFrame.new(0, -0.68, 0))

    for _, side in { -1, 1 } do
        local tag = if side == -1 then "Left" else "Right"
        local uArm = makePart({
            Name = tag .. "UpperArm",
            Size = Vector3.new(0.88, 1.7, 0.88),
            CFrame = upperTorso.CFrame * CFrame.new(side * 1.9, 0.2, 0),
            Color = skinCol,
            Material = Enum.Material.Concrete,
            Anchored = false,
            CanCollide = false,
            Massless = true,
            Parent = stalker,
        })
        createMotor(
            tag .. "Shoulder",
            upperTorso,
            uArm,
            CFrame.new(side * 1.65, 0.72, 0),
            CFrame.new(0, 0.65, 0)
        )

        local lArm = makePart({
            Name = tag .. "LowerArm",
            Size = Vector3.new(0.80, 1.65, 0.80),
            CFrame = uArm.CFrame * CFrame.new(0, -1.55, 0),
            Color = skinCol,
            Material = Enum.Material.Concrete,
            Anchored = false,
            CanCollide = false,
            Massless = true,
            Parent = stalker,
        })
        createMotor(tag .. "Elbow", uArm, lArm, CFrame.new(0, -0.82, 0), CFrame.new(0, 0.72, 0))

        local uLeg = makePart({
            Name = tag .. "UpperLeg",
            Size = Vector3.new(1.05, 1.75, 1.05),
            CFrame = lowerTorso.CFrame * CFrame.new(side * 0.72, -1.35, 0),
            Color = darkPants,
            Material = Enum.Material.Fabric,
            Anchored = false,
            CanCollide = false,
            Massless = true,
            Parent = stalker,
        })
        createMotor(tag .. "Hip", lowerTorso, uLeg, CFrame.new(side * 0.72, -0.5, 0), CFrame.new(0, 0.75, 0))

        local lLeg = makePart({
            Name = tag .. "LowerLeg",
            Size = Vector3.new(0.95, 1.7, 0.95),
            CFrame = uLeg.CFrame * CFrame.new(0, -1.55, 0),
            Color = darkPants,
            Material = Enum.Material.Fabric,
            Anchored = false,
            CanCollide = false,
            Massless = true,
            Parent = stalker,
        })
        createMotor(tag .. "Knee", uLeg, lLeg, CFrame.new(0, -0.82, 0), CFrame.new(0, 0.72, 0))
    end

    local emitter = Instance.new("AudioEmitter")
    emitter.Name = "StalkerAudioEmitter"
    pcall(function()
        (emitter :: any).AcousticSimulationEnabled = true
    end)
    emitter.Parent = upperTorso

    local hum = Instance.new("Humanoid")
    hum.RigType = Enum.HumanoidRigType.R15
    hum.WalkSpeed = 9.8
    hum.HipHeight = 3.2
    hum.MaxHealth = 99999
    hum.Health = 99999
    hum.RequiresNeck = false
    hum.AutoRotate = true
    hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
    hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
    hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
    hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
    hum.Parent = stalker
else
    -- Mantem o avatar 3D real ja existente, reposicionando no corredor do Terreo
    if existingStalker:IsA("Model") then
        existingStalker:PivotTo(CFrame.new(28, Y_GROUND + 3.8, 0))
    end
end

if recording then
    ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end

print(
    "[RebuildShell] OK! Manicomio 3 andares selado (116x62 studs): Porao + Terreo + 2o Andar, 2 escadas macicas com placas luminosas, 14 luzes de sombra, 4 NPCs, 2 cofres (0419/1973), passagem estreita, gavetas, armarios de vidro, Stalker R15 e Walrider!"
)
