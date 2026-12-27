--!strict

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local localPlayer = Players.LocalPlayer
local net = Remotes.Get()

local nightVisionOn = false
local isZooming = false
local batteryLevel = Config.BATTERY_START
local stalkerStaticIntensity = 0
local recordingStart = os.clock()
local hitFlashAlpha = 0

local camLightPart = Instance.new("Part")
camLightPart.Name = "LocalCamcorderEmitter"
camLightPart.Size = Vector3.new(0.2, 0.2, 0.2)
camLightPart.Anchored = true
camLightPart.CanCollide = false
camLightPart.CanQuery = false
camLightPart.CanTouch = false
camLightPart.Transparency = 1
camLightPart.Parent = workspace

local nvSpotLight = Instance.new("SpotLight")
nvSpotLight.Name = "NightVisionSpot"
nvSpotLight.Face = Enum.NormalId.Front
nvSpotLight.Color = Color3.fromRGB(165, 255, 195)
nvSpotLight.Brightness = 3.2
nvSpotLight.Range = 54
nvSpotLight.Angle = 74
nvSpotLight.Shadows = true
nvSpotLight.Enabled = false
nvSpotLight.Parent = camLightPart

local nvFillLight = Instance.new("PointLight")
nvFillLight.Name = "NightVisionAmbientFill"
nvFillLight.Color = Color3.fromRGB(115, 220, 145)
nvFillLight.Brightness = 0.85
nvFillLight.Range = 20
nvFillLight.Shadows = false
nvFillLight.Enabled = false
nvFillLight.Parent = camLightPart

local nvColorCorrection = Instance.new("ColorCorrectionEffect")
nvColorCorrection.Name = "CamcorderNVColor"
nvColorCorrection.TintColor = Color3.fromRGB(145, 255, 175)
nvColorCorrection.Saturation = -0.82
nvColorCorrection.Contrast = 0.35
nvColorCorrection.Brightness = 0.14
nvColorCorrection.Enabled = false
nvColorCorrection.Parent = Lighting

local camDof = Instance.new("DepthOfFieldEffect")
camDof.Name = "CamcorderDOF"
camDof.FarIntensity = 0.12
camDof.FocusDistance = 28
camDof.InFocusRadius = 26
camDof.NearIntensity = 0
camDof.Enabled = true
camDof.Parent = Lighting

local playerGui = localPlayer:WaitForChild("PlayerGui")
local gui = Instance.new("ScreenGui")
gui.Name = "OutlastCamcorderHUD"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.Parent = playerGui

local recLabel = Instance.new("TextLabel")
recLabel.Size = UDim2.fromOffset(180, 32)
recLabel.Position = UDim2.new(0, 28, 0, 26)
recLabel.BackgroundTransparency = 1
recLabel.Font = Enum.Font.Code
recLabel.TextSize = 22
recLabel.TextXAlignment = Enum.TextXAlignment.Left
recLabel.TextColor3 = Color3.fromRGB(235, 65, 65)
recLabel.Text = "● REC"
recLabel.Parent = gui

local timecodeLabel = Instance.new("TextLabel")
timecodeLabel.Size = UDim2.fromOffset(220, 28)
timecodeLabel.Position = UDim2.new(0, 28, 1, -56)
timecodeLabel.BackgroundTransparency = 1
timecodeLabel.Font = Enum.Font.Code
timecodeLabel.TextSize = 20
timecodeLabel.TextXAlignment = Enum.TextXAlignment.Left
timecodeLabel.TextColor3 = Color3.fromRGB(220, 235, 220)
timecodeLabel.Text = "00:00:00"
timecodeLabel.Parent = gui

local batteryLabel = Instance.new("TextLabel")
batteryLabel.Size = UDim2.fromOffset(260, 30)
batteryLabel.Position = UDim2.new(1, -288, 0, 26)
batteryLabel.BackgroundTransparency = 1
batteryLabel.Font = Enum.Font.Code
batteryLabel.TextSize = 20
batteryLabel.TextXAlignment = Enum.TextXAlignment.Right
batteryLabel.TextColor3 = Color3.fromRGB(165, 255, 185)
batteryLabel.Text = "BAT 85% [1] | NV OFF"
batteryLabel.Parent = gui

local objectiveLabel = Instance.new("TextLabel")
objectiveLabel.Size = UDim2.new(0.6, 0, 0, 34)
objectiveLabel.Position = UDim2.new(0.2, 0, 0, 24)
objectiveLabel.BackgroundTransparency = 1
objectiveLabel.Font = Enum.Font.GothamMedium
objectiveLabel.TextSize = 18
objectiveLabel.TextColor3 = Color3.fromRGB(240, 240, 240)
objectiveLabel.TextStrokeTransparency = 0.5
objectiveLabel.Text = "Aguardando início da incursão..."
objectiveLabel.Parent = gui

local controlsHint = Instance.new("TextLabel")
controlsHint.Size = UDim2.fromOffset(520, 26)
controlsHint.Position = UDim2.new(1, -548, 1, -52)
controlsHint.BackgroundTransparency = 1
controlsHint.Font = Enum.Font.Code
controlsHint.TextSize = 14
controlsHint.TextXAlignment = Enum.TextXAlignment.Right
controlsHint.TextColor3 = Color3.fromRGB(185, 195, 185)
controlsHint.Text = "[F] Visão Noturna  [R] Pilha  [RMB] Zoom  [Q] Olhar Trás  [Z/X] Inclinar"
controlsHint.Parent = gui

local staticOverlay = Instance.new("Frame")
staticOverlay.Name = "InterferenceOverlay"
staticOverlay.Size = UDim2.fromScale(1, 1)
staticOverlay.BackgroundColor3 = Color3.fromRGB(210, 255, 220)
staticOverlay.BackgroundTransparency = 1
staticOverlay.BorderSizePixel = 0
staticOverlay.Parent = gui

local hitOverlay = Instance.new("Frame")
hitOverlay.Name = "HitOverlay"
hitOverlay.Size = UDim2.fromScale(1, 1)
hitOverlay.BackgroundColor3 = Color3.fromRGB(165, 10, 10)
hitOverlay.BackgroundTransparency = 1
hitOverlay.BorderSizePixel = 0
hitOverlay.Parent = gui

local function applyNightVisionVisuals(enabled: boolean)
    nightVisionOn = enabled
    nvSpotLight.Enabled = enabled
    nvFillLight.Enabled = enabled
    nvColorCorrection.Enabled = enabled
end

local ctx = Instance.new("InputContext")
ctx.Name = "CamcorderInputContext"
ctx.Enabled = true
ctx.Priority = 110
ctx.Parent = playerGui

local nvAction = Instance.new("InputAction")
nvAction.Name = "ToggleNightVision"
nvAction.Type = Enum.InputActionType.Bool
nvAction.Parent = ctx
local nvBind = Instance.new("InputBinding")
nvBind.KeyCode = Enum.KeyCode.F
nvBind.Parent = nvAction

local reloadAction = Instance.new("InputAction")
reloadAction.Name = "ReloadBattery"
reloadAction.Type = Enum.InputActionType.Bool
reloadAction.Parent = ctx
local reloadBind = Instance.new("InputBinding")
reloadBind.KeyCode = Enum.KeyCode.R
reloadBind.Parent = reloadAction

nvAction.Pressed:Connect(function()
    if localPlayer:GetAttribute("Status") ~= "Alive" then
        applyNightVisionVisuals(false)
        return
    end
    local nextState = not nightVisionOn
    if nextState and batteryLevel <= 0.5 then
        return
    end
    applyNightVisionVisuals(nextState)
    net.ToggleNightVision:FireServer(nextState)
end)

localPlayer:GetAttributeChangedSignal("Status"):Connect(function()
    if localPlayer:GetAttribute("Status") ~= "Alive" and nightVisionOn then
        applyNightVisionVisuals(false)
    end
end)

reloadAction.Pressed:Connect(function()
    if localPlayer:GetAttribute("Status") ~= "Alive" then
        return
    end
    net.InteractRequest:FireServer("ReloadBattery")
end)

UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
    if gameProcessed then
        return
    end
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        isZooming = true
    end
end)

UserInputService.InputEnded:Connect(function(input: InputObject)
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        isZooming = false
    end
end)

net.BatteryUpdated.OnClientEvent:Connect(function(battery: number, nvEnabled: boolean)
    batteryLevel = battery
    applyNightVisionVisuals(nvEnabled)
end)

net.MatchStateChanged.OnClientEvent:Connect(function(_phase: string, payload: { [string]: any }?)
    if payload and typeof(payload.message) == "string" then
        objectiveLabel.Text = payload.message
    end
end)

net.StalkerProximity.OnClientEvent:Connect(function(intensity: number)
    stalkerStaticIntensity = math.clamp(intensity, 0, 1)
end)

net.StalkerEventFx.OnClientEvent:Connect(function(kind: string)
    if kind == "HitImpact" or kind == "PulledFromLocker" then
        hitFlashAlpha = 0.72
    end
end)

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
            nvSpotLight.Brightness = if math.random() < 0.18 then 0.8 else 3.2
        else
            nvSpotLight.Brightness = 3.2
        end
    end

    if stalkerStaticIntensity > 0.15 then
        local jitter = math.random() * 0.08 * stalkerStaticIntensity
        staticOverlay.BackgroundTransparency =
            math.clamp(1 - (stalkerStaticIntensity * 0.28 + jitter), 0.55, 1)
    else
        staticOverlay.BackgroundTransparency = 1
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
    timecodeLabel.Text = string.format("%02d:%02d:%02d", hours, mins, secs)
    recLabel.Visible = (secs % 2) == 0

    local spare = (localPlayer:GetAttribute("SpareBatteries") :: number?) or 0
    local nvText = if nightVisionOn then "NV ON" else "NV OFF"
    batteryLabel.Text = string.format("BAT %d%% [%d] | %s", math.floor(batteryLevel + 0.5), spare, nvText)
end)
