--!strict
-- Execute na Command Bar do Roblox Studio (modo Edit) ou via Studio MCP execute_luau (datamodel_type = "Edit").
-- Manicomio Mount Massive EXPANDIDO (168 x 72 studs, 3 andares selados, 18 salas mobiliadas no estilo terror):
--  * Porao (Y=-12): Necroterio com geladeiras de corpos, Oficina, Gerador (5 LEDs), Caldeiras
--  * Terreo (Y=0): Recepcao, Enfermaria, Farmacia, Eletrochoque, Seguranca, Celas/Isolamento, Refeitorio, Lavanderia, Arquivos
--  * 2o Andar (Y=+12): Sala do Diretor, Cirurgia, Terapia, Capela/Altar Ocultista, Dormitorio Masculino + 2 Fendas Estreitas
--  * 2 escadas macicas cercadas por 4 paredes (ZERO buraco/limbo) com placas luminosas nos 2 sentidos
--  * 5 Fusiveis + 3 Cofres (0419, 1973, 6614) + 8 Pilhas + 6 Remedios + 6 Bandagens + 5 NPCs + Stalker R15 + Walrider
--  * Mobilia detalhada e limpa (sem poluir a passagem) + sangue realista (pocas, rastros, respingos na parede) + <= 14 sombras

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local recording = ChangeHistoryService:TryBeginRecording(
    "RebuildMegaFurnishedAsylum",
    "Reconstruir Manicomio 168x72 3 andares 18 salas mobiliadas, 5 fusiveis, 3 cofres, sangue realista e 5 NPCs"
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
    Reflectance: number?,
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
    p.Reflectance = props.Reflectance or 0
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
-- 1. ILUMINACAO DE TERROR VISIVEL ESTILO OUTLAST (CLIMA PESADO, 100% LEGIVEL)
-- =============================================================================
Lighting.ClockTime = 0
Lighting.Brightness = 0.48
Lighting.Ambient = Color3.fromRGB(26, 31, 30)
Lighting.OutdoorAmbient = Color3.fromRGB(18, 22, 24)
Lighting.GlobalShadows = true
Lighting.ShadowSoftness = 0.25
Lighting.EnvironmentDiffuseScale = 0.32
Lighting.EnvironmentSpecularScale = 0.92
Lighting.ExposureCompensation = 0.10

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
atm.Density = 0.30
atm.Offset = 0.12
atm.Color = Color3.fromRGB(18, 24, 22)
atm.Decay = Color3.fromRGB(8, 12, 11)
atm.Haze = 0.95
atm.Glare = 0
atm.Parent = Lighting

local baseCC = Instance.new("ColorCorrectionEffect")
baseCC.Name = "BaseHorrorColor"
baseCC.Brightness = 0.02
baseCC.Contrast = 0.16
baseCC.Saturation = -0.26
baseCC.TintColor = Color3.fromRGB(224, 238, 230)
baseCC.Enabled = true
baseCC.Parent = Lighting

local bloom = Instance.new("BloomEffect")
bloom.Name = "HorrorBloom"
bloom.Intensity = 0.34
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

local bloodFolder = Instance.new("Folder")
bloodFolder.Name = "HorrorBloodAndDecals"
bloodFolder.Parent = mapFolder

local npcsFolder = Instance.new("Folder")
npcsFolder.Name = "StoryNPCs"
npcsFolder.Parent = mapFolder

local lightsFolder = Instance.new("Folder")
lightsFolder.Name = "LightingFixtures"
lightsFolder.Parent = mapFolder

-- Paleta realista de hospital psiquiatrico abandonado
local FLOOR_TILE_A = Color3.fromRGB(74, 80, 76)
local FLOOR_TILE_B = Color3.fromRGB(54, 62, 58)
local FLOOR_UPPER_A = Color3.fromRGB(78, 78, 72)
local FLOOR_UPPER_B = Color3.fromRGB(58, 60, 56)
local FLOOR_BASEMENT = Color3.fromRGB(48, 51, 50)
local WALL_LOWER = Color3.fromRGB(58, 78, 68)
local WALL_UPPER = Color3.fromRGB(114, 116, 106)
local WALL_BASEMENT = Color3.fromRGB(64, 67, 64)
local TRIM_DARK = Color3.fromRGB(32, 36, 34)
local CEILING_COL = Color3.fromRGB(56, 58, 56)
local STEEL_DARK = Color3.fromRGB(40, 44, 46)
local STEEL_BRUSHED = Color3.fromRGB(122, 128, 128)
local DOOR_STEEL = Color3.fromRGB(54, 60, 57)
local WOOD_DARK = Color3.fromRGB(66, 50, 38)
local WOOD_OLD = Color3.fromRGB(82, 66, 50)
local FABRIC_STAINED = Color3.fromRGB(168, 165, 152)
local BLOOD_FRESH = Color3.fromRGB(76, 8, 8)
local BLOOD_DRIED = Color3.fromRGB(50, 9, 9)

local Y_BASEMENT = -12
local Y_GROUND = 0
local Y_UPPER = 12

-- =============================================================================
-- 3. LAJES DE PISO E TETO SELADAS (168 x 72 STUDS — ZERO LIMBO!)
-- X in [-84, +84], Z in [-32, +40]
-- Escada Oeste (Terreo <-> 2o Andar): X in [-84, -74], Z in [7, 40], degraus Z=11.0..25.25
-- Escada Leste (Terreo <-> Porao):   X in [74, 84],   Z in [7, 40], degraus Z=11.0..25.25
-- =============================================================================
local function tagSurface(part: BasePart, role: string)
    part:SetAttribute("SurfaceRole", role)
    CollectionService:AddTag(part, "Surface_" .. role)
end

-- PORAO (laje continua sem fresta: X=-84.5..84.5, Z=-32.5..40.5)
local bFloor = makePart({
    Name = "BasementFloor",
    Size = Vector3.new(169.0, 1.0, 73.0),
    CFrame = CFrame.new(0, Y_BASEMENT - 0.5, 4.0),
    Color = FLOOR_BASEMENT,
    Material = Enum.Material.Concrete,
    Parent = archFolder,
})
tagSurface(bFloor, "BasementFloor")

-- TERREO (recorte exato na caixa da Escada Leste: X=74.5..84.5, Z=11.0..40.5)
local gSlabMain = makePart({
    Name = "GroundFloor_Main",
    Size = Vector3.new(159.0, 1.0, 73.0),
    CFrame = CFrame.new(-5.0, Y_GROUND - 0.5, 4.0), -- X: -84.5..74.5
    Color = FLOOR_TILE_A,
    Material = Enum.Material.Slate,
    Parent = archFolder,
})
tagSurface(gSlabMain, "HospitalFloor")

local gSlabEast = makePart({
    Name = "GroundFloor_EastLanding",
    Size = Vector3.new(10.0, 1.0, 43.5),
    CFrame = CFrame.new(79.5, Y_GROUND - 0.5, -10.75), -- X: 74.5..84.5, Z: -32.5..11.0
    Color = FLOOR_TILE_A,
    Material = Enum.Material.Slate,
    Parent = archFolder,
})
tagSurface(gSlabEast, "HospitalFloor")

-- 2o ANDAR (recorte exato na caixa da Escada Oeste: X=-84.5..-74.5, Z=7.5..25.25)
local uSlabMain = makePart({
    Name = "UpperFloor_Main",
    Size = Vector3.new(159.0, 1.0, 73.0),
    CFrame = CFrame.new(5.0, Y_UPPER - 0.5, 4.0), -- X: -74.5..84.5
    Color = FLOOR_UPPER_A,
    Material = Enum.Material.Slate,
    Parent = archFolder,
})
tagSurface(uSlabMain, "HospitalFloor")

local uSlabWestNorth = makePart({
    Name = "UpperFloor_WestNorth",
    Size = Vector3.new(10.0, 1.0, 40.0),
    CFrame = CFrame.new(-79.5, Y_UPPER - 0.5, -12.5), -- X: -84.5..-74.5, Z: -32.5..7.5
    Color = FLOOR_UPPER_A,
    Material = Enum.Material.Slate,
    Parent = archFolder,
})
tagSurface(uSlabWestNorth, "HospitalFloor")

local uSlabWestLanding = makePart({
    Name = "UpperFloor_WestLanding",
    Size = Vector3.new(10.0, 1.0, 15.25),
    CFrame = CFrame.new(-79.5, Y_UPPER - 0.5, 32.875), -- X: -84.5..-74.5, Z: 25.25..40.5
    Color = FLOOR_UPPER_A,
    Material = Enum.Material.Slate,
    Parent = archFolder,
})
tagSurface(uSlabWestLanding, "HospitalFloor")

-- TELHADO / TETO DO 2o ANDAR
local roofSlab = makePart({
    Name = "AsylumRoofCeiling",
    Size = Vector3.new(169.0, 1.0, 73.0),
    CFrame = CFrame.new(0, Y_UPPER + 11.5, 4.0),
    Color = CEILING_COL,
    Material = Enum.Material.Concrete,
    Parent = archFolder,
})
tagSurface(roofSlab, "AsylumCeiling")

-- Acabamento quadriculado hospitalar nos corredores dos 3 andares
local floorDetailFolder = Instance.new("Folder")
floorDetailFolder.Name = "FloorTiles"
floorDetailFolder.Parent = archFolder

for tx = -80, 80, 6 do
    local isDark = (math.floor((tx + 90) / 6) % 2) == 0
    local tileG = makePart({
        Name = "HallTileG_" .. tostring(tx),
        Size = Vector3.new(5.85, 0.04, 12.8),
        CFrame = CFrame.new(tx, Y_GROUND + 0.02, 0),
        Color = if isDark then FLOOR_TILE_B else FLOOR_TILE_A,
        Material = Enum.Material.Marble,
        CanCollide = false,
        CanQuery = false,
        CastShadow = false,
        Parent = floorDetailFolder,
    })
    tagSurface(tileG, "HospitalFloor")

    if tx >= -70 then
        local tileU = makePart({
            Name = "HallTileU_" .. tostring(tx),
            Size = Vector3.new(5.85, 0.04, 12.6),
            CFrame = CFrame.new(tx, Y_UPPER + 0.02, 33.0),
            Color = if isDark then FLOOR_UPPER_B else FLOOR_UPPER_A,
            Material = Enum.Material.Marble,
            CanCollide = false,
            CanQuery = false,
            CastShadow = false,
            Parent = floorDetailFolder,
        })
        tagSurface(tileU, "HospitalFloor")
    end

    if tx <= 70 then
        makePart({
            Name = "HallGrateB_" .. tostring(tx),
            Size = Vector3.new(5.2, 0.05, 3.2),
            CFrame = CFrame.new(tx, Y_BASEMENT + 0.025, 33.0),
            Color = Color3.fromRGB(40, 42, 42),
            Material = Enum.Material.DiamondPlate,
            CanCollide = false,
            CanQuery = false,
            CastShadow = false,
            Parent = floorDetailFolder,
        })
    end
end

-- =============================================================================
-- 3B. SANGUE REALISTA (POCAS BRILHOSAS, RASTROS DE ARRASTO, RESPINGOS NA PAREDE)
-- =============================================================================
local function addBloodPool(pos: Vector3, radiusX: number, radiusZ: number, fresh: boolean?)
    local col = if fresh then BLOOD_FRESH else BLOOD_DRIED
    local refl = if fresh then 0.24 else 0.08
    local core = makePart({
        Name = "BloodPoolCore",
        Size = Vector3.new(radiusX, 0.04, radiusZ),
        CFrame = CFrame.new(pos) * CFrame.Angles(0, math.rad((pos.X * 19 + pos.Z * 11) % 180), 0),
        Color = col,
        Material = Enum.Material.SmoothPlastic,
        Reflectance = refl,
        Transparency = 0.14,
        CanCollide = false,
        CanQuery = false,
        CastShadow = false,
        Parent = bloodFolder,
    })
    local coreMesh = Instance.new("SpecialMesh")
    coreMesh.MeshType = Enum.MeshType.Sphere
    coreMesh.Parent = core
    -- Gotas satelites irregulares para nao parecer um circulo artificial
    for i = 1, 5 do
        local ang = i * 1.25 + (pos.X * 0.2)
        local dist = (radiusX + radiusZ) * 0.34 + (i % 3) * 0.45
        local dropSz = 0.25 + (i % 3) * 0.22
        local drop = makePart({
            Name = "BloodDrop",
            Size = Vector3.new(dropSz, 0.035, dropSz * 1.3),
            CFrame = CFrame.new(pos.X + math.cos(ang) * dist, pos.Y, pos.Z + math.sin(ang) * dist)
                * CFrame.Angles(0, ang, 0),
            Color = col,
            Material = Enum.Material.SmoothPlastic,
            Reflectance = refl,
            Transparency = 0.18,
            CanCollide = false,
            CanQuery = false,
            CastShadow = false,
            Parent = bloodFolder,
        })
        local dropMesh = Instance.new("SpecialMesh")
        dropMesh.MeshType = Enum.MeshType.Sphere
        dropMesh.Parent = drop
    end
end

local function addBloodDragTrail(startPos: Vector3, endPos: Vector3, width: number)
    local delta = endPos - startPos
    local dist = delta.Magnitude
    if dist < 0.5 then
        return
    end
    local steps = math.max(3, math.floor(dist / 1.8))
    for i = 0, steps do
        local t = i / steps
        local p = startPos:Lerp(endPos, t)
        local w = width * (1.0 - t * 0.45)
        makePart({
            Name = "BloodStreak",
            Size = Vector3.new(w, 0.036, 1.9),
            CFrame = CFrame.lookAt(p, endPos) * CFrame.new(((i % 2) - 0.5) * 0.18, 0, 0),
            Color = if i % 2 == 0 then BLOOD_FRESH else BLOOD_DRIED,
            Material = Enum.Material.SmoothPlastic,
            Reflectance = 0.18,
            Transparency = 0.18 + t * 0.25,
            CanCollide = false,
            CanQuery = false,
            CastShadow = false,
            Parent = bloodFolder,
        })
    end
end

local function addWallBloodSplatter(wallCF: CFrame, message: string?)
    -- Manchas escorridas verticais na parede
    for i = -2, 2 do
        local h = 1.1 + ((i * i + 1) % 3) * 0.75
        local w = 0.18 + ((i + 3) % 2) * 0.22
        makePart({
            Name = "WallBloodDrip",
            Size = Vector3.new(w, h, 0.04),
            CFrame = wallCF * CFrame.new(i * 0.45, -h * 0.25, 0),
            Color = if i % 2 == 0 then BLOOD_FRESH else BLOOD_DRIED,
            Material = Enum.Material.SmoothPlastic,
            Reflectance = 0.15,
            Transparency = 0.16,
            CanCollide = false,
            CanQuery = false,
            CastShadow = false,
            Parent = bloodFolder,
        })
    end
    if message and message ~= "" then
        local board = makePart({
            Name = "BloodScrawl",
            Size = Vector3.new(6.8, 2.2, 0.05),
            CFrame = wallCF * CFrame.new(0, 0.6, -0.02),
            Transparency = 1,
            CanCollide = false,
            CanQuery = false,
            CastShadow = false,
            Parent = bloodFolder,
        })
        local sg = Instance.new("SurfaceGui")
        sg.Face = Enum.NormalId.Front
        sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
        sg.PixelsPerStud = 36
        sg.LightInfluence = 0.35
        sg.Parent = board
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.fromScale(1, 1)
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.Antique
        lbl.Text = message
        lbl.TextColor3 = Color3.fromRGB(132, 16, 16)
        lbl.TextScaled = true
        lbl.Parent = sg
    end
end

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
    gui.Brightness = if glowColor then 1.65 else 1.15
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
        pt.Range = 16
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
            addWallSign(archFolder, signCF, math.min(d.Width + 0.8, 6.4), d.SignText, d.SignGlow)
        end
        if d.BothSidesSign and d.BothSidesSign ~= "" then
            local zFace2 = if d.FlipSign then 0.60 else -0.60
            local rotY2 = if d.FlipSign then math.rad(180) else 0
            local signCF2 = baseBasis
                * CFrame.new(d.Offset, d.Height + 0.9, zFace2)
                * CFrame.Angles(0, rotY2, 0)
            addWallSign(archFolder, signCF2, math.min(d.Width + 0.8, 6.4), d.BothSidesSign, d.SignGlow)
        end

        cursor = openEnd
    end

    placeSolidBlock(name .. "_Tail", cursor, totalLen - cursor, 0, wallHeight)
end

-- === PAREDES DO TERREO (Y = 0..11, X = -84..+84, Z = -32..+40) ===
buildWallSpan("G_OuterNorth", Vector3.new(-84, 0, -32), Vector3.new(84, 0, -32), Y_GROUND, 11, false, nil)
buildWallSpan("G_OuterSouth", Vector3.new(-84, 0, 40), Vector3.new(84, 0, 40), Y_GROUND, 11, false, nil)
buildWallSpan("G_OuterWest", Vector3.new(-84, 0, -32), Vector3.new(-84, 0, 40), Y_GROUND, 11, false, nil)
buildWallSpan("G_OuterEast", Vector3.new(84, 0, -32), Vector3.new(84, 0, 40), Y_GROUND, 11, false, nil)

-- Corredor Principal do Terreo (Z = -7 e Z = +7 -> 14 studs de largura)
buildWallSpan("G_HallNorth", Vector3.new(-84, 0, -7), Vector3.new(84, 0, -7), Y_GROUND, 11, false, {
    {
        Offset = 17,
        Width = 6,
        Height = 9,
        DoorName = "Door_Recepcao",
        SignText = "RECEPÇÃO",
        FlipSign = false,
    },
    {
        Offset = 51,
        Width = 6,
        Height = 9,
        DoorName = "Door_Enfermaria",
        SignText = "ENFERMARIA",
        FlipSign = false,
    },
    {
        Offset = 84,
        Width = 6,
        Height = 9,
        DoorName = "Door_Farmacia",
        SignText = "FARMÁCIA",
        FlipSign = false,
    },
    {
        Offset = 117,
        Width = 6,
        Height = 9,
        DoorName = "Door_Eletrochoque",
        SignText = "ELETROCHOQUE",
        FlipSign = false,
    },
    {
        Offset = 151,
        Width = 6,
        Height = 9,
        DoorName = "Door_Seguranca",
        SignText = "SEGURANÇA",
        FlipSign = false,
    },
})

buildWallSpan("G_HallSouth", Vector3.new(-84, 0, 7), Vector3.new(84, 0, 7), Y_GROUND, 11, false, {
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
        Offset = 29,
        Width = 6,
        Height = 9,
        DoorName = "Door_Isolamento",
        SignText = "ISOLAMENTO / CELAS",
        FlipSign = true,
    },
    {
        Offset = 66,
        Width = 6,
        Height = 9,
        DoorName = "Door_Refeitorio",
        SignText = "REFEITÓRIO",
        FlipSign = true,
    },
    {
        Offset = 102,
        Width = 6,
        Height = 9,
        DoorName = "Door_Lavanderia",
        SignText = "LAVANDERIA",
        FlipSign = true,
    },
    {
        Offset = 139,
        Width = 6,
        Height = 9,
        DoorName = "Door_Arquivos",
        SignText = "ARQUIVOS",
        FlipSign = true,
    },
    {
        Offset = 163,
        Width = 6,
        Height = 9,
        DoorName = "Door_EscadaPorao",
        SignText = "↓ ESCADA — PORÃO",
        FlipSign = true,
        SignGlow = Color3.fromRGB(255, 195, 95),
    },
})

-- Divisorias internas das 9 salas do Terreo
buildWallSpan("G_Div_Rec_Enf", Vector3.new(-50, 0, -32), Vector3.new(-50, 0, -7), Y_GROUND, 11, false, nil)
buildWallSpan("G_Div_Enf_Farm", Vector3.new(-16, 0, -32), Vector3.new(-16, 0, -7), Y_GROUND, 11, false, nil)
buildWallSpan("G_Div_Farm_Lab", Vector3.new(16, 0, -32), Vector3.new(16, 0, -7), Y_GROUND, 11, false, nil)
buildWallSpan("G_Div_Lab_Seg", Vector3.new(50, 0, -32), Vector3.new(50, 0, -7), Y_GROUND, 11, false, nil)

buildWallSpan(
    "G_StairWest_EastWall",
    Vector3.new(-74, 0, 7),
    Vector3.new(-74, 0, 40),
    Y_GROUND,
    11,
    false,
    nil
)
buildWallSpan("G_Div_Iso_Ref", Vector3.new(-36, 0, 7), Vector3.new(-36, 0, 40), Y_GROUND, 11, false, nil)
buildWallSpan("G_Div_Ref_Lav", Vector3.new(0, 0, 7), Vector3.new(0, 0, 40), Y_GROUND, 11, false, nil)
buildWallSpan("G_Div_Lav_Arq", Vector3.new(36, 0, 7), Vector3.new(36, 0, 40), Y_GROUND, 11, false, nil)
buildWallSpan("G_StairEast_WestWall", Vector3.new(74, 0, 7), Vector3.new(74, 0, 40), Y_GROUND, 11, false, nil)

-- === PAREDES DO PORAO / SUBSOLO (Y = -12..-1) ===
buildWallSpan("B_OuterNorth", Vector3.new(-84, 0, -32), Vector3.new(84, 0, -32), Y_BASEMENT, 11, true, nil)
buildWallSpan("B_OuterSouth", Vector3.new(-84, 0, 40), Vector3.new(84, 0, 40), Y_BASEMENT, 11, true, nil)
buildWallSpan("B_OuterWest", Vector3.new(-84, 0, -32), Vector3.new(-84, 0, 40), Y_BASEMENT, 11, true, nil)
buildWallSpan("B_OuterEast", Vector3.new(84, 0, -32), Vector3.new(84, 0, 40), Y_BASEMENT, 11, true, nil)
buildWallSpan("B_StairEast_North", Vector3.new(74, 0, 7), Vector3.new(84, 0, 7), Y_BASEMENT, 11, true, nil)
buildWallSpan("B_EastBoilerWall", Vector3.new(74, 0, -32), Vector3.new(74, 0, 7), Y_BASEMENT, 11, true, nil)

-- Saida da Escada Leste no Porao com PLACA VERDE BRILHANTE "↑ SUBIR PARA O TERREO"!
buildWallSpan("B_StairEast_West", Vector3.new(74, 0, 7), Vector3.new(74, 0, 40), Y_BASEMENT, 11, true, {
    {
        Offset = 26,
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

-- Corredor Sul do Porao (Z = 26)
buildWallSpan("B_HallNorth", Vector3.new(-84, 0, 26), Vector3.new(74, 0, 26), Y_BASEMENT, 11, true, {
    {
        Offset = 21,
        Width = 6,
        Height = 9,
        DoorName = "Door_Necroterio",
        SignText = "NECROTÉRIO",
        FlipSign = false,
    },
    { Offset = 60, Width = 6, Height = 9, DoorName = "Door_Oficina", SignText = "OFICINA", FlipSign = false },
    {
        Offset = 98,
        Width = 6,
        Height = 9,
        DoorName = "Door_Gerador",
        SignText = "GERADOR PRINCIPAL",
        FlipSign = false,
        SignGlow = Color3.fromRGB(255, 195, 85),
    },
    {
        Offset = 138,
        Width = 6,
        Height = 9,
        DoorName = "Door_Caldeiras",
        SignText = "CALDEIRAS",
        FlipSign = false,
    },
})

-- Divisorias internas do Porao com portas de fuga em loop
buildWallSpan("B_Div_Nec_Ofi", Vector3.new(-42, 0, -32), Vector3.new(-42, 0, 26), Y_BASEMENT, 11, true, {
    {
        Offset = 28,
        Width = 6,
        Height = 9,
        DoorName = "Door_LoopNecOfi",
        SignText = "MANUTENÇÃO",
        FlipSign = false,
    },
})
buildWallSpan("B_Div_Ofi_Gen", Vector3.new(-6, 0, -32), Vector3.new(-6, 0, 26), Y_BASEMENT, 11, true, {
    {
        Offset = 28,
        Width = 6,
        Height = 9,
        DoorName = "Door_LoopOfiGen",
        SignText = "GERADOR",
        FlipSign = false,
    },
})
buildWallSpan("B_Div_Gen_Boil", Vector3.new(34, 0, -32), Vector3.new(34, 0, 26), Y_BASEMENT, 11, true, {
    {
        Offset = 28,
        Width = 6,
        Height = 9,
        DoorName = "Door_LoopGenBoil",
        SignText = "CALDEIRAS",
        FlipSign = false,
    },
})

-- === PAREDES DO 2o ANDAR — ALA PSIQUIATRICA SUPERIOR (Y = +12..+23) ===
buildWallSpan("U_OuterNorth", Vector3.new(-84, 0, -32), Vector3.new(84, 0, -32), Y_UPPER, 11, false, nil)
buildWallSpan("U_OuterSouth", Vector3.new(-84, 0, 40), Vector3.new(84, 0, 40), Y_UPPER, 11, false, nil)
buildWallSpan("U_OuterWest", Vector3.new(-84, 0, -32), Vector3.new(-84, 0, 40), Y_UPPER, 11, false, nil)
buildWallSpan("U_OuterEast", Vector3.new(84, 0, -32), Vector3.new(84, 0, 40), Y_UPPER, 11, false, nil)
buildWallSpan("U_StairWest_North", Vector3.new(-84, 0, 7), Vector3.new(-74, 0, 7), Y_UPPER, 11, false, nil)

-- Saida da Escada Oeste no 2o Andar com PLACA VERDE "↓ DESCER PARA O TERREO"!
buildWallSpan("U_StairWest_East", Vector3.new(-74, 0, 7), Vector3.new(-74, 0, 40), Y_UPPER, 11, false, {
    {
        Offset = 26,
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

-- Corredor Sul do 2o Andar (Z = 26)
buildWallSpan("U_HallNorth", Vector3.new(-74, 0, 26), Vector3.new(84, 0, 26), Y_UPPER, 11, false, {
    {
        Offset = 15,
        Width = 6,
        Height = 9,
        DoorName = "Door_Diretor",
        SignText = "SALA DO DIRETOR",
        FlipSign = false,
    },
    {
        Offset = 48,
        Width = 6,
        Height = 9,
        DoorName = "Door_Cirurgia",
        SignText = "SALA DE CIRURGIA",
        FlipSign = false,
    },
    { Offset = 82, Width = 6, Height = 9, DoorName = "Door_Terapia", SignText = "TERAPIA", FlipSign = false },
    {
        Offset = 113,
        Width = 6,
        Height = 9,
        DoorName = "Door_Capela",
        SignText = "CAPELA / ALTAR",
        FlipSign = false,
    },
    {
        Offset = 143,
        Width = 6,
        Height = 9,
        DoorName = "Door_Dormitorio",
        SignText = "DORMITÓRIO",
        FlipSign = false,
    },
})

-- Divisorias do 2o Andar (com 2 FENDAS ESTREITAS onde o jogador foge do Gordao!)
buildWallSpan("U_Div_Dir_Cir", Vector3.new(-44, 0, -32), Vector3.new(-44, 0, 26), Y_UPPER, 11, false, {
    { Offset = 28, Width = 6, Height = 9, DoorName = "Door_DirCir", SignText = "CIRURGIA", FlipSign = false },
})
buildWallSpan("U_Div_Cir_Ter", Vector3.new(-8, 0, -32), Vector3.new(-8, 0, 26), Y_UPPER, 11, false, nil)

local function buildSqueezeDivider(name: string, xPos: number)
    buildWallSpan(
        name .. "_N",
        Vector3.new(xPos, 0, -32),
        Vector3.new(xPos, 0, -2.15),
        Y_UPPER,
        11,
        false,
        nil
    )
    buildWallSpan(name .. "_S", Vector3.new(xPos, 0, 0.50), Vector3.new(xPos, 0, 26), Y_UPPER, 11, false, nil)
    local gapBlock = makePart({
        Name = "SqueezeGap_" .. name,
        Size = Vector3.new(1.4, 9.0, 2.65),
        CFrame = CFrame.new(xPos, Y_UPPER + 4.5, -0.825),
        Transparency = 1,
        CanCollide = false,
        CanQuery = false,
        Parent = archFolder,
    })
    CollectionService:AddTag(gapBlock, "SqueezeGap")
    local mod = Instance.new("PathfindingModifier")
    mod.Label = "RestrictedZone"
    mod.PassThrough = false
    mod.Parent = gapBlock
    addWallSign(
        archFolder,
        CFrame.new(xPos - 0.65, Y_UPPER + 9.4, -0.825) * CFrame.Angles(0, math.rad(90), 0),
        4.6,
        "FENDA ESTREITA",
        Color3.fromRGB(255, 220, 120)
    )
    addWallSign(
        archFolder,
        CFrame.new(xPos + 0.65, Y_UPPER + 9.4, -0.825) * CFrame.Angles(0, math.rad(-90), 0),
        4.6,
        "FENDA ESTREITA",
        Color3.fromRGB(255, 220, 120)
    )
end

buildSqueezeDivider("Ter_Cap", 24)
buildSqueezeDivider("Cap_Dorm", 54)

-- =============================================================================
-- 5. AS 2 ESCADAS MACICAS SELADAS (15 DEGRAUS CADA — ZERO BURACO/ABISMO!)
-- =============================================================================
local stairsFolder = Instance.new("Folder")
stairsFolder.Name = "SealedStaircases"
stairsFolder.Parent = archFolder

-- 5A. ESCADA LESTE: Terreo (Y=0, Z=11.0) descendo para Porao (Y=-12, Z=25.25), X=79.0
do
    local stepStartZ = 11.0
    local stepDepth = 0.95
    local stepRise = 0.75
    for i = 1, 15 do
        local topY = Y_GROUND - (i * stepRise)
        local h = topY - Y_BASEMENT
        local zCenter = stepStartZ + ((i - 0.5) * stepDepth)
        local step = makePart({
            Name = "EastStairStep_" .. tostring(i),
            Size = Vector3.new(9.0, h, stepDepth + 0.02),
            CFrame = CFrame.new(79.0, Y_BASEMENT + (h * 0.5), zCenter),
            Color = Color3.fromRGB(58, 60, 60),
            Material = Enum.Material.Concrete,
            Parent = stairsFolder,
        })
        tagSurface(step, "BasementFloor")
        makePart({
            Name = "EastStepNose_" .. tostring(i),
            Size = Vector3.new(8.9, 0.08, 0.14),
            CFrame = CFrame.new(79.0, topY + 0.02, zCenter - (stepDepth * 0.5) + 0.07),
            Color = Color3.fromRGB(165, 148, 92),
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
    for _, rx in { 74.85, 83.15 } do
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

-- 5B. ESCADA OESTE: Terreo (Y=0, Z=11.0) subindo para 2o Andar (Y=+12, Z=25.25), X=-79.0
do
    local stepStartZ = 11.0
    local stepDepth = 0.95
    local stepRise = 0.75
    for i = 1, 15 do
        local topY = Y_GROUND + (i * stepRise)
        local h = topY - Y_GROUND
        local zCenter = stepStartZ + ((i - 0.5) * stepDepth)
        local step = makePart({
            Name = "WestStairStep_" .. tostring(i),
            Size = Vector3.new(9.0, h, stepDepth + 0.02),
            CFrame = CFrame.new(-79.0, Y_GROUND + (h * 0.5), zCenter),
            Color = Color3.fromRGB(66, 70, 68),
            Material = Enum.Material.Concrete,
            Parent = stairsFolder,
        })
        tagSurface(step, "HospitalFloor")
        makePart({
            Name = "WestStepNose_" .. tostring(i),
            Size = Vector3.new(8.9, 0.08, 0.14),
            CFrame = CFrame.new(-79.0, topY + 0.02, zCenter - (stepDepth * 0.5) + 0.07),
            Color = Color3.fromRGB(165, 148, 92),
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
    for _, rx in { -83.15, -74.85 } do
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
-- 6. CONSTRUTORES DE MOBILIA REALISTA DE TERROR (COM SOCKETBOUNDS PRESERVADO!)
-- =============================================================================
local function createLootModel(
    kind: "Fuse" | "Battery" | "Bandage" | "Medicine",
    name: string,
    cf: CFrame,
    parent: Instance,
    startEnabled: boolean?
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
    prompt.Enabled = if startEnabled ~= nil then startEnabled else false
    prompt.Parent = body

    local tag = if kind == "Fuse"
        then "ObjectiveFuse"
        elseif kind == "Battery" then "BatteryPickup"
        elseif kind == "Medicine" then "MedicinePickup"
        else "BandagePickup"
    CollectionService:AddTag(m, tag)
    return m
end

-- Maca / Leito hospitalar detalhado (armação de ferro, rodinhas, colchão manchado, travesseiro, suporte de soro)
local function buildHospitalBed(name: string, cf: CFrame, bloody: boolean, withIVStand: boolean?)
    local model = Instance.new("Model")
    model.Name = name
    model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    model:SetAttribute("MeshCategory", "HospitalGurney")
    model:SetAttribute("HasRealMesh", false)
    model.Parent = furnitureFolder

    local sock = makePart({
        Name = "SocketBounds",
        Size = Vector3.new(3.4, 3.2, 7.2),
        CFrame = cf * CFrame.new(0, 1.6, 0),
        Transparency = 1,
        CanCollide = false,
        CanQuery = false,
        CastShadow = false,
        Parent = model,
    })
    sock:SetAttribute("MeshCategory", "HospitalGurney")
    model.PrimaryPart = sock

    local shell = Instance.new("Folder")
    shell.Name = "PlaceholderMesh"
    shell.Parent = model

    -- Estrado de metal
    makePart({
        Name = "Frame",
        Size = Vector3.new(3.2, 0.22, 6.8),
        CFrame = cf * CFrame.new(0, 1.85, 0),
        Color = STEEL_DARK,
        Material = Enum.Material.Metal,
        Parent = shell,
    })
    -- 4 pernas + rodinhas
    for _, lx in { -1.42, 1.42 } do
        for _, lz in { -3.15, 3.15 } do
            makePart({
                Name = "Leg",
                Size = Vector3.new(0.16, 1.85, 0.16),
                CFrame = cf * CFrame.new(lx, 0.925, lz),
                Color = STEEL_BRUSHED,
                Material = Enum.Material.Metal,
                Parent = shell,
            })
        end
    end
    -- Cabeceira e peseira com barras
    for _, hz in { -3.3, 3.3 } do
        local hH = if hz < 0 then 1.8 else 1.25
        makePart({
            Name = "EndRailTop",
            Size = Vector3.new(3.2, 0.14, 0.14),
            CFrame = cf * CFrame.new(0, 1.85 + hH, hz),
            Color = STEEL_BRUSHED,
            Material = Enum.Material.Metal,
            Parent = shell,
        })
        for _, bx in { -1.42, -0.5, 0.5, 1.42 } do
            makePart({
                Name = "EndBar",
                Size = Vector3.new(0.10, hH, 0.10),
                CFrame = cf * CFrame.new(bx, 1.85 + hH * 0.5, hz),
                Color = STEEL_BRUSHED,
                Material = Enum.Material.Metal,
                CanCollide = false,
                Parent = shell,
            })
        end
    end
    -- Colchao velho + travesseiro
    makePart({
        Name = "Mattress",
        Size = Vector3.new(3.0, 0.55, 6.45),
        CFrame = cf * CFrame.new(0, 2.24, 0),
        Color = FABRIC_STAINED,
        Material = Enum.Material.Fabric,
        Parent = shell,
    })
    makePart({
        Name = "Pillow",
        Size = Vector3.new(2.1, 0.30, 1.15),
        CFrame = cf * CFrame.new(0, 2.62, -2.35) * CFrame.Angles(math.rad(8), math.rad(4), 0),
        Color = Color3.fromRGB(185, 182, 170),
        Material = Enum.Material.Fabric,
        CanCollide = false,
        Parent = shell,
    })
    if bloody then
        makePart({
            Name = "BedBloodStain",
            Size = Vector3.new(1.85, 0.04, 2.65),
            CFrame = cf * CFrame.new(0.15, 2.53, 0.35) * CFrame.Angles(0, math.rad(12), 0),
            Color = BLOOD_DRIED,
            Material = Enum.Material.Fabric,
            CanCollide = false,
            CastShadow = false,
            Parent = shell,
        })
        addBloodPool((cf * CFrame.new(1.5, 0.03, 0.5)).Position, 2.2, 1.7, true)
    end
    if withIVStand then
        local ivBase = cf * CFrame.new(2.35, 0, -2.0)
        makePart({
            Name = "IVBase",
            Size = Vector3.new(1.1, 0.10, 1.1),
            CFrame = ivBase * CFrame.new(0, 0.05, 0),
            Color = STEEL_DARK,
            Material = Enum.Material.Metal,
            CanCollide = false,
            Parent = shell,
        })
        makePart({
            Name = "IVPole",
            Size = Vector3.new(0.10, 6.4, 0.10),
            CFrame = ivBase * CFrame.new(0, 3.2, 0),
            Color = STEEL_BRUSHED,
            Material = Enum.Material.Metal,
            CanCollide = false,
            Parent = shell,
        })
        makePart({
            Name = "IVBag",
            Size = Vector3.new(0.42, 0.72, 0.18),
            CFrame = ivBase * CFrame.new(0.28, 5.7, 0),
            Color = Color3.fromRGB(190, 215, 200),
            Material = Enum.Material.Glass,
            Transparency = 0.42,
            CanCollide = false,
            Parent = shell,
        })
    end
end

-- Cadeira de madeira / ferro (pode ficar em pe ou tombada de lado para clima de panico!)
local function buildChair(name: string, cf: CFrame, tippedOver: boolean?)
    local m = Instance.new("Model")
    m.Name = name
    m.Parent = furnitureFolder
    local baseCF = if tippedOver
        then cf * CFrame.new(0, 0.95, 0) * CFrame.Angles(math.rad(82), math.rad(25), math.rad(12))
        else cf
    makePart({
        Name = "Seat",
        Size = Vector3.new(1.75, 0.16, 1.75),
        CFrame = baseCF * CFrame.new(0, 1.6, 0),
        Color = WOOD_OLD,
        Material = Enum.Material.WoodPlanks,
        Parent = m,
    })
    makePart({
        Name = "Backrest",
        Size = Vector3.new(1.75, 1.75, 0.14),
        CFrame = baseCF * CFrame.new(0, 2.55, 0.80),
        Color = WOOD_DARK,
        Material = Enum.Material.WoodPlanks,
        CanCollide = false,
        Parent = m,
    })
    for _, lx in { -0.76, 0.76 } do
        for _, lz in { -0.76, 0.76 } do
            makePart({
                Name = "Leg",
                Size = Vector3.new(0.14, 1.6, 0.14),
                CFrame = baseCF * CFrame.new(lx, 0.8, lz),
                Color = WOOD_DARK,
                Material = Enum.Material.Wood,
                CanCollide = false,
                Parent = m,
            })
        end
    end
end

-- Mesa institucional / refeitorio / escrivaninha
local function buildTable(
    name: string,
    cf: CFrame,
    lenX: number,
    depZ: number,
    height: number,
    isMetal: boolean?
)
    local m = Instance.new("Model")
    m.Name = name
    m.Parent = furnitureFolder
    local topCol = if isMetal then STEEL_BRUSHED else WOOD_OLD
    local legCol = if isMetal then STEEL_DARK else WOOD_DARK
    local mat = if isMetal then Enum.Material.Metal else Enum.Material.WoodPlanks

    makePart({
        Name = "TableTop",
        Size = Vector3.new(lenX, 0.22, depZ),
        CFrame = cf * CFrame.new(0, height, 0),
        Color = topCol,
        Material = mat,
        Parent = m,
    })
    for _, lx in { -(lenX * 0.5) + 0.28, (lenX * 0.5) - 0.28 } do
        for _, lz in { -(depZ * 0.5) + 0.28, (depZ * 0.5) - 0.28 } do
            makePart({
                Name = "Leg",
                Size = Vector3.new(0.20, height, 0.20),
                CFrame = cf * CFrame.new(lx, height * 0.5, lz),
                Color = legCol,
                Material = Enum.Material.Metal,
                Parent = m,
            })
        end
    end
end

-- Sofa / Banco de espera hospitalar gasto
local function buildWaitingBench(name: string, cf: CFrame, length: number)
    local m = Instance.new("Model")
    m.Name = name
    m.Parent = furnitureFolder
    local cushionCol = Color3.fromRGB(58, 66, 62)
    makePart({
        Name = "Seat",
        Size = Vector3.new(length, 0.45, 2.3),
        CFrame = cf * CFrame.new(0, 1.45, 0),
        Color = cushionCol,
        Material = Enum.Material.Fabric,
        Parent = m,
    })
    makePart({
        Name = "Back",
        Size = Vector3.new(length, 1.75, 0.42),
        CFrame = cf * CFrame.new(0, 2.45, 0.96),
        Color = cushionCol,
        Material = Enum.Material.Fabric,
        Parent = m,
    })
    for _, ax in { -(length * 0.5) + 0.18, (length * 0.5) - 0.18 } do
        makePart({
            Name = "Arm",
            Size = Vector3.new(0.32, 1.9, 2.3),
            CFrame = cf * CFrame.new(ax, 1.15, 0),
            Color = WOOD_DARK,
            Material = Enum.Material.Wood,
            Parent = m,
        })
    end
end

-- Cadeira de Rodas detalhada com SocketBounds
local function buildWheelchairProp(name: string, cf: CFrame)
    local model = Instance.new("Model")
    model.Name = name
    model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    model:SetAttribute("MeshCategory", "Wheelchair")
    model:SetAttribute("HasRealMesh", false)
    model.Parent = furnitureFolder

    local sock = makePart({
        Name = "SocketBounds",
        Size = Vector3.new(2.6, 3.4, 3.1),
        CFrame = cf * CFrame.new(0, 1.7, 0),
        Transparency = 1,
        CanCollide = false,
        CanQuery = false,
        CastShadow = false,
        Parent = model,
    })
    sock:SetAttribute("MeshCategory", "Wheelchair")
    model.PrimaryPart = sock

    local shell = Instance.new("Folder")
    shell.Name = "PlaceholderMesh"
    shell.Parent = model

    makePart({
        Name = "Seat",
        Size = Vector3.new(1.8, 0.18, 1.8),
        CFrame = cf * CFrame.new(0, 1.55, 0),
        Color = Color3.fromRGB(36, 34, 34),
        Material = Enum.Material.Fabric,
        Parent = shell,
    })
    makePart({
        Name = "Back",
        Size = Vector3.new(1.8, 1.6, 0.16),
        CFrame = cf * CFrame.new(0, 2.4, 0.85),
        Color = Color3.fromRGB(36, 34, 34),
        Material = Enum.Material.Fabric,
        Parent = shell,
    })
    for _, sx in { -1.02, 1.02 } do
        makePart({
            Name = "BigWheel",
            Size = Vector3.new(0.16, 2.25, 2.25),
            CFrame = cf * CFrame.new(sx, 1.125, 0.25),
            Color = STEEL_DARK,
            Material = Enum.Material.Metal,
            Shape = Enum.PartType.Cylinder,
            Parent = shell,
        })
        makePart({
            Name = "ArmRest",
            Size = Vector3.new(0.14, 0.14, 1.7),
            CFrame = cf * CFrame.new(sx * 0.92, 2.25, 0),
            Color = STEEL_BRUSHED,
            Material = Enum.Material.Metal,
            CanCollide = false,
            Parent = shell,
        })
    end
end

-- Estante industrial / hospitalar com caixas e frascos (com SocketBounds!)
local function buildDetailedShelf(name: string, cf: CFrame, width: number)
    local model = Instance.new("Model")
    model.Name = name
    model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    model:SetAttribute("MeshCategory", "MetalShelf")
    model:SetAttribute("HasRealMesh", false)
    model.Parent = furnitureFolder

    local sock = makePart({
        Name = "SocketBounds",
        Size = Vector3.new(width, 7.2, 2.0),
        CFrame = cf * CFrame.new(0, 3.6, 0),
        Transparency = 1,
        CanCollide = false,
        CanQuery = false,
        CastShadow = false,
        Parent = model,
    })
    sock:SetAttribute("MeshCategory", "MetalShelf")
    model.PrimaryPart = sock

    local shell = Instance.new("Folder")
    shell.Name = "PlaceholderMesh"
    shell.Parent = model

    for _, lx in { -(width * 0.5) + 0.12, (width * 0.5) - 0.12 } do
        for _, lz in { -0.88, 0.88 } do
            makePart({
                Name = "Post",
                Size = Vector3.new(0.16, 7.2, 0.16),
                CFrame = cf * CFrame.new(lx, 3.6, lz),
                Color = STEEL_DARK,
                Material = Enum.Material.Metal,
                Parent = shell,
            })
        end
    end
    for idx, sy in { 0.8, 2.6, 4.4, 6.2 } do
        makePart({
            Name = "Shelf_" .. tostring(idx),
            Size = Vector3.new(width, 0.12, 1.9),
            CFrame = cf * CFrame.new(0, sy, 0),
            Color = Color3.fromRGB(58, 62, 60),
            Material = Enum.Material.Metal,
            Parent = shell,
        })
        -- Caixas de arquivos e potes medicos sobre as prateleiras
        makePart({
            Name = "Box_" .. tostring(idx),
            Size = Vector3.new(1.15, 0.85, 1.2),
            CFrame = cf
                * CFrame.new(-width * 0.24 + (idx % 2) * 0.6, sy + 0.48, 0.05)
                * CFrame.Angles(0, math.rad(idx * 7), 0),
            Color = Color3.fromRGB(110, 96, 78),
            Material = Enum.Material.Cardboard,
            CanCollide = false,
            Parent = shell,
        })
        makePart({
            Name = "Jar_" .. tostring(idx),
            Size = Vector3.new(0.65, 0.45, 0.45),
            CFrame = cf * CFrame.new(width * 0.22, sy + 0.38, -0.1) * CFrame.Angles(0, 0, math.rad(90)),
            Color = Color3.fromRGB(140, 178, 160),
            Material = Enum.Material.Glass,
            Transparency = 0.42,
            Shape = Enum.PartType.Cylinder,
            CanCollide = false,
            Parent = shell,
        })
    end
end

-- Cadeira de Eletrochoque + Cabos + Sangue
local function buildElectroshockChair(cf: CFrame)
    local m = Instance.new("Model")
    m.Name = "ElectroshockChair"
    m.Parent = furnitureFolder

    makePart({
        Name = "HeavyBase",
        Size = Vector3.new(3.2, 0.35, 3.2),
        CFrame = cf * CFrame.new(0, 0.175, 0),
        Color = STEEL_DARK,
        Material = Enum.Material.DiamondPlate,
        Parent = m,
    })
    makePart({
        Name = "Seat",
        Size = Vector3.new(2.2, 0.45, 2.2),
        CFrame = cf * CFrame.new(0, 1.75, 0),
        Color = Color3.fromRGB(54, 34, 28),
        Material = Enum.Material.Leather,
        Parent = m,
    })
    makePart({
        Name = "Backrest",
        Size = Vector3.new(2.2, 2.8, 0.38),
        CFrame = cf * CFrame.new(0, 3.15, 0.95) * CFrame.Angles(math.rad(-10), 0, 0),
        Color = Color3.fromRGB(54, 34, 28),
        Material = Enum.Material.Leather,
        Parent = m,
    })
    makePart({
        Name = "HeadClamp",
        Size = Vector3.new(1.3, 0.42, 0.85),
        CFrame = cf * CFrame.new(0, 4.35, 0.68),
        Color = STEEL_BRUSHED,
        Material = Enum.Material.Metal,
        Parent = m,
    })
    for _, sx in { -1.18, 1.18 } do
        makePart({
            Name = "ArmRest",
            Size = Vector3.new(0.32, 0.25, 2.2),
            CFrame = cf * CFrame.new(sx, 2.55, 0),
            Color = STEEL_DARK,
            Material = Enum.Material.Metal,
            Parent = m,
        })
        makePart({
            Name = "Strap",
            Size = Vector3.new(0.42, 0.14, 0.35),
            CFrame = cf * CFrame.new(sx, 2.70, -0.45),
            Color = Color3.fromRGB(30, 26, 22),
            Material = Enum.Material.Leather,
            CanCollide = false,
            Parent = m,
        })
    end
    -- Caixa de choque ligada por cabo no chao
    makePart({
        Name = "ShockMachine",
        Size = Vector3.new(2.0, 2.6, 1.4),
        CFrame = cf * CFrame.new(3.2, 1.3, 0.6),
        Color = Color3.fromRGB(48, 56, 52),
        Material = Enum.Material.Metal,
        Parent = m,
    })
    makePart({
        Name = "PowerCable",
        Size = Vector3.new(2.2, 0.12, 0.14),
        CFrame = cf * CFrame.new(1.8, 0.08, 0.5),
        Color = Color3.fromRGB(20, 20, 22),
        Material = Enum.Material.SmoothPlastic,
        CanCollide = false,
        Parent = m,
    })
    addBloodPool((cf * CFrame.new(0, 0.03, -1.6)).Position, 2.8, 2.2, true)
end

-- Mesa de Autopsia em inox + Geladeiras de Corpos (Necroterio)
local function buildAutopsyTable(name: string, cf: CFrame, bloody: boolean)
    local m = Instance.new("Model")
    m.Name = name
    m.Parent = furnitureFolder
    makePart({
        Name = "Pedestal",
        Size = Vector3.new(1.6, 2.5, 4.4),
        CFrame = cf * CFrame.new(0, 1.25, 0),
        Color = STEEL_DARK,
        Material = Enum.Material.Metal,
        Parent = m,
    })
    makePart({
        Name = "SteelSlab",
        Size = Vector3.new(3.2, 0.28, 7.2),
        CFrame = cf * CFrame.new(0, 2.64, 0),
        Color = STEEL_BRUSHED,
        Material = Enum.Material.Metal,
        Reflectance = 0.25,
        Parent = m,
    })
    if bloody then
        makePart({
            Name = "AutopsyBlood",
            Size = Vector3.new(1.6, 0.04, 3.2),
            CFrame = cf * CFrame.new(0.2, 2.80, 0.2),
            Color = BLOOD_FRESH,
            Material = Enum.Material.SmoothPlastic,
            Reflectance = 0.25,
            CanCollide = false,
            Parent = m,
        })
        addBloodPool((cf * CFrame.new(0, 0.03, 3.6)).Position, 2.4, 2.0, true)
    end
end

local function buildMorgueFreezerWall(cf: CFrame)
    local m = Instance.new("Model")
    m.Name = "MorgueFreezers"
    m.Parent = furnitureFolder
    makePart({
        Name = "FreezerBody",
        Size = Vector3.new(14.0, 8.2, 2.6),
        CFrame = cf * CFrame.new(0, 4.1, 0),
        Color = Color3.fromRGB(92, 98, 98),
        Material = Enum.Material.Metal,
        Parent = m,
    })
    for col = -1, 1 do
        for row = 0, 2 do
            local doorCF = cf * CFrame.new(col * 4.2, 1.55 + row * 2.4, -1.34)
            makePart({
                Name = "CompartmentDoor",
                Size = Vector3.new(3.6, 2.05, 0.14),
                CFrame = doorCF,
                Color = STEEL_BRUSHED,
                Material = Enum.Material.Metal,
                Reflectance = 0.18,
                CanCollide = false,
                Parent = m,
            })
            makePart({
                Name = "Latch",
                Size = Vector3.new(0.55, 0.18, 0.18),
                CFrame = doorCF * CFrame.new(1.2, 0, -0.12),
                Color = STEEL_DARK,
                Material = Enum.Material.Metal,
                CanCollide = false,
                Parent = m,
            })
        end
    end
end

-- Caldeira industrial detalhada com tubos e manometro (preserva SocketBounds!)
local function buildIndustrialBoiler(name: string, cf: CFrame)
    local model = Instance.new("Model")
    model.Name = name
    model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    model:SetAttribute("MeshCategory", "IndustrialBoiler")
    model:SetAttribute("HasRealMesh", false)
    model.Parent = furnitureFolder

    local sock = makePart({
        Name = "SocketBounds",
        Size = Vector3.new(6.0, 8.6, 5.2),
        CFrame = cf * CFrame.new(0, 4.3, 0),
        Transparency = 1,
        CanCollide = false,
        CanQuery = false,
        CastShadow = false,
        Parent = model,
    })
    sock:SetAttribute("MeshCategory", "IndustrialBoiler")
    model.PrimaryPart = sock

    local shell = Instance.new("Folder")
    shell.Name = "PlaceholderMesh"
    shell.Parent = model

    makePart({
        Name = "BoilerTank",
        Size = Vector3.new(8.2, 4.8, 4.8),
        CFrame = cf * CFrame.new(0, 4.2, 0) * CFrame.Angles(0, 0, math.rad(90)),
        Color = Color3.fromRGB(64, 52, 46),
        Material = Enum.Material.CorrodedMetal,
        Shape = Enum.PartType.Cylinder,
        Parent = shell,
    })
    makePart({
        Name = "FurnaceGlow",
        Size = Vector3.new(1.8, 1.1, 0.2),
        CFrame = cf * CFrame.new(0, 2.2, 2.45),
        Color = Color3.fromRGB(220, 82, 24),
        Material = Enum.Material.Neon,
        CanCollide = false,
        Parent = shell,
    })
    makePart({
        Name = "ExhaustPipe",
        Size = Vector3.new(1.1, 3.4, 1.1),
        CFrame = cf * CFrame.new(0, 9.2, 0),
        Color = STEEL_DARK,
        Material = Enum.Material.Metal,
        CanCollide = false,
        Parent = shell,
    })
end

-- Bancos de Capela + Altar Ocultista com Velas
local function buildChurchPew(name: string, cf: CFrame)
    local m = Instance.new("Model")
    m.Name = name
    m.Parent = furnitureFolder
    makePart({
        Name = "Seat",
        Size = Vector3.new(9.0, 0.25, 1.5),
        CFrame = cf * CFrame.new(0, 1.5, 0),
        Color = WOOD_DARK,
        Material = Enum.Material.WoodPlanks,
        Parent = m,
    })
    makePart({
        Name = "Back",
        Size = Vector3.new(9.0, 1.85, 0.24),
        CFrame = cf * CFrame.new(0, 2.45, 0.72),
        Color = WOOD_DARK,
        Material = Enum.Material.WoodPlanks,
        Parent = m,
    })
    for _, sx in { -4.1, 0, 4.1 } do
        makePart({
            Name = "Support",
            Size = Vector3.new(0.28, 1.5, 1.5),
            CFrame = cf * CFrame.new(sx, 0.75, 0),
            Color = Color3.fromRGB(48, 36, 26),
            Material = Enum.Material.Wood,
            Parent = m,
        })
    end
end

local function buildOccultAltar(cf: CFrame)
    local m = Instance.new("Model")
    m.Name = "OccultAltar"
    m.Parent = furnitureFolder
    makePart({
        Name = "StoneBase",
        Size = Vector3.new(7.4, 3.2, 3.0),
        CFrame = cf * CFrame.new(0, 1.6, 0),
        Color = Color3.fromRGB(58, 56, 54),
        Material = Enum.Material.Slate,
        Parent = m,
    })
    makePart({
        Name = "BloodCloth",
        Size = Vector3.new(3.2, 0.08, 3.15),
        CFrame = cf * CFrame.new(0, 3.24, 0),
        Color = Color3.fromRGB(88, 14, 14),
        Material = Enum.Material.Fabric,
        CanCollide = false,
        Parent = m,
    })
    for _, cx in { -2.8, -2.0, 2.0, 2.8 } do
        makePart({
            Name = "Candle",
            Size = Vector3.new(0.24, 0.75, 0.24),
            CFrame = cf * CFrame.new(cx, 3.6, -0.4),
            Color = Color3.fromRGB(220, 208, 180),
            Material = Enum.Material.SmoothPlastic,
            CanCollide = false,
            Parent = m,
        })
        local flame = makePart({
            Name = "Flame",
            Size = Vector3.new(0.16, 0.28, 0.16),
            CFrame = cf * CFrame.new(cx, 4.08, -0.4),
            Color = Color3.fromRGB(255, 155, 45),
            Material = Enum.Material.Neon,
            CanCollide = false,
            CastShadow = false,
            Parent = m,
        })
        if cx == -2.8 or cx == 2.8 then
            local pt = Instance.new("PointLight")
            pt.Color = Color3.fromRGB(255, 145, 55)
            pt.Brightness = 0.85
            pt.Range = 16
            pt.Shadows = false
            pt.Parent = flame
        end
    end
end

-- Grades de Cela de Isolamento
local function buildCellBars(name: string, startPos: Vector3, lengthX: number, floorY: number)
    local m = Instance.new("Model")
    m.Name = name
    m.Parent = furnitureFolder
    makePart({
        Name = "TopBar",
        Size = Vector3.new(lengthX, 0.24, 0.24),
        CFrame = CFrame.new(startPos.X + lengthX * 0.5, floorY + 9.8, startPos.Z),
        Color = STEEL_DARK,
        Material = Enum.Material.Metal,
        Parent = m,
    })
    local count = math.floor(lengthX / 1.1)
    for i = 0, count do
        makePart({
            Name = "Bar_" .. tostring(i),
            Size = Vector3.new(0.14, 9.8, 0.14),
            CFrame = CFrame.new(startPos.X + i * 1.1, floorY + 4.9, startPos.Z),
            Color = STEEL_DARK,
            Material = Enum.Material.Metal,
            Parent = m,
        })
    end
end

-- Gaveta deslizante + Armario de Vidro + Armario de Esconderijo + Cofre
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
        Color = WOOD_OLD,
        Material = Enum.Material.WoodPlanks,
        Parent = shell,
    })
    makePart({
        Name = "Back",
        Size = Vector3.new(4.0, 2.9, 0.18),
        CFrame = cf * CFrame.new(0, 1.45, 1.05),
        Color = WOOD_DARK,
        Material = Enum.Material.Wood,
        Parent = shell,
    })
    makePart({
        Name = "SideL",
        Size = Vector3.new(0.2, 2.9, 2.2),
        CFrame = cf * CFrame.new(-1.95, 1.45, 0),
        Color = WOOD_DARK,
        Material = Enum.Material.Wood,
        Parent = shell,
    })
    makePart({
        Name = "SideR",
        Size = Vector3.new(0.2, 2.9, 2.2),
        CFrame = cf * CFrame.new(1.95, 1.45, 0),
        Color = WOOD_DARK,
        Material = Enum.Material.Wood,
        Parent = shell,
    })

    local slideBase = makePart({
        Name = "SlideBase",
        Size = Vector3.new(3.5, 0.16, 1.85),
        CFrame = cf * CFrame.new(0, 2.15, -0.05),
        Color = WOOD_DARK,
        Material = Enum.Material.Wood,
        Anchored = true,
        Parent = model,
    })
    model.PrimaryPart = slideBase

    local drawerFront = makePart({
        Name = "DrawerFront",
        Size = Vector3.new(3.66, 0.78, 0.16),
        CFrame = slideBase.CFrame * CFrame.new(0, 0.34, -0.98),
        Color = WOOD_OLD,
        Material = Enum.Material.WoodPlanks,
        Anchored = false,
        Parent = model,
    })
    weldTo(slideBase, drawerFront)

    local pullHandle = makePart({
        Name = "DrawerHandle",
        Size = Vector3.new(0.75, 0.12, 0.18),
        CFrame = drawerFront.CFrame * CFrame.new(0, 0, -0.14),
        Color = STEEL_BRUSHED,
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
            Color = WOOD_DARK,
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
        createLootModel(lootKind, lootName, slideBase.CFrame * CFrame.new(0, 0.28, -0.15), lootFolder, false)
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
        createLootModel(lootKind, lootName, cf * CFrame.new(0, 3.85, 0.05), lootFolder, false)
    end

    CollectionService:AddTag(model, "GlassCabinet")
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
        Size = Vector3.new(0.16, 0.55, 0.55),
        CFrame = cf * CFrame.new(0.55, 1.75, -1.46) * CFrame.Angles(0, math.rad(90), 0),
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

    local bb = Instance.new("BillboardGui")
    bb.Size = UDim2.fromOffset(340, 46)
    bb.StudsOffset = Vector3.new(0, 2.0, 0)
    bb.MaxDistance = 24
    bb.AlwaysOnTop = false
    bb.Parent = head

    local bg = Instance.new("Frame")
    bg.Size = UDim2.fromScale(1, 1)
    bg.BackgroundColor3 = Color3.fromRGB(10, 12, 12)
    bg.BackgroundTransparency = 0.26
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
-- 7. MOBILIA + ITENS + SANGUE + NPCS NAS 18 SALAS (EQUILIBRADO, ZERO POLUICAO)
-- =============================================================================

-- === CORREDOR PRINCIPAL DO TERREO ===
buildWheelchairProp("Wheelchair_HallW", CFrame.new(-42, Y_GROUND, -4.4) * CFrame.Angles(0, math.rad(125), 0))
buildWheelchairProp("Wheelchair_HallE", CFrame.new(34, Y_GROUND, 4.2) * CFrame.Angles(0, math.rad(-45), 0))
addBloodDragTrail(Vector3.new(-36, Y_GROUND + 0.03, -3.5), Vector3.new(-22, Y_GROUND + 0.03, 1.5), 1.6)
addBloodDragTrail(Vector3.new(26, Y_GROUND + 0.03, -5.0), Vector3.new(38, Y_GROUND + 0.03, 3.0), 1.4)
addWallBloodSplatter(
    CFrame.new(-6, Y_GROUND + 5.2, -6.4) * CFrame.Angles(0, math.rad(180), 0),
    "ELE OUVE VOCÊ RESPIRAR"
)
addWallBloodSplatter(CFrame.new(58, Y_GROUND + 5.4, 6.4), "NÃO OLHE PARA TRÁS")

-- SALA 1 (TERREO): RECEPCAO (X: -84..-50, Z: -32..-7)
buildTable("ReceptionCounter", CFrame.new(-66, Y_GROUND, -22), 14.0, 2.8, 3.2, false)
buildWaitingBench("Bench_RecW", CFrame.new(-80.5, Y_GROUND, -17) * CFrame.Angles(0, math.rad(-90), 0), 8.0)
buildWaitingBench("Bench_RecE", CFrame.new(-53.5, Y_GROUND, -20) * CFrame.Angles(0, math.rad(90), 0), 7.0)
buildChair("Chair_RecTipped", CFrame.new(-61, Y_GROUND, -15), true)
buildDrawerUnit(
    "Desk_Recepcao",
    CFrame.new(-74, Y_GROUND, -29.8) * CFrame.Angles(0, math.rad(180), 0),
    "ReceptionDesk",
    "Battery",
    "Battery_1"
)
buildStoryPatientNPC(
    "Patient_Recepcao",
    CFrame.new(-80, Y_GROUND, -28) * CFrame.Angles(0, math.rad(145), 0),
    '"Encontre os 5 Fusíveis nos 3 andares e religue o Gerador no Porão para abrir o Portão!"',
    0.0
)

-- SALA 2 (TERREO): ENFERMARIA (X: -50..-16, Z: -32..-7)
buildHospitalBed(
    "Gurney_Enf1",
    CFrame.new(-44, Y_GROUND, -24) * CFrame.Angles(0, math.rad(90), 0),
    true,
    true
)
buildHospitalBed(
    "Gurney_Enf2",
    CFrame.new(-44, Y_GROUND, -14) * CFrame.Angles(0, math.rad(90), 0),
    false,
    false
)
buildHospitalBed(
    "Gurney_Enf3",
    CFrame.new(-22, Y_GROUND, -24) * CFrame.Angles(0, math.rad(180), 0),
    true,
    true
)
buildDrawerUnit(
    "Nightstand_Enf1",
    CFrame.new(-33, Y_GROUND, -30.0) * CFrame.Angles(0, math.rad(180), 0),
    "HospitalNightstand",
    "Fuse",
    "Fuse_1"
)
buildGlassMedicineCabinet(
    "GlassCab_Enf1",
    CFrame.new(-17.8, Y_GROUND, -15) * CFrame.Angles(0, math.rad(90), 0),
    "Bandage",
    "Bandage_1"
)
buildHidingLocker("Locker_Enf", CFrame.new(-47.8, Y_GROUND, -9.5) * CFrame.Angles(0, math.rad(-90), 0))

-- SALA 3 (TERREO): FARMACIA (X: -16..16, Z: -32..-7)
buildTable("PharmCounter", CFrame.new(0, Y_GROUND, -18), 12.0, 2.4, 3.1, true)
buildGlassMedicineCabinet(
    "GlassCab_Farm1",
    CFrame.new(-8, Y_GROUND, -30.2) * CFrame.Angles(0, math.rad(180), 0),
    "Medicine",
    "Medicine_1"
)
buildGlassMedicineCabinet(
    "GlassCab_Farm2",
    CFrame.new(8, Y_GROUND, -30.2) * CFrame.Angles(0, math.rad(180), 0),
    "Bandage",
    "Bandage_2"
)
buildDetailedShelf("Shelf_Farm", CFrame.new(-14.0, Y_GROUND, -22) * CFrame.Angles(0, math.rad(-90), 0), 6.0)
buildDrawerUnit(
    "Desk_Farm",
    CFrame.new(13.6, Y_GROUND, -18) * CFrame.Angles(0, math.rad(90), 0),
    "MedicalDesk",
    "Battery",
    "Battery_2"
)
buildHidingLocker("Locker_Farm", CFrame.new(-13.8, Y_GROUND, -11) * CFrame.Angles(0, math.rad(-90), 0))

-- SALA 4 (TERREO): LABORATORIO / ELETROCHOQUE (X: 16..50, Z: -32..-7)
buildElectroshockChair(CFrame.new(33, Y_GROUND, -20) * CFrame.Angles(0, math.rad(180), 0))
buildTable(
    "LabBenchW",
    CFrame.new(20, Y_GROUND, -22) * CFrame.Angles(0, math.rad(90), 0),
    9.0,
    2.4,
    3.0,
    true
)
buildDrawerUnit(
    "Desk_Electro",
    CFrame.new(47.6, Y_GROUND, -24) * CFrame.Angles(0, math.rad(90), 0),
    "MedicalDesk",
    "Fuse",
    "Fuse_4"
)
buildGlassMedicineCabinet(
    "GlassCab_Electro",
    CFrame.new(47.6, Y_GROUND, -14) * CFrame.Angles(0, math.rad(90), 0),
    "Medicine",
    "Medicine_2"
)
buildHidingLocker("Locker_Electro", CFrame.new(18.4, Y_GROUND, -10.5) * CFrame.Angles(0, math.rad(-90), 0))
addWallBloodSplatter(
    CFrame.new(33, Y_GROUND + 5.0, -31.4) * CFrame.Angles(0, math.rad(180), 0),
    "ME TIRE DAQUI"
)
buildStoryPatientNPC(
    "Patient_Electro",
    CFrame.new(23, Y_GROUND, -29) * CFrame.Angles(0, math.rad(160), 0),
    '"Eles esconderam remédios no Cofre do Necrotério lá no Porão... a senha é 6614!"',
    0.9
)

-- SALA 5 (TERREO): SEGURANCA (X: 50..84, Z: -32..-7)
buildTable("SecMonitorDesk", CFrame.new(67, Y_GROUND, -28.5), 14.0, 2.8, 3.0, false)
buildChair("Chair_Sec1", CFrame.new(64, Y_GROUND, -25.2) * CFrame.Angles(0, math.rad(195), 0), false)
buildChair("Chair_Sec2", CFrame.new(71, Y_GROUND, -24.5), true)
buildDrawerUnit(
    "Desk_Security",
    CFrame.new(56, Y_GROUND, -29.8) * CFrame.Angles(0, math.rad(180), 0),
    "SecurityDesk",
    "Battery",
    "Battery_3"
)
buildHorrorSafe(
    "GatehouseSafe",
    CFrame.new(80.5, Y_GROUND, -26.5) * CFrame.Angles(0, math.rad(90), 0),
    "Dica: o paciente no Bloco de Isolamento sabe a senha (0419)."
)
buildDetailedShelf("Shelf_Sec", CFrame.new(52.4, Y_GROUND, -18) * CFrame.Angles(0, math.rad(-90), 0), 5.6)
buildHidingLocker("Locker_Sec", CFrame.new(81.6, Y_GROUND, -11) * CFrame.Angles(0, math.rad(90), 0))

-- SALA 6 (TERREO): BLOCO DE CELAS / ISOLAMENTO (X: -74..-36, Z: 7..40)
buildCellBars("CellBars_1", Vector3.new(-73, 0, 22), 14.0, Y_GROUND)
buildCellBars("CellBars_2", Vector3.new(-52, 0, 22), 14.0, Y_GROUND)
buildHospitalBed("Bed_Cell1", CFrame.new(-68, Y_GROUND, 33), true, false)
buildHospitalBed("Bed_Cell2", CFrame.new(-44, Y_GROUND, 33), false, false)
buildDrawerUnit(
    "Nightstand_Iso",
    CFrame.new(-56, Y_GROUND, 37.8),
    "HospitalNightstand",
    "Battery",
    "Battery_4"
)
buildGlassMedicineCabinet(
    "GlassCab_Iso",
    CFrame.new(-38.0, Y_GROUND, 16) * CFrame.Angles(0, math.rad(90), 0),
    "Bandage",
    "Bandage_3"
)
buildHidingLocker("Locker_Iso", CFrame.new(-71.8, Y_GROUND, 13) * CFrame.Angles(0, math.rad(-90), 0))
buildStoryPatientNPC(
    "Patient_Isolamento",
    CFrame.new(-48, Y_GROUND, 36) * CFrame.Angles(0, math.rad(-20), 0),
    '"A senha do cofre da Segurança é 0419... Cuidado, o Gordão chama a gente de porquinho!"',
    1.7
)

-- SALA 7 (TERREO): REFEITORIO (X: -36..0, Z: 7..40)
buildTable("DiningTable1", CFrame.new(-24, Y_GROUND, 20), 11.0, 3.4, 2.8, false)
buildTable(
    "DiningTable2",
    CFrame.new(-10, Y_GROUND, 29) * CFrame.Angles(0, math.rad(14), 0),
    11.0,
    3.4,
    2.8,
    false
)
buildChair("Chair_Ref1", CFrame.new(-26, Y_GROUND, 17.0), false)
buildChair("Chair_Ref2", CFrame.new(-20, Y_GROUND, 23.0) * CFrame.Angles(0, math.rad(180), 0), false)
buildChair("Chair_Ref3", CFrame.new(-13.5, Y_GROUND, 23.5), true)
buildDrawerUnit(
    "Desk_Refeitorio",
    CFrame.new(-33.5, Y_GROUND, 34) * CFrame.Angles(0, math.rad(-90), 0),
    "OfficeDesk",
    "Battery",
    "Battery_5"
)
buildHidingLocker("Locker_Ref", CFrame.new(-2.2, Y_GROUND, 14) * CFrame.Angles(0, math.rad(90), 0))
addBloodPool(Vector3.new(-22, Y_GROUND + 0.03, 21), 2.8, 2.1, false)

-- SALA 8 (TERREO): LAVANDERIA / DEPOSITO (X: 0..36, Z: 7..40)
buildDetailedShelf("Shelf_Lav1", CFrame.new(2.2, Y_GROUND, 24) * CFrame.Angles(0, math.rad(-90), 0), 6.5)
buildDetailedShelf("Shelf_Lav2", CFrame.new(33.8, Y_GROUND, 24) * CFrame.Angles(0, math.rad(90), 0), 6.5)
buildTable("LaundryFoldTable", CFrame.new(18, Y_GROUND, 24), 9.0, 3.2, 3.0, true)
buildDrawerUnit(
    "Desk_Lavanderia",
    CFrame.new(18, Y_GROUND, 37.8),
    "IndustrialWorkbench",
    "Medicine",
    "Medicine_3"
)
buildHidingLocker("Locker_Lav", CFrame.new(33.8, Y_GROUND, 13) * CFrame.Angles(0, math.rad(90), 0))

-- SALA 9 (TERREO): ARQUIVOS (X: 36..74, Z: 7..40)
buildDetailedShelf("Shelf_Arq1", CFrame.new(38.2, Y_GROUND, 22) * CFrame.Angles(0, math.rad(-90), 0), 7.0)
buildDetailedShelf("Shelf_Arq2", CFrame.new(71.8, Y_GROUND, 22) * CFrame.Angles(0, math.rad(90), 0), 7.0)
buildTable("ArqStudyTable", CFrame.new(55, Y_GROUND, 24), 8.0, 3.0, 2.9, false)
buildChair("Chair_Arq1", CFrame.new(55, Y_GROUND, 21.0), false)
buildDrawerUnit("Desk_Arq", CFrame.new(55, Y_GROUND, 37.8), "FilingCabinet", "Battery", "Battery_6")
buildHidingLocker("Locker_Arq", CFrame.new(71.8, Y_GROUND, 12) * CFrame.Angles(0, math.rad(90), 0))

-- === PORAO / SUBSOLO (Y = -12) ===
addBloodDragTrail(Vector3.new(68, Y_BASEMENT + 0.03, 33), Vector3.new(38, Y_BASEMENT + 0.03, 31), 1.5)
addWallBloodSplatter(CFrame.new(-18, Y_BASEMENT + 5.0, 39.4), "SUBA A ESCADA VERDE")

-- SALA 10 (PORAO): NECROTERIO (X: -84..-42, Z: -32..26)
buildMorgueFreezerWall(CFrame.new(-63, Y_BASEMENT, -30.2) * CFrame.Angles(0, math.rad(180), 0))
buildAutopsyTable("Autopsy_1", CFrame.new(-74, Y_BASEMENT, -10), true)
buildAutopsyTable("Autopsy_2", CFrame.new(-60, Y_BASEMENT, -10), true)
buildAutopsyTable("Autopsy_3", CFrame.new(-49, Y_BASEMENT, 6) * CFrame.Angles(0, math.rad(90), 0), false)
buildHorrorSafe(
    "MorgueSafe",
    CFrame.new(-80.5, Y_BASEMENT, -18) * CFrame.Angles(0, math.rad(-90), 0),
    "Dica: o paciente na Sala de Eletrochoque no Térreo sabe a senha (6614)."
)
buildGlassMedicineCabinet(
    "GlassCab_Morgue",
    CFrame.new(-81.6, Y_BASEMENT, 4) * CFrame.Angles(0, math.rad(-90), 0),
    "Bandage",
    "Bandage_4"
)
buildHidingLocker("Locker_Morgue", CFrame.new(-81.6, Y_BASEMENT, 18) * CFrame.Angles(0, math.rad(-90), 0))
buildStoryPatientNPC(
    "Patient_Necroterio",
    CFrame.new(-46, Y_BASEMENT, -24) * CFrame.Angles(0, math.rad(155), 0),
    '"Siga a placa verde no corredor para subir ao Térreo! E o cofre do Diretor no 2º Andar é 1973!"',
    3.1
)

-- SALA 11 (PORAO): OFICINA / MANUTENCAO (X: -42..-6, Z: -32..26)
buildTable("ShopBench1", CFrame.new(-24, Y_BASEMENT, -28), 14.0, 3.0, 3.1, true)
buildDetailedShelf("Shelf_Shop", CFrame.new(-39.6, Y_BASEMENT, 8) * CFrame.Angles(0, math.rad(-90), 0), 6.5)
buildDrawerUnit(
    "Workbench_Shop",
    CFrame.new(-8.4, Y_BASEMENT, 10) * CFrame.Angles(0, math.rad(90), 0),
    "IndustrialWorkbench",
    "Battery",
    "Battery_7"
)
buildHidingLocker("Locker_Shop", CFrame.new(-39.6, Y_BASEMENT, 20) * CFrame.Angles(0, math.rad(-90), 0))

-- SALA 12 (PORAO): GERADOR PRINCIPAL (X: -6..34, Z: -32..26)
local genModel = Instance.new("Model")
genModel.Name = "MainGenerator"
genModel.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
genModel.Parent = furnitureFolder
genModel:SetAttribute("MeshCategory", "DieselGenerator")
genModel:SetAttribute("HasRealMesh", false)

local genSock = makePart({
    Name = "SocketBounds",
    Size = Vector3.new(9.0, 5.4, 4.8),
    CFrame = CFrame.new(14, Y_BASEMENT + 2.7, -8),
    Transparency = 1,
    CanCollide = false,
    CanQuery = false,
    CastShadow = false,
    Parent = genModel,
})
genSock:SetAttribute("MeshCategory", "DieselGenerator")

local genBody = makePart({
    Name = "GeneratorBody",
    Size = Vector3.new(8.2, 4.4, 4.0),
    CFrame = CFrame.new(14, Y_BASEMENT + 2.2, -8),
    Color = Color3.fromRGB(58, 68, 62),
    Material = Enum.Material.Metal,
    Parent = genModel,
})
genModel.PrimaryPart = genBody

-- 5 LEDs (um para cada um dos 5 Fusiveis!)
for i = 1, 5 do
    makePart({
        Name = "FuseLED_" .. tostring(i),
        Size = Vector3.new(0.42, 0.42, 0.18),
        CFrame = genBody.CFrame * CFrame.new(-2.4 + (i - 1) * 1.2, 0.95, 2.08),
        Color = Color3.fromRGB(225, 35, 35),
        Material = Enum.Material.Neon,
        CanCollide = false,
        Parent = genModel,
    })
end

local genPrompt = Instance.new("ProximityPrompt")
genPrompt.ActionText = "Instalar Fusível"
genPrompt.ObjectText = "Gerador Principal (5 Fusíveis)"
genPrompt.HoldDuration = 3.2
genPrompt.MaxActivationDistance = 10.5
genPrompt.RequiresLineOfSight = false
genPrompt.Parent = genBody
CollectionService:AddTag(genModel, "Generator")

buildDrawerUnit(
    "Workbench_Gen",
    CFrame.new(-3.6, Y_BASEMENT, 12) * CFrame.Angles(0, math.rad(-90), 0),
    "IndustrialWorkbench",
    "Medicine",
    "Medicine_4"
)
buildHidingLocker("Locker_Gen", CFrame.new(31.6, Y_BASEMENT, -22) * CFrame.Angles(0, math.rad(90), 0))

-- SALA 13 (PORAO): CALDEIRAS (X: 34..74, Z: -32..26)
buildIndustrialBoiler("Boiler_1", CFrame.new(44, Y_BASEMENT, -20))
buildIndustrialBoiler("Boiler_2", CFrame.new(56, Y_BASEMENT, -20))
buildIndustrialBoiler("Boiler_3", CFrame.new(66, Y_BASEMENT, -10))
buildDrawerUnit(
    "Workbench_Boiler",
    CFrame.new(71.5, Y_BASEMENT, 10) * CFrame.Angles(0, math.rad(90), 0),
    "IndustrialWorkbench",
    "Fuse",
    "Fuse_2"
)
buildHidingLocker("Locker_Boiler", CFrame.new(36.4, Y_BASEMENT, 16) * CFrame.Angles(0, math.rad(-90), 0))

-- === 2o ANDAR — ALA PSIQUIATRICA SUPERIOR (Y = +12) ===
buildWheelchairProp(
    "Wheelchair_UpperHall",
    CFrame.new(19, Y_UPPER, 30.5) * CFrame.Angles(0, math.rad(-120), 0)
)
addBloodDragTrail(Vector3.new(-26, Y_UPPER + 0.03, 24), Vector3.new(-8, Y_UPPER + 0.03, 33), 1.5)

-- SALA 14 (2o ANDAR): SALA DO DIRETOR (X: -84..-44, Z: -32..26, descontando Escada Oeste X: -84..-74, Z: 7..40)
buildTable("DirectorDesk", CFrame.new(-64, Y_UPPER, -16), 9.5, 3.6, 3.0, false)
buildChair("Chair_Director", CFrame.new(-64, Y_UPPER, -19.5) * CFrame.Angles(0, math.rad(165), 0), false)
buildWaitingBench("DirectorSofa", CFrame.new(-80.5, Y_UPPER, -6) * CFrame.Angles(0, math.rad(-90), 0), 8.5)
buildDetailedShelf("Shelf_Dir1", CFrame.new(-46.4, Y_UPPER, -18) * CFrame.Angles(0, math.rad(90), 0), 7.0)
buildDrawerUnit(
    "Desk_Director",
    CFrame.new(-64, Y_UPPER, -29.8) * CFrame.Angles(0, math.rad(180), 0),
    "OfficeDesk",
    "Battery",
    "Battery_8"
)
buildHorrorSafe(
    "DirectorSafe",
    CFrame.new(-80.5, Y_UPPER, -24) * CFrame.Angles(0, math.rad(-90), 0),
    "Dica: o paciente no Necrotério do Porão sabe a senha (1973)."
)
buildHidingLocker("Locker_Dir", CFrame.new(-71.8, Y_UPPER, 18) * CFrame.Angles(0, math.rad(-90), 0))

-- SALA 15 (2o ANDAR): SALA DE CIRURGIA (X: -44..-8, Z: -32..26)
buildHospitalBed("OperatingTable_1", CFrame.new(-26, Y_UPPER, -8), true, true)
buildHospitalBed(
    "OperatingTable_2",
    CFrame.new(-36, Y_UPPER, 10) * CFrame.Angles(0, math.rad(90), 0),
    true,
    false
)
buildTable("SurgInstrumentCart", CFrame.new(-18, Y_UPPER, -8), 4.5, 2.2, 3.0, true)
buildDrawerUnit(
    "Desk_Surg",
    CFrame.new(-20, Y_UPPER, -29.8) * CFrame.Angles(0, math.rad(180), 0),
    "MedicalDesk",
    "Fuse",
    "Fuse_3"
)
buildGlassMedicineCabinet(
    "GlassCab_Surg",
    CFrame.new(-10.2, Y_UPPER, 10) * CFrame.Angles(0, math.rad(90), 0),
    "Bandage",
    "Bandage_5"
)
buildHidingLocker("Locker_Surg", CFrame.new(-41.8, Y_UPPER, -22) * CFrame.Angles(0, math.rad(-90), 0))
addWallBloodSplatter(
    CFrame.new(-26, Y_UPPER + 5.2, -31.4) * CFrame.Angles(0, math.rad(180), 0),
    "DOUTOR TRAGER"
)

-- SALA 16 (2o ANDAR): TERAPIA / OBSERVACAO (X: -8..24, Z: -32..26)
-- Circulo de cadeiras de terapia (duas tombadas!)
buildChair("TherapyChair1", CFrame.new(8, Y_UPPER, -14) * CFrame.Angles(0, math.rad(180), 0), false)
buildChair("TherapyChair2", CFrame.new(15, Y_UPPER, -8) * CFrame.Angles(0, math.rad(90), 0), true)
buildChair("TherapyChair3", CFrame.new(8, Y_UPPER, 2), false)
buildChair("TherapyChair4", CFrame.new(1, Y_UPPER, -8) * CFrame.Angles(0, math.rad(-90), 0), false)
buildChair("TherapyChair5", CFrame.new(13, Y_UPPER, -1) * CFrame.Angles(0, math.rad(35), 0), true)
buildGlassMedicineCabinet(
    "GlassCab_Terapia",
    CFrame.new(-5.8, Y_UPPER, 10) * CFrame.Angles(0, math.rad(-90), 0),
    "Medicine",
    "Medicine_5"
)
buildHidingLocker("Locker_Terapia", CFrame.new(-5.8, Y_UPPER, -22) * CFrame.Angles(0, math.rad(-90), 0))

-- SALA 17 (2o ANDAR): CAPELA / ALTAR OCULTISTA (X: 24..54, Z: -32..26)
buildOccultAltar(CFrame.new(39, Y_UPPER, -24))
buildChurchPew("Pew_1", CFrame.new(39, Y_UPPER, -10))
buildChurchPew("Pew_2", CFrame.new(39, Y_UPPER, -2) * CFrame.Angles(0, math.rad(7), 0))
buildChurchPew("Pew_3", CFrame.new(39, Y_UPPER, 8))
addWallSign(
    archFolder,
    CFrame.new(39, Y_UPPER + 7.2, -31.3) * CFrame.Angles(0, math.rad(180), 0),
    11.0,
    "⛧ O WALRIDER DESPERTA COM A ENERGIA ⛧",
    Color3.fromRGB(220, 45, 45)
)
addBloodPool(Vector3.new(39, Y_UPPER + 0.03, -18), 3.6, 2.6, true)
buildHidingLocker("Locker_Capela", CFrame.new(51.6, Y_UPPER, 16) * CFrame.Angles(0, math.rad(90), 0))
buildStoryPatientNPC(
    "Patient_Capela",
    CFrame.new(28, Y_UPPER, -22) * CFrame.Angles(0, math.rad(-140), 0),
    '"Quando os 5 fusíveis ligarem o Gerador, o Walrider desperta! Só dá pra ver ele pela câmera!"',
    4.6
)

-- SALA 18 (2o ANDAR): DORMITORIO MASCULINO (X: 54..84, Z: -32..26)
buildHospitalBed("DormBed_1", CFrame.new(78, Y_UPPER, -24) * CFrame.Angles(0, math.rad(-90), 0), false, false)
buildHospitalBed("DormBed_2", CFrame.new(78, Y_UPPER, -12) * CFrame.Angles(0, math.rad(-90), 0), true, false)
buildHospitalBed("DormBed_3", CFrame.new(78, Y_UPPER, 4) * CFrame.Angles(0, math.rad(-90), 0), false, false)
buildDrawerUnit(
    "Nightstand_Dorm",
    CFrame.new(64, Y_UPPER, -29.8) * CFrame.Angles(0, math.rad(180), 0),
    "HospitalNightstand",
    "Fuse",
    "Fuse_5"
)
buildGlassMedicineCabinet(
    "GlassCab_Dorm",
    CFrame.new(56.4, Y_UPPER, 14) * CFrame.Angles(0, math.rad(-90), 0),
    "Bandage",
    "Bandage_6"
)
buildDrawerUnit(
    "Desk_Dorm",
    CFrame.new(81.5, Y_UPPER, 16) * CFrame.Angles(0, math.rad(90), 0),
    "OfficeDesk",
    "Medicine",
    "Medicine_6"
)
buildHidingLocker("Locker_Dorm", CFrame.new(56.4, Y_UPPER, -22) * CFrame.Angles(0, math.rad(-90), 0))

-- PORTAO DE SAIDA NO FIM LESTE DO CORREDOR DO TERREO (X = +83.2, Z = 0)
local exitModel = Instance.new("Model")
exitModel.Name = "ExitGateDoor"
exitModel.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
exitModel.Parent = mapFolder

local exitCore = makePart({
    Name = "ExitPlate",
    Size = Vector3.new(0.6, 9.5, 12.0),
    CFrame = CFrame.new(83.2, Y_GROUND + 4.75, 0),
    Color = STEEL_DARK,
    Material = Enum.Material.Metal,
    Parent = exitModel,
})
local exitBeacon = makePart({
    Name = "ExitBeacon",
    Size = Vector3.new(0.8, 0.8, 0.8),
    CFrame = CFrame.new(82.4, Y_GROUND + 10.1, 0),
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
beaconLight.Brightness = 1.3
beaconLight.Range = 20
beaconLight.Shadows = false
beaconLight.Parent = exitBeacon

addWallSign(
    exitModel,
    CFrame.new(82.6, Y_GROUND + 9.2, 0) * CFrame.Angles(0, math.rad(90), 0),
    8.2,
    "PORTÃO DE SAÍDA (5 FUSÍVEIS)",
    Color3.fromRGB(255, 95, 95)
)

exitModel.PrimaryPart = exitCore
local exitPrompt = Instance.new("ProximityPrompt")
exitPrompt.ActionText = "Sem Energia (0/5 Fusíveis)"
exitPrompt.ObjectText = "Portão de Saída"
exitPrompt.HoldDuration = 2.0
exitPrompt.Enabled = false
exitPrompt.MaxActivationDistance = 10.0
exitPrompt.Parent = exitCore
CollectionService:AddTag(exitModel, "ExitGate")

-- =============================================================================
-- 8. ILUMINACAO FLUORESCENTE VISIVEL (EXATAMENTE 14 SOMBRAS <= 16 + FILL SUAVE)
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

    local c = tint or Color3.fromRGB(208, 234, 216)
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
    spot.Range = 38
    spot.Angle = 124
    spot.Color = c
    spot.Shadows = shadows
    spot.Parent = tube

    local fill = Instance.new("PointLight")
    fill.Brightness = brightness * 0.38
    fill.Range = 26
    fill.Color = c
    fill.Shadows = false
    fill.Parent = tube

    m:SetAttribute("FlickerMode", mode)
    m:SetAttribute("BaseBrightness", brightness)
    CollectionService:AddTag(m, "FlickerLamp")
end

-- 14 luzes principais com Shadows = true (respeitando limite <= 16!)
-- Terreo (6)
addLamp("Lamp_G_HallW", Vector3.new(-58, Y_GROUND + 10.85, 0), "Subtle", 1.80, true, nil)
addLamp(
    "Lamp_G_HallC",
    Vector3.new(0, Y_GROUND + 10.85, 0),
    "Broken",
    1.70,
    true,
    Color3.fromRGB(198, 232, 208)
)
addLamp("Lamp_G_HallE", Vector3.new(58, Y_GROUND + 10.85, 0), "Subtle", 1.80, true, nil)
addLamp("Lamp_G_Enf", Vector3.new(-33, Y_GROUND + 10.85, -19), "Subtle", 1.60, true, nil)
addLamp(
    "Lamp_G_Electro",
    Vector3.new(33, Y_GROUND + 10.85, -19),
    "Broken",
    1.75,
    true,
    Color3.fromRGB(220, 235, 255)
)
addLamp(
    "Lamp_G_Iso",
    Vector3.new(-55, Y_GROUND + 10.85, 24),
    "Broken",
    1.55,
    true,
    Color3.fromRGB(225, 205, 178)
)

-- Escadas (2)
addLamp(
    "Lamp_StairEast",
    Vector3.new(79, Y_GROUND + 10.85, 18),
    "Subtle",
    1.90,
    true,
    Color3.fromRGB(245, 208, 145)
)
addLamp(
    "Lamp_StairWest",
    Vector3.new(-79, Y_UPPER + 10.85, 18),
    "Subtle",
    1.90,
    true,
    Color3.fromRGB(165, 245, 195)
)

-- Porao (3)
addLamp(
    "Lamp_B_Hall",
    Vector3.new(30, Y_BASEMENT + 10.85, 33),
    "Subtle",
    1.75,
    true,
    Color3.fromRGB(225, 202, 162)
)
addLamp(
    "Lamp_B_Gen",
    Vector3.new(14, Y_BASEMENT + 10.85, -4),
    "Broken",
    1.90,
    true,
    Color3.fromRGB(245, 188, 128)
)
addLamp(
    "Lamp_B_Morgue",
    Vector3.new(-63, Y_BASEMENT + 10.85, -6),
    "Subtle",
    1.70,
    true,
    Color3.fromRGB(190, 224, 222)
)

-- 2o Andar (3)
addLamp("Lamp_U_Hall", Vector3.new(0, Y_UPPER + 10.85, 33), "Subtle", 1.75, true, nil)
addLamp(
    "Lamp_U_Surg",
    Vector3.new(-26, Y_UPPER + 10.85, -6),
    "Broken",
    1.85,
    true,
    Color3.fromRGB(210, 240, 232)
)
addLamp(
    "Lamp_U_Capela",
    Vector3.new(39, Y_UPPER + 10.85, -8),
    "Subtle",
    1.50,
    true,
    Color3.fromRGB(235, 125, 125)
)

-- Luzes secundarias das demais salas (Shadows = false -> visibilidade perfeita sem flicker!)
addLamp("Lamp_G_Rec", Vector3.new(-67, Y_GROUND + 10.85, -19), "Subtle", 1.55, false, nil)
addLamp("Lamp_G_Farm", Vector3.new(0, Y_GROUND + 10.85, -19), "Subtle", 1.55, false, nil)
addLamp("Lamp_G_Seg", Vector3.new(67, Y_GROUND + 10.85, -19), "Subtle", 1.55, false, nil)
addLamp("Lamp_G_Ref", Vector3.new(-18, Y_GROUND + 10.85, 24), "Subtle", 1.55, false, nil)
addLamp("Lamp_G_Lav", Vector3.new(18, Y_GROUND + 10.85, 24), "Subtle", 1.50, false, nil)
addLamp("Lamp_G_Arq", Vector3.new(55, Y_GROUND + 10.85, 24), "Subtle", 1.50, false, nil)
addLamp(
    "Lamp_B_HallW",
    Vector3.new(-42, Y_BASEMENT + 10.85, 33),
    "Subtle",
    1.60,
    false,
    Color3.fromRGB(218, 198, 160)
)
addLamp(
    "Lamp_B_Shop",
    Vector3.new(-24, Y_BASEMENT + 10.85, -4),
    "Subtle",
    1.55,
    false,
    Color3.fromRGB(220, 195, 155)
)
addLamp(
    "Lamp_B_Boil",
    Vector3.new(54, Y_BASEMENT + 10.85, -4),
    "Subtle",
    1.65,
    false,
    Color3.fromRGB(238, 178, 122)
)
addLamp("Lamp_U_HallW", Vector3.new(-54, Y_UPPER + 10.85, 33), "Subtle", 1.60, false, nil)
addLamp("Lamp_U_HallE", Vector3.new(54, Y_UPPER + 10.85, 33), "Subtle", 1.60, false, nil)
addLamp(
    "Lamp_U_Dir",
    Vector3.new(-64, Y_UPPER + 10.85, -6),
    "Subtle",
    1.60,
    false,
    Color3.fromRGB(228, 212, 182)
)
addLamp("Lamp_U_Ter", Vector3.new(8, Y_UPPER + 10.85, -4), "Subtle", 1.55, false, nil)
addLamp(
    "Lamp_U_Dorm",
    Vector3.new(69, Y_UPPER + 10.85, -4),
    "Subtle",
    1.55,
    false,
    Color3.fromRGB(210, 215, 200)
)

-- Spawn limpo no extremo Oeste do corredor do Terreo olhando para Leste
local spawnLoc = Instance.new("SpawnLocation")
spawnLoc.Name = "MatchSpawn"
spawnLoc.Size = Vector3.new(5, 0.2, 5)
spawnLoc.CFrame = CFrame.lookAt(Vector3.new(-78, Y_GROUND + 0.1, 0), Vector3.new(0, Y_GROUND + 0.1, 0))
spawnLoc.Anchored = true
spawnLoc.CanCollide = false
spawnLoc.Transparency = 1
spawnLoc.Neutral = true
spawnLoc.Parent = mapFolder

-- =============================================================================
-- 9. 28 NOS DE PATRULHA NOS 3 ANDARES (IA PERCORRE TODAS AS 18 SALAS!)
-- =============================================================================
local patrolPoints = {
    -- Terreo
    Vector3.new(-56, Y_GROUND + 1.2, 0),
    Vector3.new(-16, Y_GROUND + 1.2, 0),
    Vector3.new(22, Y_GROUND + 1.2, 0),
    Vector3.new(58, Y_GROUND + 1.2, 0),
    Vector3.new(-66, Y_GROUND + 1.2, -14),
    Vector3.new(-33, Y_GROUND + 1.2, -16),
    Vector3.new(0, Y_GROUND + 1.2, -12),
    Vector3.new(33, Y_GROUND + 1.2, -12),
    Vector3.new(67, Y_GROUND + 1.2, -16),
    Vector3.new(-55, Y_GROUND + 1.2, 15),
    Vector3.new(-18, Y_GROUND + 1.2, 14),
    Vector3.new(18, Y_GROUND + 1.2, 14),
    Vector3.new(55, Y_GROUND + 1.2, 14),
    Vector3.new(79, Y_GROUND + 1.2, 9.0),
    -- Porao
    Vector3.new(64, Y_BASEMENT + 1.2, 33),
    Vector3.new(20, Y_BASEMENT + 1.2, 33),
    Vector3.new(-28, Y_BASEMENT + 1.2, 33),
    Vector3.new(-63, Y_BASEMENT + 1.2, 10),
    Vector3.new(-24, Y_BASEMENT + 1.2, 6),
    Vector3.new(14, Y_BASEMENT + 1.2, 8),
    Vector3.new(54, Y_BASEMENT + 1.2, 6),
    -- 2o Andar
    Vector3.new(-60, Y_UPPER + 1.2, 33),
    Vector3.new(-10, Y_UPPER + 1.2, 33),
    Vector3.new(44, Y_UPPER + 1.2, 33),
    Vector3.new(-64, Y_UPPER + 1.2, 6),
    Vector3.new(-26, Y_UPPER + 1.2, 8),
    Vector3.new(8, Y_UPPER + 1.2, 10),
    Vector3.new(69, Y_UPPER + 1.2, 8),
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
-- 10. WALRIDER DORMENTE (SO DESPERTA QUANDO OS 5 FUSIVEIS LIGAM O GERADOR!)
-- =============================================================================
local walrider = Instance.new("Model")
walrider.Name = "Walrider"
walrider.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
walrider:SetAttribute("Active", false)
walrider.Parent = workspace

local wRoot = makePart({
    Name = "HumanoidRootPart",
    Size = Vector3.new(2.2, 5.2, 1.6),
    CFrame = CFrame.new(39, Y_UPPER + 4.5, -16),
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
-- 11. STALKER R15 FUNCIONAL (PRESERVA AVATAR 3D REAL SE JA EXISTIR!)
-- =============================================================================
local existingStalker = workspace:FindFirstChild("Stalker")
if not existingStalker then
    local stalker = Instance.new("Model")
    stalker.Name = "Stalker"
    stalker.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    stalker:SetAttribute("AIState", "Patrol")
    stalker:SetAttribute("AttackSeq", 0)
    stalker:SetAttribute("BashSeq", 0)
    stalker:SetAttribute("UseAssetAnimations", false)
    stalker.Parent = workspace

    local hrp = makePart({
        Name = "HumanoidRootPart",
        Size = Vector3.new(2.4, 2.2, 1.6),
        CFrame = CFrame.new(34, Y_GROUND + 4.4, 0) * CFrame.Angles(0, math.rad(90), 0),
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
    if existingStalker:IsA("Model") then
        existingStalker:PivotTo(CFrame.new(34, Y_GROUND + 3.8, 0))
    end
end

if recording then
    ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end

print(
    "[RebuildShell] OK! Manicomio EXPANDIDO (168x72 studs, 3 andares, 18 salas mobiliadas): 5 Fusiveis, 3 Cofres (0419/1973/6614), 8 Pilhas, 6 Remedios, 6 Bandagens, 5 NPCs, 2 Fendas Estreitas, sangue realista, 14 sombras, Stalker R15 e Walrider!"
)
