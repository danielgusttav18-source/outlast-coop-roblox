--!strict
-- Execute via Command Bar (Ctrl+Enter / Correr) ou MCP execute_luau em datamodel_type = "Edit"

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local recording = ChangeHistoryService:TryBeginRecording(
    "BootstrapOutlastAsylum3Floors",
    "Montar Manicômio Outlast 3 Andares + Portas/Itens Detalhados + Gordão Esculpido"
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
    Shape: Enum.PartType?,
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
    if props.Shape then
        p.Shape = props.Shape
    end
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Parent = props.Parent
    return p
end

local function addMesh(part: BasePart, meshType: Enum.MeshType, scale: Vector3?)
    local m = Instance.new("SpecialMesh")
    m.MeshType = meshType
    if scale then
        m.Scale = scale
    end
    m.Parent = part
end

local function addSign(parent: Instance, text: string, cf: CFrame, size: Vector3, accentColor: Color3?)
    local board = makePart({
        Name = "Sign_" .. text,
        Size = size,
        CFrame = cf,
        Color = Color3.fromRGB(24, 28, 28),
        Material = Enum.Material.Metal,
        CanCollide = false,
        Parent = parent,
    })
    for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
        local sg = Instance.new("SurfaceGui")
        sg.Face = face
        sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
        sg.PixelsPerStud = 36
        sg.LightInfluence = 0.25
        sg.Parent = board

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.fromScale(1, 1)
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.Code
        lbl.TextScaled = true
        lbl.TextColor3 = accentColor or Color3.fromRGB(215, 235, 220)
        lbl.Text = text
        lbl.Parent = sg
    end
end

-- 1. Iluminação cinematográfica de terror (legível com lanterna, intensa com visão noturna)
Lighting.ClockTime = 0
Lighting.Brightness = 0.42
Lighting.Ambient = Color3.fromRGB(22, 26, 28)
Lighting.OutdoorAmbient = Color3.fromRGB(14, 18, 20)
Lighting.GlobalShadows = true
Lighting.ShadowSoftness = 0.25
Lighting.EnvironmentDiffuseScale = 0.25
Lighting.EnvironmentSpecularScale = 0.85
Lighting.ExposureCompensation = 0.12

local oldAtm = Lighting:FindFirstChildOfClass("Atmosphere")
if oldAtm then
    oldAtm:Destroy()
end
local atm = Instance.new("Atmosphere")
atm.Density = 0.28
atm.Offset = 0.18
atm.Color = Color3.fromRGB(22, 30, 26)
atm.Decay = Color3.fromRGB(10, 14, 14)
atm.Haze = 1.25
atm.Glare = 0
atm.Parent = Lighting

-- 2. Limpa mapa anterior, Baseplate e SpawnLocation padrão do Studio
for _, oldName in { "OutlastGrayboxMap", "Baseplate", "SpawnLocation" } do
    local old = workspace:FindFirstChild(oldName)
    if old then
        old:Destroy()
    end
end

local mapFolder = Instance.new("Folder")
mapFolder.Name = "OutlastGrayboxMap"
mapFolder.Parent = workspace

local FLOOR_H = 14
local Y_BASEMENT = -14
local Y_GROUND = 0
local Y_UPPER = 14

local COLOR_WALL = Color3.fromRGB(68, 72, 70)
local COLOR_TRIM = Color3.fromRGB(46, 54, 52)
local COLOR_FLOOR_G = Color3.fromRGB(48, 50, 48)
local COLOR_FLOOR_B = Color3.fromRGB(38, 40, 42)
local COLOR_FLOOR_U = Color3.fromRGB(54, 52, 48)

-- Helper para lajes com recortes limpos para escadas (sem sobrepor rampas)
local function buildFloorSlab(
    namePrefix: string,
    yLevel: number,
    color: Color3,
    cutNorthShafts: boolean,
    cutSouthShafts: boolean
)
    -- Faixa central sólida (Z: -46 a +46)
    makePart({
        Name = namePrefix .. "_Center",
        Size = Vector3.new(220, 1, 92),
        CFrame = CFrame.new(0, yLevel, 0),
        Color = color,
        Parent = mapFolder,
    })

    -- Faixa Norte (Z: -60 a -46)
    if cutNorthShafts then
        makePart({
            Name = namePrefix .. "_NW",
            Size = Vector3.new(28, 1, 14),
            CFrame = CFrame.new(-96, yLevel, -53),
            Color = color,
            Parent = mapFolder,
        })
        makePart({
            Name = namePrefix .. "_NM",
            Size = Vector3.new(96, 1, 14),
            CFrame = CFrame.new(0, yLevel, -53),
            Color = color,
            Parent = mapFolder,
        })
        makePart({
            Name = namePrefix .. "_NE",
            Size = Vector3.new(28, 1, 14),
            CFrame = CFrame.new(96, yLevel, -53),
            Color = color,
            Parent = mapFolder,
        })
    else
        makePart({
            Name = namePrefix .. "_NorthFull",
            Size = Vector3.new(220, 1, 14),
            CFrame = CFrame.new(0, yLevel, -53),
            Color = color,
            Parent = mapFolder,
        })
    end

    -- Faixa Sul (Z: +46 a +60)
    if cutSouthShafts then
        makePart({
            Name = namePrefix .. "_SW",
            Size = Vector3.new(28, 1, 14),
            CFrame = CFrame.new(-96, yLevel, 53),
            Color = color,
            Parent = mapFolder,
        })
        makePart({
            Name = namePrefix .. "_SM",
            Size = Vector3.new(96, 1, 14),
            CFrame = CFrame.new(0, yLevel, 53),
            Color = color,
            Parent = mapFolder,
        })
        makePart({
            Name = namePrefix .. "_SE",
            Size = Vector3.new(28, 1, 14),
            CFrame = CFrame.new(96, yLevel, 53),
            Color = color,
            Parent = mapFolder,
        })
    else
        makePart({
            Name = namePrefix .. "_SouthFull",
            Size = Vector3.new(220, 1, 14),
            CFrame = CFrame.new(0, yLevel, 53),
            Color = color,
            Parent = mapFolder,
        })
    end
end

-- 4 Lajes: Piso Subsolo (-14), Piso Térreo (0, furos norte p/ escada subsolo), Piso Superior (+14, furos sul p/ escada superior) e Teto (+28)
buildFloorSlab("Slab_Basement", Y_BASEMENT, COLOR_FLOOR_B, false, false)
buildFloorSlab("Slab_Ground", Y_GROUND, COLOR_FLOOR_G, true, false)
buildFloorSlab("Slab_Upper", Y_UPPER, COLOR_FLOOR_U, false, true)
buildFloorSlab("Slab_Roof", Y_UPPER + FLOOR_H, Color3.fromRGB(32, 34, 34), false, false)

-- Paredes externas envolvendo os 3 andares (altura total 42 studs)
local totalH = FLOOR_H * 3
local totalMidY = Y_BASEMENT + totalH / 2
makePart({
    Name = "OuterNorth",
    Size = Vector3.new(220, totalH, 1),
    CFrame = CFrame.new(0, totalMidY, -60),
    Color = COLOR_WALL,
    Parent = mapFolder,
})
makePart({
    Name = "OuterSouth",
    Size = Vector3.new(220, totalH, 1),
    CFrame = CFrame.new(0, totalMidY, 60),
    Color = COLOR_WALL,
    Parent = mapFolder,
})
makePart({
    Name = "OuterWest",
    Size = Vector3.new(1, totalH, 120),
    CFrame = CFrame.new(-110, totalMidY, 0),
    Color = COLOR_WALL,
    Parent = mapFolder,
})
makePart({
    Name = "OuterEast",
    Size = Vector3.new(1, totalH, 120),
    CFrame = CFrame.new(110, totalMidY, 0),
    Color = COLOR_WALL,
    Parent = mapFolder,
})

local function wallX(name: string, yBase: number, x1: number, x2: number, z: number, color: Color3?)
    local len = math.abs(x2 - x1)
    if len < 0.1 then
        return
    end
    makePart({
        Name = name,
        Size = Vector3.new(len, FLOOR_H - 1, 1),
        CFrame = CFrame.new((x1 + x2) / 2, yBase + FLOOR_H / 2, z),
        Color = color or COLOR_WALL,
        Parent = mapFolder,
    })
end

local function wallZ(name: string, yBase: number, z1: number, z2: number, x: number, color: Color3?)
    local len = math.abs(z2 - z1)
    if len < 0.1 then
        return
    end
    makePart({
        Name = name,
        Size = Vector3.new(1, FLOOR_H - 1, len),
        CFrame = CFrame.new(x, yBase + FLOOR_H / 2, (z1 + z2) / 2),
        Color = color or COLOR_WALL,
        Parent = mapFolder,
    })
end

local function addDoorHeader(
    name: string,
    yBase: number,
    x: number,
    z: number,
    gap: number,
    signText: string?
)
    local headerH = (FLOOR_H - 1) - 9.0
    local topY = yBase + 9.5 + headerH / 2
    makePart({
        Name = name,
        Size = Vector3.new(gap, headerH, 1),
        CFrame = CFrame.new(x, topY, z),
        Color = COLOR_TRIM,
        Parent = mapFolder,
    })
    if signText then
        addSign(mapFolder, signText, CFrame.new(x, yBase + 10.6, z), Vector3.new(5.6, 1.15, 1.16))
    end
end

-- === ESCADAS LARGAS E SUAVES (100% NAVEGÁVEIS POR JOGADORES E PELA IA DO GORDÃO) ===
local function buildStairRamp(
    name: string,
    xLow: number,
    yLow: number,
    xHigh: number,
    yHigh: number,
    zCenter: number,
    signLabel: string
)
    local run = math.abs(xHigh - xLow)
    local rise = math.abs(yHigh - yLow)
    local length = math.sqrt(run * run + rise * rise)
    local pitch = math.atan2(rise, run)
    local dir = if xHigh > xLow then 1 else -1
    local midX = (xLow + xHigh) / 2
    local midY = (yLow + yHigh) / 2 + 0.15

    local ramp = makePart({
        Name = name,
        Size = Vector3.new(length + 1.5, 0.8, 10.5),
        CFrame = CFrame.new(midX, midY, zCenter) * CFrame.Angles(0, 0, dir * pitch),
        Color = Color3.fromRGB(56, 60, 62),
        Material = Enum.Material.DiamondPlate,
        Parent = mapFolder,
    })

    -- Corrimãos metálicos laterais
    for _, sideZ in { -5.3, 5.3 } do
        makePart({
            Name = name .. "_Rail",
            Size = Vector3.new(length + 1.0, 0.25, 0.25),
            CFrame = ramp.CFrame * CFrame.new(0, 3.3, sideZ),
            Color = Color3.fromRGB(78, 68, 60),
            Material = Enum.Material.CorrodedMetal,
            Parent = mapFolder,
        })
    end

    -- Placa luminosa no topo da escada
    addSign(
        mapFolder,
        signLabel,
        CFrame.new(xHigh, yHigh + 9.2, zCenter),
        Vector3.new(7.5, 1.3, 0.3),
        Color3.fromRGB(165, 255, 185)
    )
end

-- 4 Escadas em circuito fechado: 2 descem ao Subsolo (Norte) e 2 sobem ao Superior (Sul)
buildStairRamp(
    "Stairs_West_Basement",
    -50,
    Y_BASEMENT + 0.5,
    -80,
    Y_GROUND + 0.5,
    -53,
    "↓ SUBSOLO (GERADOR)"
)
buildStairRamp(
    "Stairs_East_Basement",
    50,
    Y_BASEMENT + 0.5,
    80,
    Y_GROUND + 0.5,
    -53,
    "↓ SUBSOLO (CALDEIRAS)"
)
buildStairRamp("Stairs_West_Upper", -80, Y_GROUND + 0.5, -50, Y_UPPER + 0.5, 53, "↑ ANDAR SUPERIOR")
buildStairRamp("Stairs_East_Upper", 80, Y_GROUND + 0.5, 50, Y_UPPER + 0.5, 53, "↑ ARQUIVOS / DIRETORIA")

-- === PORTA DETALHADA MULTIPARTE (AÇO/MADEIRA + JANELA COM GRADES + MAÇANETA — ANCHORED PARA PIVOTTO) ===
local function buildDetailedDoor(name: string, pos: Vector3, openAngle: number?)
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
    hinge:SetAttribute("NoCollide", true)
    model.PrimaryPart = hinge

    local panelColor = Color3.fromRGB(66, 52, 42)
    local ironColor = Color3.fromRGB(44, 48, 50)

    -- Folha principal da porta (com recorte superior para janela de observação)
    local lowerLeaf = makePart({
        Name = "Panel",
        Size = Vector3.new(5.6, 5.8, 0.45),
        CFrame = CFrame.new(pos + Vector3.new(0, 2.9, 0)),
        Color = panelColor,
        Material = Enum.Material.WoodPlanks,
        Parent = model,
    })
    makePart({
        Name = "UpperLeafTop",
        Size = Vector3.new(5.6, 1.4, 0.45),
        CFrame = CFrame.new(pos + Vector3.new(0, 8.3, 0)),
        Color = panelColor,
        Material = Enum.Material.WoodPlanks,
        Parent = model,
    })
    makePart({
        Name = "UpperLeafL",
        Size = Vector3.new(1.7, 1.8, 0.45),
        CFrame = CFrame.new(pos + Vector3.new(-1.95, 6.7, 0)),
        Color = panelColor,
        Material = Enum.Material.WoodPlanks,
        Parent = model,
    })
    makePart({
        Name = "UpperLeafR",
        Size = Vector3.new(1.7, 1.8, 0.45),
        CFrame = CFrame.new(pos + Vector3.new(1.95, 6.7, 0)),
        Color = panelColor,
        Material = Enum.Material.WoodPlanks,
        Parent = model,
    })

    -- Moldura de ferro reforçada + chapas metálicas + grades na janelinha
    makePart({
        Name = "IronFrameL",
        Size = Vector3.new(0.32, 9.0, 0.56),
        CFrame = CFrame.new(pos + Vector3.new(-2.68, 4.5, 0)),
        Color = ironColor,
        Material = Enum.Material.CorrodedMetal,
        Parent = model,
    })
    makePart({
        Name = "IronFrameR",
        Size = Vector3.new(0.32, 9.0, 0.56),
        CFrame = CFrame.new(pos + Vector3.new(2.68, 4.5, 0)),
        Color = ironColor,
        Material = Enum.Material.CorrodedMetal,
        Parent = model,
    })
    makePart({
        Name = "IronKickPlate",
        Size = Vector3.new(5.4, 1.3, 0.54),
        CFrame = CFrame.new(pos + Vector3.new(0, 0.65, 0)),
        Color = ironColor,
        Material = Enum.Material.CorrodedMetal,
        Parent = model,
    })
    makePart({
        Name = "IronMidBar",
        Size = Vector3.new(5.5, 0.35, 0.54),
        CFrame = CFrame.new(pos + Vector3.new(0, 5.7, 0)),
        Color = ironColor,
        Material = Enum.Material.CorrodedMetal,
        Parent = model,
    })

    -- Vidro sujo + 3 grades na janela de espiar
    local glass = makePart({
        Name = "WindowGlass",
        Size = Vector3.new(2.2, 1.8, 0.14),
        CFrame = CFrame.new(pos + Vector3.new(0, 6.7, 0)),
        Color = Color3.fromRGB(110, 130, 120),
        Material = Enum.Material.Glass,
        Transparency = 0.65,
        CanCollide = false,
        Parent = model,
    })
    glass:SetAttribute("NoCollide", true)
    for _, bx in { -0.6, 0, 0.6 } do
        local bar = makePart({
            Name = "WindowBar",
            Size = Vector3.new(0.12, 1.8, 0.24),
            CFrame = CFrame.new(pos + Vector3.new(bx, 6.7, 0)),
            Color = Color3.fromRGB(36, 38, 40),
            Material = Enum.Material.Metal,
            CanCollide = false,
            Parent = model,
        })
        bar:SetAttribute("NoCollide", true)
    end

    -- Maçaneta metálica dos dois lados
    for _, zOff in { -0.38, 0.38 } do
        local handle = makePart({
            Name = "Handle",
            Size = Vector3.new(0.85, 0.18, 0.22),
            CFrame = CFrame.new(pos + Vector3.new(2.05, 4.1, zOff)),
            Color = Color3.fromRGB(145, 138, 122),
            Material = Enum.Material.Metal,
            CanCollide = false,
            Parent = model,
        })
        handle:SetAttribute("NoCollide", true)
    end

    local navMod = Instance.new("PathfindingModifier")
    navMod.Label = "HorrorDoor"
    navMod.PassThrough = true
    navMod.Parent = lowerLeaf

    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = "Abrir Porta"
    prompt.ObjectText = "Porta Reforçada"
    prompt.MaxActivationDistance = 9.0
    prompt.RequiresLineOfSight = false
    prompt.Parent = lowerLeaf

    model:SetAttribute("OpenAngle", openAngle or 95)
    CollectionService:AddTag(model, "HorrorDoor")
end

-- === ARMÁRIO METÁLICO DETALHADO COM FRESTAS PARA ESPIAR ===
local function buildLocker(name: string, cf: CFrame)
    local model = Instance.new("Model")
    model.Name = name
    model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    model.Parent = mapFolder

    local metalColor = Color3.fromRGB(54, 68, 66)
    local trimColor = Color3.fromRGB(38, 48, 46)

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
        Color = trimColor,
        Material = Enum.Material.Metal,
        Parent = model,
    })
    -- Porta dividida com frestas reais na altura dos olhos (Y 4.7 a 5.9)
    local frontDoor = makePart({
        Name = "LockerDoorLow",
        Size = Vector3.new(3.2, 4.6, 0.2),
        CFrame = cf * CFrame.new(0, 2.3, -1.5),
        Color = Color3.fromRGB(46, 58, 56),
        Material = Enum.Material.Metal,
        Parent = model,
    })
    makePart({
        Name = "LockerDoorTop",
        Size = Vector3.new(3.2, 1.9, 0.2),
        CFrame = cf * CFrame.new(0, 6.95, -1.5),
        Color = Color3.fromRGB(46, 58, 56),
        Material = Enum.Material.Metal,
        Parent = model,
    })
    for slatIdx = 0, 3 do
        makePart({
            Name = "VentSlat_" .. tostring(slatIdx),
            Size = Vector3.new(3.0, 0.12, 0.22),
            CFrame = cf * CFrame.new(0, 4.85 + slatIdx * 0.30, -1.5),
            Color = trimColor,
            Material = Enum.Material.Metal,
            CanCollide = false,
            Parent = model,
        })
    end
    makePart({
        Name = "LockerHandle",
        Size = Vector3.new(0.22, 0.75, 0.28),
        CFrame = cf * CFrame.new(1.25, 4.1, -1.66),
        Color = Color3.fromRGB(140, 138, 130),
        Material = Enum.Material.Metal,
        CanCollide = false,
        Parent = model,
    })
    model.PrimaryPart = backWall

    local camPart = makePart({
        Name = "LockerCam",
        Size = Vector3.new(0.5, 0.5, 0.5),
        CFrame = cf * CFrame.new(0, 5.25, -1.0),
        Transparency = 1,
        CanCollide = false,
        Parent = model,
    })
    camPart.CanQuery = false

    local exitPart = makePart({
        Name = "ExitPart",
        Size = Vector3.new(2, 0.5, 2),
        CFrame = cf * CFrame.new(0, 1, -3.5),
        Transparency = 1,
        CanCollide = false,
        Parent = model,
    })
    exitPart.CanQuery = false

    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = "Esconder no Armário"
    prompt.ObjectText = "Armário Metálico"
    prompt.MaxActivationDistance = 7.5
    prompt.Parent = frontDoor

    CollectionService:AddTag(model, "HidingSpot")
end

-- === ITENS 3D DETALHADOS (FUSÍVEL INDUSTRIAL DE VIDRO/COBRE + PILHA CILÍNDRICA + ÍCONE) ===
local function addItemBadge(parent: BasePart, title: string, color: Color3)
    local bb = Instance.new("BillboardGui")
    bb.Size = UDim2.fromOffset(120, 28)
    bb.StudsOffset = Vector3.new(0, 1.5, 0)
    bb.MaxDistance = 26
    bb.AlwaysOnTop = false
    bb.Parent = parent

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.fromScale(1, 1)
    lbl.BackgroundColor3 = Color3.fromRGB(12, 16, 16)
    lbl.BackgroundTransparency = 0.35
    lbl.Font = Enum.Font.Code
    lbl.TextSize = 13
    lbl.TextColor3 = color
    lbl.Text = title
    lbl.Parent = bb
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 4)
    corner.Parent = lbl
end

local function buildFuseItem(name: string, pos: Vector3)
    local model = Instance.new("Model")
    model.Name = name
    model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    model.Parent = mapFolder

    local core = makePart({
        Name = "FuseCore",
        Size = Vector3.new(1.1, 0.38, 0.38),
        CFrame = CFrame.new(pos),
        Color = Color3.fromRGB(255, 185, 55),
        Material = Enum.Material.Neon,
        Shape = Enum.PartType.Cylinder,
        Parent = model,
    })
    model.PrimaryPart = core

    makePart({
        Name = "GlassTube",
        Size = Vector3.new(1.25, 0.62, 0.62),
        CFrame = CFrame.new(pos),
        Color = Color3.fromRGB(220, 235, 240),
        Material = Enum.Material.Glass,
        Transparency = 0.55,
        Shape = Enum.PartType.Cylinder,
        CanCollide = false,
        Parent = model,
    })
    makePart({
        Name = "BrassCapL",
        Size = Vector3.new(0.32, 0.68, 0.68),
        CFrame = CFrame.new(pos + Vector3.new(-0.72, 0, 0)),
        Color = Color3.fromRGB(190, 145, 65),
        Material = Enum.Material.Metal,
        Shape = Enum.PartType.Cylinder,
        CanCollide = false,
        Parent = model,
    })
    makePart({
        Name = "BrassCapR",
        Size = Vector3.new(0.32, 0.68, 0.68),
        CFrame = CFrame.new(pos + Vector3.new(0.72, 0, 0)),
        Color = Color3.fromRGB(190, 145, 65),
        Material = Enum.Material.Metal,
        Shape = Enum.PartType.Cylinder,
        CanCollide = false,
        Parent = model,
    })

    local glow = Instance.new("PointLight")
    glow.Color = Color3.fromRGB(255, 190, 70)
    glow.Brightness = 0.85
    glow.Range = 11
    glow.Shadows = false
    glow.Parent = core

    addItemBadge(core, "⚡ FUSÍVEL", Color3.fromRGB(255, 210, 95))

    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = "Pegar Fusível"
    prompt.ObjectText = "Fusível Industrial"
    prompt.HoldDuration = 1.0
    prompt.MaxActivationDistance = 8.5
    prompt.Parent = core

    CollectionService:AddTag(model, "ObjectiveFuse")
end

local function buildBatteryItem(name: string, pos: Vector3)
    local model = Instance.new("Model")
    model.Name = name
    model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    model.Parent = mapFolder

    local body = makePart({
        Name = "BatteryBody",
        Size = Vector3.new(0.95, 0.48, 0.48),
        CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)),
        Color = Color3.fromRGB(28, 32, 34),
        Material = Enum.Material.Metal,
        Shape = Enum.PartType.Cylinder,
        Parent = model,
    })
    model.PrimaryPart = body

    makePart({
        Name = "ChargeBand",
        Size = Vector3.new(0.24, 0.50, 0.50),
        CFrame = CFrame.new(pos + Vector3.new(0, 0.16, 0)) * CFrame.Angles(0, 0, math.rad(90)),
        Color = Color3.fromRGB(70, 240, 120),
        Material = Enum.Material.Neon,
        Shape = Enum.PartType.Cylinder,
        CanCollide = false,
        Parent = model,
    })
    makePart({
        Name = "CopperCap",
        Size = Vector3.new(0.22, 0.46, 0.46),
        CFrame = CFrame.new(pos + Vector3.new(0, 0.44, 0)) * CFrame.Angles(0, 0, math.rad(90)),
        Color = Color3.fromRGB(195, 130, 58),
        Material = Enum.Material.Metal,
        Shape = Enum.PartType.Cylinder,
        CanCollide = false,
        Parent = model,
    })
    makePart({
        Name = "PositiveTip",
        Size = Vector3.new(0.14, 0.22, 0.22),
        CFrame = CFrame.new(pos + Vector3.new(0, 0.58, 0)) * CFrame.Angles(0, 0, math.rad(90)),
        Color = Color3.fromRGB(215, 215, 210),
        Material = Enum.Material.Metal,
        Shape = Enum.PartType.Cylinder,
        CanCollide = false,
        Parent = model,
    })

    local glow = Instance.new("PointLight")
    glow.Color = Color3.fromRGB(80, 235, 130)
    glow.Brightness = 0.6
    glow.Range = 8
    glow.Shadows = false
    glow.Parent = body

    addItemBadge(body, "🔋 PILHA NV", Color3.fromRGB(110, 245, 150))

    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = "Pegar Pilha"
    prompt.ObjectText = "Pilha da Filmadora"
    prompt.HoldDuration = 0
    prompt.MaxActivationDistance = 8.5
    prompt.Parent = body

    CollectionService:AddTag(model, "BatteryPickup")
end

-- === LÂMPADAS DE TETO (COM OPCIONAL DE PISCAR PARA SUSPENSE) ===
local function addLamp(
    name: string,
    pos: Vector3,
    color: Color3,
    brightness: number,
    range: number,
    castShadows: boolean,
    flicker: boolean?
)
    local lamp = makePart({
        Name = name,
        Size = Vector3.new(3.4, 0.35, 1.0),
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
    if flicker then
        CollectionService:AddTag(lamp, "FlickerLamp")
    end
end

-- =========================================================================
-- ANDAR 0 — TÉRREO (RECEPÇÃO, CORREDOR PRINCIPAL, CELAS, ENFERMARIA, REFEITÓRIO, SAÍDA)
-- =========================================================================
-- Corredor Principal (Z: -10 a +10) com 6 vãos de porta acessíveis (0 salas inúteis!)
wallX("G_SpineN1", Y_GROUND, -86, -48, -10)
wallX("G_SpineN2", Y_GROUND, -42, 16, -10)
wallX("G_SpineN3", Y_GROUND, 22, 82, -10)
wallX("G_SpineN4", Y_GROUND, 88, 110, -10)
addDoorHeader("G_HdrN1", Y_GROUND, -45, -10, 6, "BLOCO DE CELAS")
addDoorHeader("G_HdrN2", Y_GROUND, 19, -10, 6, "ENFERMARIA")
addDoorHeader("G_HdrN3", Y_GROUND, 85, -10, 6, "ESCADA SUBSOLO")

wallX("G_SpineS1", Y_GROUND, -86, -48, 10)
wallX("G_SpineS2", Y_GROUND, -42, 16, 10)
wallX("G_SpineS3", Y_GROUND, 22, 82, 10)
wallX("G_SpineS4", Y_GROUND, 88, 110, 10)
addDoorHeader("G_HdrS1", Y_GROUND, -45, 10, 6, "REFEITÓRIO")
addDoorHeader("G_HdrS2", Y_GROUND, 19, 10, 6, "SALA DE TRIAGEM")
addDoorHeader("G_HdrS3", Y_GROUND, 85, 10, 6, "ESCADA SUPERIOR")

-- Divisórias internas do Térreo (todas as salas ligam às escadas!)
wallZ("G_DivN1", Y_GROUND, -46, -10, -12)
wallZ("G_DivN2", Y_GROUND, -46, -10, 52)
wallZ("G_DivS1", Y_GROUND, 10, 46, -12)
wallZ("G_DivS2", Y_GROUND, 10, 46, 52)

-- Pilastras e balcão da Recepção (X: -110 a -86)
makePart({
    Name = "ReceptionDesk",
    Size = Vector3.new(3.5, 3.6, 18),
    CFrame = CFrame.new(-94, Y_GROUND + 2.3, -18),
    Color = Color3.fromRGB(64, 52, 44),
    Material = Enum.Material.Wood,
    Parent = mapFolder,
})
addSign(
    mapFolder,
    "ALA B — ENCONTRE 3 FUSÍVEIS E LIGUE O GERADOR NO SUBSOLO",
    CFrame.new(-86, Y_GROUND + 10.2, 0) * CFrame.Angles(0, math.rad(90), 0),
    Vector3.new(15, 1.4, 0.35),
    Color3.fromRGB(255, 215, 120)
)

for _, px in { -70, -26, 2, 38, 70 } do
    for _, pz in { -9.2, 9.2 } do
        makePart({
            Name = "G_Pillar",
            Size = Vector3.new(1.4, FLOOR_H - 1, 1.4),
            CFrame = CFrame.new(px, Y_GROUND + FLOOR_H / 2, pz),
            Color = COLOR_TRIM,
            Parent = mapFolder,
        })
    end
end

-- Portas detalhadas do Térreo
buildDetailedDoor("Door_G_Cells", Vector3.new(-45, Y_GROUND + 0.5, -10), 95)
buildDetailedDoor("Door_G_Infirmary", Vector3.new(19, Y_GROUND + 0.5, -10), 95)
buildDetailedDoor("Door_G_Cafeteria", Vector3.new(-45, Y_GROUND + 0.5, 10), -95)
buildDetailedDoor("Door_G_Triage", Vector3.new(19, Y_GROUND + 0.5, 10), -95)

-- Props do Térreo: Celas (NW), Enfermaria (NC), Refeitório (SW), Triagem (SC)
for _, cellX in { -72, -46 } do
    wallZ("CellWall", Y_GROUND, -44, -28, cellX, COLOR_TRIM)
end
for b = 0, 5 do
    makePart({
        Name = "CellBar",
        Size = Vector3.new(0.24, FLOOR_H - 1, 0.24),
        CFrame = CFrame.new(-72 + b * 1.4, Y_GROUND + FLOOR_H / 2, -28),
        Color = Color3.fromRGB(48, 52, 54),
        Material = Enum.Material.Metal,
        Parent = mapFolder,
    })
end
for _, bx in { 0, 14, 34 } do
    makePart({
        Name = "HospitalBed",
        Size = Vector3.new(4.2, 2.4, 8.2),
        CFrame = CFrame.new(bx, Y_GROUND + 1.7, -28),
        Color = Color3.fromRGB(132, 140, 136),
        Material = Enum.Material.Metal,
        Parent = mapFolder,
    })
end
for _, tz in { 22, 36 } do
    makePart({
        Name = "CafeteriaTable",
        Size = Vector3.new(14, 2.8, 4.2),
        CFrame = CFrame.new(-62, Y_GROUND + 1.9, tz),
        Color = Color3.fromRGB(82, 72, 62),
        Material = Enum.Material.Wood,
        Parent = mapFolder,
    })
end
makePart({
    Name = "TriageDesk",
    Size = Vector3.new(10, 3.0, 3.5),
    CFrame = CFrame.new(20, Y_GROUND + 2.0, 30),
    Color = Color3.fromRGB(98, 112, 110),
    Material = Enum.Material.Metal,
    Parent = mapFolder,
})

-- Armários no Térreo
buildLocker("Locker_G_Cells", CFrame.new(-15, Y_GROUND + 0.5, -24) * CFrame.Angles(0, math.rad(-90), 0))
buildLocker("Locker_G_Infirmary", CFrame.new(48, Y_GROUND + 0.5, -24) * CFrame.Angles(0, math.rad(-90), 0))
buildLocker("Locker_G_Cafeteria", CFrame.new(-15, Y_GROUND + 0.5, 26) * CFrame.Angles(0, math.rad(-90), 0))

-- Spawn invisível dos jogadores na Recepção (sem placa branca no chão)
local spawnLoc = Instance.new("SpawnLocation")
spawnLoc.Name = "MatchSpawn"
spawnLoc.Size = Vector3.new(10, 0.5, 10)
spawnLoc.CFrame = CFrame.new(-100, Y_GROUND + 0.75, 0) * CFrame.Angles(0, math.rad(-90), 0)
spawnLoc.Anchored = true
spawnLoc.CanCollide = false
spawnLoc.Transparency = 1
spawnLoc.Neutral = true
for _, child in spawnLoc:GetChildren() do
    if child:IsA("Decal") then
        child:Destroy()
    end
end
spawnLoc.Parent = mapFolder

-- Portão Blindado de Saída (Leste do Térreo)
local exitGate = makePart({
    Name = "ExitGateDoor",
    Size = Vector3.new(1.4, 11, 14),
    CFrame = CFrame.new(108.5, Y_GROUND + 6.0, 0),
    Color = Color3.fromRGB(48, 76, 56),
    Material = Enum.Material.Metal,
    Parent = mapFolder,
})
addSign(
    mapFolder,
    "PORTÃO BLINDADO DE SAÍDA",
    CFrame.new(107.6, Y_GROUND + 11.4, 0) * CFrame.Angles(0, math.rad(90), 0),
    Vector3.new(10, 1.3, 0.3),
    Color3.fromRGB(255, 110, 95)
)
local exitPrompt = Instance.new("ProximityPrompt")
exitPrompt.ActionText = "Sem Energia (Ligue o Gerador no Subsolo)"
exitPrompt.ObjectText = "Portão Blindado de Saída"
exitPrompt.HoldDuration = 2.0
exitPrompt.Enabled = false
exitPrompt.MaxActivationDistance = 9.5
exitPrompt.Parent = exitGate
CollectionService:AddTag(exitGate, "ExitGate")

-- =========================================================================
-- ANDAR -1 — SUBSOLO (CALDEIRAS, GERADOR PRINCIPAL E DEPÓSITO)
-- =========================================================================
wallX("B_WallC1", Y_BASEMENT, -110, -28, 12, COLOR_TRIM)
wallX("B_WallC2", Y_BASEMENT, -20, 28, 12, COLOR_TRIM)
wallX("B_WallC3", Y_BASEMENT, 36, 110, 12, COLOR_TRIM)
addDoorHeader("B_Hdr1", Y_BASEMENT, -24, 12, 8, "SALA DO GERADOR")
addDoorHeader("B_Hdr2", Y_BASEMENT, 32, 12, 8, "CALDEIRAS")

-- Tubulações industriais no teto do subsolo
for _, pipeZ in { -22, 0, 26 } do
    makePart({
        Name = "BasementPipe",
        Size = Vector3.new(180, 1.2, 1.2),
        CFrame = CFrame.new(0, Y_BASEMENT + 11.8, pipeZ),
        Color = Color3.fromRGB(74, 58, 48),
        Material = Enum.Material.CorrodedMetal,
        Shape = Enum.PartType.Cylinder,
        Parent = mapFolder,
    })
end

-- Gerador Principal detalhado com 3 LEDs que acendem verde ao instalar cada fusível!
local genModel = Instance.new("Model")
genModel.Name = "MainGenerator"
genModel.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
genModel.Parent = mapFolder

local genBody = makePart({
    Name = "GeneratorBody",
    Size = Vector3.new(8.5, 5.2, 4.8),
    CFrame = CFrame.new(-24, Y_BASEMENT + 3.1, 36),
    Color = Color3.fromRGB(108, 48, 38),
    Material = Enum.Material.DiamondPlate,
    Parent = genModel,
})
genModel.PrimaryPart = genBody
makePart({
    Name = "GenFrame",
    Size = Vector3.new(9.0, 0.6, 5.2),
    CFrame = CFrame.new(-24, Y_BASEMENT + 0.8, 36),
    Color = Color3.fromRGB(36, 38, 40),
    Material = Enum.Material.Metal,
    Parent = genModel,
})
makePart({
    Name = "GenExhaust1",
    Size = Vector3.new(0.7, 5.5, 0.7),
    CFrame = CFrame.new(-27.2, Y_BASEMENT + 7.2, 36),
    Color = Color3.fromRGB(58, 52, 48),
    Material = Enum.Material.CorrodedMetal,
    Parent = genModel,
})
makePart({
    Name = "GenExhaust2",
    Size = Vector3.new(0.7, 5.5, 0.7),
    CFrame = CFrame.new(-25.6, Y_BASEMENT + 7.2, 36),
    Color = Color3.fromRGB(58, 52, 48),
    Material = Enum.Material.CorrodedMetal,
    Parent = genModel,
})
-- Console de fusíveis com 3 LEDs vermelhos (viram verdes ao instalar cada fusível!)
makePart({
    Name = "FuseConsole",
    Size = Vector3.new(3.4, 1.8, 0.6),
    CFrame = CFrame.new(-24, Y_BASEMENT + 4.2, 33.4),
    Color = Color3.fromRGB(28, 32, 34),
    Material = Enum.Material.Metal,
    Parent = genModel,
})
for ledIdx = 1, 3 do
    makePart({
        Name = "FuseLED_" .. tostring(ledIdx),
        Size = Vector3.new(0.55, 0.55, 0.25),
        CFrame = CFrame.new(-25.1 + (ledIdx - 1) * 1.1, Y_BASEMENT + 4.3, 33.05),
        Color = Color3.fromRGB(235, 55, 45),
        Material = Enum.Material.Neon,
        Parent = genModel,
    })
end
addItemBadge(genBody, "⚙ GERADOR PRINCIPAL (0/3)", Color3.fromRGB(255, 130, 95))

local genPrompt = Instance.new("ProximityPrompt")
genPrompt.ActionText = "Instalar Fusível no Gerador"
genPrompt.ObjectText = "Gerador Principal"
genPrompt.HoldDuration = 3.5
genPrompt.MaxActivationDistance = 10.0
genPrompt.Parent = genBody
CollectionService:AddTag(genModel, "Generator")

buildLocker("Locker_B_Gen", CFrame.new(-58, Y_BASEMENT + 0.5, 54))
buildLocker("Locker_B_Boiler", CFrame.new(72, Y_BASEMENT + 0.5, 54))

-- =========================================================================
-- ANDAR +1 — ANDAR SUPERIOR (ARQUIVOS, DIRETORIA E OBSERVAÇÃO)
-- =========================================================================
wallX("U_HallN1", Y_UPPER, -110, -44, -10)
wallX("U_HallN2", Y_UPPER, -38, 32, -10)
wallX("U_HallN3", Y_UPPER, 38, 110, -10)
addDoorHeader("U_HdrN1", Y_UPPER, -41, -10, 6, "SALA DO DIRETOR")
addDoorHeader("U_HdrN2", Y_UPPER, 35, -10, 6, "ARQUIVOS PSIQUIÁTRICOS")
wallZ("U_DivN", Y_UPPER, -60, -10, 0)

buildDetailedDoor("Door_U_Director", Vector3.new(-41, Y_UPPER + 0.5, -10), 95)
buildDetailedDoor("Door_U_Archives", Vector3.new(35, Y_UPPER + 0.5, -10), 95)

-- Estantes nos Arquivos (Andar Superior NE) e mesa na Diretoria (NW)
for _, sx in { 22, 42, 62, 82 } do
    makePart({
        Name = "ArchiveShelf",
        Size = Vector3.new(2.4, 8.8, 24),
        CFrame = CFrame.new(sx, Y_UPPER + 4.9, -34),
        Color = Color3.fromRGB(58, 62, 58),
        Material = Enum.Material.Metal,
        Parent = mapFolder,
    })
end
makePart({
    Name = "DirectorDesk",
    Size = Vector3.new(12, 3.2, 5.0),
    CFrame = CFrame.new(-56, Y_UPPER + 2.1, -38),
    Color = Color3.fromRGB(78, 54, 40),
    Material = Enum.Material.Wood,
    Parent = mapFolder,
})

buildLocker("Locker_U_Director", CFrame.new(-104, Y_UPPER + 0.5, -36) * CFrame.Angles(0, math.rad(90), 0))
buildLocker("Locker_U_Archives", CFrame.new(104, Y_UPPER + 0.5, -36) * CFrame.Angles(0, math.rad(-90), 0))

-- === 3 FUSÍVEIS (1 EM CADA ANDAR!) + 6 PILHAS EXTRAS ===
buildFuseItem("Fuse_1_Ground_Cells", Vector3.new(-62, Y_GROUND + 1.4, -38))
buildFuseItem("Fuse_2_Upper_Archives", Vector3.new(72, Y_UPPER + 1.4, -36))
buildFuseItem("Fuse_3_Basement_Boilers", Vector3.new(68, Y_BASEMENT + 1.4, 34))

buildBatteryItem("Battery_1_Reception", Vector3.new(-94, Y_GROUND + 4.6, -16))
buildBatteryItem("Battery_2_Infirmary", Vector3.new(14, Y_GROUND + 3.4, -28))
buildBatteryItem("Battery_3_Cafeteria", Vector3.new(-62, Y_GROUND + 3.8, 22))
buildBatteryItem("Battery_4_UpperHall", Vector3.new(-56, Y_UPPER + 4.2, -38))
buildBatteryItem("Battery_5_BasementW", Vector3.new(-64, Y_BASEMENT + 1.2, -16))
buildBatteryItem("Battery_6_BasementE", Vector3.new(18, Y_BASEMENT + 1.2, 34))

-- === ILUMINAÇÃO DOS 3 ANDARES (COM LÂMPADAS PISCANDO + ORÇAMENTO SEGURO DE SOMBRAS) ===
-- Térreo
addLamp(
    "Lamp_Reception",
    Vector3.new(-96, Y_GROUND + FLOOR_H - 0.8, 0),
    Color3.fromRGB(205, 225, 210),
    1.8,
    36,
    true,
    false
)
addLamp(
    "Lamp_Spine1",
    Vector3.new(-46, Y_GROUND + FLOOR_H - 0.8, 0),
    Color3.fromRGB(185, 215, 195),
    1.6,
    36,
    true,
    true
)
addLamp(
    "Lamp_Spine2",
    Vector3.new(18, Y_GROUND + FLOOR_H - 0.8, 0),
    Color3.fromRGB(185, 215, 195),
    1.5,
    36,
    true,
    false
)
addLamp(
    "Lamp_Spine3",
    Vector3.new(72, Y_GROUND + FLOOR_H - 0.8, 0),
    Color3.fromRGB(185, 215, 195),
    1.6,
    36,
    true,
    true
)
addLamp(
    "Lamp_ExitRed",
    Vector3.new(102, Y_GROUND + FLOOR_H - 0.8, 0),
    Color3.fromRGB(235, 70, 60),
    1.9,
    32,
    true,
    false
)
addLamp(
    "Fill_G_Cells",
    Vector3.new(-48, Y_GROUND + FLOOR_H - 0.8, -30),
    Color3.fromRGB(150, 175, 165),
    0.9,
    44,
    false,
    false
)
addLamp(
    "Fill_G_Infirmary",
    Vector3.new(20, Y_GROUND + FLOOR_H - 0.8, -30),
    Color3.fromRGB(175, 225, 205),
    1.0,
    44,
    false,
    true
)
addLamp(
    "Fill_G_Cafeteria",
    Vector3.new(-52, Y_GROUND + FLOOR_H - 0.8, 30),
    Color3.fromRGB(175, 180, 165),
    0.9,
    44,
    false,
    false
)
addLamp(
    "Fill_G_Triage",
    Vector3.new(22, Y_GROUND + FLOOR_H - 0.8, 30),
    Color3.fromRGB(165, 185, 185),
    0.9,
    44,
    false,
    false
)

-- Subsolo (vermelho industrial opressivo)
addLamp(
    "Lamp_B_Generator",
    Vector3.new(-24, Y_BASEMENT + FLOOR_H - 0.8, 34),
    Color3.fromRGB(245, 95, 70),
    1.8,
    42,
    true,
    true
)
addLamp(
    "Fill_B_HallW",
    Vector3.new(-52, Y_BASEMENT + FLOOR_H - 0.8, -14),
    Color3.fromRGB(185, 115, 95),
    0.9,
    46,
    false,
    false
)
addLamp(
    "Fill_B_HallE",
    Vector3.new(48, Y_BASEMENT + FLOOR_H - 0.8, -14),
    Color3.fromRGB(185, 115, 95),
    0.9,
    46,
    false,
    true
)
addLamp(
    "Fill_B_Boilers",
    Vector3.new(58, Y_BASEMENT + FLOOR_H - 0.8, 34),
    Color3.fromRGB(215, 125, 85),
    0.95,
    46,
    false,
    false
)

-- Andar Superior (frio / hospitalar)
addLamp(
    "Lamp_U_HallC",
    Vector3.new(0, Y_UPPER + FLOOR_H - 0.8, 12),
    Color3.fromRGB(185, 210, 225),
    1.6,
    42,
    true,
    true
)
addLamp(
    "Fill_U_Director",
    Vector3.new(-52, Y_UPPER + FLOOR_H - 0.8, -34),
    Color3.fromRGB(195, 185, 155),
    0.95,
    46,
    false,
    false
)
addLamp(
    "Fill_U_Archives",
    Vector3.new(56, Y_UPPER + FLOOR_H - 0.8, -34),
    Color3.fromRGB(160, 185, 180),
    0.9,
    46,
    false,
    true
)
addLamp(
    "Fill_U_SouthW",
    Vector3.new(-54, Y_UPPER + FLOOR_H - 0.8, 34),
    Color3.fromRGB(160, 175, 185),
    0.85,
    44,
    false,
    false
)
addLamp(
    "Fill_U_SouthE",
    Vector3.new(54, Y_UPPER + FLOOR_H - 0.8, 34),
    Color3.fromRGB(160, 175, 185),
    0.85,
    44,
    false,
    false
)

-- === 14 NÓS DE PATRULHA NOS 3 ANDARES (O GORDÃO CAÇA SUBINDO E DESCENDO ESCADAS!) ===
local patrolPositions = {
    -- Térreo
    Vector3.new(56, Y_GROUND + 1.5, 0),
    Vector3.new(18, Y_GROUND + 1.5, 0),
    Vector3.new(-44, Y_GROUND + 1.5, 0),
    Vector3.new(-45, Y_GROUND + 1.5, -24),
    Vector3.new(19, Y_GROUND + 1.5, -26),
    Vector3.new(-45, Y_GROUND + 1.5, 26),
    -- Subsolo
    Vector3.new(-30, Y_BASEMENT + 1.5, -18),
    Vector3.new(-24, Y_BASEMENT + 1.5, 24),
    Vector3.new(44, Y_BASEMENT + 1.5, 24),
    Vector3.new(34, Y_BASEMENT + 1.5, -18),
    -- Andar Superior
    Vector3.new(-38, Y_UPPER + 1.5, 16),
    Vector3.new(-42, Y_UPPER + 1.5, -28),
    Vector3.new(35, Y_UPPER + 1.5, -26),
    Vector3.new(38, Y_UPPER + 1.5, 16),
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

-- =========================================================================
-- 7. RIG ESCULPIDO ORGÂNICO DO GORDÃO ("BruteV3" — SEM APARÊNCIA QUADRADONA!)
-- =========================================================================
local oldStalker = workspace:FindFirstChild("Stalker")
if oldStalker then
    oldStalker:Destroy()
end

local stalker = Instance.new("Model")
stalker.Name = "Stalker"
stalker.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
stalker:SetAttribute("StalkerRigVersion", "BruteV3")
stalker.Parent = workspace

local hrp = makePart({
    Name = "HumanoidRootPart",
    Size = Vector3.new(2.8, 3.0, 2.0),
    CFrame = CFrame.new(54, Y_GROUND + 5.4, 0) * CFrame.Angles(0, math.rad(90), 0),
    Transparency = 1,
    Anchored = false,
    CanCollide = true,
    Parent = stalker,
})
stalker.PrimaryPart = hrp

local skinPale = Color3.fromRGB(178, 164, 150)
local skinBruise = Color3.fromRGB(142, 128, 118)
local scarBlood = Color3.fromRGB(108, 32, 30)
local pantsDark = Color3.fromRGB(36, 40, 42)
local pantsTorn = Color3.fromRGB(48, 52, 54)
local ironRust = Color3.fromRGB(68, 54, 46)
local ironDark = Color3.fromRGB(42, 36, 34)

local function makeSculptPart(
    name: string,
    size: Vector3,
    cf: CFrame,
    color: Color3,
    material: Enum.Material?,
    meshType: Enum.MeshType?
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
    p.Massless = true
    if meshType then
        addMesh(p, meshType)
    end
    return p
end

local function weldSculpt(
    parentPart: BasePart,
    name: string,
    size: Vector3,
    offset: CFrame,
    color: Color3,
    material: Enum.Material?,
    meshType: Enum.MeshType?
): Part
    local p = makeSculptPart(name, size, parentPart.CFrame * offset, color, material, meshType)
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

-- Pelve / Quadril arredondado (calça de manicômio + cinto)
local lowerTorso = makeSculptPart(
    "LowerTorso",
    Vector3.new(3.3, 1.55, 2.35),
    hrp.CFrame * CFrame.new(0, -1.0, 0),
    pantsDark,
    Enum.Material.Fabric,
    Enum.MeshType.Head
)
createMotor("RootJoint", hrp, lowerTorso, CFrame.new(0, -1.0, 0), CFrame.new(0, 0, 0))
weldSculpt(
    lowerTorso,
    "Belt",
    Vector3.new(3.38, 0.34, 2.42),
    CFrame.new(0, 0.56, 0),
    ironDark,
    Enum.Material.Leather,
    Enum.MeshType.Cylinder
)
weldSculpt(
    lowerTorso,
    "BeltBuckle",
    Vector3.new(0.56, 0.38, 0.22),
    CFrame.new(0, 0.56, -1.16),
    ironRust,
    Enum.Material.CorrodedMetal,
    nil
)

-- Tronco musculoso e barriga pesada ("Gordão" arredondado, nada quadradão!)
local upperTorso = makeSculptPart(
    "UpperTorso",
    Vector3.new(3.85, 2.65, 2.65),
    lowerTorso.CFrame * CFrame.new(0, 1.7, -0.08),
    skinPale,
    Enum.Material.Concrete,
    Enum.MeshType.Sphere
)
createMotor("Waist", lowerTorso, upperTorso, CFrame.new(0, 0.6, 0), CFrame.new(0, -1.1, 0.08))

-- Peitorais arredondados + barrigão + trapézio/corcunda enorme + ombros largos
weldSculpt(
    upperTorso,
    "PecLeft",
    Vector3.new(1.85, 1.35, 1.25),
    CFrame.new(-0.92, 0.52, -0.82),
    skinPale,
    Enum.Material.Concrete,
    Enum.MeshType.Sphere
)
weldSculpt(
    upperTorso,
    "PecRight",
    Vector3.new(1.85, 1.35, 1.25),
    CFrame.new(0.92, 0.52, -0.82),
    skinPale,
    Enum.Material.Concrete,
    Enum.MeshType.Sphere
)
weldSculpt(
    upperTorso,
    "HeavyBelly",
    Vector3.new(3.35, 1.75, 2.25),
    CFrame.new(0, -0.58, -0.52),
    skinPale,
    Enum.Material.Concrete,
    Enum.MeshType.Sphere
)
weldSculpt(
    upperTorso,
    "TrapsHunch",
    Vector3.new(3.45, 1.65, 2.45),
    CFrame.new(0, 1.18, 0.26),
    skinPale,
    Enum.Material.Concrete,
    Enum.MeshType.Sphere
)
weldSculpt(
    upperTorso,
    "BackMuscle",
    Vector3.new(3.1, 2.1, 1.5),
    CFrame.new(0, 0.35, 0.78),
    skinBruise,
    Enum.Material.Concrete,
    Enum.MeshType.Sphere
)
-- Cicatrizes finas e sutis seguindo a curvatura do peito
weldSculpt(
    upperTorso,
    "ScarChest1",
    Vector3.new(1.15, 0.07, 0.14),
    CFrame.new(-0.78, 0.58, -1.36) * CFrame.Angles(0, 0, math.rad(-26)),
    scarBlood,
    Enum.Material.SmoothPlastic,
    Enum.MeshType.Sphere
)
weldSculpt(
    upperTorso,
    "ScarChest2",
    Vector3.new(1.05, 0.07, 0.14),
    CFrame.new(0.84, 0.38, -1.36) * CFrame.Angles(0, 0, math.rad(32)),
    scarBlood,
    Enum.Material.SmoothPlastic,
    Enum.MeshType.Sphere
)

-- Cabeça orgânica arredondada (Head mesh) + crânio + maxilar + olhos brilhantes + dentes
local head = makeSculptPart(
    "Head",
    Vector3.new(1.75, 1.85, 1.78),
    upperTorso.CFrame * CFrame.new(0, 2.1, -0.32),
    skinPale,
    Enum.Material.Concrete,
    Enum.MeshType.Head
)
createMotor("Neck", upperTorso, head, CFrame.new(0, 1.32, -0.22), CFrame.new(0, -0.78, 0.1))

weldSculpt(
    head,
    "CraniumTop",
    Vector3.new(1.64, 1.1, 1.68),
    CFrame.new(0, 0.44, 0.02),
    skinPale,
    Enum.Material.Concrete,
    Enum.MeshType.Sphere
)
weldSculpt(
    head,
    "ThickNeck",
    Vector3.new(1.38, 0.9, 1.32),
    CFrame.new(0, -0.78, 0.15),
    skinBruise,
    Enum.Material.Concrete,
    Enum.MeshType.Sphere
)
weldSculpt(
    head,
    "BrowL",
    Vector3.new(0.75, 0.28, 0.45),
    CFrame.new(-0.34, 0.32, -0.74) * CFrame.Angles(0, 0, math.rad(-14)),
    skinBruise,
    Enum.Material.Concrete,
    Enum.MeshType.Sphere
)
weldSculpt(
    head,
    "BrowR",
    Vector3.new(0.75, 0.28, 0.45),
    CFrame.new(0.34, 0.32, -0.74) * CFrame.Angles(0, 0, math.rad(14)),
    skinBruise,
    Enum.Material.Concrete,
    Enum.MeshType.Sphere
)
weldSculpt(
    head,
    "JawBulge",
    Vector3.new(1.52, 0.68, 1.38),
    CFrame.new(0, -0.48, -0.18),
    skinPale,
    Enum.Material.Concrete,
    Enum.MeshType.Sphere
)
weldSculpt(
    head,
    "Nose",
    Vector3.new(0.28, 0.34, 0.34),
    CFrame.new(0, 0.04, -0.82),
    skinBruise,
    Enum.Material.Concrete,
    Enum.MeshType.Sphere
)

-- Olhos fundos e brilhantes no escuro
weldSculpt(
    head,
    "SocketL",
    Vector3.new(0.42, 0.28, 0.24),
    CFrame.new(-0.36, 0.14, -0.76),
    Color3.fromRGB(22, 16, 16),
    Enum.Material.SmoothPlastic,
    Enum.MeshType.Sphere
)
weldSculpt(
    head,
    "SocketR",
    Vector3.new(0.42, 0.28, 0.24),
    CFrame.new(0.36, 0.14, -0.76),
    Color3.fromRGB(22, 16, 16),
    Enum.Material.SmoothPlastic,
    Enum.MeshType.Sphere
)
local eyeL = weldSculpt(
    head,
    "EyeL",
    Vector3.new(0.18, 0.12, 0.12),
    CFrame.new(-0.36, 0.14, -0.85),
    Color3.fromRGB(235, 248, 240),
    Enum.Material.Neon,
    Enum.MeshType.Sphere
)
weldSculpt(
    head,
    "EyeR",
    Vector3.new(0.18, 0.12, 0.12),
    CFrame.new(0.36, 0.14, -0.85),
    Color3.fromRGB(235, 248, 240),
    Enum.Material.Neon,
    Enum.MeshType.Sphere
)

local eyeGlow = Instance.new("PointLight")
eyeGlow.Name = "EyeEerieGlow"
eyeGlow.Color = Color3.fromRGB(205, 235, 215)
eyeGlow.Brightness = 0.55
eyeGlow.Range = 6.5
eyeGlow.Shadows = false
eyeGlow.Parent = eyeL

-- Boca aberta rosnando + dentes
weldSculpt(
    head,
    "Mouth",
    Vector3.new(0.82, 0.38, 0.32),
    CFrame.new(0, -0.34, -0.74),
    Color3.fromRGB(32, 10, 10),
    Enum.Material.SmoothPlastic,
    Enum.MeshType.Sphere
)
for t = -2, 2 do
    weldSculpt(
        head,
        "ToothU_" .. tostring(t),
        Vector3.new(0.12, 0.14, 0.10),
        CFrame.new(t * 0.14, -0.22, -0.84),
        Color3.fromRGB(215, 206, 184),
        Enum.Material.SmoothPlastic,
        Enum.MeshType.Sphere
    )
    weldSculpt(
        head,
        "ToothD_" .. tostring(t),
        Vector3.new(0.11, 0.12, 0.10),
        CFrame.new(t * 0.13, -0.44, -0.84),
        Color3.fromRGB(205, 195, 172),
        Enum.Material.SmoothPlastic,
        Enum.MeshType.Sphere
    )
end

-- Braços musculosos arredondados + mãos + algemas cilíndricas + correntes articuladas
for _, side in { -1, 1 } do
    local tag = if side == -1 then "Left" else "Right"

    local upperArm = makeSculptPart(
        tag .. "UpperArm",
        Vector3.new(1.58, 2.25, 1.58),
        upperTorso.CFrame * CFrame.new(side * 2.5, 0.35, -0.05),
        skinPale,
        Enum.Material.Concrete,
        Enum.MeshType.Sphere
    )
    createMotor(
        tag .. "Shoulder",
        upperTorso,
        upperArm,
        CFrame.new(side * 2.38, 0.85, -0.05) * CFrame.Angles(math.rad(-8), 0, math.rad(side * 8)),
        CFrame.new(0, 0.72, 0)
    )
    weldSculpt(
        upperArm,
        tag .. "Deltoid",
        Vector3.new(1.92, 1.65, 1.82),
        CFrame.new(side * 0.08, 0.58, 0),
        skinPale,
        Enum.Material.Concrete,
        Enum.MeshType.Sphere
    )

    local lowerArm = makeSculptPart(
        tag .. "LowerArm",
        Vector3.new(1.42, 2.05, 1.42),
        upperArm.CFrame * CFrame.new(0, -1.75, -0.15),
        skinPale,
        Enum.Material.Concrete,
        Enum.MeshType.Sphere
    )
    createMotor(
        tag .. "Elbow",
        upperArm,
        lowerArm,
        CFrame.new(0, -0.95, 0) * CFrame.Angles(math.rad(18), 0, 0),
        CFrame.new(0, 0.85, 0)
    )

    -- Punho arredondado e dedos curvados
    local hand = weldSculpt(
        lowerArm,
        tag .. "Hand",
        Vector3.new(1.25, 1.05, 1.25),
        CFrame.new(0, -1.25, -0.10),
        skinPale,
        Enum.Material.Concrete,
        Enum.MeshType.Sphere
    )
    weldSculpt(
        hand,
        tag .. "Thumb",
        Vector3.new(0.42, 0.65, 0.44),
        CFrame.new(-side * 0.52, -0.12, -0.38) * CFrame.Angles(math.rad(28), 0, math.rad(-side * 24)),
        skinBruise,
        Enum.Material.Concrete,
        Enum.MeshType.Sphere
    )
    for fingerIdx = 1, 3 do
        weldSculpt(
            hand,
            tag .. "Finger_" .. tostring(fingerIdx),
            Vector3.new(0.32, 0.68, 0.42),
            CFrame.new((fingerIdx - 2) * 0.34, -0.52, -0.18) * CFrame.Angles(math.rad(-26), 0, 0),
            skinBruise,
            Enum.Material.Concrete,
            Enum.MeshType.Sphere
        )
    end

    -- Algema cilíndrica enferrujada no pulso + elos curvos de corrente
    weldSculpt(
        lowerArm,
        tag .. "Shackle",
        Vector3.new(0.56, 1.56, 1.56),
        CFrame.new(0, -0.58, 0) * CFrame.Angles(0, 0, math.rad(90)),
        ironRust,
        Enum.Material.CorrodedMetal,
        Enum.MeshType.Cylinder
    )

    local chainRoot = makeSculptPart(
        tag .. "ChainRoot",
        Vector3.new(0.30, 0.56, 0.24),
        lowerArm.CFrame * CFrame.new(side * 0.78, -0.82, 0.1),
        ironRust,
        Enum.Material.CorrodedMetal,
        Enum.MeshType.Sphere
    )
    createMotor(
        tag .. "ChainJoint",
        lowerArm,
        chainRoot,
        CFrame.new(side * 0.78, -0.58, 0.05),
        CFrame.new(0, 0.26, 0)
    )
    for linkIdx = 1, 6 do
        weldSculpt(
            chainRoot,
            tag .. "ChainLink_" .. tostring(linkIdx),
            Vector3.new(0.30, 0.58, 0.22),
            CFrame.new(side * (0.07 * linkIdx), -linkIdx * 0.42, linkIdx * 0.14)
                * CFrame.Angles(math.rad(12), math.rad(if linkIdx % 2 == 0 then 90 else 0), 0),
            if linkIdx % 2 == 0 then ironRust else ironDark,
            Enum.Material.CorrodedMetal,
            Enum.MeshType.Sphere
        )
    end
end

-- Pernas arredondadas com calça rasgada e pés esculpidos
for _, side in { -1, 1 } do
    local tag = if side == -1 then "Left" else "Right"

    local upperLeg = makeSculptPart(
        tag .. "UpperLeg",
        Vector3.new(1.56, 1.85, 1.62),
        lowerTorso.CFrame * CFrame.new(side * 0.92, -1.22, 0),
        pantsDark,
        Enum.Material.Fabric,
        Enum.MeshType.Sphere
    )
    createMotor(tag .. "Hip", lowerTorso, upperLeg, CFrame.new(side * 0.92, -0.5, 0), CFrame.new(0, 0.72, 0))
    weldSculpt(
        upperLeg,
        tag .. "Knee",
        Vector3.new(1.05, 0.75, 0.72),
        CFrame.new(0, -0.74, -0.48),
        skinBruise,
        Enum.Material.Concrete,
        Enum.MeshType.Sphere
    )

    local lowerLeg = makeSculptPart(
        tag .. "LowerLeg",
        Vector3.new(1.42, 1.65, 1.46),
        upperLeg.CFrame * CFrame.new(0, -1.44, 0.05),
        pantsDark,
        Enum.Material.Fabric,
        Enum.MeshType.Sphere
    )
    createMotor(tag .. "Knee", upperLeg, lowerLeg, CFrame.new(0, -0.78, 0), CFrame.new(0, 0.66, -0.04))
    weldSculpt(
        lowerLeg,
        tag .. "Cuff",
        Vector3.new(1.48, 0.40, 1.50),
        CFrame.new(0, -0.46, 0),
        pantsTorn,
        Enum.Material.Fabric,
        Enum.MeshType.Head
    )
    weldSculpt(
        lowerLeg,
        tag .. "Foot",
        Vector3.new(1.28, 0.56, 1.84),
        CFrame.new(0, -0.98, -0.24),
        skinPale,
        Enum.Material.Concrete,
        Enum.MeshType.Sphere
    )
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
    "[Bootstrap] Manicômio 3 Andares (Subsolo + Térreo + Superior), Portas/Itens detalhados e Gordão esculpido (BruteV3) criados!"
)
