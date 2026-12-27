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

-- Limpa efeitos antigos se recarregar
for _, oldName in { "CamcorderNVColor", "CamcorderDOF", "HorrorVignetteColor" } do
    local old = Lighting:FindFirstChild(oldName)
    if old then
        old:Destroy()
    end
end
local oldEmitter = workspace:FindFirstChild("LocalCamcorderEmitter")
if oldEmitter then
    oldEmitter:Destroy()
end

-- === EMISSOR DE LUZ NA CÂMERA (LANTERNA QUENTE + VISÃO NOTURNA VERDE) ===
local camLightPart = Instance.new("Part")
camLightPart.Name = "LocalCamcorderEmitter"
camLightPart.Size = Vector3.new(0.2, 0.2, 0.2)
camLightPart.Anchored = true
camLightPart.CanCollide = false
camLightPart.CanQuery = false
camLightPart.CanTouch = false
camLightPart.Transparency = 1
camLightPart.Parent = workspace

-- Lanterna tática (feixe quente focado para suspense)
local flashSpotLight = Instance.new("SpotLight")
flashSpotLight.Name = "FlashlightSpot"
flashSpotLight.Face = Enum.NormalId.Front
flashSpotLight.Color = Color3.fromRGB(255, 238, 205)
flashSpotLight.Brightness = 3.6
flashSpotLight.Range = 52
flashSpotLight.Angle = 48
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

-- Visão Noturna Infravermelha da Filmadora
local nvSpotLight = Instance.new("SpotLight")
nvSpotLight.Name = "NightVisionSpot"
nvSpotLight.Face = Enum.NormalId.Front
nvSpotLight.Color = Color3.fromRGB(165, 255, 195)
nvSpotLight.Brightness = 3.8
nvSpotLight.Range = 64
nvSpotLight.Angle = 82
nvSpotLight.Shadows = true
nvSpotLight.Enabled = false
nvSpotLight.Parent = camLightPart

local nvFillLight = Instance.new("PointLight")
nvFillLight.Name = "NightVisionAmbientFill"
nvFillLight.Color = Color3.fromRGB(115, 225, 145)
nvFillLight.Brightness = 1.05
nvFillLight.Range = 26
nvFillLight.Shadows = false
nvFillLight.Enabled = false
nvFillLight.Parent = camLightPart

local nvColorCorrection = Instance.new("ColorCorrectionEffect")
nvColorCorrection.Name = "CamcorderNVColor"
nvColorCorrection.TintColor = Color3.fromRGB(145, 255, 175)
nvColorCorrection.Saturation = -0.82
nvColorCorrection.Contrast = 0.34
nvColorCorrection.Brightness = 0.14
nvColorCorrection.Enabled = false
nvColorCorrection.Parent = Lighting

local camDof = Instance.new("DepthOfFieldEffect")
camDof.Name = "CamcorderDOF"
camDof.FarIntensity = 0.10
camDof.FocusDistance = 30
camDof.InFocusRadius = 28
camDof.NearIntensity = 0
camDof.Enabled = true
camDof.Parent = Lighting

-- === ÁUDIO DE SUSPENSE (BATIMENTO CARDÍACO DINÂMICO + CLIQUES) ===
local audioFolder = Instance.new("Folder")
audioFolder.Name = "OutlastLocalAudio"
audioFolder.Parent = SoundService

local heartbeatSound = Instance.new("Sound")
heartbeatSound.Name = "HeartbeatPulse"
heartbeatSound.SoundId = "rbxassetid://9114221580"
heartbeatSound.Volume = 0.0
heartbeatSound.PlaybackSpeed = 1.0
heartbeatSound.Looped = false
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

-- === HUD ESTILO FILMADORA OUTLAST PROFISSIONAL ===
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

-- Bordas escuras sutis de vinheta de batimento (SEM embranquecer a tela!)
local function createEdgeVignette(name: string, size: UDim2, pos: UDim2): Frame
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

local edgeTop = createEdgeVignette("EdgeTop", UDim2.new(1, 0, 0, 42), UDim2.new(0, 0, 0, 0))
local edgeBottom = createEdgeVignette("EdgeBottom", UDim2.new(1, 0, 0, 42), UDim2.new(0, 0, 1, -42))
local edgeLeft = createEdgeVignette("EdgeLeft", UDim2.new(0, 42, 1, 0), UDim2.new(0, 0, 0, 0))
local edgeRight = createEdgeVignette("EdgeRight", UDim2.new(0, 42, 1, 0), UDim2.new(1, -42, 0, 0))

-- Flash vermelho de impacto quando leva golpe do Gordão
local hitOverlay = Instance.new("Frame")
hitOverlay.Name = "HitOverlay"
hitOverlay.Size = UDim2.fromScale(1, 1)
hitOverlay.BackgroundColor3 = Color3.fromRGB(165, 10, 10)
hitOverlay.BackgroundTransparency = 1
hitOverlay.BorderSizePixel = 0
hitOverlay.ZIndex = 9
hitOverlay.Parent = gui

-- Cantoneiras do visor da filmadora (┌ ┐ └ ┘)
local function createBracket(pos: UDim2, anchorX: number, anchorY: number, dirX: number, dirY: number)
    local hBar = Instance.new("Frame")
    hBar.Size = UDim2.fromOffset(34, 2)
    hBar.Position = pos
    hBar.AnchorPoint = Vector2.new(anchorX, anchorY)
    hBar.BackgroundColor3 = Color3.fromRGB(220, 240, 225)
    hBar.BackgroundTransparency = 0.35
    hBar.BorderSizePixel = 0
    hBar.ZIndex = 3
    hBar.Parent = gui

    local vBar = Instance.new("Frame")
    vBar.Size = UDim2.fromOffset(2, 34)
    vBar.Position = UDim2.new(
        pos.X.Scale,
        pos.X.Offset + (if dirX < 0 then -32 else 0),
        pos.Y.Scale,
        pos.Y.Offset + (if dirY < 0 then -32 else 0)
    )
    vBar.BackgroundColor3 = Color3.fromRGB(220, 240, 225)
    vBar.BackgroundTransparency = 0.35
    vBar.BorderSizePixel = 0
    vBar.ZIndex = 3
    vBar.Parent = gui
end

createBracket(UDim2.new(0, 24, 0, 22), 0, 0, 1, 1)
createBracket(UDim2.new(1, -24, 0, 22), 1, 0, -1, 1)
createBracket(UDim2.new(0, 24, 1, -22), 0, 1, 1, -1)
createBracket(UDim2.new(1, -24, 1, -22), 1, 1, -1, -1)

-- Mira central minimalista da filmadora
local reticleDot = Instance.new("Frame")
reticleDot.Size = UDim2.fromOffset(4, 4)
reticleDot.Position = UDim2.fromScale(0.5, 0.5)
reticleDot.AnchorPoint = Vector2.new(0.5, 0.5)
reticleDot.BackgroundColor3 = Color3.fromRGB(230, 245, 235)
reticleDot.BackgroundTransparency = 0.45
reticleDot.BorderSizePixel = 0
reticleDot.ZIndex = 4
reticleDot.Parent = gui
local dotCorner = Instance.new("UICorner")
dotCorner.CornerRadius = UDim.new(1, 0)
dotCorner.Parent = reticleDot

-- Badge REC (topo esquerdo)
local recDot = Instance.new("Frame")
recDot.Size = UDim2.fromOffset(12, 12)
recDot.Position = UDim2.new(0, 42, 0, 36)
recDot.BackgroundColor3 = Color3.fromRGB(240, 50, 50)
recDot.BorderSizePixel = 0
recDot.ZIndex = 5
recDot.Parent = gui
local recDotCorner = Instance.new("UICorner")
recDotCorner.CornerRadius = UDim.new(1, 0)
recDotCorner.Parent = recDot

local recLabel = Instance.new("TextLabel")
recLabel.Size = UDim2.fromOffset(150, 24)
recLabel.Position = UDim2.new(0, 62, 0, 30)
recLabel.BackgroundTransparency = 1
recLabel.Font = Enum.Font.Code
recLabel.TextSize = 19
recLabel.TextXAlignment = Enum.TextXAlignment.Left
recLabel.TextColor3 = Color3.fromRGB(240, 245, 240)
recLabel.Text = "REC  1080p"
recLabel.ZIndex = 5
recLabel.Parent = gui

-- Painel de Missões / Objetivos (topo esquerdo abaixo do REC)
local objFrame = Instance.new("Frame")
objFrame.Name = "ObjectivePanel"
objFrame.Size = UDim2.fromOffset(345, 118)
objFrame.Position = UDim2.new(0, 40, 0, 66)
objFrame.BackgroundColor3 = Color3.fromRGB(10, 14, 14)
objFrame.BackgroundTransparency = 0.38
objFrame.BorderSizePixel = 0
objFrame.ZIndex = 4
objFrame.Parent = gui
local objCorner = Instance.new("UICorner")
objCorner.CornerRadius = UDim.new(0, 6)
objCorner.Parent = objFrame
local objStroke = Instance.new("UIStroke")
objStroke.Color = Color3.fromRGB(110, 165, 130)
objStroke.Transparency = 0.55
objStroke.Thickness = 1
objStroke.Parent = objFrame

local objTitle = Instance.new("TextLabel")
objTitle.Size = UDim2.new(1, -20, 0, 22)
objTitle.Position = UDim2.fromOffset(12, 8)
objTitle.BackgroundTransparency = 1
objTitle.Font = Enum.Font.Code
objTitle.TextSize = 14
objTitle.TextXAlignment = Enum.TextXAlignment.Left
objTitle.TextColor3 = Color3.fromRGB(150, 240, 175)
objTitle.Text = "MISSÃO — FUGA DO MANICÔMIO"
objTitle.ZIndex = 5
objTitle.Parent = objFrame

local objMainText = Instance.new("TextLabel")
objMainText.Size = UDim2.new(1, -24, 0, 42)
objMainText.Position = UDim2.fromOffset(12, 30)
objMainText.BackgroundTransparency = 1
objMainText.Font = Enum.Font.GothamMedium
objMainText.TextSize = 14
objMainText.TextWrapped = true
objMainText.TextXAlignment = Enum.TextXAlignment.Left
objMainText.TextYAlignment = Enum.TextYAlignment.Top
objMainText.TextColor3 = Color3.fromRGB(238, 242, 238)
objMainText.Text = "Encontre 3 Fusíveis (Térreo, Andar Superior e Subsolo) e ligue o Gerador no Subsolo."
objMainText.ZIndex = 5
objMainText.Parent = objFrame

local objProgress = Instance.new("TextLabel")
objProgress.Size = UDim2.new(1, -24, 0, 34)
objProgress.Position = UDim2.fromOffset(12, 76)
objProgress.BackgroundTransparency = 1
objProgress.Font = Enum.Font.Code
objProgress.TextSize = 13
objProgress.TextWrapped = true
objProgress.TextXAlignment = Enum.TextXAlignment.Left
objProgress.TextColor3 = Color3.fromRGB(255, 210, 110)
objProgress.Text = "Fusíveis instalados: 0/3 | Carregando: 0"
objProgress.ZIndex = 5
objProgress.Parent = objFrame

-- Painel da Filmadora / Bateria / Lanterna / BPM (topo direito)
local statusFrame = Instance.new("Frame")
statusFrame.Name = "CamStatusPanel"
statusFrame.Size = UDim2.fromOffset(250, 108)
statusFrame.Position = UDim2.new(1, -290, 0, 30)
statusFrame.BackgroundColor3 = Color3.fromRGB(10, 14, 14)
statusFrame.BackgroundTransparency = 0.42
statusFrame.BorderSizePixel = 0
statusFrame.ZIndex = 4
statusFrame.Parent = gui
local stCorner = Instance.new("UICorner")
stCorner.CornerRadius = UDim.new(0, 6)
stCorner.Parent = statusFrame
local stStroke = Instance.new("UIStroke")
stStroke.Color = Color3.fromRGB(130, 170, 145)
stStroke.Transparency = 0.6
stStroke.Thickness = 1
stStroke.Parent = statusFrame

local batteryText = Instance.new("TextLabel")
batteryText.Size = UDim2.new(1, -20, 0, 20)
batteryText.Position = UDim2.fromOffset(10, 8)
batteryText.BackgroundTransparency = 1
batteryText.Font = Enum.Font.Code
batteryText.TextSize = 15
batteryText.TextXAlignment = Enum.TextXAlignment.Right
batteryText.TextColor3 = Color3.fromRGB(170, 255, 190)
batteryText.Text = "NV BAT 85% | PILHAS: 1"
batteryText.ZIndex = 5
batteryText.Parent = statusFrame

-- Barra de bateria segmentada
local batBg = Instance.new("Frame")
batBg.Size = UDim2.new(1, -20, 0, 10)
batBg.Position = UDim2.fromOffset(10, 32)
batBg.BackgroundColor3 = Color3.fromRGB(30, 38, 34)
batBg.BorderSizePixel = 0
batBg.ZIndex = 5
batBg.Parent = statusFrame
local batBgCorner = Instance.new("UICorner")
batBgCorner.CornerRadius = UDim.new(0, 3)
batBgCorner.Parent = batBg

local batFill = Instance.new("Frame")
batFill.Size = UDim2.fromScale(0.85, 1)
batFill.BackgroundColor3 = Color3.fromRGB(120, 240, 150)
batFill.BorderSizePixel = 0
batFill.ZIndex = 6
batFill.Parent = batBg
local batFillCorner = Instance.new("UICorner")
batFillCorner.CornerRadius = UDim.new(0, 3)
batFillCorner.Parent = batFill

local modeLabel = Instance.new("TextLabel")
modeLabel.Size = UDim2.new(1, -20, 0, 20)
modeLabel.Position = UDim2.fromOffset(10, 50)
modeLabel.BackgroundTransparency = 1
modeLabel.Font = Enum.Font.Code
modeLabel.TextSize = 14
modeLabel.TextXAlignment = Enum.TextXAlignment.Right
modeLabel.TextColor3 = Color3.fromRGB(255, 230, 165)
modeLabel.Text = "LANTERNA: ON  |  NV: OFF"
modeLabel.ZIndex = 5
modeLabel.Parent = statusFrame

local bpmLabel = Instance.new("TextLabel")
bpmLabel.Size = UDim2.new(1, -20, 0, 22)
bpmLabel.Position = UDim2.fromOffset(10, 76)
bpmLabel.BackgroundTransparency = 1
bpmLabel.Font = Enum.Font.Code
bpmLabel.TextSize = 15
bpmLabel.TextXAlignment = Enum.TextXAlignment.Right
bpmLabel.TextColor3 = Color3.fromRGB(220, 110, 110)
bpmLabel.Text = "♥ 68 BPM — CALMO"
bpmLabel.ZIndex = 5
bpmLabel.Parent = statusFrame

-- Timecode + Barra de Stamina (baixo esquerdo)
local staminaBg = Instance.new("Frame")
staminaBg.Size = UDim2.fromOffset(210, 8)
staminaBg.Position = UDim2.new(0, 42, 1, -70)
staminaBg.BackgroundColor3 = Color3.fromRGB(25, 30, 28)
staminaBg.BorderSizePixel = 0
staminaBg.ZIndex = 5
staminaBg.Parent = gui
local stamBgCorner = Instance.new("UICorner")
stamBgCorner.CornerRadius = UDim.new(0, 3)
stamBgCorner.Parent = staminaBg

local staminaFill = Instance.new("Frame")
staminaFill.Size = UDim2.fromScale(1, 1)
staminaFill.BackgroundColor3 = Color3.fromRGB(215, 235, 220)
staminaFill.BorderSizePixel = 0
staminaFill.ZIndex = 6
staminaFill.Parent = staminaBg
local stamFillCorner = Instance.new("UICorner")
stamFillCorner.CornerRadius = UDim.new(0, 3)
stamFillCorner.Parent = staminaFill

local timecodeLabel = Instance.new("TextLabel")
timecodeLabel.Size = UDim2.fromOffset(240, 24)
timecodeLabel.Position = UDim2.new(0, 42, 1, -56)
timecodeLabel.BackgroundTransparency = 1
timecodeLabel.Font = Enum.Font.Code
timecodeLabel.TextSize = 18
timecodeLabel.TextXAlignment = Enum.TextXAlignment.Left
timecodeLabel.TextColor3 = Color3.fromRGB(215, 230, 218)
timecodeLabel.Text = "00:00:00  |  STAMINA"
timecodeLabel.ZIndex = 5
timecodeLabel.Parent = gui

-- Barra limpa de controles (baixo direito)
local controlsHint = Instance.new("TextLabel")
controlsHint.Size = UDim2.fromOffset(650, 24)
controlsHint.Position = UDim2.new(1, -692, 1, -54)
controlsHint.BackgroundTransparency = 1
controlsHint.Font = Enum.Font.Code
controlsHint.TextSize = 13
controlsHint.TextXAlignment = Enum.TextXAlignment.Right
controlsHint.TextColor3 = Color3.fromRGB(190, 205, 195)
controlsHint.Text =
    "[L] Lanterna  [F] Visão Noturna  [R] Pilha  [RMB] Zoom  [Shift] Correr  [C] Agachar  [Q] Olhar Trás"
controlsHint.ZIndex = 5
controlsHint.Parent = gui

local function applyLightVisuals()
    nvSpotLight.Enabled = nightVisionOn
    nvFillLight.Enabled = nightVisionOn
    nvColorCorrection.Enabled = nightVisionOn

    local showFlash = flashlightOn and not nightVisionOn
    flashSpotLight.Enabled = showFlash
    flashFillLight.Enabled = showFlash
end

local function setNightVision(enabled: boolean)
    nightVisionOn = enabled
    if enabled then
        flashlightOn = false
    end
    applyLightVisuals()
end

-- === CONTROLES 100% CONFIÁVEIS VIA USERINPUTSERVICE ===
UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
    if gameProcessed then
        return
    end
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        isZooming = true
        return
    end

    local key = input.KeyCode
    if key == Enum.KeyCode.F then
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
        flashlightOn = not flashlightOn
        if flashlightOn and nightVisionOn then
            nightVisionOn = false
            net.ToggleNightVision:FireServer(false)
        end
        applyLightVisuals()
        playClick()
    elseif key == Enum.KeyCode.R then
        if localPlayer:GetAttribute("Status") ~= "Alive" then
            return
        end
        net.InteractRequest:FireServer("ReloadBattery")
        playClick()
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

    local targetFov = if isZooming then Config.ZOOM_FOV else Config.DEFAULT_FOV
    local alpha = 1 - (1 - 0.16) ^ (dt * 60)
    cam.FieldOfView += (targetFov - cam.FieldOfView) * alpha

    if nightVisionOn then
        if batteryLevel < 15 then
            nvSpotLight.Brightness = if math.random() < 0.18 then 0.9 else 3.8
        else
            nvSpotLight.Brightness = 3.8
        end
    end

    -- Batimento cardíaco dinâmico por proximidade do Gordão (substitui o embranquecimento!)
    local bpm = math.floor(68 + stalkerProximity * 102)
    local beatPeriod = 60 / math.max(bpm, 60)
    heartbeatAccum += dt
    if heartbeatAccum >= beatPeriod then
        heartbeatAccum -= beatPeriod
        if stalkerProximity > 0.12 then
            heartbeatPulse = 0.25 + stalkerProximity * 0.75
            heartbeatSound.Volume = math.clamp(0.15 + stalkerProximity * 0.85, 0, 1)
            heartbeatSound.PlaybackSpeed = 0.9 + stalkerProximity * 0.45
            pcall(function()
                heartbeatSound:Play()
            end)
        end
    end
    heartbeatPulse = math.max(0, heartbeatPulse - dt * 3.0)

    -- Vinheta sutil carmesim APENAS nas bordas da tela acompanhando o batimento (centro 100% nítido!)
    local edgeAlpha = if stalkerProximity > 0.15
        then math.clamp(1 - (stalkerProximity * 0.22 + heartbeatPulse * 0.26), 0.48, 1)
        else 1
    edgeTop.BackgroundTransparency = edgeAlpha
    edgeBottom.BackgroundTransparency = edgeAlpha
    edgeLeft.BackgroundTransparency = edgeAlpha
    edgeRight.BackgroundTransparency = edgeAlpha

    if stalkerProximity > 0.65 then
        bpmLabel.Text = string.format("♥ %d BPM — PERIGO IMINENTE!", bpm)
        bpmLabel.TextColor3 = Color3.fromRGB(255, 75, 75)
    elseif stalkerProximity > 0.25 then
        bpmLabel.Text = string.format("♥ %d BPM — ELE ESTÁ PERTO", bpm)
        bpmLabel.TextColor3 = Color3.fromRGB(255, 165, 90)
    else
        bpmLabel.Text = string.format("♥ %d BPM — CALMO", bpm)
        bpmLabel.TextColor3 = Color3.fromRGB(165, 220, 180)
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
    timecodeLabel.Text = string.format("%02d:%02d:%02d  |  STAMINA", hours, mins, secs)
    recDot.Visible = (secs % 2) == 0

    local spare = (localPlayer:GetAttribute("SpareBatteries") :: number?) or 0
    local carried = (localPlayer:GetAttribute("CarriedFuses") :: number?) or 0
    local stam = (localPlayer:GetAttribute("Stamina") :: number?) or Config.MAX_STAMINA

    staminaFill.Size = UDim2.fromScale(math.clamp(stam / Config.MAX_STAMINA, 0, 1), 1)
    batFill.Size = UDim2.fromScale(math.clamp(batteryLevel / Config.BATTERY_MAX, 0, 1), 1)
    batFill.BackgroundColor3 = if batteryLevel < 20
        then Color3.fromRGB(240, 75, 75)
        else Color3.fromRGB(120, 240, 150)

    batteryText.Text = string.format("NV BAT %d%% | PILHAS: %d", math.floor(batteryLevel + 0.5), spare)
    modeLabel.Text = string.format(
        "LANTERNA: %s  |  NV: %s",
        if flashlightOn and not nightVisionOn then "ON" else "OFF",
        if nightVisionOn then "ON" else "OFF"
    )

    if currentPhase == "Escape" then
        objProgress.Text = "PORTÃO DESTRANCADO! Corra para o fim do Corredor Principal (Térreo)!"
        objProgress.TextColor3 = Color3.fromRGB(120, 255, 145)
    elseif currentPhase == "Victory" then
        objProgress.Text = "MISSÃO CONCLUÍDA — VOCÊ ESCAPOU!"
        objProgress.TextColor3 = Color3.fromRGB(120, 255, 165)
    elseif currentPhase == "Defeat" then
        objProgress.Text = "DERROTA — TODOS CAÍRAM NO MANICÔMIO"
        objProgress.TextColor3 = Color3.fromRGB(255, 90, 90)
    else
        objProgress.Text = string.format(
            "Fusíveis instalados: %d/%d | Na mochila: %d",
            fusesInstalled,
            fusesRequired,
            carried
        )
        objProgress.TextColor3 = Color3.fromRGB(255, 210, 110)
    end
end)
