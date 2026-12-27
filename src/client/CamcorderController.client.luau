--!strict

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local localPlayer = Players.LocalPlayer
local net = Remotes.Get()

-- Estado da Filmadora 3D (tirar / guardar com [V], Visão Noturna [F], Lanterna da câmera [L])
local camcorderRaised = true
local raiseBlend = 1.0
local nightVisionOn = false
local flashlightOn = true
local isZooming = false
local batteryLevel = Config.BATTERY_START
local stalkerProximity = 0
local recordingStart = os.clock()
local hitFlashAlpha = 0
local currentPhase = "Active"
local fusesInstalled = 0
local fusesRequired = Config.FUSES_REQUIRED
local heartbeatAccum = 0
local heartbeatPulse = 0
local activeSafeId: string? = nil

localPlayer:SetAttribute("CamcorderRaised", camcorderRaised)

-- Limpa instâncias antigas
for _, oldName in { "CamcorderNVColor", "CamcorderDOF" } do
    local old = Lighting:FindFirstChild(oldName)
    if old then
        old:Destroy()
    end
end
for _, oldName in { "LocalCamcorderEmitter", "HeldCamcorderModel" } do
    local old = workspace:FindFirstChild(oldName)
    if old then
        old:Destroy()
    end
end

-- === MODELO 3D DA FILMADORA NA MÃO DO JOGADOR (COM ANIMAÇÃO DE LEVANTAR/GUARDAR) ===
local heldModel = Instance.new("Model")
heldModel.Name = "HeldCamcorderModel"
heldModel.Parent = workspace

local function makeCamPart(
    name: string,
    size: Vector3,
    color: Color3,
    material: Enum.Material,
    shape: Enum.PartType?
): Part
    local p = Instance.new("Part")
    p.Name = name
    p.Size = size
    p.Color = color
    p.Material = material
    p.Anchored = true
    p.CanCollide = false
    p.CanQuery = false
    p.CanTouch = false
    p.CastShadow = false
    if shape then
        p.Shape = shape
    end
    p.Parent = heldModel
    return p
end

local camBody =
    makeCamPart("Body", Vector3.new(0.42, 0.44, 0.88), Color3.fromRGB(26, 28, 30), Enum.Material.Metal)
local camLens = makeCamPart(
    "Lens",
    Vector3.new(0.32, 0.34, 0.34),
    Color3.fromRGB(16, 18, 20),
    Enum.Material.SmoothPlastic,
    Enum.PartType.Cylinder
)
local camLed = makeCamPart(
    "TorchLed",
    Vector3.new(0.10, 0.14, 0.14),
    Color3.fromRGB(255, 240, 200),
    Enum.Material.Neon,
    Enum.PartType.Cylinder
)
local camScreen =
    makeCamPart("FlipScreen", Vector3.new(0.44, 0.30, 0.05), Color3.fromRGB(30, 58, 42), Enum.Material.Neon)
local camRecLed = makeCamPart(
    "RecLed",
    Vector3.new(0.06, 0.06, 0.06),
    Color3.fromRGB(255, 45, 45),
    Enum.Material.Neon,
    Enum.PartType.Ball
)
local camGrip =
    makeCamPart("Strap", Vector3.new(0.08, 0.24, 0.46), Color3.fromRGB(45, 42, 40), Enum.Material.Fabric)

-- === EMISSOR DE LUZ DA FILMADORA (LANTERNA QUENTE + VISÃO NOTURNA VERDE) ===
local camLightPart = Instance.new("Part")
camLightPart.Name = "LocalCamcorderEmitter"
camLightPart.Size = Vector3.new(0.2, 0.2, 0.2)
camLightPart.Anchored = true
camLightPart.CanCollide = false
camLightPart.CanQuery = false
camLightPart.CanTouch = false
camLightPart.Transparency = 1
camLightPart.Parent = workspace

local flashSpotLight = Instance.new("SpotLight")
flashSpotLight.Name = "FlashlightSpot"
flashSpotLight.Face = Enum.NormalId.Front
flashSpotLight.Color = Color3.fromRGB(255, 238, 205)
flashSpotLight.Brightness = 3.6
flashSpotLight.Range = 54
flashSpotLight.Angle = 50
flashSpotLight.Shadows = true
flashSpotLight.Enabled = flashlightOn
flashSpotLight.Parent = camLightPart

local flashFillLight = Instance.new("PointLight")
flashFillLight.Name = "FlashlightSoftFill"
flashFillLight.Color = Color3.fromRGB(235, 220, 195)
flashFillLight.Brightness = 0.45
flashFillLight.Range = 14
flashFillLight.Shadows = false
flashFillLight.Enabled = flashlightOn
flashFillLight.Parent = camLightPart

local nvSpotLight = Instance.new("SpotLight")
nvSpotLight.Name = "NightVisionSpot"
nvSpotLight.Face = Enum.NormalId.Front
nvSpotLight.Color = Color3.fromRGB(165, 255, 195)
nvSpotLight.Brightness = 4.0
nvSpotLight.Range = 68
nvSpotLight.Angle = 84
nvSpotLight.Shadows = true
nvSpotLight.Enabled = false
nvSpotLight.Parent = camLightPart

local nvFillLight = Instance.new("PointLight")
nvFillLight.Name = "NightVisionAmbientFill"
nvFillLight.Color = Color3.fromRGB(115, 225, 145)
nvFillLight.Brightness = 1.15
nvFillLight.Range = 28
nvFillLight.Shadows = false
nvFillLight.Enabled = false
nvFillLight.Parent = camLightPart

local nvColorCorrection = Instance.new("ColorCorrectionEffect")
nvColorCorrection.Name = "CamcorderNVColor"
nvColorCorrection.TintColor = Color3.fromRGB(145, 255, 175)
nvColorCorrection.Saturation = -0.84
nvColorCorrection.Contrast = 0.36
nvColorCorrection.Brightness = 0.14
nvColorCorrection.Enabled = false
nvColorCorrection.Parent = Lighting

local camDof = Instance.new("DepthOfFieldEffect")
camDof.Name = "CamcorderDOF"
camDof.FarIntensity = 0.08
camDof.FocusDistance = 30
camDof.InFocusRadius = 28
camDof.NearIntensity = 0
camDof.Enabled = true
camDof.Parent = Lighting

-- === ÁUDIO LOCAL (BATIMENTO CARDÍACO + CLIQUE DA CÂMERA) ===
local audioFolder = SoundService:FindFirstChild("OutlastLocalAudio")
if not audioFolder then
    audioFolder = Instance.new("Folder")
    audioFolder.Name = "OutlastLocalAudio"
    audioFolder.Parent = SoundService
end

local heartbeatSound = Instance.new("Sound")
heartbeatSound.Name = "HeartbeatPulse"
heartbeatSound.SoundId = "rbxassetid://9114221580"
heartbeatSound.Volume = 0
heartbeatSound.Parent = audioFolder

local clickSound = Instance.new("Sound")
clickSound.Name = "CamcorderClick"
clickSound.SoundId = "rbxassetid://9113880168"
clickSound.Volume = 0.45
clickSound.PlaybackSpeed = 1.15
clickSound.Parent = audioFolder

local function playClick()
    pcall(function()
        clickSound:Play()
    end)
end

-- === HUD ESTILO OUTLAST AUTÊNTICO (SEM SOBREPOR O CHAT DO ROBLOX!) ===
local playerGui = localPlayer:WaitForChild("PlayerGui")
local oldGui = playerGui:FindFirstChild("OutlastCamcorderHUD")
if oldGui then
    oldGui:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "OutlastCamcorderHUD"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 10
gui.Parent = playerGui

-- Vinheta carmesim sutil só nas bordas (batimento cardíaco / baixa sanidade)
local function createEdge(name: string, size: UDim2, pos: UDim2): Frame
    local f = Instance.new("Frame")
    f.Name = name
    f.Size = size
    f.Position = pos
    f.BackgroundColor3 = Color3.fromRGB(95, 6, 10)
    f.BackgroundTransparency = 1
    f.BorderSizePixel = 0
    f.ZIndex = 1
    f.Parent = gui
    return f
end

local edgeTop = createEdge("EdgeTop", UDim2.new(1, 0, 0, 38), UDim2.new(0, 0, 0, 0))
local edgeBottom = createEdge("EdgeBottom", UDim2.new(1, 0, 0, 38), UDim2.new(0, 0, 1, -38))
local edgeLeft = createEdge("EdgeLeft", UDim2.new(0, 38, 1, 0), UDim2.new(0, 0, 0, 0))
local edgeRight = createEdge("EdgeRight", UDim2.new(0, 38, 1, 0), UDim2.new(1, -38, 0, 0))

local hitOverlay = Instance.new("Frame")
hitOverlay.Name = "HitOverlay"
hitOverlay.Size = UDim2.fromScale(1, 1)
hitOverlay.BackgroundColor3 = Color3.fromRGB(165, 10, 10)
hitOverlay.BackgroundTransparency = 1
hitOverlay.BorderSizePixel = 0
hitOverlay.ZIndex = 9
hitOverlay.Parent = gui

-- Container do Visor da Filmadora (só visível quando a filmadora está levantada!)
local viewfinder = Instance.new("Frame")
viewfinder.Name = "OutlastViewfinder"
viewfinder.Size = UDim2.fromScale(1, 1)
viewfinder.BackgroundTransparency = 1
viewfinder.ZIndex = 3
viewfinder.Parent = gui

local function createBracket(pos: UDim2, anchorX: number, anchorY: number, dirX: number, dirY: number)
    local hBar = Instance.new("Frame")
    hBar.Size = UDim2.fromOffset(36, 2)
    hBar.Position = pos
    hBar.AnchorPoint = Vector2.new(anchorX, anchorY)
    hBar.BackgroundColor3 = Color3.fromRGB(230, 245, 232)
    hBar.BackgroundTransparency = 0.28
    hBar.BorderSizePixel = 0
    hBar.Parent = viewfinder

    local vBar = Instance.new("Frame")
    vBar.Size = UDim2.fromOffset(2, 36)
    vBar.Position = UDim2.new(
        pos.X.Scale,
        pos.X.Offset + (if dirX < 0 then -34 else 0),
        pos.Y.Scale,
        pos.Y.Offset + (if dirY < 0 then -34 else 0)
    )
    vBar.BackgroundColor3 = Color3.fromRGB(230, 245, 232)
    vBar.BackgroundTransparency = 0.28
    vBar.BorderSizePixel = 0
    vBar.Parent = viewfinder
end

createBracket(UDim2.new(0, 22, 0, 56), 0, 0, 1, 1)
createBracket(UDim2.new(1, -22, 0, 56), 1, 0, -1, 1)
createBracket(UDim2.new(0, 22, 1, -22), 0, 1, 1, -1)
createBracket(UDim2.new(1, -22, 1, -22), 1, 1, -1, -1)

-- Mira central + barra de zoom estilo Outlast (topo centro)
local zoomBarBg = Instance.new("Frame")
zoomBarBg.Size = UDim2.fromOffset(180, 6)
zoomBarBg.Position = UDim2.new(0.5, -90, 0, 28)
zoomBarBg.BackgroundColor3 = Color3.fromRGB(20, 26, 22)
zoomBarBg.BackgroundTransparency = 0.35
zoomBarBg.BorderSizePixel = 0
zoomBarBg.Parent = viewfinder
local zoomBarFill = Instance.new("Frame")
zoomBarFill.Size = UDim2.fromScale(0.15, 1)
zoomBarFill.BackgroundColor3 = Color3.fromRGB(220, 240, 225)
zoomBarFill.BorderSizePixel = 0
zoomBarFill.Parent = zoomBarBg

local zoomLabel = Instance.new("TextLabel")
zoomLabel.Size = UDim2.fromOffset(220, 18)
zoomLabel.Position = UDim2.new(0.5, -110, 0, 38)
zoomLabel.BackgroundTransparency = 1
zoomLabel.Font = Enum.Font.Code
zoomLabel.TextSize = 12
zoomLabel.TextColor3 = Color3.fromRGB(215, 235, 220)
zoomLabel.Text = "W ────────── T"
zoomLabel.Parent = viewfinder

-- Marcação ● REC + timecode no topo centro-esquerdo (fora da barra do Roblox!)
local recDot = Instance.new("Frame")
recDot.Size = UDim2.fromOffset(12, 12)
recDot.Position = UDim2.new(0, 185, 0, 22)
recDot.BackgroundColor3 = Color3.fromRGB(240, 45, 45)
recDot.BorderSizePixel = 0
recDot.Parent = viewfinder
local recCorner = Instance.new("UICorner")
recCorner.CornerRadius = UDim.new(1, 0)
recCorner.Parent = recDot

local recLabel = Instance.new("TextLabel")
recLabel.Size = UDim2.fromOffset(220, 22)
recLabel.Position = UDim2.new(0, 204, 0, 17)
recLabel.BackgroundTransparency = 1
recLabel.Font = Enum.Font.Code
recLabel.TextSize = 18
recLabel.TextXAlignment = Enum.TextXAlignment.Left
recLabel.TextColor3 = Color3.fromRGB(240, 245, 240)
recLabel.Text = "REC  00:00:00"
recLabel.Parent = viewfinder

-- Marcações HD / AUTO / F2.4 (baixo esquerdo, igual ao Outlast!)
local camTechLabel = Instance.new("TextLabel")
camTechLabel.Size = UDim2.fromOffset(120, 56)
camTechLabel.Position = UDim2.new(0, 36, 1, -130)
camTechLabel.BackgroundTransparency = 1
camTechLabel.Font = Enum.Font.Code
camTechLabel.TextSize = 13
camTechLabel.TextXAlignment = Enum.TextXAlignment.Left
camTechLabel.TextYAlignment = Enum.TextYAlignment.Bottom
camTechLabel.TextColor3 = Color3.fromRGB(215, 235, 220)
camTechLabel.Text = "[HD]\nAUTO\nF2.4  AWB"
camTechLabel.Parent = viewfinder

-- === PAINEL DIREITO LIMPO: BATERIA + VIDA + SANIDADE + REMÉDIO/BANDANA + MISSÃO ===
local rightPanel = Instance.new("Frame")
rightPanel.Name = "StatusAndMissionPanel"
rightPanel.Size = UDim2.fromOffset(296, 250)
rightPanel.Position = UDim2.new(1, -328, 0, 62)
rightPanel.BackgroundColor3 = Color3.fromRGB(10, 14, 14)
rightPanel.BackgroundTransparency = 0.42
rightPanel.BorderSizePixel = 0
rightPanel.ZIndex = 4
rightPanel.Parent = gui
local rpCorner = Instance.new("UICorner")
rpCorner.CornerRadius = UDim.new(0, 6)
rpCorner.Parent = rightPanel
local rpStroke = Instance.new("UIStroke")
rpStroke.Color = Color3.fromRGB(120, 165, 138)
rpStroke.Transparency = 0.58
rpStroke.Thickness = 1
rpStroke.Parent = rightPanel

local function makeBar(
    parent: Instance,
    yPos: number,
    labelText: string,
    barColor: Color3
): (TextLabel, Frame)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -20, 0, 16)
    lbl.Position = UDim2.fromOffset(10, yPos)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.Code
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextColor3 = Color3.fromRGB(220, 235, 225)
    lbl.Text = labelText
    lbl.ZIndex = 5
    lbl.Parent = parent

    local bg = Instance.new("Frame")
    bg.Size = UDim2.new(1, -20, 0, 7)
    bg.Position = UDim2.fromOffset(10, yPos + 17)
    bg.BackgroundColor3 = Color3.fromRGB(28, 34, 32)
    bg.BorderSizePixel = 0
    bg.ZIndex = 5
    bg.Parent = parent
    local c1 = Instance.new("UICorner")
    c1.CornerRadius = UDim.new(0, 3)
    c1.Parent = bg

    local fill = Instance.new("Frame")
    fill.Size = UDim2.fromScale(1, 1)
    fill.BackgroundColor3 = barColor
    fill.BorderSizePixel = 0
    fill.ZIndex = 6
    fill.Parent = bg
    local c2 = Instance.new("UICorner")
    c2.CornerRadius = UDim.new(0, 3)
    c2.Parent = fill

    return lbl, fill
end

local batLbl, batFill =
    makeBar(rightPanel, 8, "CÂMERA NV: 90% | PILHAS: 2 [R]", Color3.fromRGB(110, 240, 145))
local hpLbl, hpFill = makeBar(rightPanel, 38, "SAÚDE: 100% | BANDANA: 1 [2]", Color3.fromRGB(230, 85, 85))
local sanLbl, sanFill =
    makeBar(rightPanel, 68, "SANIDADE: 100% | REMÉDIO: 1 [1]", Color3.fromRGB(130, 185, 250))

local modeLabel = Instance.new("TextLabel")
modeLabel.Size = UDim2.new(1, -20, 0, 18)
modeLabel.Position = UDim2.fromOffset(10, 99)
modeLabel.BackgroundTransparency = 1
modeLabel.Font = Enum.Font.Code
modeLabel.TextSize = 12
modeLabel.TextXAlignment = Enum.TextXAlignment.Left
modeLabel.TextColor3 = Color3.fromRGB(255, 232, 165)
modeLabel.Text = "CÂMERA [V]: ON | LANTERNA [L]: ON | NV [F]: OFF"
modeLabel.ZIndex = 5
modeLabel.Parent = rightPanel

local bpmLabel = Instance.new("TextLabel")
bpmLabel.Size = UDim2.new(1, -20, 0, 20)
bpmLabel.Position = UDim2.fromOffset(10, 120)
bpmLabel.BackgroundTransparency = 1
bpmLabel.Font = Enum.Font.Code
bpmLabel.TextSize = 13
bpmLabel.TextXAlignment = Enum.TextXAlignment.Left
bpmLabel.TextColor3 = Color3.fromRGB(165, 225, 180)
bpmLabel.Text = "♥ 68 BPM — CALMO"
bpmLabel.ZIndex = 5
bpmLabel.Parent = rightPanel

local divider = Instance.new("Frame")
divider.Size = UDim2.new(1, -20, 0, 1)
divider.Position = UDim2.fromOffset(10, 144)
divider.BackgroundColor3 = Color3.fromRGB(100, 140, 115)
divider.BackgroundTransparency = 0.5
divider.BorderSizePixel = 0
divider.ZIndex = 5
divider.Parent = rightPanel

local objTitle = Instance.new("TextLabel")
objTitle.Size = UDim2.new(1, -20, 0, 18)
objTitle.Position = UDim2.fromOffset(10, 150)
objTitle.BackgroundTransparency = 1
objTitle.Font = Enum.Font.Code
objTitle.TextSize = 13
objTitle.TextXAlignment = Enum.TextXAlignment.Left
objTitle.TextColor3 = Color3.fromRGB(150, 245, 175)
objTitle.Text = "OBJETIVO — FUGA DO MANICÔMIO"
objTitle.ZIndex = 5
objTitle.Parent = rightPanel

local objMainText = Instance.new("TextLabel")
objMainText.Size = UDim2.new(1, -20, 0, 48)
objMainText.Position = UDim2.fromOffset(10, 168)
objMainText.BackgroundTransparency = 1
objMainText.Font = Enum.Font.GothamMedium
objMainText.TextSize = 12
objMainText.TextWrapped = true
objMainText.TextXAlignment = Enum.TextXAlignment.Left
objMainText.TextYAlignment = Enum.TextYAlignment.Top
objMainText.TextColor3 = Color3.fromRGB(238, 242, 238)
objMainText.Text =
    "Passe pela Portaria, explore o Manicômio, pegue 3 Fusíveis e ligue o Gerador no Subsolo."
objMainText.ZIndex = 5
objMainText.Parent = rightPanel

local objProgress = Instance.new("TextLabel")
objProgress.Size = UDim2.new(1, -20, 0, 26)
objProgress.Position = UDim2.fromOffset(10, 218)
objProgress.BackgroundTransparency = 1
objProgress.Font = Enum.Font.Code
objProgress.TextSize = 12
objProgress.TextWrapped = true
objProgress.TextXAlignment = Enum.TextXAlignment.Left
objProgress.TextColor3 = Color3.fromRGB(255, 210, 110)
objProgress.Text = "Fusíveis: 0/3 instalados | Mochila: 0"
objProgress.ZIndex = 5
objProgress.Parent = rightPanel

-- Barra de Stamina + Controles no rodapé
local staminaBg = Instance.new("Frame")
staminaBg.Size = UDim2.fromOffset(180, 7)
staminaBg.Position = UDim2.new(0, 36, 1, -60)
staminaBg.BackgroundColor3 = Color3.fromRGB(25, 30, 28)
staminaBg.BorderSizePixel = 0
staminaBg.ZIndex = 5
staminaBg.Parent = gui
local staminaFill = Instance.new("Frame")
staminaFill.Size = UDim2.fromScale(1, 1)
staminaFill.BackgroundColor3 = Color3.fromRGB(215, 235, 220)
staminaFill.BorderSizePixel = 0
staminaFill.ZIndex = 6
staminaFill.Parent = staminaBg

local controlsHint = Instance.new("TextLabel")
controlsHint.Size = UDim2.fromOffset(760, 22)
controlsHint.Position = UDim2.new(1, -796, 1, -50)
controlsHint.BackgroundTransparency = 1
controlsHint.Font = Enum.Font.Code
controlsHint.TextSize = 12
controlsHint.TextXAlignment = Enum.TextXAlignment.Right
controlsHint.TextColor3 = Color3.fromRGB(190, 205, 195)
controlsHint.Text =
    "[V] Câmera  [F] Visão Noturna  [L] Lanterna  [R] Pilha  [1] Remédio  [2] Bandana  [Shift] Correr  [C] Agachar"
controlsHint.ZIndex = 5
controlsHint.Parent = gui

-- === MODAL DE TECLADO DE COFRE (DIGITAR SENHA DE 4 DÍGITOS) ===
local safeModal = Instance.new("Frame")
safeModal.Name = "SafeKeypadModal"
safeModal.Size = UDim2.fromOffset(320, 210)
safeModal.Position = UDim2.fromScale(0.5, 0.5)
safeModal.AnchorPoint = Vector2.new(0.5, 0.5)
safeModal.BackgroundColor3 = Color3.fromRGB(14, 18, 18)
safeModal.Visible = false
safeModal.ZIndex = 20
safeModal.Parent = gui
local smCorner = Instance.new("UICorner")
smCorner.CornerRadius = UDim.new(0, 8)
smCorner.Parent = safeModal
local smStroke = Instance.new("UIStroke")
smStroke.Color = Color3.fromRGB(150, 220, 175)
smStroke.Thickness = 1.5
smStroke.Parent = safeModal

local safeTitle = Instance.new("TextLabel")
safeTitle.Size = UDim2.new(1, -20, 0, 28)
safeTitle.Position = UDim2.fromOffset(10, 12)
safeTitle.BackgroundTransparency = 1
safeTitle.Font = Enum.Font.Code
safeTitle.TextSize = 16
safeTitle.TextColor3 = Color3.fromRGB(165, 245, 190)
safeTitle.Text = "COFRE TRANCADO — DIGITE A SENHA"
safeTitle.ZIndex = 21
safeTitle.Parent = safeModal

local safeHintLbl = Instance.new("TextLabel")
safeHintLbl.Size = UDim2.new(1, -24, 0, 38)
safeHintLbl.Position = UDim2.fromOffset(12, 42)
safeHintLbl.BackgroundTransparency = 1
safeHintLbl.Font = Enum.Font.Gotham
safeHintLbl.TextSize = 13
safeHintLbl.TextWrapped = true
safeHintLbl.TextColor3 = Color3.fromRGB(220, 225, 220)
safeHintLbl.Text = "Procure o bilhete com o código de 4 dígitos."
safeHintLbl.ZIndex = 21
safeHintLbl.Parent = safeModal

local codeBox = Instance.new("TextBox")
codeBox.Size = UDim2.new(1, -40, 0, 38)
codeBox.Position = UDim2.fromOffset(20, 90)
codeBox.BackgroundColor3 = Color3.fromRGB(24, 30, 28)
codeBox.Font = Enum.Font.Code
codeBox.TextSize = 22
codeBox.TextColor3 = Color3.fromRGB(255, 235, 160)
codeBox.PlaceholderText = "0000"
codeBox.Text = ""
codeBox.ClearTextOnFocus = false
codeBox.ZIndex = 21
codeBox.Parent = safeModal

local unlockBtn = Instance.new("TextButton")
unlockBtn.Size = UDim2.fromOffset(130, 36)
unlockBtn.Position = UDim2.fromOffset(20, 146)
unlockBtn.BackgroundColor3 = Color3.fromRGB(48, 125, 76)
unlockBtn.Font = Enum.Font.Code
unlockBtn.TextSize = 15
unlockBtn.TextColor3 = Color3.fromRGB(245, 255, 245)
unlockBtn.Text = "ABRIR COFRE"
unlockBtn.ZIndex = 21
unlockBtn.Parent = safeModal

local closeSafeBtn = Instance.new("TextButton")
closeSafeBtn.Size = UDim2.fromOffset(120, 36)
closeSafeBtn.Position = UDim2.fromOffset(180, 146)
closeSafeBtn.BackgroundColor3 = Color3.fromRGB(115, 42, 42)
closeSafeBtn.Font = Enum.Font.Code
closeSafeBtn.TextSize = 15
closeSafeBtn.TextColor3 = Color3.fromRGB(255, 240, 240)
closeSafeBtn.Text = "FECHAR"
closeSafeBtn.ZIndex = 21
closeSafeBtn.Parent = safeModal

local function closeSafeModal()
    safeModal.Visible = false
    activeSafeId = nil
    UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
    UserInputService.MouseIconEnabled = false
end

unlockBtn.MouseButton1Click:Connect(function()
    if activeSafeId then
        net.SafeUnlockRequest:FireServer(activeSafeId, codeBox.Text)
    end
end)
closeSafeBtn.MouseButton1Click:Connect(closeSafeModal)

net.SafePromptOpened.OnClientEvent:Connect(function(safeId: string, msg: string)
    if msg == "UNLOCKED" then
        playClick()
        safeHintLbl.Text = "COFRE ABERTO! Você pegou Pilha + Remédio + Bandana!"
        task.delay(1.1, closeSafeModal)
        return
    elseif msg == "WRONG" then
        safeHintLbl.Text = "SENHA INCORRETA! Olhe os bilhetes nas mesas próximas."
        codeBox.Text = ""
        return
    end
    activeSafeId = safeId
    safeHintLbl.Text = msg
    codeBox.Text = ""
    safeModal.Visible = true
    UserInputService.MouseBehavior = Enum.MouseBehavior.Default
    UserInputService.MouseIconEnabled = true
end)

-- === LÓGICA DE LUZES E ANIMAÇÃO DA FILMADORA ===
local function applyLightVisuals()
    local nvActive = camcorderRaised and nightVisionOn
    local flashActive = camcorderRaised and flashlightOn and not nightVisionOn

    nvSpotLight.Enabled = nvActive
    nvFillLight.Enabled = nvActive
    nvColorCorrection.Enabled = nvActive

    flashSpotLight.Enabled = flashActive
    flashFillLight.Enabled = flashActive

    camLed.Color = if nvActive
        then Color3.fromRGB(110, 255, 145)
        elseif flashActive then Color3.fromRGB(255, 240, 200)
        else Color3.fromRGB(40, 44, 42)
    camScreen.Color = if nvActive
        then Color3.fromRGB(55, 165, 85)
        elseif camcorderRaised then Color3.fromRGB(32, 58, 48)
        else Color3.fromRGB(14, 16, 16)

    viewfinder.Visible = camcorderRaised
    localPlayer:SetAttribute("CamcorderRaised", camcorderRaised)
end

local function setNightVision(enabled: boolean)
    nightVisionOn = enabled
    if enabled then
        camcorderRaised = true
        flashlightOn = false
    end
    applyLightVisuals()
end

UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
    if gameProcessed or safeModal.Visible then
        if input.KeyCode == Enum.KeyCode.Escape and safeModal.Visible then
            closeSafeModal()
        end
        return
    end
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        if camcorderRaised then
            isZooming = true
        end
        return
    end

    local key = input.KeyCode
    if key == Enum.KeyCode.V then
        if localPlayer:GetAttribute("Status") ~= "Alive" then
            return
        end
        camcorderRaised = not camcorderRaised
        if not camcorderRaised and nightVisionOn then
            nightVisionOn = false
            net.ToggleNightVision:FireServer(false)
        end
        isZooming = false
        playClick()
        applyLightVisuals()
    elseif key == Enum.KeyCode.F then
        if localPlayer:GetAttribute("Status") ~= "Alive" then
            setNightVision(false)
            return
        end
        local nextState = not nightVisionOn
        if nextState and batteryLevel <= 0.5 then
            return
        end
        setNightVision(nextState)
        playClick()
        net.ToggleNightVision:FireServer(nextState)
    elseif key == Enum.KeyCode.L or key == Enum.KeyCode.T then
        if localPlayer:GetAttribute("Status") ~= "Alive" then
            return
        end
        if not camcorderRaised then
            camcorderRaised = true
        end
        flashlightOn = not flashlightOn
        if flashlightOn and nightVisionOn then
            nightVisionOn = false
            net.ToggleNightVision:FireServer(false)
        end
        applyLightVisuals()
        playClick()
    elseif key == Enum.KeyCode.R then
        if localPlayer:GetAttribute("Status") == "Alive" then
            net.InteractRequest:FireServer("ReloadBattery")
            playClick()
        end
    elseif key == Enum.KeyCode.One or key == Enum.KeyCode.H then
        if localPlayer:GetAttribute("Status") == "Alive" then
            net.InteractRequest:FireServer("UseMedicine")
            playClick()
        end
    elseif key == Enum.KeyCode.Two or key == Enum.KeyCode.B then
        if localPlayer:GetAttribute("Status") == "Alive" then
            net.InteractRequest:FireServer("UseBandage")
            playClick()
        end
    end
end)

UserInputService.InputEnded:Connect(function(input: InputObject)
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        isZooming = false
    end
end)

localPlayer:GetAttributeChangedSignal("Status"):Connect(function()
    if localPlayer:GetAttribute("Status") ~= "Alive" then
        flashlightOn = false
        setNightVision(false)
    end
end)

net.BatteryUpdated.OnClientEvent:Connect(function(battery: number, nvEnabled: boolean)
    batteryLevel = battery
    setNightVision(nvEnabled)
end)

net.MatchStateChanged.OnClientEvent:Connect(function(phase: string, payload: { [string]: any }?)
    currentPhase = phase
    if payload then
        if typeof(payload.message) == "string" then
            objMainText.Text = payload.message
        end
        if typeof(payload.fusesInstalled) == "number" then
            fusesInstalled = payload.fusesInstalled
        end
        if typeof(payload.fusesRequired) == "number" then
            fusesRequired = payload.fusesRequired
        end
    end
end)

net.StalkerProximity.OnClientEvent:Connect(function(intensity: number)
    stalkerProximity = math.clamp(intensity, 0, 1)
end)

net.StalkerEventFx.OnClientEvent:Connect(function(kind: string)
    if kind == "HitImpact" or kind == "PulledFromLocker" then
        hitFlashAlpha = 0.72
    end
end)

applyLightVisuals()

RunService.RenderStepped:Connect(function(dt: number)
    local cam = workspace.CurrentCamera
    if not cam then
        return
    end

    camLightPart.CFrame = cam.CFrame

    -- Animação suave da filmadora 3D levantando (visor) e abaixando (guardada na mão)
    local targetBlend = if camcorderRaised then 1 else 0
    local blendAlpha = 1 - (1 - 0.16) ^ (dt * 60)
    raiseBlend += (targetBlend - raiseBlend) * blendAlpha

    local isHidden = localPlayer:GetAttribute("IsHidden") == true
    local inIntro = localPlayer:GetAttribute("InIntroCutscene") == true
    if isHidden or inIntro then
        camBody.CFrame = CFrame.new(0, -500, 0)
        camLens.CFrame = CFrame.new(0, -500, 0)
        camLed.CFrame = CFrame.new(0, -500, 0)
        camScreen.CFrame = CFrame.new(0, -500, 0)
        camRecLed.CFrame = CFrame.new(0, -500, 0)
        camGrip.CFrame = CFrame.new(0, -500, 0)
    else
        local sway = math.sin(os.clock() * 2.1) * 0.014
        -- Quando levantada fica discreta no canto inferior direito; quando abaixada desce na mão
        local raisedCF = CFrame.new(0.82, -0.58 + sway, -1.32)
            * CFrame.Angles(math.rad(4), math.rad(-10), math.rad(-3))
        local loweredCF = CFrame.new(0.95, -1.32 + sway, -1.10)
            * CFrame.Angles(math.rad(-26), math.rad(-22), math.rad(8))
        local baseCF = cam.CFrame * loweredCF:Lerp(raisedCF, raiseBlend)

        camBody.CFrame = baseCF
        camLens.CFrame = baseCF * CFrame.new(0, 0.02, -0.52) * CFrame.Angles(0, math.rad(90), 0)
        camLed.CFrame = baseCF * CFrame.new(0, 0.24, -0.38) * CFrame.Angles(0, math.rad(90), 0)
        camScreen.CFrame = baseCF * CFrame.new(-0.36, 0.02, 0.08) * CFrame.Angles(0, math.rad(22), 0)
        camRecLed.CFrame = baseCF * CFrame.new(0.14, 0.16, 0.45)
        camGrip.CFrame = baseCF * CFrame.new(0.24, 0, 0.02)
    end

    local targetFov = if isZooming and camcorderRaised then Config.ZOOM_FOV else Config.DEFAULT_FOV
    local fovAlpha = 1 - (1 - 0.16) ^ (dt * 60)
    cam.FieldOfView += (targetFov - cam.FieldOfView) * fovAlpha
    local zoomRatio = math.clamp(
        (Config.DEFAULT_FOV - cam.FieldOfView) / math.max(1, Config.DEFAULT_FOV - Config.ZOOM_FOV),
        0.08,
        1
    )
    zoomBarFill.Size = UDim2.fromScale(zoomRatio, 1)

    if camcorderRaised and nightVisionOn then
        if batteryLevel < 15 then
            nvSpotLight.Brightness = if math.random() < 0.18 then 0.9 else 4.0
        else
            nvSpotLight.Brightness = 4.0
        end
    end

    local sanity = (localPlayer:GetAttribute("Sanity") :: number?) or 100
    local lowSanityFactor = math.clamp((45 - sanity) / 45, 0, 1)

    -- Batimento cardíaco dinâmico por proximidade do Gordão/Walrider ou baixa sanidade
    local stress = math.max(stalkerProximity, lowSanityFactor * 0.65)
    local bpm = math.floor(68 + stress * 105)
    local beatPeriod = 60 / math.max(bpm, 60)
    heartbeatAccum += dt
    if heartbeatAccum >= beatPeriod then
        heartbeatAccum -= beatPeriod
        if stress > 0.12 then
            heartbeatPulse = 0.25 + stress * 0.75
            heartbeatSound.Volume = math.clamp(0.15 + stress * 0.85, 0, 1)
            heartbeatSound.PlaybackSpeed = 0.9 + stress * 0.45
            pcall(function()
                heartbeatSound:Play()
            end)
        end
    end
    heartbeatPulse = math.max(0, heartbeatPulse - dt * 3.0)

    local edgeAlpha = if stress > 0.15
        then math.clamp(1 - (stress * 0.20 + heartbeatPulse * 0.26), 0.50, 1)
        else 1
    edgeTop.BackgroundTransparency = edgeAlpha
    edgeBottom.BackgroundTransparency = edgeAlpha
    edgeLeft.BackgroundTransparency = edgeAlpha
    edgeRight.BackgroundTransparency = edgeAlpha

    if stalkerProximity > 0.65 then
        bpmLabel.Text = string.format("♥ %d BPM — PERIGO IMINENTE!", bpm)
        bpmLabel.TextColor3 = Color3.fromRGB(255, 75, 75)
    elseif stalkerProximity > 0.25 then
        bpmLabel.Text = string.format("♥ %d BPM — ALGO ESTÁ PERTO", bpm)
        bpmLabel.TextColor3 = Color3.fromRGB(255, 165, 90)
    elseif lowSanityFactor > 0.2 then
        bpmLabel.Text = string.format("♥ %d BPM — SANIDADE BAIXA!", bpm)
        bpmLabel.TextColor3 = Color3.fromRGB(165, 175, 255)
    else
        bpmLabel.Text = string.format("♥ %d BPM — CALMO", bpm)
        bpmLabel.TextColor3 = Color3.fromRGB(165, 225, 180)
    end

    if hitFlashAlpha > 0.01 then
        hitFlashAlpha = math.max(0, hitFlashAlpha - dt * 1.4)
        hitOverlay.BackgroundTransparency = 1 - hitFlashAlpha
    else
        hitOverlay.BackgroundTransparency = 1
    end

    local elapsed = os.clock() - recordingStart
    local hours = math.floor(elapsed / 3600)
    local mins = math.floor((elapsed % 3600) / 60)
    local secs = math.floor(elapsed % 60)
    recLabel.Text = string.format("REC  %02d:%02d:%02d", hours, mins, secs)
    local blinkOn = (secs % 2) == 0
    recDot.Visible = blinkOn
    camRecLed.Color = if blinkOn and camcorderRaised
        then Color3.fromRGB(255, 40, 40)
        else Color3.fromRGB(55, 12, 12)

    local spare = (localPlayer:GetAttribute("SpareBatteries") :: number?) or 0
    local meds = (localPlayer:GetAttribute("Medicines") :: number?) or 0
    local bands = (localPlayer:GetAttribute("Bandages") :: number?) or 0
    local carried = (localPlayer:GetAttribute("CarriedFuses") :: number?) or 0
    local stam = (localPlayer:GetAttribute("Stamina") :: number?) or Config.MAX_STAMINA

    local char = localPlayer.Character
    local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
    local hp = if hum then math.floor(hum.Health + 0.5) else 100

    staminaFill.Size = UDim2.fromScale(math.clamp(stam / Config.MAX_STAMINA, 0, 1), 1)
    batFill.Size = UDim2.fromScale(math.clamp(batteryLevel / Config.BATTERY_MAX, 0, 1), 1)
    batFill.BackgroundColor3 = if batteryLevel < 20
        then Color3.fromRGB(240, 75, 75)
        else Color3.fromRGB(110, 240, 145)
    hpFill.Size = UDim2.fromScale(math.clamp(hp / Config.MAX_HEALTH, 0, 1), 1)
    sanFill.Size = UDim2.fromScale(math.clamp(sanity / Config.MAX_SANITY, 0, 1), 1)

    batLbl.Text = string.format("CÂMERA NV: %d%% | PILHAS: %d [R]", math.floor(batteryLevel + 0.5), spare)
    hpLbl.Text = string.format("SAÚDE: %d%% | BANDANA: %d [2]", hp, bands)
    sanLbl.Text = string.format("SANIDADE: %d%% | REMÉDIO: %d [1]", math.floor(sanity + 0.5), meds)
    modeLabel.Text = string.format(
        "CÂM [V]: %s | LANT [L]: %s | NV [F]: %s",
        if camcorderRaised then "ON" else "OFF",
        if camcorderRaised and flashlightOn and not nightVisionOn then "ON" else "OFF",
        if camcorderRaised and nightVisionOn then "ON" else "OFF"
    )

    if currentPhase == "Escape" then
        objProgress.Text = "WALRIDER SOLTO! Use [V]/[F] para vê-lo e corra ao Portão!"
        objProgress.TextColor3 = Color3.fromRGB(120, 255, 145)
    elseif currentPhase == "Victory" then
        objProgress.Text = "VITÓRIA — VOCÊ ESCAPOU DO MANICÔMIO!"
        objProgress.TextColor3 = Color3.fromRGB(120, 255, 165)
    elseif currentPhase == "Defeat" then
        objProgress.Text = "DERROTA — TODOS CAÍRAM"
        objProgress.TextColor3 = Color3.fromRGB(255, 90, 90)
    else
        objProgress.Text =
            string.format("Fusíveis: %d/%d instalados | Mochila: %d", fusesInstalled, fusesRequired, carried)
        objProgress.TextColor3 = Color3.fromRGB(255, 210, 110)
    end
end)
