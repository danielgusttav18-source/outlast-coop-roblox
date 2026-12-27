--!strict
-- Execute via Command Bar (Ctrl+Enter / Correr) ou MCP execute_luau em datamodel_type = "Edit"

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local recording = ChangeHistoryService:TryBeginRecording(
    "BootstrapOutlastMountMassive",
    "Montar Mount Massive: Exterior chuvoso + Floresta + 4 Níveis Mobiliados + Gordão + Walrider"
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
    p.Color = props.Color or Color3.fromRGB(92, 98, 92)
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
        Color = Color3.fromRGB(22, 26, 26),
        Material = Enum.Material.Metal,
        CanCollide = false,
        Parent = parent,
    })
    for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
        local sg = Instance.new("SurfaceGui")
        sg.Face = face
        sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
        sg.PixelsPerStud = 34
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

local function addItemBadge(parent: BasePart, title: string, color: Color3, maxDist: number?)
    local bb = Instance.new("BillboardGui")
    bb.Size = UDim2.fromOffset(135, 28)
    bb.StudsOffset = Vector3.new(0, 1.7, 0)
    bb.MaxDistance = maxDist or 26
    bb.AlwaysOnTop = false
    bb.Parent = parent

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.fromScale(1, 1)
    lbl.BackgroundColor3 = Color3.fromRGB(12, 16, 16)
    lbl.BackgroundTransparency = 0.32
    lbl.Font = Enum.Font.Code
    lbl.TextSize = 13
    lbl.TextColor3 = color
    lbl.Text = title
    lbl.Parent = bb
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 4)
    corner.Parent = lbl
end

-- 1. Iluminação noturna chuvosa (sempre noite, opressiva mas legível com lanterna da câmera)
Lighting.ClockTime = 0
Lighting.Brightness = 0.45
Lighting.Ambient = Color3.fromRGB(24, 28, 30)
Lighting.OutdoorAmbient = Color3.fromRGB(20, 28, 34)
Lighting.GlobalShadows = true
Lighting.ShadowSoftness = 0.25
Lighting.EnvironmentDiffuseScale = 0.28
Lighting.EnvironmentSpecularScale = 0.9
Lighting.ExposureCompensation = 0.14

local oldAtm = Lighting:FindFirstChildOfClass("Atmosphere")
if oldAtm then
    oldAtm:Destroy()
end
local atm = Instance.new("Atmosphere")
atm.Density = 0.27
atm.Offset = 0.16
atm.Color = Color3.fromRGB(22, 30, 32)
atm.Decay = Color3.fromRGB(10, 14, 16)
atm.Haze = 1.25
atm.Glare = 0
atm.Parent = Lighting

-- 2. Limpa mapa antigo, Baseplate e SpawnLocation padrão do Studio
for _, oldName in { "OutlastGrayboxMap", "Baseplate", "SpawnLocation", "Stalker", "Walrider" } do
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
local Y_ATTIC = 28

local WALL_UPPER = Color3.fromRGB(116, 122, 112) -- reboco hospitalar velho
local WALL_WAINSCOT = Color3.fromRGB(58, 76, 68) -- azulejo verde-manicômio inferior
local WALL_TRIM = Color3.fromRGB(40, 48, 46)
local FLOOR_TILE_A = Color3.fromRGB(78, 84, 78)
local FLOOR_TILE_B = Color3.fromRGB(62, 68, 64)
local FLOOR_BASEMENT = Color3.fromRGB(44, 46, 48)

-- =========================================================================
-- PARTE A — EXTERIOR: FLORESTA VERDE, CHUVA NOTURNA, CARRO, PORTARIA E ACESSO AO PORÃO
-- =========================================================================
local exteriorFolder = Instance.new("Folder")
exteriorFolder.Name = "ExteriorGrounds"
exteriorFolder.Parent = mapFolder

-- Gramado verde noturno ao redor do manicômio (com recorte LIMPO na escada externa do Porão em X: -142..-110, Z: -60..-46!)
makePart({
    Name = "GrassWest_Far",
    Size = Vector3.new(118, 2, 260),
    CFrame = CFrame.new(-201, -0.5, 0),
    Color = Color3.fromRGB(34, 68, 36),
    Material = Enum.Material.Grass,
    Parent = exteriorFolder,
})
makePart({
    Name = "GrassWest_NearS",
    Size = Vector3.new(32, 2, 176),
    CFrame = CFrame.new(-126, -0.5, 42),
    Color = Color3.fromRGB(34, 68, 36),
    Material = Enum.Material.Grass,
    Parent = exteriorFolder,
})
makePart({
    Name = "GrassWest_NearN",
    Size = Vector3.new(32, 2, 70),
    CFrame = CFrame.new(-126, -0.5, -95),
    Color = Color3.fromRGB(34, 68, 36),
    Material = Enum.Material.Grass,
    Parent = exteriorFolder,
})
makePart({
    Name = "GrassNorth",
    Size = Vector3.new(380, 2, 80),
    CFrame = CFrame.new(0, -0.5, -100),
    Color = Color3.fromRGB(34, 68, 36),
    Material = Enum.Material.Grass,
    Parent = exteriorFolder,
})
makePart({
    Name = "GrassSouth",
    Size = Vector3.new(380, 2, 80),
    CFrame = CFrame.new(0, -0.5, 100),
    Color = Color3.fromRGB(34, 68, 36),
    Material = Enum.Material.Grass,
    Parent = exteriorFolder,
})
makePart({
    Name = "GrassEast",
    Size = Vector3.new(90, 2, 260),
    CFrame = CFrame.new(155, -0.5, 0),
    Color = Color3.fromRGB(34, 68, 36),
    Material = Enum.Material.Grass,
    Parent = exteriorFolder,
})
-- Fosso de concreto da escada externa descendo ao Porão
makePart({
    Name = "ExtStairWallN",
    Size = Vector3.new(32, 15, 1),
    CFrame = CFrame.new(-126, -6.5, -60),
    Color = WALL_TRIM,
    Parent = exteriorFolder,
})
makePart({
    Name = "ExtStairWallS",
    Size = Vector3.new(32, 15, 1),
    CFrame = CFrame.new(-126, -6.5, -46),
    Color = WALL_TRIM,
    Parent = exteriorFolder,
})
makePart({
    Name = "ExtStairFloor",
    Size = Vector3.new(32, 1, 14),
    CFrame = CFrame.new(-126, Y_BASEMENT, -53),
    Color = FLOOR_BASEMENT,
    Parent = exteriorFolder,
})

-- Gradil e pilares de entrada (com vão em Z = 0 para o Portão de Ferro que abre/fecha com E!)
makePart({
    Name = "FencePillarN",
    Size = Vector3.new(2.2, 12, 2.2),
    CFrame = CFrame.new(-142, 6, -4.2),
    Color = Color3.fromRGB(54, 58, 56),
    Parent = exteriorFolder,
})
makePart({
    Name = "FencePillarS",
    Size = Vector3.new(2.2, 12, 2.2),
    CFrame = CFrame.new(-142, 6, 4.2),
    Color = Color3.fromRGB(54, 58, 56),
    Parent = exteriorFolder,
})
makePart({
    Name = "FenceWallN",
    Size = Vector3.new(1.0, 9.5, 38),
    CFrame = CFrame.new(-142, 4.75, -24.5),
    Color = Color3.fromRGB(44, 48, 48),
    Material = Enum.Material.Metal,
    Parent = exteriorFolder,
})
makePart({
    Name = "FenceWallS",
    Size = Vector3.new(1.0, 9.5, 65),
    CFrame = CFrame.new(-142, 4.75, 38),
    Color = Color3.fromRGB(44, 48, 48),
    Material = Enum.Material.Metal,
    Parent = exteriorFolder,
})

-- Estrada de cascalho molhado até a entrada do Manicômio
makePart({
    Name = "GravelDriveway",
    Size = Vector3.new(135, 0.3, 22),
    CFrame = CFrame.new(-178, 0.52, 0),
    Color = Color3.fromRGB(62, 64, 62),
    Material = Enum.Material.Pebble,
    Parent = exteriorFolder,
})
for _, pz in { -5, 4, -2 } do
    makePart({
        Name = "RainPuddle",
        Size = Vector3.new(10, 0.08, 6),
        CFrame = CFrame.new(-168 + pz * 4, 0.68, pz),
        Color = Color3.fromRGB(32, 46, 52),
        Material = Enum.Material.Glass,
        Transparency = 0.35,
        CanCollide = false,
        Parent = exteriorFolder,
    })
end

-- Chuva caindo em todo o exterior
local rainPanels = {
    Vector3.new(-175, 44, 0),
    Vector3.new(-175, 44, -65),
    Vector3.new(-175, 44, 65),
    Vector3.new(0, 44, -82),
    Vector3.new(0, 44, 82),
    Vector3.new(135, 44, 0),
}
for i, rPos in rainPanels do
    local emitterPart = makePart({
        Name = "RainCloud_" .. tostring(i),
        Size = Vector3.new(120, 1, 70),
        CFrame = CFrame.new(rPos),
        Transparency = 1,
        CanCollide = false,
        Parent = exteriorFolder,
    })
    emitterPart.CanQuery = false
    local rain = Instance.new("ParticleEmitter")
    rain.Name = "NightRain"
    rain.Color = ColorSequence.new(Color3.fromRGB(175, 200, 215))
    rain.Transparency = NumberSequence.new(0.45)
    rain.Size = NumberSequence.new(0.18)
    rain.Lifetime = NumberRange.new(1.3, 1.8)
    rain.Rate = 90
    rain.Speed = NumberRange.new(44, 56)
    rain.EmissionDirection = Enum.NormalId.Bottom
    rain.SpreadAngle = Vector2.new(4, 4)
    rain.Parent = emitterPart
end

-- Árvores da floresta com troncos FINCADOS NO CHÃO (cilindro em pé rotacionado 90° em Z!)
local function buildPineTree(pos: Vector3, scale: number)
    local m = Instance.new("Model")
    m.Name = "PineTree"
    m.Parent = exteriorFolder
    local trunkH = 15 * scale
    makePart({
        Name = "Trunk",
        Size = Vector3.new(trunkH, 2.2 * scale, 2.2 * scale),
        CFrame = CFrame.new(pos + Vector3.new(0, trunkH * 0.5 - 1.2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
        Color = Color3.fromRGB(64, 44, 30),
        Material = Enum.Material.Wood,
        Shape = Enum.PartType.Cylinder,
        Parent = m,
    })
    for layer = 0, 2 do
        local rad = (9.5 - layer * 2.4) * scale
        local foliage = makePart({
            Name = "Foliage_" .. tostring(layer),
            Size = Vector3.new(rad, 6.2 * scale, rad),
            CFrame = CFrame.new(pos + Vector3.new(0, (11 + layer * 4.5) * scale, 0)),
            Color = Color3.fromRGB(24 + layer * 6, 62 + layer * 8, 30 + layer * 4),
            Material = Enum.Material.Grass,
            CanCollide = false,
            Parent = m,
        })
        addMesh(foliage, Enum.MeshType.Sphere)
    end
end

local treeSpots = {
    Vector3.new(-232, 0.5, -52),
    Vector3.new(-224, 0.5, -26),
    Vector3.new(-228, 0.5, 28),
    Vector3.new(-234, 0.5, 56),
    Vector3.new(-196, 0.5, -62),
    Vector3.new(-165, 0.5, -66),
    Vector3.new(-135, 0.5, -72),
    Vector3.new(-196, 0.5, 58),
    Vector3.new(-162, 0.5, 64),
    Vector3.new(-130, 0.5, 70),
    Vector3.new(-80, 0.5, -82),
    Vector3.new(-35, 0.5, -84),
    Vector3.new(15, 0.5, -82),
    Vector3.new(65, 0.5, -86),
    Vector3.new(105, 0.5, -82),
    Vector3.new(-80, 0.5, 82),
    Vector3.new(-30, 0.5, 84),
    Vector3.new(20, 0.5, 82),
    Vector3.new(75, 0.5, 85),
    Vector3.new(128, 0.5, -35),
    Vector3.new(134, 0.5, 10),
    Vector3.new(128, 0.5, 48),
}
for idx, tPos in treeSpots do
    buildPineTree(tPos, 0.9 + (idx % 3) * 0.22)
end

-- Carro do Jornalista estacionado na chegada com faróis acesos na chuva!
local carModel = Instance.new("Model")
carModel.Name = "JournalistCar"
carModel.Parent = exteriorFolder
local carBase = CFrame.new(-214, 2.2, 0)
makePart({
    Name = "CarChassis",
    Size = Vector3.new(14, 2.6, 7.2),
    CFrame = carBase,
    Color = Color3.fromRGB(36, 48, 56),
    Material = Enum.Material.Metal,
    Parent = carModel,
})
makePart({
    Name = "CarCabin",
    Size = Vector3.new(7.8, 2.6, 6.4),
    CFrame = carBase * CFrame.new(-1.0, 2.3, 0),
    Color = Color3.fromRGB(28, 36, 44),
    Material = Enum.Material.Glass,
    Transparency = 0.25,
    Parent = carModel,
})
for _, wx in { -4.4, 4.4 } do
    for _, wz in { -3.6, 3.6 } do
        makePart({
            Name = "Wheel",
            Size = Vector3.new(1.1, 2.4, 2.4),
            CFrame = carBase * CFrame.new(wx, -1.0, wz) * CFrame.Angles(0, math.rad(90), 0),
            Color = Color3.fromRGB(18, 18, 20),
            Material = Enum.Material.Rubber,
            Shape = Enum.PartType.Cylinder,
            Parent = carModel,
        })
    end
end
for _, hz in { -2.2, 2.2 } do
    local hl = makePart({
        Name = "Headlight",
        Size = Vector3.new(0.4, 0.8, 1.2),
        CFrame = carBase * CFrame.new(7.05, 0.1, hz),
        Color = Color3.fromRGB(255, 245, 210),
        Material = Enum.Material.Neon,
        Parent = carModel,
    })
    local beam = Instance.new("SpotLight")
    beam.Face = Enum.NormalId.Right
    beam.Brightness = 3.2
    beam.Range = 64
    beam.Angle = 58
    beam.Color = Color3.fromRGB(255, 242, 205)
    beam.Shadows = (hz < 0)
    beam.Parent = hl
end

-- Câmeras da cutscene fluida de 5s da chegada de carro
local camStart = makePart({
    Name = "IntroCarCamStart",
    Size = Vector3.new(1, 1, 1),
    CFrame = CFrame.lookAt(Vector3.new(-228, 7.5, 10), Vector3.new(-110, 14, 0)),
    Transparency = 1,
    CanCollide = false,
    Parent = exteriorFolder,
})
camStart.CanQuery = false
local camEnd = makePart({
    Name = "IntroCarCamEnd",
    Size = Vector3.new(1, 1, 1),
    CFrame = CFrame.lookAt(Vector3.new(-196, 6.2, 5), Vector3.new(-110, 10, 0)),
    Transparency = 1,
    CanCollide = false,
    Parent = exteriorFolder,
})
camEnd.CanQuery = false

-- Spawn invisível do jogador ao lado do carro (sem placa branca!)
local spawnLoc = Instance.new("SpawnLocation")
spawnLoc.Name = "MatchSpawn"
spawnLoc.Size = Vector3.new(8, 0.5, 8)
spawnLoc.CFrame = CFrame.new(-202, 0.9, 6) * CFrame.Angles(0, math.rad(-90), 0)
spawnLoc.Anchored = true
spawnLoc.CanCollide = false
spawnLoc.Transparency = 1
spawnLoc.Neutral = true
for _, child in spawnLoc:GetChildren() do
    if child:IsA("Decal") then
        child:Destroy()
    end
end
spawnLoc.Parent = exteriorFolder

-- Portaria / Guarita Externa (com missão lateral do Cofre + bilhete de senha!)
local ghPos = Vector3.new(-156, 0.5, -24)
makePart({
    Name = "GH_Floor",
    Size = Vector3.new(18, 0.8, 16),
    CFrame = CFrame.new(ghPos),
    Color = FLOOR_TILE_A,
    Parent = exteriorFolder,
})
makePart({
    Name = "GH_Roof",
    Size = Vector3.new(20, 1, 18),
    CFrame = CFrame.new(ghPos + Vector3.new(0, 11, 0)),
    Color = WALL_TRIM,
    Parent = exteriorFolder,
})
makePart({
    Name = "GH_WallN",
    Size = Vector3.new(18, 11, 1),
    CFrame = CFrame.new(ghPos + Vector3.new(0, 5.5, -8)),
    Color = WALL_WAINSCOT,
    Parent = exteriorFolder,
})
makePart({
    Name = "GH_WallW",
    Size = Vector3.new(1, 11, 16),
    CFrame = CFrame.new(ghPos + Vector3.new(-9, 5.5, 0)),
    Color = WALL_WAINSCOT,
    Parent = exteriorFolder,
})
makePart({
    Name = "GH_WallE",
    Size = Vector3.new(1, 11, 16),
    CFrame = CFrame.new(ghPos + Vector3.new(9, 5.5, 0)),
    Color = WALL_WAINSCOT,
    Parent = exteriorFolder,
})
-- Parede frontal fechando a Portaria com janela de vidro (esquerda) e vão da porta (direita)
makePart({
    Name = "GH_FrontSill",
    Size = Vector3.new(10.5, 4.0, 1),
    CFrame = CFrame.new(ghPos + Vector3.new(-3.75, 2.0, 8)),
    Color = WALL_WAINSCOT,
    Parent = exteriorFolder,
})
makePart({
    Name = "GH_FrontWin",
    Size = Vector3.new(10.5, 4.5, 0.25),
    CFrame = CFrame.new(ghPos + Vector3.new(-3.75, 6.25, 8)),
    Color = Color3.fromRGB(115, 140, 145),
    Material = Enum.Material.Glass,
    Transparency = 0.65,
    Parent = exteriorFolder,
})
makePart({
    Name = "GH_FrontTop",
    Size = Vector3.new(18, 2.2, 1),
    CFrame = CFrame.new(ghPos + Vector3.new(0, 9.9, 8)),
    Color = WALL_UPPER,
    Parent = exteriorFolder,
})
makePart({
    Name = "GH_FrontPillarR",
    Size = Vector3.new(1.8, 9.0, 1),
    CFrame = CFrame.new(ghPos + Vector3.new(8.1, 4.5, 8)),
    Color = WALL_WAINSCOT,
    Parent = exteriorFolder,
})
makePart({
    Name = "GH_Desk",
    Size = Vector3.new(8, 3.0, 3.2),
    CFrame = CFrame.new(ghPos + Vector3.new(-3, 1.9, -4)),
    Color = Color3.fromRGB(68, 52, 42),
    Material = Enum.Material.Wood,
    Parent = exteriorFolder,
})
addSign(
    exteriorFolder,
    "PORTARIA — GUARITA",
    CFrame.new(ghPos + Vector3.new(0, 9.6, 8.2)),
    Vector3.new(8.5, 1.3, 0.3),
    Color3.fromRGB(255, 220, 120)
)
addSign(
    exteriorFolder,
    "BILHETE SEGURANÇA: SENHA DO COFRE = 0419",
    CFrame.new(ghPos + Vector3.new(-3, 3.7, -2.3)),
    Vector3.new(4.8, 0.9, 0.15),
    Color3.fromRGB(255, 240, 160)
)

-- Placa iluminada na fachada do Manicômio
addSign(
    exteriorFolder,
    "MOUNT MASSIVE ASYLUM — ALA PSIQUIÁTRICA",
    CFrame.new(-111, 15.5, 0) * CFrame.Angles(0, math.rad(90), 0),
    Vector3.new(24, 2.6, 0.5),
    Color3.fromRGB(220, 240, 225)
)
addSign(
    exteriorFolder,
    "ACESSO EXTERNO AO PORÃO ↓",
    CFrame.new(-126, 7.5, -53),
    Vector3.new(9, 1.3, 0.3),
    Color3.fromRGB(255, 130, 100)
)

-- =========================================================================
-- PARTE B — ESTRUTURA DE 4 NÍVEIS DO MANICÔMIO (SUBSOLO, TÉRREO, SUPERIOR, SÓTÃO)
-- =========================================================================
local function buildFloorSlab(
    namePrefix: string,
    yLevel: number,
    color: Color3,
    cutNorth: boolean,
    cutSouth: boolean,
    cutAttic: boolean
)
    -- Faixa central Z: -46..+46 (com recorte opcional no canto NE para escada do sótão)
    if cutAttic then
        makePart({
            Name = namePrefix .. "_CenterW",
            Size = Vector3.new(172, 1, 92),
            CFrame = CFrame.new(-24, yLevel, 0),
            Color = color,
            Material = Enum.Material.Slate,
            Parent = mapFolder,
        })
        makePart({
            Name = namePrefix .. "_CenterES",
            Size = Vector3.new(48, 1, 78),
            CFrame = CFrame.new(86, yLevel, 7),
            Color = color,
            Material = Enum.Material.Slate,
            Parent = mapFolder,
        })
    else
        makePart({
            Name = namePrefix .. "_Center",
            Size = Vector3.new(220, 1, 92),
            CFrame = CFrame.new(0, yLevel, 0),
            Color = color,
            Material = Enum.Material.Slate,
            Parent = mapFolder,
        })
    end

    if cutNorth then
        makePart({
            Name = namePrefix .. "_NW",
            Size = Vector3.new(30, 1, 14),
            CFrame = CFrame.new(-95, yLevel, -53),
            Color = color,
            Material = Enum.Material.Slate,
            Parent = mapFolder,
        })
        makePart({
            Name = namePrefix .. "_NM",
            Size = Vector3.new(100, 1, 14),
            CFrame = CFrame.new(0, yLevel, -53),
            Color = color,
            Material = Enum.Material.Slate,
            Parent = mapFolder,
        })
        makePart({
            Name = namePrefix .. "_NE",
            Size = Vector3.new(30, 1, 14),
            CFrame = CFrame.new(95, yLevel, -53),
            Color = color,
            Material = Enum.Material.Slate,
            Parent = mapFolder,
        })
        -- Faixas laterais selando completamente as bordas Z = -60..-58.2 e Z = -47.8..-46 (zero fresta pro limbo!)
        for _, sideZ in { -59.1, -46.9 } do
            makePart({
                Name = namePrefix .. "_NTrim",
                Size = Vector3.new(220, 1, 2.0),
                CFrame = CFrame.new(0, yLevel, sideZ),
                Color = color,
                Material = Enum.Material.Slate,
                Parent = mapFolder,
            })
        end
    else
        makePart({
            Name = namePrefix .. "_North",
            Size = Vector3.new(220, 1, 14),
            CFrame = CFrame.new(0, yLevel, -53),
            Color = color,
            Material = Enum.Material.Slate,
            Parent = mapFolder,
        })
    end

    if cutSouth then
        makePart({
            Name = namePrefix .. "_SW",
            Size = Vector3.new(30, 1, 14),
            CFrame = CFrame.new(-95, yLevel, 53),
            Color = color,
            Material = Enum.Material.Slate,
            Parent = mapFolder,
        })
        makePart({
            Name = namePrefix .. "_SM",
            Size = Vector3.new(100, 1, 14),
            CFrame = CFrame.new(0, yLevel, 53),
            Color = color,
            Material = Enum.Material.Slate,
            Parent = mapFolder,
        })
        makePart({
            Name = namePrefix .. "_SE",
            Size = Vector3.new(30, 1, 14),
            CFrame = CFrame.new(95, yLevel, 53),
            Color = color,
            Material = Enum.Material.Slate,
            Parent = mapFolder,
        })
        -- Faixas laterais selando completamente as bordas Z = 46..47.8 e Z = 58.2..60 (zero fresta pro limbo!)
        for _, sideZ in { 46.9, 59.1 } do
            makePart({
                Name = namePrefix .. "_STrim",
                Size = Vector3.new(220, 1, 2.0),
                CFrame = CFrame.new(0, yLevel, sideZ),
                Color = color,
                Material = Enum.Material.Slate,
                Parent = mapFolder,
            })
        end
    else
        makePart({
            Name = namePrefix .. "_South",
            Size = Vector3.new(220, 1, 14),
            CFrame = CFrame.new(0, yLevel, 53),
            Color = color,
            Material = Enum.Material.Slate,
            Parent = mapFolder,
        })
    end
end

-- 5 Lajes: Subsolo (-14), Térreo (0), Superior (+14), Sótão (+28), Telhado (+42)
buildFloorSlab("Slab_Basement", Y_BASEMENT, FLOOR_BASEMENT, false, false, false)
buildFloorSlab("Slab_Ground", Y_GROUND, FLOOR_TILE_A, true, false, false)
buildFloorSlab("Slab_Upper", Y_UPPER, FLOOR_TILE_B, false, true, false)
buildFloorSlab("Slab_Attic", Y_ATTIC, Color3.fromRGB(54, 48, 42), false, false, true)
buildFloorSlab("Slab_Roof", Y_ATTIC + FLOOR_H, Color3.fromRGB(30, 32, 34), false, false, false)

-- Faixas quadriculadas de piso hospitalar no corredor principal do Térreo e Superior (estilo Outlast!)
for tx = -104, 100, 8 do
    makePart({
        Name = "TileBandG",
        Size = Vector3.new(4, 0.05, 19),
        CFrame = CFrame.new(tx, Y_GROUND + 0.53, 0),
        Color = FLOOR_TILE_B,
        Material = Enum.Material.SmoothPlastic,
        CanCollide = false,
        Parent = mapFolder,
    })
    makePart({
        Name = "TileBandU",
        Size = Vector3.new(4, 0.05, 19),
        CFrame = CFrame.new(tx, Y_UPPER + 0.53, 18),
        Color = FLOOR_TILE_A,
        Material = Enum.Material.SmoothPlastic,
        CanCollide = false,
        Parent = mapFolder,
    })
end

-- Helper de parede hospitalar em DOIS TONS (azulejo verde sujo embaixo + reboco velho em cima!)
local function hospitalWallX(name: string, yBase: number, x1: number, x2: number, z: number)
    local len = math.abs(x2 - x1)
    if len < 0.2 then
        return
    end
    local mid = (x1 + x2) / 2
    makePart({
        Name = name .. "_Low",
        Size = Vector3.new(len, 5.2, 1),
        CFrame = CFrame.new(mid, yBase + 3.1, z),
        Color = WALL_WAINSCOT,
        Material = Enum.Material.SmoothPlastic,
        Parent = mapFolder,
    })
    makePart({
        Name = name .. "_High",
        Size = Vector3.new(len, 7.8, 1),
        CFrame = CFrame.new(mid, yBase + 9.6, z),
        Color = WALL_UPPER,
        Material = Enum.Material.Concrete,
        Parent = mapFolder,
    })
    makePart({
        Name = name .. "_Trim",
        Size = Vector3.new(len, 0.45, 1.15),
        CFrame = CFrame.new(mid, yBase + 5.7, z),
        Color = WALL_TRIM,
        Material = Enum.Material.Wood,
        CanCollide = false,
        Parent = mapFolder,
    })
end

local function hospitalWallZ(name: string, yBase: number, z1: number, z2: number, x: number)
    local len = math.abs(z2 - z1)
    if len < 0.2 then
        return
    end
    local mid = (z1 + z2) / 2
    makePart({
        Name = name .. "_Low",
        Size = Vector3.new(1, 5.2, len),
        CFrame = CFrame.new(x, yBase + 3.1, mid),
        Color = WALL_WAINSCOT,
        Material = Enum.Material.SmoothPlastic,
        Parent = mapFolder,
    })
    makePart({
        Name = name .. "_High",
        Size = Vector3.new(1, 7.8, len),
        CFrame = CFrame.new(x, yBase + 9.6, mid),
        Color = WALL_UPPER,
        Material = Enum.Material.Concrete,
        Parent = mapFolder,
    })
    makePart({
        Name = name .. "_Trim",
        Size = Vector3.new(1.15, 0.45, len),
        CFrame = CFrame.new(x, yBase + 5.7, mid),
        Color = WALL_TRIM,
        Material = Enum.Material.Wood,
        CanCollide = false,
        Parent = mapFolder,
    })
end

-- Parede externa com JANELAS GRADEADAS para olhar a chuva e a floresta verde lá fora!
local function buildWindowedOuterWallX(prefix: string, yBase: number, zPos: number)
    local x = -110
    while x < 110 do
        local segEnd = math.min(x + 18, 110)
        hospitalWallX(prefix .. "_P", yBase, x, segEnd, zPos)
        local winStart = segEnd
        local winEnd = math.min(winStart + 10, 110)
        if winEnd - winStart >= 6 then
            local mid = (winStart + winEnd) / 2
            local w = winEnd - winStart
            makePart({
                Name = prefix .. "_Sill",
                Size = Vector3.new(w, 4.2, 1),
                CFrame = CFrame.new(mid, yBase + 2.6, zPos),
                Color = WALL_WAINSCOT,
                Parent = mapFolder,
            })
            makePart({
                Name = prefix .. "_Top",
                Size = Vector3.new(w, 3.2, 1),
                CFrame = CFrame.new(mid, yBase + 11.9, zPos),
                Color = WALL_UPPER,
                Parent = mapFolder,
            })
            makePart({
                Name = prefix .. "_Glass",
                Size = Vector3.new(w, 5.4, 0.2),
                CFrame = CFrame.new(mid, yBase + 7.5, zPos),
                Color = Color3.fromRGB(115, 145, 152),
                Material = Enum.Material.Glass,
                Transparency = 0.72,
                Parent = mapFolder,
            })
            makePart({
                Name = prefix .. "_Ledge",
                Size = Vector3.new(w + 0.4, 0.35, 1.35),
                CFrame = CFrame.new(mid, yBase + 4.75, zPos),
                Color = Color3.fromRGB(132, 136, 130),
                Parent = mapFolder,
            })
            makePart({
                Name = prefix .. "_MullionV",
                Size = Vector3.new(0.18, 5.4, 0.32),
                CFrame = CFrame.new(mid, yBase + 7.5, zPos),
                Color = Color3.fromRGB(162, 166, 158),
                Material = Enum.Material.Wood,
                CanCollide = false,
                Parent = mapFolder,
            })
            makePart({
                Name = prefix .. "_MullionH",
                Size = Vector3.new(w, 0.18, 0.32),
                CFrame = CFrame.new(mid, yBase + 7.5, zPos),
                Color = Color3.fromRGB(162, 166, 158),
                Material = Enum.Material.Wood,
                CanCollide = false,
                Parent = mapFolder,
            })
        end
        x = winEnd
    end
end

-- Fachadas externas com janelas no Térreo, Superior e Sótão (Subsolo fechado de concreto)
hospitalWallX("B_OutN", Y_BASEMENT, -110, 110, -60)
hospitalWallX("B_OutS", Y_BASEMENT, -110, 110, 60)
hospitalWallZ("B_OutW_S", Y_BASEMENT, -45, 60, -110) -- deixa vão em Z -60..-45 para acesso externo do porão!
hospitalWallZ("B_OutE", Y_BASEMENT, -60, 60, 110)

buildWindowedOuterWallX("G_OutN", Y_GROUND, -60)
buildWindowedOuterWallX("G_OutS", Y_GROUND, 60)
hospitalWallZ("G_OutE", Y_GROUND, -60, 60, 110)
-- Fachada Oeste do Térreo com porta dupla central (Z: -5 a +5) + janelas laterais
hospitalWallZ("G_OutW1", Y_GROUND, -60, -5, -110)
hospitalWallZ("G_OutW2", Y_GROUND, 5, 60, -110)

buildWindowedOuterWallX("U_OutN", Y_UPPER, -60)
buildWindowedOuterWallX("U_OutS", Y_UPPER, 60)
hospitalWallZ("U_OutW", Y_UPPER, -60, 60, -110)
hospitalWallZ("U_OutE", Y_UPPER, -60, 60, 110)

buildWindowedOuterWallX("A_OutN", Y_ATTIC, -60)
buildWindowedOuterWallX("A_OutS", Y_ATTIC, 60)
hospitalWallZ("A_OutW", Y_ATTIC, -60, 60, -110)
hospitalWallZ("A_OutE", Y_ATTIC, -60, 60, 110)

local function addDoorHeader(
    name: string,
    yBase: number,
    x: number,
    z: number,
    gap: number,
    signText: string?
)
    local headerH = 4.0
    makePart({
        Name = name,
        Size = Vector3.new(gap, headerH, 1),
        CFrame = CFrame.new(x, yBase + 11.5, z),
        Color = WALL_TRIM,
        Parent = mapFolder,
    })
    if signText then
        addSign(mapFolder, signText, CFrame.new(x, yBase + 10.6, z), Vector3.new(6.2, 1.15, 1.16))
    end
end

-- === ESCADAS FECHADAS COM DEGRAUS VISÍVEIS + RAMPA INVISÍVEL LISA + PAREDES LATERAIS ===
local function buildProperStaircase(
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
    local midY = (yLow + yHigh) / 2

    -- Rampa de colisão invisível perfeitamente suave (jogadores + IA sobem sem travar!)
    makePart({
        Name = name .. "_CollisionRamp",
        Size = Vector3.new(length + 1.2, 0.6, 10.8),
        CFrame = CFrame.new(midX, midY - 0.1, zCenter) * CFrame.Angles(0, 0, dir * pitch),
        Transparency = 1,
        CanCollide = true,
        Parent = mapFolder,
    })

    -- 14 degraus visíveis reais em concreto e ferro (CanCollide = false para não enroscar)
    local stepCount = 14
    local stepDepth = run / stepCount
    local stepRise = rise / stepCount
    for s = 0, stepCount - 1 do
        local sx = xLow + dir * (s + 0.5) * stepDepth
        local sy = yLow + (s + 0.5) * stepRise
        makePart({
            Name = name .. "_Step",
            Size = Vector3.new(stepDepth + 0.3, stepRise, 10.6),
            CFrame = CFrame.new(sx, sy, zCenter),
            Color = Color3.fromRGB(64, 68, 70),
            Material = Enum.Material.Concrete,
            CanCollide = false,
            Parent = mapFolder,
        })
        -- Friso metálico antiderrapante no degrau
        makePart({
            Name = name .. "_Edge",
            Size = Vector3.new(0.22, 0.14, 10.6),
            CFrame = CFrame.new(sx - dir * (stepDepth * 0.45), sy + stepRise * 0.45, zCenter),
            Color = Color3.fromRGB(96, 86, 72),
            Material = Enum.Material.Metal,
            CanCollide = false,
            Parent = mapFolder,
        })
    end

    -- Guarda-corpo sólido nos dois lados (impede cair da escada!)
    for _, sideZ in { -5.6, 5.6 } do
        makePart({
            Name = name .. "_SideWall",
            Size = Vector3.new(length + 1.0, 3.6, 0.45),
            CFrame = CFrame.new(midX, midY + 1.8, zCenter + sideZ) * CFrame.Angles(0, 0, dir * pitch),
            Color = WALL_TRIM,
            Material = Enum.Material.Metal,
            Parent = mapFolder,
        })
    end

    addSign(
        mapFolder,
        signLabel,
        CFrame.new(xHigh, yHigh + 9.4, zCenter),
        Vector3.new(8.2, 1.3, 0.3),
        Color3.fromRGB(165, 255, 185)
    )
end

-- 5 Escadas reais conectando Exterior → Subsolo → Térreo → Superior → Sótão!
buildProperStaircase(
    "Stairs_Exterior_Basement",
    -110,
    Y_BASEMENT + 0.5,
    -138,
    Y_GROUND + 0.5,
    -53,
    "↓ ACESSO PORÃO"
)
buildProperStaircase(
    "Stairs_West_Basement",
    -50,
    Y_BASEMENT + 0.5,
    -80,
    Y_GROUND + 0.5,
    -53,
    "↓ SUBSOLO (GERADOR)"
)
buildProperStaircase(
    "Stairs_East_Basement",
    50,
    Y_BASEMENT + 0.5,
    80,
    Y_GROUND + 0.5,
    -53,
    "↓ SUBSOLO (CALDEIRAS)"
)
buildProperStaircase("Stairs_West_Upper", -80, Y_GROUND + 0.5, -50, Y_UPPER + 0.5, 53, "↑ ANDAR SUPERIOR")
buildProperStaircase(
    "Stairs_East_Upper",
    80,
    Y_GROUND + 0.5,
    50,
    Y_UPPER + 0.5,
    53,
    "↑ ARQUIVOS / DIRETORIA"
)
buildProperStaircase("Stairs_Upper_Attic", 64, Y_UPPER + 0.5, 96, Y_ATTIC + 0.5, -39, "↑ SÓTÃO / ALTAR")

-- === PASSAGENS ESTREITAS (JOGADOR PASSA, GORDÃO GORDO NÃO CONSEGUE SEGUIR!) ===
local function buildSqueezePassage(name: string, pos: Vector3, alongX: boolean)
    local model = Instance.new("Model")
    model.Name = name
    model.Parent = mapFolder
    -- Dois pilares/armários tombados deixando fresta exata de 2.4 studs
    local offset = if alongX then Vector3.new(0, 0, 2.35) else Vector3.new(2.35, 0, 0)
    local blockSize = if alongX then Vector3.new(4.2, 11, 2.3) else Vector3.new(2.3, 11, 4.2)
    makePart({
        Name = "JamBlockA",
        Size = blockSize,
        CFrame = CFrame.new(pos + offset + Vector3.new(0, 5.5, 0)),
        Color = Color3.fromRGB(54, 58, 56),
        Material = Enum.Material.Metal,
        Parent = model,
    })
    makePart({
        Name = "JamBlockB",
        Size = blockSize,
        CFrame = CFrame.new(pos - offset + Vector3.new(0, 5.5, 0)),
        Color = Color3.fromRGB(54, 58, 56),
        Material = Enum.Material.Metal,
        Parent = model,
    })

    local blocker = makePart({
        Name = "AISqueezeBlocker",
        Size = Vector3.new(3.2, 9, 3.2),
        CFrame = CFrame.new(pos + Vector3.new(0, 4.5, 0)),
        Transparency = 1,
        CanCollide = false,
        Parent = model,
    })
    blocker.CanQuery = false
    local nav = Instance.new("PathfindingModifier")
    nav.Label = "SqueezeGap"
    nav.PassThrough = false
    nav.Parent = blocker
    CollectionService:AddTag(model, "SqueezeGap")
    addSign(
        model,
        "PASSAGEM ESTREITA",
        CFrame.new(pos + Vector3.new(0, 10.6, 0)),
        Vector3.new(4.8, 0.9, 0.25),
        Color3.fromRGB(130, 235, 255)
    )
end

-- === PORTAS REFORÇADAS, ARMÁRIOS, MOBÍLIA, SANGUE, SÍMBOLOS SATÂNICOS, COFRES E ITENS ===
local function buildDetailedDoor(name: string, pos: Vector3, openAngle: number?, rotY: number?)
    local model = Instance.new("Model")
    model.Name = name
    model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    model.Parent = mapFolder

    local baseCF = CFrame.new(pos) * CFrame.Angles(0, math.rad(rotY or 0), 0)
    local hinge = makePart({
        Name = "Hinge",
        Size = Vector3.new(0.4, 9, 0.4),
        CFrame = baseCF * CFrame.new(-2.8, 4.5, 0),
        Transparency = 1,
        CanCollide = false,
        Parent = model,
    })
    hinge:SetAttribute("NoCollide", true)
    model.PrimaryPart = hinge

    local panelColor = Color3.fromRGB(64, 50, 40)
    local ironColor = Color3.fromRGB(46, 50, 52)
    local lowerLeaf = makePart({
        Name = "Panel",
        Size = Vector3.new(5.6, 5.8, 0.45),
        CFrame = baseCF * CFrame.new(0, 2.9, 0),
        Color = panelColor,
        Material = Enum.Material.WoodPlanks,
        Parent = model,
    })
    makePart({
        Name = "UpperTop",
        Size = Vector3.new(5.6, 1.4, 0.45),
        CFrame = baseCF * CFrame.new(0, 8.3, 0),
        Color = panelColor,
        Material = Enum.Material.WoodPlanks,
        Parent = model,
    })
    makePart({
        Name = "UpperL",
        Size = Vector3.new(1.7, 1.8, 0.45),
        CFrame = baseCF * CFrame.new(-1.95, 6.7, 0),
        Color = panelColor,
        Material = Enum.Material.WoodPlanks,
        Parent = model,
    })
    makePart({
        Name = "UpperR",
        Size = Vector3.new(1.7, 1.8, 0.45),
        CFrame = baseCF * CFrame.new(1.95, 6.7, 0),
        Color = panelColor,
        Material = Enum.Material.WoodPlanks,
        Parent = model,
    })
    makePart({
        Name = "IronL",
        Size = Vector3.new(0.32, 9.0, 0.56),
        CFrame = baseCF * CFrame.new(-2.68, 4.5, 0),
        Color = ironColor,
        Material = Enum.Material.CorrodedMetal,
        Parent = model,
    })
    makePart({
        Name = "IronR",
        Size = Vector3.new(0.32, 9.0, 0.56),
        CFrame = baseCF * CFrame.new(2.68, 4.5, 0),
        Color = ironColor,
        Material = Enum.Material.CorrodedMetal,
        Parent = model,
    })
    makePart({
        Name = "Kick",
        Size = Vector3.new(5.4, 1.3, 0.54),
        CFrame = baseCF * CFrame.new(0, 0.65, 0),
        Color = ironColor,
        Material = Enum.Material.CorrodedMetal,
        Parent = model,
    })
    makePart({
        Name = "MidBar",
        Size = Vector3.new(5.5, 0.35, 0.54),
        CFrame = baseCF * CFrame.new(0, 5.7, 0),
        Color = ironColor,
        Material = Enum.Material.CorrodedMetal,
        Parent = model,
    })

    local glass = makePart({
        Name = "WindowGlass",
        Size = Vector3.new(2.2, 1.8, 0.14),
        CFrame = baseCF * CFrame.new(0, 6.7, 0),
        Color = Color3.fromRGB(110, 130, 120),
        Material = Enum.Material.Glass,
        Transparency = 0.65,
        CanCollide = false,
        Parent = model,
    })
    glass:SetAttribute("NoCollide", true)
    for _, bx in { -0.6, 0, 0.6 } do
        local bar = makePart({
            Name = "Bar",
            Size = Vector3.new(0.12, 1.8, 0.24),
            CFrame = baseCF * CFrame.new(bx, 6.7, 0),
            Color = Color3.fromRGB(36, 38, 40),
            Material = Enum.Material.Metal,
            CanCollide = false,
            Parent = model,
        })
        bar:SetAttribute("NoCollide", true)
    end
    for _, zOff in { -0.38, 0.38 } do
        local h = makePart({
            Name = "Handle",
            Size = Vector3.new(0.85, 0.18, 0.22),
            CFrame = baseCF * CFrame.new(2.05, 4.1, zOff),
            Color = Color3.fromRGB(150, 142, 124),
            Material = Enum.Material.Metal,
            CanCollide = false,
            Parent = model,
        })
        h:SetAttribute("NoCollide", true)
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
            Name = "VentSlat",
            Size = Vector3.new(3.0, 0.12, 0.22),
            CFrame = cf * CFrame.new(0, 4.85 + slatIdx * 0.30, -1.5),
            Color = trimColor,
            Material = Enum.Material.Metal,
            CanCollide = false,
            Parent = model,
        })
    end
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

-- Mobília rica de manicômio: Leito de louco, Cadeira de Rodas, Sofá velho, Sangue arrastado, Cofre, NPCs de história!
local function buildAsylumBed(cf: CFrame, bloody: boolean?)
    local m = Instance.new("Model")
    m.Name = "AsylumBed"
    m.Parent = mapFolder
    makePart({
        Name = "Frame",
        Size = Vector3.new(4.2, 0.4, 8.2),
        CFrame = cf * CFrame.new(0, 1.5, 0),
        Color = Color3.fromRGB(72, 78, 76),
        Material = Enum.Material.Metal,
        Parent = m,
    })
    makePart({
        Name = "Headboard",
        Size = Vector3.new(4.2, 3.2, 0.3),
        CFrame = cf * CFrame.new(0, 2.2, -4.0),
        Color = Color3.fromRGB(68, 74, 72),
        Material = Enum.Material.Metal,
        Parent = m,
    })
    makePart({
        Name = "Mattress",
        Size = Vector3.new(3.9, 0.75, 7.6),
        CFrame = cf * CFrame.new(0, 2.05, 0),
        Color = Color3.fromRGB(165, 162, 148),
        Material = Enum.Material.Fabric,
        Parent = m,
    })
    makePart({
        Name = "Pillow",
        Size = Vector3.new(2.4, 0.42, 1.3),
        CFrame = cf * CFrame.new(0, 2.55, -2.8),
        Color = Color3.fromRGB(185, 182, 170),
        Material = Enum.Material.Fabric,
        Parent = m,
    })
    -- Tiras de contenção de couro
    for _, sz in { -1.2, 1.6 } do
        makePart({
            Name = "Strap",
            Size = Vector3.new(4.0, 0.14, 0.42),
            CFrame = cf * CFrame.new(0, 2.48, sz),
            Color = Color3.fromRGB(58, 38, 28),
            Material = Enum.Material.Leather,
            CanCollide = false,
            Parent = m,
        })
    end
    if bloody then
        makePart({
            Name = "BloodStain",
            Size = Vector3.new(2.2, 0.06, 2.6),
            CFrame = cf * CFrame.new(0.2, 2.46, 0.2),
            Color = Color3.fromRGB(95, 12, 12),
            Material = Enum.Material.SmoothPlastic,
            CanCollide = false,
            Parent = m,
        })
    end
end

local function buildWheelchair(cf: CFrame)
    local m = Instance.new("Model")
    m.Name = "Wheelchair"
    m.Parent = mapFolder
    makePart({
        Name = "Seat",
        Size = Vector3.new(2.4, 0.25, 2.2),
        CFrame = cf * CFrame.new(0, 1.8, 0),
        Color = Color3.fromRGB(64, 68, 62),
        Material = Enum.Material.Fabric,
        Parent = m,
    })
    makePart({
        Name = "Backrest",
        Size = Vector3.new(2.4, 2.2, 0.25),
        CFrame = cf * CFrame.new(0, 2.9, 1.0),
        Color = Color3.fromRGB(58, 62, 56),
        Material = Enum.Material.Fabric,
        Parent = m,
    })
    for _, sx in { -1.35, 1.35 } do
        makePart({
            Name = "Wheel",
            Size = Vector3.new(0.22, 2.4, 2.4),
            CFrame = cf * CFrame.new(sx, 1.2, 0.2),
            Color = Color3.fromRGB(36, 38, 40),
            Material = Enum.Material.Metal,
            Shape = Enum.PartType.Cylinder,
            Parent = m,
        })
        makePart({
            Name = "Armrest",
            Size = Vector3.new(0.18, 0.18, 2.2),
            CFrame = cf * CFrame.new(sx * 0.9, 2.7, 0),
            Color = Color3.fromRGB(78, 82, 84),
            Material = Enum.Material.Metal,
            Parent = m,
        })
    end
end

local function buildSofa(cf: CFrame)
    local m = Instance.new("Model")
    m.Name = "AsylumSofa"
    m.Parent = mapFolder
    local c = Color3.fromRGB(62, 48, 42)
    makePart({
        Name = "Base",
        Size = Vector3.new(8.2, 1.6, 3.4),
        CFrame = cf * CFrame.new(0, 0.8, 0),
        Color = c,
        Material = Enum.Material.Leather,
        Parent = m,
    })
    makePart({
        Name = "Back",
        Size = Vector3.new(8.2, 2.2, 0.8),
        CFrame = cf * CFrame.new(0, 2.2, 1.3),
        Color = c,
        Material = Enum.Material.Leather,
        Parent = m,
    })
    makePart({
        Name = "ArmL",
        Size = Vector3.new(0.8, 1.4, 3.4),
        CFrame = cf * CFrame.new(-3.7, 1.6, 0),
        Color = c,
        Material = Enum.Material.Leather,
        Parent = m,
    })
    makePart({
        Name = "ArmR",
        Size = Vector3.new(0.8, 1.4, 3.4),
        CFrame = cf * CFrame.new(3.7, 1.6, 0),
        Color = c,
        Material = Enum.Material.Leather,
        Parent = m,
    })
end

local function addBloodTrail(pos: Vector3, length: number, rotY: number)
    local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(rotY), 0)
    local puddle = makePart({
        Name = "BloodPuddle",
        Size = Vector3.new(4.2, 0.06, 3.6),
        CFrame = cf,
        Color = Color3.fromRGB(92, 10, 12),
        Material = Enum.Material.Glass,
        CanCollide = false,
        Parent = mapFolder,
    })
    addMesh(puddle, Enum.MeshType.Sphere)
    makePart({
        Name = "BloodDrag",
        Size = Vector3.new(1.8, 0.05, length),
        CFrame = cf * CFrame.new(0, 0, length * 0.5),
        Color = Color3.fromRGB(82, 10, 12),
        Material = Enum.Material.Glass,
        CanCollide = false,
        Parent = mapFolder,
    })
end

local function addOccultSymbol(cf: CFrame, label: string)
    local crossV = makePart({
        Name = "OccultCrossV",
        Size = Vector3.new(0.35, 5.2, 0.12),
        CFrame = cf,
        Color = Color3.fromRGB(145, 14, 14),
        Material = Enum.Material.Neon,
        Transparency = 0.25,
        CanCollide = false,
        Parent = mapFolder,
    })
    local crossH = makePart({
        Name = "OccultCrossH",
        Size = Vector3.new(3.4, 0.35, 0.12),
        CFrame = cf * CFrame.new(0, -1.1, 0),
        Color = Color3.fromRGB(145, 14, 14),
        Material = Enum.Material.Neon,
        Transparency = 0.25,
        CanCollide = false,
        Parent = mapFolder,
    })
    CollectionService:AddTag(crossV, "OccultProp")
    CollectionService:AddTag(crossH, "OccultProp")
    addSign(
        mapFolder,
        label,
        cf * CFrame.new(0, 3.4, 0),
        Vector3.new(6.8, 1.2, 0.15),
        Color3.fromRGB(220, 35, 35)
    )
end

local function buildSafe(safeId: string, cf: CFrame, hint: string)
    local m = Instance.new("Model")
    m.Name = safeId
    m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    m:SetAttribute("SafeId", safeId)
    m:SetAttribute("CodeHint", hint)
    m.Parent = mapFolder
    local body = makePart({
        Name = "SafeBody",
        Size = Vector3.new(3.2, 3.4, 2.8),
        CFrame = cf * CFrame.new(0, 1.7, 0),
        Color = Color3.fromRGB(40, 44, 46),
        Material = Enum.Material.Metal,
        Parent = m,
    })
    m.PrimaryPart = body
    local door = makePart({
        Name = "SafeDoor",
        Size = Vector3.new(2.8, 3.0, 0.25),
        CFrame = cf * CFrame.new(0, 1.7, -1.42),
        Color = Color3.fromRGB(54, 58, 60),
        Material = Enum.Material.Metal,
        Parent = m,
    })
    makePart({
        Name = "SafeKeypad",
        Size = Vector3.new(0.9, 1.1, 0.15),
        CFrame = cf * CFrame.new(0.65, 2.1, -1.56),
        Color = Color3.fromRGB(22, 32, 26),
        Material = Enum.Material.Neon,
        CanCollide = false,
        Parent = m,
    })
    addItemBadge(body, "🔒 COFRE COM SENHA", Color3.fromRGB(255, 215, 120), 22)
    local p = Instance.new("ProximityPrompt")
    p.ActionText = "Digitar Senha"
    p.ObjectText = "Cofre Trancado"
    p.MaxActivationDistance = 7.5
    p.Parent = door
    CollectionService:AddTag(m, "HorrorSafe")
end

-- NPCs de História (pacientes loucos inofensivos balançando e sussurrando!)
local function buildStoryNPC(name: string, cf: CFrame, quote: string, phase: number)
    local m = Instance.new("Model")
    m.Name = name
    m:SetAttribute("AnimPhase", phase)
    m.Parent = mapFolder
    local base = makePart({
        Name = "Root",
        Size = Vector3.new(1.8, 1.6, 1.2),
        CFrame = cf * CFrame.new(0, 1.2, 0),
        Color = Color3.fromRGB(165, 168, 160),
        Material = Enum.Material.Fabric,
        Parent = m,
    })
    m.PrimaryPart = base
    local torso = makePart({
        Name = "Torso",
        Size = Vector3.new(1.7, 2.0, 1.0),
        CFrame = cf * CFrame.new(0, 2.8, 0),
        Color = Color3.fromRGB(172, 176, 168),
        Material = Enum.Material.Fabric,
        Anchored = false,
        CanCollide = false,
        Parent = m,
    })
    torso.Massless = true
    local waist = Instance.new("Motor6D")
    waist.Name = "StoryWaist"
    waist.Part0 = base
    waist.Part1 = torso
    waist.C0 = CFrame.new(0, 0.8, 0)
    waist.C1 = CFrame.new(0, -0.8, 0)
    waist.Parent = base
    local head = makePart({
        Name = "Head",
        Size = Vector3.new(1.2, 1.25, 1.2),
        CFrame = torso.CFrame * CFrame.new(0, 1.6, 0),
        Color = Color3.fromRGB(180, 168, 155),
        Material = Enum.Material.SmoothPlastic,
        Anchored = false,
        CanCollide = false,
        Parent = m,
    })
    head.Massless = true
    addMesh(head, Enum.MeshType.Head)
    local w = Instance.new("WeldConstraint")
    w.Part0 = torso
    w.Part1 = head
    w.Parent = head
    addItemBadge(head, quote, Color3.fromRGB(220, 225, 215), 20)
    CollectionService:AddTag(m, "StoryNPC")
end

-- Itens 3D detalhados: Fusível, Pilha, Remédio (Sanidade) e Bandana (Cura)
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
        Name = "CapL",
        Size = Vector3.new(0.32, 0.68, 0.68),
        CFrame = CFrame.new(pos + Vector3.new(-0.72, 0, 0)),
        Color = Color3.fromRGB(190, 145, 65),
        Material = Enum.Material.Metal,
        Shape = Enum.PartType.Cylinder,
        CanCollide = false,
        Parent = model,
    })
    makePart({
        Name = "CapR",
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
        Name = "Band",
        Size = Vector3.new(0.24, 0.50, 0.50),
        CFrame = CFrame.new(pos + Vector3.new(0, 0.16, 0)) * CFrame.Angles(0, 0, math.rad(90)),
        Color = Color3.fromRGB(70, 240, 120),
        Material = Enum.Material.Neon,
        Shape = Enum.PartType.Cylinder,
        CanCollide = false,
        Parent = model,
    })
    makePart({
        Name = "Cap",
        Size = Vector3.new(0.22, 0.46, 0.46),
        CFrame = CFrame.new(pos + Vector3.new(0, 0.44, 0)) * CFrame.Angles(0, 0, math.rad(90)),
        Color = Color3.fromRGB(195, 130, 58),
        Material = Enum.Material.Metal,
        Shape = Enum.PartType.Cylinder,
        CanCollide = false,
        Parent = model,
    })
    addItemBadge(body, "🔋 PILHA NV", Color3.fromRGB(110, 245, 150))
    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = "Pegar Pilha"
    prompt.ObjectText = "Pilha da Filmadora"
    prompt.MaxActivationDistance = 8.5
    prompt.Parent = body
    CollectionService:AddTag(model, "BatteryPickup")
end

local function buildMedicineItem(name: string, pos: Vector3)
    local model = Instance.new("Model")
    model.Name = name
    model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    model.Parent = mapFolder
    local bottle = makePart({
        Name = "PillBottle",
        Size = Vector3.new(0.85, 0.45, 0.45),
        CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)),
        Color = Color3.fromRGB(185, 105, 38),
        Material = Enum.Material.Glass,
        Transparency = 0.2,
        Shape = Enum.PartType.Cylinder,
        Parent = model,
    })
    model.PrimaryPart = bottle
    makePart({
        Name = "Cap",
        Size = Vector3.new(0.22, 0.48, 0.48),
        CFrame = CFrame.new(pos + Vector3.new(0, 0.46, 0)) * CFrame.Angles(0, 0, math.rad(90)),
        Color = Color3.fromRGB(235, 235, 230),
        Material = Enum.Material.SmoothPlastic,
        Shape = Enum.PartType.Cylinder,
        CanCollide = false,
        Parent = model,
    })
    addItemBadge(bottle, "💊 REMÉDIO (SANIDADE)", Color3.fromRGB(130, 195, 255))
    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = "Pegar Remédio"
    prompt.ObjectText = "Frasco de Calmante"
    prompt.MaxActivationDistance = 8.5
    prompt.Parent = bottle
    CollectionService:AddTag(model, "MedicinePickup")
end

local function buildBandageItem(name: string, pos: Vector3)
    local model = Instance.new("Model")
    model.Name = name
    model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    model.Parent = mapFolder
    local roll = makePart({
        Name = "BandageRoll",
        Size = Vector3.new(0.65, 0.65, 0.65),
        CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)),
        Color = Color3.fromRGB(232, 228, 218),
        Material = Enum.Material.Fabric,
        Shape = Enum.PartType.Cylinder,
        Parent = model,
    })
    model.PrimaryPart = roll
    makePart({
        Name = "RedCross",
        Size = Vector3.new(0.12, 0.42, 0.14),
        CFrame = CFrame.new(pos + Vector3.new(0, 0.34, 0)),
        Color = Color3.fromRGB(210, 35, 35),
        Material = Enum.Material.SmoothPlastic,
        CanCollide = false,
        Parent = model,
    })
    addItemBadge(roll, "🩹 BANDANA (CURA)", Color3.fromRGB(255, 125, 125))
    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = "Pegar Bandana"
    prompt.ObjectText = "Atadura Médica"
    prompt.MaxActivationDistance = 8.5
    prompt.Parent = roll
    CollectionService:AddTag(model, "BandagePickup")
end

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
-- MOBILIANDO OS 4 NÍVEIS (ZERO SALAS VAZIAS!)
-- =========================================================================
-- Cofre da Portaria (lado de fora!)
buildSafe(
    "GatehouseSafe",
    CFrame.new(ghPos + Vector3.new(4.5, 0.4, -4.5)),
    "Dica: olhe o bilhete na mesa da Portaria!"
)
buildBatteryItem("Bat_Gatehouse", ghPos + Vector3.new(-5.5, 3.6, -4))

-- Portão de Ferro da Entrada Externa (abre/fecha com E!) + Porta da Portaria
buildDetailedDoor("Door_FrontYardGate", Vector3.new(-142, Y_GROUND + 0.5, 0), 95, 90)
buildDetailedDoor("Door_Gatehouse", Vector3.new(ghPos.X + 4.4, Y_GROUND + 0.5, ghPos.Z + 8), 95, 0)

-- TÉRREO (Y = 0) — TODAS AS SALAS 100% FECHADAS COM PAREDES NOS 4 LADOS E PORTAS!
-- Fechamento da Recepção em X = -86 (deixando arco largo de entrada no corredor principal em Z: -4..+4)
hospitalWallZ("G_RecDivN", Y_GROUND, -60, -4, -86)
hospitalWallZ("G_RecDivS", Y_GROUND, 4, 60, -86)

hospitalWallX("G_SpineN1", Y_GROUND, -86, -48, -10)
hospitalWallX("G_SpineN2", Y_GROUND, -42, 16, -10)
hospitalWallX("G_SpineN3", Y_GROUND, 22, 82, -10)
hospitalWallX("G_SpineN4", Y_GROUND, 88, 110, -10)
addDoorHeader("G_HdrN1", Y_GROUND, -45, -10, 6, "BLOCO DE CELAS")
addDoorHeader("G_HdrN2", Y_GROUND, 19, -10, 6, "ENFERMARIA")
addDoorHeader("G_HdrN3", Y_GROUND, 85, -10, 6, "ESCADA SUBSOLO")

hospitalWallX("G_SpineS1", Y_GROUND, -86, -48, 10)
hospitalWallX("G_SpineS2", Y_GROUND, -42, 16, 10)
hospitalWallX("G_SpineS3", Y_GROUND, 22, 82, 10)
hospitalWallX("G_SpineS4", Y_GROUND, 88, 110, 10)
addDoorHeader("G_HdrS1", Y_GROUND, -45, 10, 6, "REFEITÓRIO")
addDoorHeader("G_HdrS2", Y_GROUND, 19, 10, 6, "SALA DE CONTROLE")
addDoorHeader("G_HdrS3", Y_GROUND, 85, 10, 6, "ESCADA SUPERIOR")

-- Paredes de fundo fechando todas as salas ao longo de Z = -46 e Z = +46 (com portas de saída de emergência!)
hospitalWallX("G_BackN1", Y_GROUND, -86, -48, -46)
hospitalWallX("G_BackN2", Y_GROUND, -42, 16, -46)
hospitalWallX("G_BackN3", Y_GROUND, 22, 52, -46)
addDoorHeader("G_BackHdrN1", Y_GROUND, -45, -46, 6, "SAÍDA ESCADA")
addDoorHeader("G_BackHdrN2", Y_GROUND, 19, -46, 6, "SAÍDA ESCADA")

hospitalWallX("G_BackS1", Y_GROUND, -86, -48, 46)
hospitalWallX("G_BackS2", Y_GROUND, -42, 16, 46)
hospitalWallX("G_BackS3", Y_GROUND, 22, 52, 46)
addDoorHeader("G_BackHdrS1", Y_GROUND, -45, 46, 6, "ESCADA SUPERIOR")
addDoorHeader("G_BackHdrS2", Y_GROUND, 19, 46, 6, "ESCADA SUPERIOR")

hospitalWallZ("G_DivN1", Y_GROUND, -46, -10, -12)
hospitalWallZ("G_DivN2", Y_GROUND, -46, -10, 52)
hospitalWallZ("G_DivS1", Y_GROUND, 10, 46, -12)
hospitalWallZ("G_DivS2", Y_GROUND, 10, 46, 52)

-- Porta principal da entrada do Manicômio + Portas internas do corredor principal do Térreo
buildDetailedDoor("Door_MainEntrance", Vector3.new(-110, Y_GROUND + 0.5, 0), 95, 90)
buildDetailedDoor("Door_G_Cells", Vector3.new(-45, Y_GROUND + 0.5, -10), 95, 0)
buildDetailedDoor("Door_G_Infirmary", Vector3.new(19, Y_GROUND + 0.5, -10), 95, 0)
buildDetailedDoor("Door_G_Cafeteria", Vector3.new(-45, Y_GROUND + 0.5, 10), -95, 0)
buildDetailedDoor("Door_G_Control", Vector3.new(19, Y_GROUND + 0.5, 10), -95, 0)

-- Passagem estreita entre Enfermaria e Sala de Controle (Corredor Leste)
buildSqueezePassage("Squeeze_Ground", Vector3.new(52, Y_GROUND + 0.5, -36), true)

-- Recepção + Sofás + Cadeira de Rodas com rastro de sangue (estilo print 13!)
makePart({
    Name = "ReceptionDesk",
    Size = Vector3.new(3.5, 3.6, 18),
    CFrame = CFrame.new(-94, Y_GROUND + 2.3, -18),
    Color = Color3.fromRGB(64, 52, 44),
    Material = Enum.Material.Wood,
    Parent = mapFolder,
})
buildSofa(CFrame.new(-98, Y_GROUND + 0.5, 22) * CFrame.Angles(0, math.rad(180), 0))
buildWheelchair(CFrame.new(-28, Y_GROUND + 0.5, 4) * CFrame.Angles(0, math.rad(40), 0))
addBloodTrail(Vector3.new(-28, Y_GROUND + 0.53, 4), 16, 75)
addBloodTrail(Vector3.new(36, Y_GROUND + 0.53, -2), 14, -30)
addOccultSymbol(CFrame.new(-74, Y_GROUND + 5.8, -9.4), "FUJA DO LEITÃO")

-- Celas com leitos de louco + grades + NPC de história
for _, cx in { -74, -46 } do
    hospitalWallZ("CellWall", Y_GROUND, -44, -28, cx)
end
for b = 0, 5 do
    makePart({
        Name = "CellBar",
        Size = Vector3.new(0.22, FLOOR_H - 1, 0.22),
        CFrame = CFrame.new(-74 + b * 1.4, Y_GROUND + FLOOR_H / 2, -28),
        Color = Color3.fromRGB(44, 48, 50),
        Material = Enum.Material.Metal,
        Parent = mapFolder,
    })
end
buildAsylumBed(CFrame.new(-82, Y_GROUND + 0.5, -38), true)
buildAsylumBed(CFrame.new(-60, Y_GROUND + 0.5, -38), false)
buildStoryNPC(
    "NPC_CellPatient",
    CFrame.new(-80, Y_GROUND + 0.5, -32) * CFrame.Angles(0, math.rad(160), 0),
    '"Não faça barulho... ele chama todos de Little Pig!"',
    0.4
)

-- Enfermaria mobiliada (leitos, sangue, cadeira de rodas, remédio, bandana)
buildAsylumBed(CFrame.new(0, Y_GROUND + 0.5, -28), true)
buildAsylumBed(CFrame.new(16, Y_GROUND + 0.5, -28), false)
buildAsylumBed(CFrame.new(34, Y_GROUND + 0.5, -28), true)
buildWheelchair(CFrame.new(26, Y_GROUND + 0.5, -18) * CFrame.Angles(0, math.rad(-25), 0))

-- Refeitório & Sala de Controle com mesas, cadeiras, monitores CRT verdes e NPC
for _, tz in { 22, 36 } do
    makePart({
        Name = "CafTable",
        Size = Vector3.new(14, 2.8, 4.2),
        CFrame = CFrame.new(-62, Y_GROUND + 1.9, tz),
        Color = Color3.fromRGB(82, 72, 62),
        Material = Enum.Material.Wood,
        Parent = mapFolder,
    })
    makePart({
        Name = "CafBench",
        Size = Vector3.new(14, 1.4, 1.4),
        CFrame = CFrame.new(-62, Y_GROUND + 1.2, tz + 3.4),
        Color = Color3.fromRGB(64, 56, 48),
        Material = Enum.Material.Wood,
        Parent = mapFolder,
    })
end
buildSofa(CFrame.new(-28, Y_GROUND + 0.5, 38))
buildStoryNPC(
    "NPC_CafeteriaWheelchair",
    CFrame.new(-32, Y_GROUND + 0.5, 22),
    '"O Gerador fica no Subsolo... cuidado com o escuro."',
    1.8
)
makePart({
    Name = "ControlDesk",
    Size = Vector3.new(14, 3.0, 3.6),
    CFrame = CFrame.new(20, Y_GROUND + 2.0, 34),
    Color = Color3.fromRGB(72, 80, 78),
    Material = Enum.Material.Metal,
    Parent = mapFolder,
})
for mx = 15, 25, 3.2 do
    makePart({
        Name = "CRTMonitor",
        Size = Vector3.new(2.2, 1.8, 1.6),
        CFrame = CFrame.new(mx, Y_GROUND + 4.4, 34),
        Color = Color3.fromRGB(28, 34, 32),
        Material = Enum.Material.Metal,
        Parent = mapFolder,
    })
    makePart({
        Name = "CRTScreen",
        Size = Vector3.new(1.8, 1.3, 0.1),
        CFrame = CFrame.new(mx, Y_GROUND + 4.4, 33.15),
        Color = Color3.fromRGB(60, 195, 110),
        Material = Enum.Material.Neon,
        Parent = mapFolder,
    })
end

buildLocker("Locker_G_Cells", CFrame.new(-15, Y_GROUND + 0.5, -24) * CFrame.Angles(0, math.rad(-90), 0))
buildLocker("Locker_G_Infirmary", CFrame.new(48, Y_GROUND + 0.5, -24) * CFrame.Angles(0, math.rad(-90), 0))
buildLocker("Locker_G_Cafeteria", CFrame.new(-15, Y_GROUND + 0.5, 26) * CFrame.Angles(0, math.rad(-90), 0))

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

-- SUBSOLO (Y = -14 — CALDEIRAS, GERADOR COM 3 LEDS E PASSAGEM ESTREITA)
hospitalWallX("B_WallC1", Y_BASEMENT, -110, -28, 12)
hospitalWallX("B_WallC2", Y_BASEMENT, -20, 28, 12)
hospitalWallX("B_WallC3", Y_BASEMENT, 36, 110, 12)
addDoorHeader("B_Hdr1", Y_BASEMENT, -24, 12, 8, "SALA DO GERADOR")
addDoorHeader("B_Hdr2", Y_BASEMENT, 32, 12, 8, "CALDEIRAS")
buildSqueezePassage("Squeeze_Basement", Vector3.new(4, Y_BASEMENT + 0.5, 34), false)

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
for _, bx in { 48, 76 } do
    makePart({
        Name = "BoilerTank",
        Size = Vector3.new(10, 6.5, 6.5),
        CFrame = CFrame.new(bx, Y_BASEMENT + 3.8, 44),
        Color = Color3.fromRGB(68, 50, 42),
        Material = Enum.Material.CorrodedMetal,
        Shape = Enum.PartType.Cylinder,
        Parent = mapFolder,
    })
end
addBloodTrail(Vector3.new(-10, Y_BASEMENT + 0.53, 24), 14, 120)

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
addItemBadge(genBody, "⚙ GERADOR PRINCIPAL (3 FUSÍVEIS)", Color3.fromRGB(255, 130, 95))
local genPrompt = Instance.new("ProximityPrompt")
genPrompt.ActionText = "Instalar Fusível no Gerador"
genPrompt.ObjectText = "Gerador Principal"
genPrompt.HoldDuration = 3.2
genPrompt.MaxActivationDistance = 10.0
genPrompt.Parent = genBody
CollectionService:AddTag(genModel, "Generator")

buildLocker("Locker_B_Gen", CFrame.new(-58, Y_BASEMENT + 0.5, 54))
buildLocker("Locker_B_Boiler", CFrame.new(92, Y_BASEMENT + 0.5, 54))

-- ANDAR SUPERIOR (Y = +14 — DIRETORIA COM COFRE, ARQUIVOS E DORMITÓRIO)
hospitalWallX("U_HallN1", Y_UPPER, -110, -44, -10)
hospitalWallX("U_HallN2", Y_UPPER, -38, 32, -10)
hospitalWallX("U_HallN3", Y_UPPER, 38, 110, -10)
addDoorHeader("U_HdrN1", Y_UPPER, -41, -10, 6, "SALA DO DIRETOR")
addDoorHeader("U_HdrN2", Y_UPPER, 35, -10, 6, "ARQUIVOS PSIQUIÁTRICOS")
hospitalWallZ("U_DivN", Y_UPPER, -60, -10, 0)
buildDetailedDoor("Door_U_Director", Vector3.new(-41, Y_UPPER + 0.5, -10), 95, 0)
buildDetailedDoor("Door_U_Archives", Vector3.new(35, Y_UPPER + 0.5, -10), 95, 0)
buildSqueezePassage("Squeeze_Upper", Vector3.new(0, Y_UPPER + 0.5, -34), false)

for _, sx in { 20, 38, 56 } do
    makePart({
        Name = "ArchiveShelf",
        Size = Vector3.new(2.4, 8.8, 22),
        CFrame = CFrame.new(sx, Y_UPPER + 4.9, -32),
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
addSign(
    mapFolder,
    "DIÁRIO DO DIRETOR: SENHA DO COFRE = 1973",
    CFrame.new(-56, Y_UPPER + 4.2, -35.4),
    Vector3.new(5.4, 0.9, 0.15),
    Color3.fromRGB(255, 240, 160)
)
buildSafe(
    "DirectorSafe",
    CFrame.new(-88, Y_UPPER + 0.5, -52) * CFrame.Angles(0, math.rad(180), 0),
    "Dica: leia o diário na mesa do Diretor!"
)
buildSofa(CFrame.new(-24, Y_UPPER + 0.5, -48) * CFrame.Angles(0, math.rad(180), 0))
buildAsylumBed(CFrame.new(-42, Y_UPPER + 0.5, 24), false)
buildAsylumBed(CFrame.new(12, Y_UPPER + 0.5, 24), true)
buildStoryNPC(
    "NPC_ArchiveWhisper",
    CFrame.new(46, Y_UPPER + 0.5, -48),
    '"O Walrider só aparece na lente da câmera... cuidado ao ligar a energia!"',
    3.2
)

buildLocker("Locker_U_Director", CFrame.new(-104, Y_UPPER + 0.5, -36) * CFrame.Angles(0, math.rad(90), 0))
buildLocker("Locker_U_Archives", CFrame.new(104, Y_UPPER + 0.5, -18) * CFrame.Angles(0, math.rad(-90), 0))

-- SÓTÃO / ALTAR OCULTISTA (Y = +28 — 4º NÍVEL!)
addOccultSymbol(CFrame.new(-20, Y_ATTIC + 6.0, -58.8), "⛧  O WALRIDER REINA AQUI  ⛧")
addBloodTrail(Vector3.new(-20, Y_ATTIC + 0.53, -38), 18, 0)
buildStoryNPC(
    "NPC_AtticProphet",
    CFrame.new(-20, Y_ATTIC + 0.5, -44) * CFrame.Angles(0, math.rad(180), 0),
    '"Ele está vindo... o enxame vai consumir o Leitão!"',
    5.0
)
for _, cx in { -26, -14 } do
    local candle = makePart({
        Name = "AltarCandle",
        Size = Vector3.new(0.45, 1.4, 0.45),
        CFrame = CFrame.new(cx, Y_ATTIC + 1.2, -52),
        Color = Color3.fromRGB(235, 220, 185),
        Material = Enum.Material.SmoothPlastic,
        Shape = Enum.PartType.Cylinder,
        Parent = mapFolder,
    })
    local cLight = Instance.new("PointLight")
    cLight.Color = Color3.fromRGB(255, 145, 65)
    cLight.Brightness = 1.1
    cLight.Range = 18
    cLight.Shadows = false
    cLight.Parent = candle
end

-- === ITENS PELOS 4 NÍVEIS (3 FUSÍVEIS + PILHAS + REMÉDIOS + BANDANAS) ===
buildFuseItem("Fuse_1_Ground_Cells", Vector3.new(-60, Y_GROUND + 1.4, -36))
buildFuseItem("Fuse_2_Upper_Archives", Vector3.new(48, Y_UPPER + 1.4, -22))
buildFuseItem("Fuse_3_Basement_Boilers", Vector3.new(66, Y_BASEMENT + 1.4, 32))

buildBatteryItem("Bat_Reception", Vector3.new(-94, Y_GROUND + 4.6, -16))
buildBatteryItem("Bat_Infirmary", Vector3.new(16, Y_GROUND + 3.2, -28))
buildBatteryItem("Bat_Cafeteria", Vector3.new(-62, Y_GROUND + 3.8, 22))
buildBatteryItem("Bat_Upper", Vector3.new(-56, Y_UPPER + 4.1, -38))
buildBatteryItem("Bat_Attic", Vector3.new(-10, Y_ATTIC + 1.2, -46))

buildMedicineItem("Med_Infirmary", Vector3.new(34, Y_GROUND + 3.2, -28))
buildMedicineItem("Med_Upper", Vector3.new(12, Y_UPPER + 3.2, 24))
buildMedicineItem("Med_Basement", Vector3.new(-42, Y_BASEMENT + 1.2, 34))
buildMedicineItem("Med_Attic", Vector3.new(-30, Y_ATTIC + 1.2, -46))

buildBandageItem("Band_Infirmary", Vector3.new(0, Y_GROUND + 3.2, -28))
buildBandageItem("Band_Control", Vector3.new(20, Y_GROUND + 4.0, 34))
buildBandageItem("Band_Director", Vector3.new(-24, Y_UPPER + 2.4, -48))
buildBandageItem("Band_Attic", Vector3.new(-20, Y_ATTIC + 1.2, -26))

-- === ILUMINAÇÃO COM LÂMPADAS PISCANDO NOS 4 NÍVEIS + PORTARIA ===
addLamp(
    "Lamp_Gatehouse",
    ghPos + Vector3.new(0, 10.2, 0),
    Color3.fromRGB(235, 225, 175),
    1.6,
    30,
    false,
    true
)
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
    "Fill_G_Control",
    Vector3.new(22, Y_GROUND + FLOOR_H - 0.8, 30),
    Color3.fromRGB(155, 195, 175),
    0.9,
    44,
    false,
    false
)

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
    Vector3.new(50, Y_UPPER + FLOOR_H - 0.8, -34),
    Color3.fromRGB(160, 185, 180),
    0.9,
    46,
    false,
    true
)
addLamp(
    "Fill_Attic",
    Vector3.new(-10, Y_ATTIC + FLOOR_H - 0.8, -24),
    Color3.fromRGB(185, 110, 110),
    0.85,
    48,
    false,
    true
)

-- === 14 NÓS DE PATRULHA (TÉRREO, SUBSOLO E SUPERIOR) ===
local patrolPositions = {
    Vector3.new(56, Y_GROUND + 1.5, 0),
    Vector3.new(18, Y_GROUND + 1.5, 0),
    Vector3.new(-44, Y_GROUND + 1.5, 0),
    Vector3.new(-45, Y_GROUND + 1.5, -24),
    Vector3.new(19, Y_GROUND + 1.5, -26),
    Vector3.new(-45, Y_GROUND + 1.5, 26),
    Vector3.new(-30, Y_BASEMENT + 1.5, -18),
    Vector3.new(-24, Y_BASEMENT + 1.5, 24),
    Vector3.new(44, Y_BASEMENT + 1.5, 24),
    Vector3.new(34, Y_BASEMENT + 1.5, -18),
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
-- PARTE C — O GORDÃO / CHRIS WALKER ("BruteV4" — GORDO DE VERDADE + CORRENTES LONGAS!)
-- =========================================================================
local stalker = Instance.new("Model")
stalker.Name = "Stalker"
stalker.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
stalker:SetAttribute("StalkerRigVersion", "BruteV4")
stalker.Parent = workspace

-- HRP mais largo (3.4) para fisicamente NÃO caber nas passagens estreitas (2.4)!
local hrp = makePart({
    Name = "HumanoidRootPart",
    Size = Vector3.new(3.4, 3.0, 2.4),
    CFrame = CFrame.new(54, Y_GROUND + 5.4, 0) * CFrame.Angles(0, math.rad(90), 0),
    Transparency = 1,
    Anchored = false,
    CanCollide = true,
    Parent = stalker,
})
stalker.PrimaryPart = hrp

local skinPale = Color3.fromRGB(178, 166, 152)
local skinGrime = Color3.fromRGB(122, 114, 104)
local bloodDark = Color3.fromRGB(88, 18, 18)
local pantsBloody = Color3.fromRGB(32, 34, 36)
local ironRust = Color3.fromRGB(72, 54, 42)
local ironDark = Color3.fromRGB(40, 34, 32)

local function makeStalkerPart(
    name: string,
    size: Vector3,
    cf: CFrame,
    color: Color3,
    mat: Enum.Material?,
    meshType: Enum.MeshType?
): Part
    local p = makePart({
        Name = name,
        Size = size,
        CFrame = cf,
        Color = color,
        Material = mat or Enum.Material.Concrete,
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

local function weldStalker(
    parentPart: BasePart,
    name: string,
    size: Vector3,
    offset: CFrame,
    color: Color3,
    mat: Enum.Material?,
    meshType: Enum.MeshType?
): Part
    local p = makeStalkerPart(name, size, parentPart.CFrame * offset, color, mat, meshType)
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

-- Quadril largo e calça suja/ensanguentada
local lowerTorso = makeStalkerPart(
    "LowerTorso",
    Vector3.new(3.9, 1.75, 2.9),
    hrp.CFrame * CFrame.new(0, -1.0, 0),
    pantsBloody,
    Enum.Material.Fabric,
    Enum.MeshType.Head
)
createMotor("RootJoint", hrp, lowerTorso, CFrame.new(0, -1.0, 0), CFrame.new(0, 0, 0))

-- Tronco GORDO e pesado (formato de pêra igual ao Chris Walker — sem aspecto de fisiculturista!)
local upperTorso = makeStalkerPart(
    "UpperTorso",
    Vector3.new(4.3, 3.0, 3.3),
    lowerTorso.CFrame * CFrame.new(0, 1.7, -0.1),
    skinPale,
    Enum.Material.Concrete,
    Enum.MeshType.Head
)
createMotor("Waist", lowerTorso, upperTorso, CFrame.new(0, 0.6, 0), CFrame.new(0, -1.1, 0.1))

-- Barrigão caído por cima da calça + peito largo caído + sujeira/sangue no peito + corcunda larga
weldStalker(
    upperTorso,
    "FatBellyMain",
    Vector3.new(4.5, 2.35, 3.25),
    CFrame.new(0, -0.78, -0.58),
    skinPale,
    Enum.Material.Concrete,
    Enum.MeshType.Sphere
)
weldStalker(
    upperTorso,
    "FatBellyHang",
    Vector3.new(4.2, 1.35, 2.65),
    CFrame.new(0, -1.45, -0.68),
    skinGrime,
    Enum.Material.Concrete,
    Enum.MeshType.Sphere
)
weldStalker(
    upperTorso,
    "HeavyChestL",
    Vector3.new(2.05, 1.45, 1.65),
    CFrame.new(-1.05, 0.35, -0.82),
    skinPale,
    Enum.Material.Concrete,
    Enum.MeshType.Sphere
)
weldStalker(
    upperTorso,
    "HeavyChestR",
    Vector3.new(2.05, 1.45, 1.65),
    CFrame.new(1.05, 0.35, -0.82),
    skinPale,
    Enum.Material.Concrete,
    Enum.MeshType.Sphere
)
weldStalker(
    upperTorso,
    "HunchShoulders",
    Vector3.new(4.1, 1.65, 2.9),
    CFrame.new(0, 1.25, 0.18),
    skinGrime,
    Enum.Material.Concrete,
    Enum.MeshType.Sphere
)
-- Manchas de sangue seco no peito e pescoço (como no print 12!)
weldStalker(
    upperTorso,
    "ChestBlood1",
    Vector3.new(1.8, 1.1, 0.2),
    CFrame.new(0, 0.95, -1.52),
    bloodDark,
    Enum.Material.Concrete,
    Enum.MeshType.Sphere
)
weldStalker(
    upperTorso,
    "BellyGrime",
    Vector3.new(1.6, 0.9, 0.2),
    CFrame.new(-0.9, -0.95, -1.92),
    bloodDark,
    Enum.Material.Concrete,
    Enum.MeshType.Sphere
)

-- Cabeça careca de Chris Walker: pescoço grosso, testa cicatrizada, olhos brilhantes fundos e sorriso ensanguentado!
local head = makeStalkerPart(
    "Head",
    Vector3.new(1.75, 1.95, 1.82),
    upperTorso.CFrame * CFrame.new(0, 2.15, -0.32),
    skinPale,
    Enum.Material.Concrete,
    Enum.MeshType.Head
)
createMotor("Neck", upperTorso, head, CFrame.new(0, 1.35, -0.25), CFrame.new(0, -0.82, 0.1))

weldStalker(
    head,
    "ThickFatNeck",
    Vector3.new(2.05, 1.1, 1.85),
    CFrame.new(0, -0.85, 0.12),
    skinGrime,
    Enum.Material.Concrete,
    Enum.MeshType.Sphere
)
weldStalker(
    head,
    "BloodyMouthArea",
    Vector3.new(1.25, 0.72, 0.45),
    CFrame.new(0, -0.38, -0.74),
    bloodDark,
    Enum.Material.Concrete,
    Enum.MeshType.Sphere
)
weldStalker(
    head,
    "SocketL",
    Vector3.new(0.42, 0.28, 0.24),
    CFrame.new(-0.36, 0.16, -0.78),
    Color3.fromRGB(18, 14, 14),
    Enum.Material.SmoothPlastic,
    Enum.MeshType.Sphere
)
weldStalker(
    head,
    "SocketR",
    Vector3.new(0.42, 0.28, 0.24),
    CFrame.new(0.36, 0.16, -0.78),
    Color3.fromRGB(18, 14, 14),
    Enum.Material.SmoothPlastic,
    Enum.MeshType.Sphere
)
local eyeL = weldStalker(
    head,
    "EyeL",
    Vector3.new(0.18, 0.12, 0.12),
    CFrame.new(-0.36, 0.16, -0.88),
    Color3.fromRGB(240, 250, 245),
    Enum.Material.Neon,
    Enum.MeshType.Sphere
)
weldStalker(
    head,
    "EyeR",
    Vector3.new(0.18, 0.12, 0.12),
    CFrame.new(0.36, 0.16, -0.88),
    Color3.fromRGB(240, 250, 245),
    Enum.Material.Neon,
    Enum.MeshType.Sphere
)
local eyeGlow = Instance.new("PointLight")
eyeGlow.Color = Color3.fromRGB(205, 235, 215)
eyeGlow.Brightness = 0.55
eyeGlow.Range = 6.5
eyeGlow.Shadows = false
eyeGlow.Parent = eyeL
for t = -2, 2 do
    weldStalker(
        head,
        "Tooth_" .. tostring(t),
        Vector3.new(0.13, 0.16, 0.12),
        CFrame.new(t * 0.15, -0.32, -0.92),
        Color3.fromRGB(220, 212, 190),
        Enum.Material.SmoothPlastic,
        Enum.MeshType.Sphere
    )
end

-- Braços grossos e pesados + algemas grossas + CORRENTES LONGAS (10 elos) arrastando até o chão!
for _, side in { -1, 1 } do
    local tag = if side == -1 then "Left" else "Right"
    local upperArm = makeStalkerPart(
        tag .. "UpperArm",
        Vector3.new(1.55, 2.2, 1.55),
        upperTorso.CFrame * CFrame.new(side * 2.55, 0.35, -0.05),
        skinPale,
        Enum.Material.Concrete,
        Enum.MeshType.Head
    )
    createMotor(
        tag .. "Shoulder",
        upperTorso,
        upperArm,
        CFrame.new(side * 2.48, 0.85, -0.05) * CFrame.Angles(math.rad(-8), 0, math.rad(side * 12)),
        CFrame.new(0, 0.72, 0)
    )

    local lowerArm = makeStalkerPart(
        tag .. "LowerArm",
        Vector3.new(1.38, 2.05, 1.38),
        upperArm.CFrame * CFrame.new(0, -1.75, -0.15),
        skinGrime,
        Enum.Material.Concrete,
        Enum.MeshType.Head
    )
    createMotor(
        tag .. "Elbow",
        upperArm,
        lowerArm,
        CFrame.new(0, -0.95, 0) * CFrame.Angles(math.rad(16), 0, 0),
        CFrame.new(0, 0.85, 0)
    )
    weldStalker(
        lowerArm,
        tag .. "Hand",
        Vector3.new(1.22, 1.05, 1.22),
        CFrame.new(0, -1.25, -0.08),
        skinPale,
        Enum.Material.Concrete,
        Enum.MeshType.Sphere
    )

    -- Algema pesada envolvendo o antebraço + 10 elos de corrente longa arrastando no chão!
    weldStalker(
        lowerArm,
        tag .. "ShackleHeavy",
        Vector3.new(1.15, 1.56, 1.56),
        CFrame.new(0, -0.38, 0) * CFrame.Angles(0, 0, math.rad(90)),
        ironRust,
        Enum.Material.CorrodedMetal,
        Enum.MeshType.Cylinder
    )
    local chainRoot = makeStalkerPart(
        tag .. "ChainRoot",
        Vector3.new(0.32, 0.58, 0.24),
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
    for linkIdx = 1, 10 do
        local yDrop = -math.min(linkIdx * 0.42, 3.0)
        local trailBack = if linkIdx <= 7 then linkIdx * 0.16 else 1.12 + (linkIdx - 7) * 0.45
        weldStalker(
            chainRoot,
            tag .. "ChainLink_" .. tostring(linkIdx),
            Vector3.new(0.32, 0.56, 0.22),
            CFrame.new(side * (0.06 * linkIdx), yDrop, trailBack)
                * CFrame.Angles(
                    math.rad(if linkIdx > 7 then 78 else 16),
                    math.rad(if linkIdx % 2 == 0 then 90 else 0),
                    0
                ),
            if linkIdx % 2 == 0 then ironRust else ironDark,
            Enum.Material.CorrodedMetal,
            Enum.MeshType.Sphere
        )
    end
end

-- Pernas grossas e firmes com calça escura rasgada
for _, side in { -1, 1 } do
    local tag = if side == -1 then "Left" else "Right"
    local upperLeg = makeStalkerPart(
        tag .. "UpperLeg",
        Vector3.new(1.72, 1.85, 1.75),
        lowerTorso.CFrame * CFrame.new(side * 1.02, -1.22, 0),
        pantsBloody,
        Enum.Material.Fabric,
        Enum.MeshType.Head
    )
    createMotor(tag .. "Hip", lowerTorso, upperLeg, CFrame.new(side * 1.02, -0.5, 0), CFrame.new(0, 0.72, 0))
    local lowerLeg = makeStalkerPart(
        tag .. "LowerLeg",
        Vector3.new(1.52, 1.65, 1.56),
        upperLeg.CFrame * CFrame.new(0, -1.44, 0.05),
        pantsBloody,
        Enum.Material.Fabric,
        Enum.MeshType.Head
    )
    createMotor(tag .. "Knee", upperLeg, lowerLeg, CFrame.new(0, -0.78, 0), CFrame.new(0, 0.66, -0.04))
    weldStalker(
        lowerLeg,
        tag .. "Foot",
        Vector3.new(1.32, 0.58, 1.88),
        CFrame.new(0, -0.98, -0.24),
        skinGrime,
        Enum.Material.Concrete,
        Enum.MeshType.Sphere
    )
end

local hum = Instance.new("Humanoid")
hum.RigType = Enum.HumanoidRigType.R15
hum.WalkSpeed = 10.2
hum.HipHeight = 3.4
hum.RequiresNeck = false
hum.AutoRotate = true
hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
hum.MaxHealth = 99999
hum.Health = 99999
hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
hum.Parent = stalker
hrp.CanCollide = false
lowerTorso.CanCollide = true
upperTorso.CanCollide = true

-- =========================================================================
-- PARTE D — O WALRIDER (DORMENTE ATÉ A FUGA FINAL; SÓ VISÍVEL NA CÂMERA!)
-- =========================================================================
local walrider = Instance.new("Model")
walrider.Name = "Walrider"
walrider.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
walrider:SetAttribute("Active", false)
walrider.Parent = workspace

local wRoot = makePart({
    Name = "HumanoidRootPart",
    Size = Vector3.new(2.2, 5.2, 1.6),
    CFrame = CFrame.new(-20, Y_ATTIC + 5, -40),
    Transparency = 1,
    Anchored = true,
    CanCollide = false,
    Parent = walrider,
})
walrider.PrimaryPart = wRoot

-- Fumaça negra sinistra (única coisa visível a olho nu sem a filmadora!)
local wSmoke = Instance.new("ParticleEmitter")
wSmoke.Name = "WalriderNaniteSmoke"
wSmoke.Color = ColorSequence.new(Color3.fromRGB(12, 16, 20), Color3.fromRGB(4, 6, 8))
wSmoke.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0.25),
    NumberSequenceKeypoint.new(0.6, 0.45),
    NumberSequenceKeypoint.new(1, 1),
})
wSmoke.Size = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 2.2),
    NumberSequenceKeypoint.new(0.5, 4.2),
    NumberSequenceKeypoint.new(1, 6.0),
})
wSmoke.Lifetime = NumberRange.new(0.8, 1.5)
wSmoke.Rate = 38
wSmoke.Speed = NumberRange.new(1.5, 4.5)
wSmoke.SpreadAngle = Vector2.new(180, 180)
wSmoke.Enabled = false
wSmoke.Parent = wRoot

-- Corpo espectral translúcido (revelado pelo WalriderVisuals.client.luau SOMENTE com a filmadora!)
local wGhostColor = Color3.fromRGB(150, 225, 235)
local function addGhostPart(name: string, size: Vector3, offset: CFrame, meshType: Enum.MeshType)
    local gp = makePart({
        Name = name,
        Size = size,
        CFrame = wRoot.CFrame * offset,
        Color = wGhostColor,
        Material = Enum.Material.ForceField,
        Transparency = 0.25,
        Anchored = true,
        CanCollide = false,
        Parent = walrider,
    })
    addMesh(gp, meshType)
    return gp
end
addGhostPart("GhostTorso", Vector3.new(2.0, 2.8, 1.2), CFrame.new(0, 0.5, 0), Enum.MeshType.Sphere)
addGhostPart("GhostHead", Vector3.new(1.3, 1.45, 1.3), CFrame.new(0, 2.55, 0), Enum.MeshType.Head)
addGhostPart(
    "GhostArmL",
    Vector3.new(0.75, 2.9, 0.75),
    CFrame.new(-1.45, 0.2, -0.3) * CFrame.Angles(math.rad(25), 0, math.rad(-14)),
    Enum.MeshType.Sphere
)
addGhostPart(
    "GhostArmR",
    Vector3.new(0.75, 2.9, 0.75),
    CFrame.new(1.45, 0.2, -0.3) * CFrame.Angles(math.rad(25), 0, math.rad(14)),
    Enum.MeshType.Sphere
)
addGhostPart("GhostTrail", Vector3.new(1.6, 3.2, 1.2), CFrame.new(0, -1.9, 0.35), Enum.MeshType.Sphere)
local wGlow = Instance.new("PointLight")
wGlow.Color = Color3.fromRGB(140, 235, 255)
wGlow.Brightness = 1.6
wGlow.Range = 18
wGlow.Shadows = false
wGlow.Enabled = false
wGlow.Parent = wRoot

if recording then
    ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end

print(
    "[Bootstrap] Mount Massive completo criado: Exterior chuvoso + Floresta + Carro + Portaria + 4 Níveis Mobiliados + Passagens Estreitas + Cofres + NPCs + Gordão (BruteV4) + Walrider!"
)
