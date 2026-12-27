--!strict
-- Execute via Studio MCP execute_luau com datamodel_type = "Edit".
-- Reconstrói o mapa com matematica exata:
--  * Terreo (Y = 0..11) + Porao/Caldeiras (Y = -12..-1)
--  * Caixa de escada 100% fechada nas 4 paredes com 15 degraus macicos (ZERO buraco/abismo)
--  * Portas e placas construidas juntas no vao da parede (ZERO porta flutuando)
--  * Gavetas deslizantes (SearchableDrawer) e Armarios de Vidro (GlassCabinet) escondendo fusiveis, pilhas e curativos
--  * Marcadores SocketBounds em cada movel para encaixe cirurgico de malhas 3D reais via generate_mesh / insert_asset

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local recording = ChangeHistoryService:TryBeginRecording(
    "RebuildWatertightAsylum",
    "Reconstruir Ala Psiquiatrica 2 andares selada + gavetas + armarios de vidro + sockets 3D"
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
    p.Color = props.Color or Color3.fromRGB(58, 60, 62)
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

-- =============================================================================
-- 1. ILUMINACAO ESCURA REALISTA DE TERROR (SEM ESTOURAR CLARIDADE)
-- =============================================================================
Lighting.ClockTime = 0
Lighting.Brightness = 0.08
Lighting.Ambient = Color3.fromRGB(2, 3, 4)
Lighting.OutdoorAmbient = Color3.fromRGB(2, 3, 5)
Lighting.GlobalShadows = true
Lighting.ShadowSoftness = 0.2
Lighting.EnvironmentDiffuseScale = 0.08
Lighting.EnvironmentSpecularScale = 1.0
Lighting.ExposureCompensation = -0.55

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
atm.Density = 0.65
atm.Offset = 0.1
atm.Color = Color3.fromRGB(11, 15, 14)
atm.Decay = Color3.fromRGB(3, 5, 5)
atm.Haze = 2.6
atm.Glare = 0
atm.Parent = Lighting

local baseCC = Instance.new("ColorCorrectionEffect")
baseCC.Name = "BaseHorrorColor"
baseCC.Brightness = -0.05
baseCC.Contrast = 0.28
baseCC.Saturation = -0.38
baseCC.TintColor = Color3.fromRGB(218, 232, 224)
baseCC.Enabled = true
baseCC.Parent = Lighting

local bloom = Instance.new("BloomEffect")
bloom.Name = "HorrorBloom"
bloom.Intensity = 0.42
bloom.Size = 22
bloom.Threshold = 1.15
bloom.Enabled = true
bloom.Parent = Lighting

-- =============================================================================
-- 2. LIMPA MAPAS ANTERIORES QUEBRADOS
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

local lightsFolder = Instance.new("Folder")
lightsFolder.Name = "LightingFixtures"
lightsFolder.Parent = mapFolder

-- Paleta sobria (sem laranja berrante de CorrodedMetal nas portas!)
local FLOOR_TILE = Color3.fromRGB(52, 56, 54)
local FLOOR_BASEMENT = Color3.fromRGB(38, 40, 40)
local WALL_LOWER = Color3.fromRGB(52, 66, 60)
local WALL_UPPER = Color3.fromRGB(92, 94, 86)
local WALL_BASEMENT = Color3.fromRGB(54, 56, 54)
local TRIM_DARK = Color3.fromRGB(28, 32, 30)
local CEILING_COL = Color3.fromRGB(44, 46, 44)
local STEEL_DARK = Color3.fromRGB(36, 39, 41)
local DOOR_STEEL = Color3.fromRGB(48, 52, 50)

-- =============================================================================
-- 3. LAJES DE PISO E TETO COM RECORTE MATEMATICO EXATO PARA A ESCADA
-- Terreo: Y = 0 (laje [-1, 0]) | Teto Terreo: Y = 11 (laje [11, 12])
-- Porao:  Y = -12 (laje [-13, -12]) | Recorte da escada: X in [24.5, 33.5], Z in [8.3, 29.5]
-- =============================================================================
local function tagSurface(part: BasePart, role: string)
    part:SetAttribute("SurfaceRole", role)
    CollectionService:AddTag(part, "Surface_" .. role)
end

local gSlabMain = makePart({
    Name = "GroundFloor_Main",
    Size = Vector3.new(59.0, 1.0, 55.0),
    CFrame = CFrame.new(-5.0, -0.5, 3.0), -- X: -34.5..24.5, Z: -24.5..30.5
    Color = FLOOR_TILE,
    Material = Enum.Material.CeramicTiles,
    Parent = archFolder,
})
tagSurface(gSlabMain, "HospitalFloor")

local gSlabEast = makePart({
    Name = "GroundFloor_EastAndLanding",
    Size = Vector3.new(10.0, 1.0, 32.8),
    CFrame = CFrame.new(29.5, -0.5, -8.1), -- X: 24.5..34.5, Z: -24.5..8.3 (termina exato no degrau 1!)
    Color = FLOOR_TILE,
    Material = Enum.Material.CeramicTiles,
    Parent = archFolder,
})
tagSurface(gSlabEast, "HospitalFloor")

local gCeiling = makePart({
    Name = "GroundCeiling",
    Size = Vector3.new(69.0, 1.0, 55.0),
    CFrame = CFrame.new(0.0, 11.5, 3.0),
    Color = CEILING_COL,
    Material = Enum.Material.Concrete,
    Parent = archFolder,
})
tagSurface(gCeiling, "AsylumCeiling")

local bFloor = makePart({
    Name = "BasementFloor",
    Size = Vector3.new(69.0, 1.0, 41.0),
    CFrame = CFrame.new(0.0, -12.5, 10.0), -- X: -34.5..34.5, Z: -10.5..30.5
    Color = FLOOR_BASEMENT,
    Material = Enum.Material.Concrete,
    Parent = archFolder,
})
tagSurface(bFloor, "BasementFloor")

-- =============================================================================
-- 4. CONSTRUTOR MATEMATICO DE PAREDES + VAOS + PORTAS + PLACAS (ZERO DESALINHAMENTO)
-- =============================================================================
type DoorSpec = {
    Offset: number,
    Width: number,
    Height: number,
    DoorName: string,
    SignText: string,
    OpenArch: boolean?,
    FlipSign: boolean?,
}

local function addWallSign(parent: Instance, cf: CFrame, width: number, text: string)
    local plaque = makePart({
        Name = "SignPlaque_" .. text,
        Size = Vector3.new(width, 1.15, 0.14),
        CFrame = cf,
        Color = Color3.fromRGB(20, 24, 22),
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
    gui.LightInfluence = 0.25
    gui.Parent = plaque

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.fromScale(1, 1)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamBold
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(218, 228, 220)
    lbl.TextScaled = true
    lbl.Parent = gui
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

    -- Marcador matematico exato para o Antigravity encaixar malha 3D real da porta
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

    -- Folha de aco institucional escura (placeholder limpo ate a malha 3D ser aplicada)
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

    -- Detalhes sobrios: janela de vidro aramado + macaneta inox (sem laranja!)
    local glass = makePart({
        Name = "DoorWindow",
        Size = Vector3.new(1.3, 1.9, 0.38),
        CFrame = panel.CFrame * CFrame.new(0, 1.75, 0),
        Color = Color3.fromRGB(115, 130, 126),
        Material = Enum.Material.Glass,
        Transparency = 0.52,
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
            Color = Color3.fromRGB(155, 160, 158),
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
    prompt.MaxActivationDistance = 8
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
    -- Frente (NormalId.Front = -Z) perpendicular a esquerda de dir; X ao longo de dir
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
        -- Verga (lintel) acima da porta
        placeSolidBlock(name .. "_Lintel" .. tostring(idx), openStart, d.Width, d.Height, wallHeight)

        local openingCF = baseBasis * CFrame.new(d.Offset, d.Height * 0.5, 0)
        if not d.OpenArch then
            buildExactDoorInOpening(d.DoorName, openingCF, d.Width, d.Height, d.SignText)
        else
            -- Arco de concreto reforcado sem porta (entrada do porao)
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
            local zFace = if d.FlipSign then -0.58 else 0.58
            local rotY = if d.FlipSign then 0 else math.rad(180)
            local signCF = baseBasis * CFrame.new(d.Offset, d.Height + 0.9, zFace) * CFrame.Angles(0, rotY, 0)
            addWallSign(archFolder, signCF, math.min(d.Width - 0.4, 5.4), d.SignText)
        end

        cursor = openEnd
    end

    placeSolidBlock(name .. "_Tail", cursor, totalLen - cursor, 0, wallHeight)
end

-- === PAREDES DO TERREO (Y = 0..11) ===
buildWallSpan("G_OuterNorth", Vector3.new(-34, 0, -24), Vector3.new(34, 0, -24), 0, 11, false, nil)
buildWallSpan("G_OuterSouth", Vector3.new(-34, 0, 30), Vector3.new(34, 0, 30), 0, 11, false, nil)
buildWallSpan("G_OuterWest", Vector3.new(-34, 0, -24), Vector3.new(-34, 0, 30), 0, 11, false, nil)
buildWallSpan("G_OuterEast", Vector3.new(34, 0, -24), Vector3.new(34, 0, 30), 0, 11, false, nil)

-- Corredor Principal (Z = -5 e Z = +5 -> 10 studs de largura claustrofobica)
buildWallSpan("G_HallNorth", Vector3.new(-34, 0, -5), Vector3.new(34, 0, -5), 0, 11, false, {
    {
        Offset = 14,
        Width = 6,
        Height = 9,
        DoorName = "Door_Enfermaria",
        SignText = "ENFERMARIA",
        FlipSign = false,
    },
    {
        Offset = 36,
        Width = 6,
        Height = 9,
        DoorName = "Door_Farmacia",
        SignText = "FARMÁCIA",
        FlipSign = false,
    },
    {
        Offset = 56,
        Width = 6,
        Height = 9,
        DoorName = "Door_Seguranca",
        SignText = "SEGURANÇA",
        FlipSign = false,
    },
})

buildWallSpan("G_HallSouth", Vector3.new(-34, 0, 5), Vector3.new(34, 0, 5), 0, 11, false, {
    {
        Offset = 14,
        Width = 6,
        Height = 9,
        DoorName = "Door_Isolamento",
        SignText = "ISOLAMENTO",
        FlipSign = true,
    },
    {
        Offset = 42,
        Width = 6,
        Height = 9,
        DoorName = "Door_Arquivos",
        SignText = "ARQUIVOS",
        FlipSign = true,
    },
    {
        Offset = 63,
        Width = 6,
        Height = 9,
        DoorName = "Door_EscadaPorao",
        SignText = "ESCADA - PORÃO",
        FlipSign = true,
    },
})

-- Divisorias internas das salas (Terreo)
buildWallSpan("G_Div_Enf_Farm", Vector3.new(-8, 0, -24), Vector3.new(-8, 0, -5), 0, 11, false, nil)
buildWallSpan("G_Div_Farm_Seg", Vector3.new(12, 0, -24), Vector3.new(12, 0, -5), 0, 11, false, nil)
buildWallSpan("G_Div_Iso_Arq", Vector3.new(-6, 0, 5), Vector3.new(-6, 0, 30), 0, 11, false, nil)
-- Parede Oeste da Caixa de Escada (SOLIDA no Terreo -> zero queda lateral!)
buildWallSpan("G_StairWallWest", Vector3.new(24, 0, 5), Vector3.new(24, 0, 30), 0, 11, false, nil)

-- === PAREDES DO PORAO / CALDEIRAS (Y = -12..-1, altura 11) ===
buildWallSpan("B_OuterNorth", Vector3.new(-34, 0, -10), Vector3.new(24, 0, -10), -12, 11, true, nil)
buildWallSpan("B_OuterWest", Vector3.new(-34, 0, -10), Vector3.new(-34, 0, 30), -12, 11, true, nil)
buildWallSpan("B_OuterSouth", Vector3.new(-34, 0, 30), Vector3.new(34, 0, 30), -12, 11, true, nil)
buildWallSpan("B_OuterEastBoiler", Vector3.new(24, 0, -10), Vector3.new(24, 0, 5), -12, 11, true, nil)
buildWallSpan("B_StairWallEast", Vector3.new(34, 0, 5), Vector3.new(34, 0, 30), -12, 11, true, nil)
buildWallSpan("B_StairWallNorth", Vector3.new(24, 0, 5), Vector3.new(34, 0, 5), -12, 11, true, nil)

-- Saida da escada no porao (arco aberto de 6 studs alinhado ao patamar inferior Z=23..29)
buildWallSpan("B_StairWallWest", Vector3.new(24, 0, 5), Vector3.new(24, 0, 30), -12, 11, true, {
    {
        Offset = 21,
        Width = 6,
        Height = 9,
        DoorName = "Arch_Porao",
        SignText = "CALDEIRAS",
        OpenArch = true,
        FlipSign = false,
    },
})

-- Corredor do Porao (Z = 20) dando acesso ao Gerador e as Caldeiras
buildWallSpan("B_HallNorth", Vector3.new(-34, 0, 20), Vector3.new(24, 0, 20), -12, 11, true, {
    { Offset = 16, Width = 6, Height = 9, DoorName = "Door_Gerador", SignText = "GERADOR", FlipSign = false },
    {
        Offset = 44,
        Width = 6,
        Height = 9,
        DoorName = "Door_Caldeiras",
        SignText = "CALDEIRAS",
        FlipSign = false,
    },
})

-- Divisoria interna Gerador <-> Caldeiras COM porta de loop de perseguicao
buildWallSpan("B_Div_Gen_Boil", Vector3.new(-6, 0, -10), Vector3.new(-6, 0, 20), -12, 11, true, {
    {
        Offset = 16,
        Width = 6,
        Height = 9,
        DoorName = "Door_LoopPorao",
        SignText = "ACESSO",
        FlipSign = false,
    },
})

-- =============================================================================
-- 5. ESCADA MACICA SELADA DE PAREDE A PAREDE (15 DEGRAUS, ZERO BURACO PRETO)
-- =============================================================================
local stairsFolder = Instance.new("Folder")
stairsFolder.Name = "SealedStaircase"
stairsFolder.Parent = archFolder

local stepStartZ = 8.3
local stepDepth = 0.95
local stepRise = 0.75
for i = 1, 15 do
    local topY = -(i * stepRise)
    local h = topY - -12.0 -- solido ate o piso do porao (-12) -> zero vao abaixo da escada!
    local zCenter = stepStartZ + ((i - 0.5) * stepDepth)
    local step = makePart({
        Name = "StairStep_" .. tostring(i),
        Size = Vector3.new(9.0, h, stepDepth + 0.02),
        CFrame = CFrame.new(29.0, -12.0 + (h * 0.5), zCenter),
        Color = Color3.fromRGB(50, 52, 52),
        Material = Enum.Material.Concrete,
        Parent = stairsFolder,
    })
    tagSurface(step, "BasementFloor")
    -- Friso metalico antiderrapante na ponta de cada degrau
    makePart({
        Name = "StepNose_" .. tostring(i),
        Size = Vector3.new(8.9, 0.08, 0.14),
        CFrame = CFrame.new(29.0, topY + 0.02, zCenter - (stepDepth * 0.5) + 0.07),
        Color = STEEL_DARK,
        Material = Enum.Material.Metal,
        CanCollide = false,
        CanQuery = false,
        Parent = stairsFolder,
    })
end

-- Corrimao duplo paralelo a inclinacao exata da escada
local slopeTop = Vector3.new(0, 2.8, stepStartZ)
local slopeBot = Vector3.new(0, -12.0 + 2.8, stepStartZ + 15 * stepDepth)
local railLen = (slopeBot - slopeTop).Magnitude
local railMid = (slopeTop + slopeBot) * 0.5
for _, rx in { 24.85, 33.15 } do
    makePart({
        Name = "Handrail_" .. tostring(rx),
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

-- =============================================================================
-- 6. CONSTRUTORES DE MOVEIS INTERATIVOS (GAVETAS + ARMARIOS DE VIDRO + SOCKETS 3D)
-- =============================================================================
local function createLootModel(
    kind: "Fuse" | "Battery" | "Bandage",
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
        else Color3.fromRGB(225, 220, 210)
    local size = if kind == "Fuse"
        then Vector3.new(0.32, 0.32, 0.92)
        elseif kind == "Battery" then Vector3.new(0.28, 0.28, 0.62)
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
    prompt.ActionText = if kind == "Bandage" then "Usar Curativo" else "Pegar"
    prompt.ObjectText = if kind == "Fuse"
        then "Fusível Industrial"
        elseif kind == "Battery" then "Pilha de Filmadora"
        else "Bandagem Médica (+45 HP)"
    prompt.HoldDuration = if kind == "Fuse" then 0.8 else 0
    prompt.MaxActivationDistance = 7.5
    prompt.RequiresLineOfSight = false
    prompt.Enabled = false -- So habilita ao abrir a gaveta / armario de vidro!
    prompt.Parent = body

    local tag = if kind == "Fuse"
        then "ObjectiveFuse"
        elseif kind == "Battery" then "BatteryPickup"
        else "BandagePickup"
    CollectionService:AddTag(m, tag)
    return m
end

-- Mesa / Gaveteiro com GAVETA DESLIZANTE REAL escondendo loot dentro
local function buildDrawerUnit(
    name: string,
    cf: CFrame,
    category: string,
    lootKind: ("Fuse" | "Battery" | "Bandage")?,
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

    -- Carcaca externa do movel (substituivel por malha 3D real no SocketBounds)
    local shell = Instance.new("Folder")
    shell.Name = "VisualShell"
    shell.Parent = model

    makePart({
        Name = "Top",
        Size = Vector3.new(4.2, 0.22, 2.4),
        CFrame = cf * CFrame.new(0, 3.0, 0),
        Color = Color3.fromRGB(64, 52, 42),
        Material = Enum.Material.WoodPlanks,
        Parent = shell,
    })
    makePart({
        Name = "Back",
        Size = Vector3.new(4.0, 2.9, 0.18),
        CFrame = cf * CFrame.new(0, 1.45, 1.05),
        Color = Color3.fromRGB(48, 42, 36),
        Material = Enum.Material.Wood,
        Parent = shell,
    })
    makePart({
        Name = "SideL",
        Size = Vector3.new(0.2, 2.9, 2.2),
        CFrame = cf * CFrame.new(-1.95, 1.45, 0),
        Color = Color3.fromRGB(48, 42, 36),
        Material = Enum.Material.Wood,
        Parent = shell,
    })
    makePart({
        Name = "SideR",
        Size = Vector3.new(0.2, 2.9, 2.2),
        CFrame = cf * CFrame.new(1.95, 1.45, 0),
        Color = Color3.fromRGB(48, 42, 36),
        Material = Enum.Material.Wood,
        Parent = shell,
    })

    -- Gaveta funcional deslizante (SlideBase ancorado -> TweenService desliza junto com o item!)
    local slideBase = makePart({
        Name = "SlideBase",
        Size = Vector3.new(3.5, 0.16, 1.85),
        CFrame = cf * CFrame.new(0, 2.15, -0.05),
        Color = Color3.fromRGB(58, 48, 38),
        Material = Enum.Material.Wood,
        Anchored = true,
        Parent = model,
    })
    model.PrimaryPart = slideBase

    local drawerFront = makePart({
        Name = "DrawerFront",
        Size = Vector3.new(3.66, 0.78, 0.16),
        CFrame = slideBase.CFrame * CFrame.new(0, 0.34, -0.98),
        Color = Color3.fromRGB(72, 58, 46),
        Material = Enum.Material.WoodPlanks,
        Anchored = false,
        Parent = model,
    })
    weldTo(slideBase, drawerFront)

    local pullHandle = makePart({
        Name = "DrawerHandle",
        Size = Vector3.new(0.75, 0.12, 0.18),
        CFrame = drawerFront.CFrame * CFrame.new(0, 0, -0.14),
        Color = Color3.fromRGB(150, 150, 145),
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
            Color = Color3.fromRGB(52, 44, 36),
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

-- Armario de Vidro Medico com prateleiras internas e porta de vidro que abre
local function buildGlassMedicineCabinet(
    name: string,
    cf: CFrame,
    lootKind: ("Fuse" | "Battery" | "Bandage")?,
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

    local frameCol = Color3.fromRGB(162, 168, 164)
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

    -- 3 prateleiras internas de vidro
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

    -- Porta frontal de vidro com moldura metalica em pivo real (DoorHinge)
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

-- Socket generico para moveis 3D reais (Maca, Cadeira de Rodas, Caldeira, Estante)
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

    -- Placeholder limpo (substituido pelo Antigravity usando generate_mesh / insert_asset)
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

-- Armario de esconderijo (HidingSpot) com LockerCam, ExitPart e SocketBounds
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
        Color = Color3.fromRGB(48, 58, 55),
        Material = Enum.Material.Metal,
        Parent = model,
    })
    makePart({
        Name = "LockerL",
        Size = Vector3.new(0.24, 8.0, 3.0),
        CFrame = cf * CFrame.new(-1.68, 4.0, 0),
        Color = Color3.fromRGB(48, 58, 55),
        Material = Enum.Material.Metal,
        Parent = model,
    })
    makePart({
        Name = "LockerR",
        Size = Vector3.new(0.24, 8.0, 3.0),
        CFrame = cf * CFrame.new(1.68, 4.0, 0),
        Color = Color3.fromRGB(48, 58, 55),
        Material = Enum.Material.Metal,
        Parent = model,
    })
    makePart({
        Name = "LockerTop",
        Size = Vector3.new(3.6, 0.24, 3.0),
        CFrame = cf * CFrame.new(0, 7.88, 0),
        Color = Color3.fromRGB(48, 58, 55),
        Material = Enum.Material.Metal,
        Parent = model,
    })
    local doorBot = makePart({
        Name = "LockerDoorBot",
        Size = Vector3.new(3.16, 4.2, 0.16),
        CFrame = cf * CFrame.new(0, 2.2, -1.42),
        Color = Color3.fromRGB(42, 52, 49),
        Material = Enum.Material.Metal,
        Parent = model,
    })
    makePart({
        Name = "LockerDoorTop",
        Size = Vector3.new(3.16, 2.0, 0.16),
        CFrame = cf * CFrame.new(0, 6.8, -1.42),
        Color = Color3.fromRGB(42, 52, 49),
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

-- =============================================================================
-- 7. POPULA TODAS AS 7 SALAS COM SOCKETS EXATOS + ITENS ESCONDIDOS NAS GAVETAS/ARMARIOS
-- =============================================================================
-- SALA 1: ENFERMARIA (X: -34..-8, Z: -24..-5, Y=0)
buildMeshPropSocket(
    "Gurney_Enf1",
    "HospitalGurney",
    CFrame.new(-30, 0, -19) * CFrame.Angles(0, math.rad(90), 0),
    Vector3.new(3.4, 3.1, 7.2),
    Color3.fromRGB(120, 124, 120)
)
buildMeshPropSocket(
    "Gurney_Enf2",
    "HospitalGurney",
    CFrame.new(-30, 0, -11.5) * CFrame.Angles(0, math.rad(90), 0),
    Vector3.new(3.4, 3.1, 7.2),
    Color3.fromRGB(120, 124, 120)
)
buildMeshPropSocket(
    "Gurney_Enf3",
    "HospitalGurney",
    CFrame.new(-13, 0, -19) * CFrame.Angles(0, math.rad(180), 0),
    Vector3.new(3.4, 3.1, 7.2),
    Color3.fromRGB(120, 124, 120)
)
buildDrawerUnit(
    "Nightstand_Enf1",
    CFrame.new(-22, 0, -22.2) * CFrame.Angles(0, math.rad(180), 0),
    "HospitalNightstand",
    "Fuse",
    "Fuse_1"
)
buildGlassMedicineCabinet(
    "GlassCab_Enf1",
    CFrame.new(-9.4, 0, -13) * CFrame.Angles(0, math.rad(90), 0),
    "Bandage",
    "Bandage_1"
)
buildMeshPropSocket(
    "Wheelchair_Enf",
    "Wheelchair",
    CFrame.new(-15, 0, -10) * CFrame.Angles(0, math.rad(-145), 0),
    Vector3.new(2.6, 3.4, 3.1),
    Color3.fromRGB(52, 54, 54)
)
buildHidingLocker("Locker_Enf", CFrame.new(-31.8, 0, -7.2) * CFrame.Angles(0, math.rad(-90), 0))

-- SALA 2: FARMACIA (X: -8..+12, Z: -24..-5, Y=0)
buildGlassMedicineCabinet(
    "GlassCab_Farm1",
    CFrame.new(-2, 0, -22.5) * CFrame.Angles(0, math.rad(180), 0),
    "Bandage",
    "Bandage_2"
)
buildGlassMedicineCabinet(
    "GlassCab_Farm2",
    CFrame.new(5.5, 0, -22.5) * CFrame.Angles(0, math.rad(180), 0),
    "Battery",
    "Battery_1"
)
buildDrawerUnit(
    "Desk_Farm",
    CFrame.new(9.8, 0, -14) * CFrame.Angles(0, math.rad(90), 0),
    "MedicalDesk",
    nil,
    nil
)
buildHidingLocker("Locker_Farm", CFrame.new(-5.8, 0, -15) * CFrame.Angles(0, math.rad(-90), 0))

-- SALA 3: SEGURANCA / ARQUIVOS (X: +12..+34, Z: -24..-5, Y=0)
buildDrawerUnit(
    "Desk_Security",
    CFrame.new(22, 0, -21.5) * CFrame.Angles(0, math.rad(180), 0),
    "SecurityDesk",
    "Fuse",
    "Fuse_2"
)
buildDrawerUnit(
    "Filing_Sec",
    CFrame.new(31.8, 0, -15) * CFrame.Angles(0, math.rad(90), 0),
    "FilingCabinet",
    "Battery",
    "Battery_2"
)
buildMeshPropSocket(
    "Shelf_Sec",
    "MetalShelf",
    CFrame.new(14.0, 0, -18) * CFrame.Angles(0, math.rad(-90), 0),
    Vector3.new(4.6, 7.2, 2.0),
    Color3.fromRGB(58, 62, 60)
)
buildHidingLocker("Locker_Sec", CFrame.new(31.8, 0, -8.5) * CFrame.Angles(0, math.rad(90), 0))

-- SALA 4: ISOLAMENTO (X: -34..-6, Z: +5..+30, Y=0)
buildMeshPropSocket(
    "Gurney_Iso1",
    "HospitalGurney",
    CFrame.new(-29, 0, 24),
    Vector3.new(3.4, 3.1, 7.2),
    Color3.fromRGB(115, 118, 115)
)
buildDrawerUnit("Nightstand_Iso", CFrame.new(-16, 0, 28.0), "HospitalNightstand", "Battery", "Battery_3")
buildGlassMedicineCabinet(
    "GlassCab_Iso",
    CFrame.new(-8.0, 0, 17) * CFrame.Angles(0, math.rad(90), 0),
    nil,
    nil
)
buildHidingLocker("Locker_Iso", CFrame.new(-31.8, 0, 12) * CFrame.Angles(0, math.rad(-90), 0))

-- SALA 5: ARQUIVOS / DEPOSITO (X: -6..+24, Z: +5..+30, Y=0)
buildDrawerUnit("Desk_Arq", CFrame.new(8, 0, 27.8), "OfficeDesk", nil, nil)
buildMeshPropSocket(
    "Shelf_Arq1",
    "MetalShelf",
    CFrame.new(-3.8, 0, 19) * CFrame.Angles(0, math.rad(-90), 0),
    Vector3.new(5.0, 7.2, 2.0),
    Color3.fromRGB(58, 62, 60)
)
buildMeshPropSocket(
    "Shelf_Arq2",
    "MetalShelf",
    CFrame.new(21.8, 0, 19) * CFrame.Angles(0, math.rad(90), 0),
    Vector3.new(5.0, 7.2, 2.0),
    Color3.fromRGB(58, 62, 60)
)
buildMeshPropSocket(
    "Wheelchair_Corridor",
    "Wheelchair",
    CFrame.new(-6, 0, 3.0) * CFrame.Angles(0, math.rad(35), 0),
    Vector3.new(2.6, 3.4, 3.1),
    Color3.fromRGB(52, 54, 54)
)
buildHidingLocker("Locker_Arq", CFrame.new(21.8, 0, 10) * CFrame.Angles(0, math.rad(90), 0))

-- SALA 6 (PORAO): GERADOR PRINCIPAL (X: -34..-6, Z: -10..+20, Y=-12)
local genModel = Instance.new("Model")
genModel.Name = "MainGenerator"
genModel.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
genModel.Parent = furnitureFolder
genModel:SetAttribute("MeshCategory", "DieselGenerator")
genModel:SetAttribute("HasRealMesh", false)

local genSock = makePart({
    Name = "SocketBounds",
    Size = Vector3.new(7.4, 5.2, 4.4),
    CFrame = CFrame.new(-22, -12 + 2.6, 2),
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
    CFrame = CFrame.new(-22, -12 + 2.2, 2),
    Color = Color3.fromRGB(56, 62, 58),
    Material = Enum.Material.Metal,
    Parent = genModel,
})
genModel.PrimaryPart = genBody

for i = 1, 3 do
    makePart({
        Name = "FuseLED_" .. tostring(i),
        Size = Vector3.new(0.38, 0.38, 0.16),
        CFrame = genBody.CFrame * CFrame.new(-1.0 + (i - 1) * 1.0, 0.9, 1.96),
        Color = Color3.fromRGB(200, 30, 30),
        Material = Enum.Material.Neon,
        CanCollide = false,
        Parent = genModel,
    })
end

local genPrompt = Instance.new("ProximityPrompt")
genPrompt.ActionText = "Instalar Fusível"
genPrompt.ObjectText = "Gerador Principal"
genPrompt.HoldDuration = 3.5
genPrompt.MaxActivationDistance = 9.5
genPrompt.RequiresLineOfSight = false
genPrompt.Parent = genBody
CollectionService:AddTag(genModel, "Generator")

buildDrawerUnit(
    "Workbench_Gen",
    CFrame.new(-31.8, -12, 12) * CFrame.Angles(0, math.rad(-90), 0),
    "IndustrialWorkbench",
    nil,
    nil
)
buildHidingLocker("Locker_Gen", CFrame.new(-8.2, -12, -5) * CFrame.Angles(0, math.rad(90), 0))

-- SALA 7 (PORAO): CALDEIRAS (X: -6..+24, Z: -10..+20, Y=-12)
buildMeshPropSocket(
    "Boiler_1",
    "IndustrialBoiler",
    CFrame.new(4, -12, -4),
    Vector3.new(6.0, 8.6, 5.2),
    Color3.fromRGB(54, 48, 44)
)
buildMeshPropSocket(
    "Boiler_2",
    "IndustrialBoiler",
    CFrame.new(15, -12, -4),
    Vector3.new(6.0, 8.6, 5.2),
    Color3.fromRGB(54, 48, 44)
)
buildDrawerUnit(
    "Workbench_Boiler",
    CFrame.new(21.8, -12, 10) * CFrame.Angles(0, math.rad(90), 0),
    "IndustrialWorkbench",
    "Fuse",
    "Fuse_3"
)
buildHidingLocker("Locker_Boiler", CFrame.new(-3.8, -12, 15) * CFrame.Angles(0, math.rad(-90), 0))

-- PORTAO DE SAIDA NO FIM LESTE DO CORREDOR TERREO (X = +33.4, Z = 0)
local exitModel = Instance.new("Model")
exitModel.Name = "ExitGateDoor"
exitModel.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
exitModel.Parent = mapFolder

local exitCore = makePart({
    Name = "ExitPlate",
    Size = Vector3.new(0.6, 9.5, 8.8),
    CFrame = CFrame.new(33.2, 4.75, 0),
    Color = STEEL_DARK,
    Material = Enum.Material.Metal,
    Parent = exitModel,
})
local exitBeacon = makePart({
    Name = "ExitBeacon",
    Size = Vector3.new(0.6, 0.6, 0.6),
    CFrame = CFrame.new(32.5, 10.1, 0),
    Color = Color3.fromRGB(220, 32, 32),
    Material = Enum.Material.Neon,
    Shape = Enum.PartType.Ball,
    CanCollide = false,
    CastShadow = false,
    Parent = exitModel,
})
local beaconLight = Instance.new("PointLight")
beaconLight.Name = "ExitBeaconLight"
beaconLight.Color = Color3.fromRGB(220, 32, 32)
beaconLight.Brightness = 0.9
beaconLight.Range = 14
beaconLight.Shadows = false
beaconLight.Parent = exitBeacon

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
-- 8. ILUMINACAO FLUORESCENTE CONTROLADA (APENAS 10 LUZES COM SOMBRA EM 2 ANDARES)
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

    local c = tint or Color3.fromRGB(190, 218, 200)
    local housing = makePart({
        Name = "Housing",
        Size = Vector3.new(3.8, 0.24, 1.0),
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
        Size = Vector3.new(3.4, 0.14, 0.32),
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
    spot.Range = 24
    spot.Angle = 98
    spot.Color = c
    spot.Shadows = shadows
    spot.Parent = tube

    m:SetAttribute("FlickerMode", mode)
    m:SetAttribute("BaseBrightness", brightness)
    CollectionService:AddTag(m, "FlickerLamp")
end

-- 10 luzes com sombra (bem abaixo do limite de ~16 sombras simultaneas)
addLamp("Lamp_HallW", Vector3.new(-22, 10.85, 0), "Subtle", 0.72, true, nil)
addLamp("Lamp_HallC", Vector3.new(0, 10.85, 0), "Broken", 0.65, true, Color3.fromRGB(185, 222, 195))
addLamp("Lamp_HallE", Vector3.new(22, 10.85, 0), "Subtle", 0.68, true, nil)
addLamp("Lamp_Enf", Vector3.new(-21, 10.85, -15), "Subtle", 0.58, true, nil)
addLamp("Lamp_Farm", Vector3.new(2, 10.85, -15), "Subtle", 0.52, true, nil)
addLamp("Lamp_Seg", Vector3.new(22, 10.85, -15), "Subtle", 0.55, true, nil)
addLamp("Lamp_Iso", Vector3.new(-20, 10.85, 17), "Broken", 0.55, true, Color3.fromRGB(210, 195, 170))
addLamp("Lamp_Stairs", Vector3.new(29, 10.85, 16), "Subtle", 0.65, true, Color3.fromRGB(220, 190, 150))
addLamp("Lamp_Gen", Vector3.new(-20, -1.15, 6), "Broken", 0.75, true, Color3.fromRGB(225, 175, 130))
addLamp("Lamp_Boil", Vector3.new(10, -1.15, 6), "Subtle", 0.62, true, Color3.fromRGB(220, 165, 120))

-- Spawn limpo no extremo Oeste do corredor terreo olhando para Leste
local spawnLoc = Instance.new("SpawnLocation")
spawnLoc.Name = "MatchSpawn"
spawnLoc.Size = Vector3.new(5, 0.2, 5)
spawnLoc.CFrame = CFrame.lookAt(Vector3.new(-30, 0.1, 0), Vector3.new(0, 0.1, 0))
spawnLoc.Anchored = true
spawnLoc.CanCollide = false
spawnLoc.Transparency = 1
spawnLoc.Neutral = true
spawnLoc.Parent = mapFolder

-- =============================================================================
-- 9. NOS DE PATRULHA NOS 2 ANDARES (CORREDOR TERREO + SALAS + ESCADA + PORAO)
-- =============================================================================
local patrolPoints = {
    Vector3.new(18, 1.2, 0),
    Vector3.new(-4, 1.2, 0),
    Vector3.new(-20, 1.2, -14),
    Vector3.new(20, 1.2, -14),
    Vector3.new(8, 1.2, 16),
    Vector3.new(29, 1.2, 6.8),
    Vector3.new(18, -10.8, 25),
    Vector3.new(-16, -10.8, 12),
    Vector3.new(8, -10.8, 10),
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

if recording then
    ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end

print(
    "[RebuildShell] OK! Planta 2 andares selada criada: 15 degraus macicos sem buraco, 8 portas alinhadas, gavetas e armarios de vidro com 3 fusiveis + 3 pilhas + 2 bandagens escondidos."
)
