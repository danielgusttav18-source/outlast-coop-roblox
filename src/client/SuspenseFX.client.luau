--!strict

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local localPlayer = Players.LocalPlayer
local net = Remotes.Get()

-- === ÁUDIO CONTROLADO POR Config.AUDIO (SEM MÚSICA ALEATÓRIA DO CATÁLOGO!) ===
local audioFolder = SoundService:FindFirstChild("OutlastLocalAudio")
if not audioFolder then
    audioFolder = Instance.new("Folder")
    audioFolder.Name = "OutlastLocalAudio"
    audioFolder.Parent = SoundService
end

local function makeOptionalSound(
    name: string,
    soundId: string,
    volume: number,
    looped: boolean,
    speed: number?
): Sound?
    local old = audioFolder:FindFirstChild(name)
    if old then
        old:Destroy()
    end
    if soundId == "" then
        return nil
    end
    local s = Instance.new("Sound")
    s.Name = name
    s.SoundId = soundId
    s.Volume = volume
    s.Looped = looped
    s.PlaybackSpeed = speed or 1
    s.Parent = audioFolder
    return s
end

local ambDrone = makeOptionalSound("AsylumAmbientMusic", Config.AUDIO.AmbientHorror, 0.30, true, 1.0)
local rainSound = makeOptionalSound("NightRainSound", Config.AUDIO.Rain, 0.32, true, 1.0)
local chaseMusic = makeOptionalSound("OutlastChaseMusic", Config.AUDIO.ChaseMusic, 0.0, true, 1.0)
local thunderSound = makeOptionalSound("ThunderCrack", Config.AUDIO.Thunder, 0.55, false, 1.0)

for _, s in { ambDrone, rainSound, chaseMusic } do
    if s then
        pcall(function()
            s:Play()
        end)
    end
end

-- === OVERLAY APENAS PARA APARIÇÕES OCULTISTAS EM SANIDADE BAIXA (SEM TEXTO DIGITADO DO GORDÃO) ===
local playerGui = localPlayer:WaitForChild("PlayerGui")
local oldFxGui = playerGui:FindFirstChild("OutlastSuspenseOverlay")
if oldFxGui then
    oldFxGui:Destroy()
end

local fxGui = Instance.new("ScreenGui")
fxGui.Name = "OutlastSuspenseOverlay"
fxGui.IgnoreGuiInset = true
fxGui.ResetOnSpawn = false
fxGui.DisplayOrder = 15
fxGui.Parent = playerGui

local occultFlash = Instance.new("TextLabel")
occultFlash.Size = UDim2.fromScale(1, 1)
occultFlash.BackgroundColor3 = Color3.fromRGB(12, 0, 0)
occultFlash.BackgroundTransparency = 1
occultFlash.Font = Enum.Font.Antique
occultFlash.TextSize = 72
occultFlash.TextColor3 = Color3.fromRGB(185, 18, 18)
occultFlash.TextTransparency = 1
occultFlash.Text = "⛧"
occultFlash.ZIndex = 12
occultFlash.Parent = fxGui

local inChaseMusic = false

-- Toca a voz 3D real do Gordão ("Little pig!") direto da cabeça dele no mundo 3D
local function playStalkerVoice3D()
    if Config.AUDIO.LittlePigVoice == "" then
        return
    end
    local stalker = workspace:FindFirstChild("Stalker", true)
    if not stalker or not stalker:IsA("Model") then
        return
    end
    local head = stalker:FindFirstChild("Head") or stalker:FindFirstChild("HumanoidRootPart")
    if not head or not head:IsA("BasePart") then
        return
    end
    local voice = head:FindFirstChild("LittlePigVoice3D") :: Sound?
    if not voice then
        local s = Instance.new("Sound")
        s.Name = "LittlePigVoice3D"
        s.SoundId = Config.AUDIO.LittlePigVoice
        s.Volume = 1.0
        s.RollOffMode = Enum.RollOffMode.InverseTapered
        s.RollOffMinDistance = 10
        s.RollOffMaxDistance = 75
        s.Parent = head
        voice = s
    end
    if voice then
        pcall(function()
            voice:Play()
        end)
    end
end

net.StalkerEventFx.OnClientEvent:Connect(function(kind: string)
    if kind == "ChaseStart" then
        inChaseMusic = true
    elseif kind == "ChaseEnd" then
        if workspace:GetAttribute("WalriderActive") ~= true then
            inChaseMusic = false
        end
    elseif kind == "LittlePig" then
        playStalkerVoice3D()
    elseif kind == "WalriderPossession" then
        inChaseMusic = true
        if thunderSound then
            pcall(function()
                thunderSound:Play()
            end)
        end
    end
end)

net.WalriderStateChanged.OnClientEvent:Connect(function(state: string)
    if state == "Awakened" or state == "Hunting" then
        inChaseMusic = true
    end
end)

-- === LÂMPADAS FLUORESCENTES PISCANDO ===
type LampEntry = {
    Part: BasePart,
    Light: Light,
    BaseBrightness: number,
    BaseColor: Color3,
    IsBroken: boolean,
    NextFlickerAt: number,
}

local lamps: { LampEntry } = {}

local function registerLamp(inst: Instance)
    local part: BasePart? = nil
    local light: Light? = nil

    if inst:IsA("BasePart") then
        part = inst
        light = inst:FindFirstChildWhichIsA("Light")
    elseif inst:IsA("Model") then
        light = inst:FindFirstChildWhichIsA("Light", true)
        local tube = inst:FindFirstChild("Tube")
        if tube and tube:IsA("BasePart") then
            part = tube
        elseif light and light.Parent and light.Parent:IsA("BasePart") then
            part = light.Parent
        end
    end

    if not part or not light then
        return
    end

    local mode = inst:GetAttribute("FlickerMode")
    local isBroken = (mode == "Broken")
    local baseB = (inst:GetAttribute("BaseBrightness") :: number?) or light.Brightness
    table.insert(lamps, {
        Part = part,
        Light = light,
        BaseBrightness = baseB,
        BaseColor = part.Color,
        IsBroken = isBroken,
        NextFlickerAt = os.clock() + (if isBroken then math.random(1, 3) else math.random(4, 10)),
    })
end

for _, inst in CollectionService:GetTagged(Config.TAGS.FlickerLamp) do
    registerLamp(inst)
end
CollectionService:GetInstanceAddedSignal(Config.TAGS.FlickerLamp):Connect(registerLamp)

RunService.RenderStepped:Connect(function(dt: number)
    local alpha = 1 - (1 - 0.08) ^ (dt * 60)
    if chaseMusic then
        local targetChase = if inChaseMusic then 0.55 else 0
        chaseMusic.Volume += (targetChase - chaseMusic.Volume) * alpha
    end
    if ambDrone then
        local targetAmb = if inChaseMusic then 0.08 else 0.30
        ambDrone.Volume += (targetAmb - ambDrone.Volume) * alpha
    end
    if rainSound then
        local char = localPlayer.Character
        local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
        local outdoors = root and root:IsA("BasePart") and root.Position.X < -112
        local targetRain = if outdoors then 0.45 else 0.14
        rainSound.Volume += (targetRain - rainSound.Volume) * alpha
    end
end)

-- Relâmpagos + Piscar de lâmpadas + Aparições ocultistas em baixa sanidade
task.spawn(function()
    local nextLightning = os.clock() + math.random(14, 24)
    local nextOccultEvent = os.clock() + math.random(18, 30)

    while true do
        task.wait(0.1)
        local now = os.clock()

        for i = #lamps, 1, -1 do
            local entry = lamps[i]
            if not entry.Part.Parent or not entry.Light.Parent then
                table.remove(lamps, i)
                continue
            end
            if now >= entry.NextFlickerAt then
                local bursts = if entry.IsBroken then math.random(3, 6) else math.random(1, 2)
                local dimFactor = if entry.IsBroken then 0.06 else 0.48
                task.spawn(function()
                    for _ = 1, bursts do
                        if not entry.Part.Parent or not entry.Light.Parent then
                            return
                        end
                        entry.Light.Brightness = entry.BaseBrightness * dimFactor
                        entry.Part.Color = Color3.fromRGB(45, 52, 48)
                        task.wait(0.04 + math.random() * 0.06)
                        if not entry.Part.Parent or not entry.Light.Parent then
                            return
                        end
                        entry.Light.Brightness = entry.BaseBrightness
                        entry.Part.Color = entry.BaseColor
                        task.wait(0.05 + math.random() * 0.08)
                    end
                end)
                entry.NextFlickerAt = now + (if entry.IsBroken then math.random(3, 7) else math.random(8, 18))
            end
        end

        if now >= nextLightning then
            nextLightning = now + math.random(18, 34)
            if workspace:FindFirstChild("MountMassiveMap") then
                task.spawn(function()
                    local baseAmb = Lighting.OutdoorAmbient
                    local baseBright = Lighting.Brightness
                    Lighting.OutdoorAmbient = Color3.fromRGB(125, 145, 165)
                    Lighting.Brightness = 1.65
                    task.wait(0.09)
                    Lighting.OutdoorAmbient = baseAmb
                    Lighting.Brightness = baseBright
                    task.wait(0.08)
                    Lighting.OutdoorAmbient = Color3.fromRGB(95, 115, 135)
                    Lighting.Brightness = 1.25
                    task.wait(0.07)
                    Lighting.OutdoorAmbient = baseAmb
                    Lighting.Brightness = baseBright
                    if thunderSound then
                        task.delay(0.4, function()
                            pcall(function()
                                thunderSound:Play()
                            end)
                        end)
                    end
                end)
            end
        end

        if now >= nextOccultEvent then
            local sanity = (localPlayer:GetAttribute("Sanity") :: number?) or 100
            nextOccultEvent = now + (if sanity < 50 then math.random(12, 20) else math.random(24, 38))

            for _, prop in CollectionService:GetTagged(Config.TAGS.OccultProp) do
                if prop:IsA("BasePart") then
                    task.spawn(function()
                        local origTrans = prop.Transparency
                        prop.Transparency = 0
                        task.wait(1.2)
                        if prop.Parent then
                            prop.Transparency = origTrans
                        end
                    end)
                end
            end

            local char = localPlayer.Character
            local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
            if root and root:IsA("BasePart") and root.Position.X > -110 and sanity < 65 then
                task.spawn(function()
                    occultFlash.TextTransparency = 0.25
                    occultFlash.BackgroundTransparency = 0.72
                    task.wait(0.22)
                    occultFlash.TextTransparency = 1
                    occultFlash.BackgroundTransparency = 1
                end)
            end
        end
    end
end)
