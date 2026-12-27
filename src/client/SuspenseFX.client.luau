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

-- === ÁUDIO DE SUSPENSE ESTILO OUTLAST (AMBIENTE, CHUVA, TROVÃO, PERSEGUIÇÃO E "LITTLE PIG!") ===
local audioFolder = SoundService:FindFirstChild("OutlastLocalAudio")
if not audioFolder then
    audioFolder = Instance.new("Folder")
    audioFolder.Name = "OutlastLocalAudio"
    audioFolder.Parent = SoundService
end

local function makeSound(
    name: string,
    soundId: string,
    volume: number,
    looped: boolean,
    speed: number?
): Sound
    local old = audioFolder:FindFirstChild(name)
    if old then
        old:Destroy()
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

local ambDrone = makeSound("AsylumAmbientMusic", "rbxassetid://9112854440", 0.24, true, 0.85)
local rainSound = makeSound("NightRainSound", "rbxassetid://9112765160", 0.28, true, 1.0)
local chaseMusic = makeSound("OutlastChaseMusic", "rbxassetid://1843404009", 0.0, true, 1.08)
local thunderSound = makeSound("ThunderCrack", "rbxassetid://9114224721", 0.55, false, 0.85)
local voiceStinger = makeSound("LittlePigStinger", "rbxassetid://9114222274", 0.65, false, 0.72)
local occultWhisper = makeSound("OccultWhisper", "rbxassetid://9114221580", 0.45, false, 0.62)

pcall(function()
    ambDrone:Play()
    rainSound:Play()
    chaseMusic:Play()
end)

-- === HUD DE LEGENDAS DE TERROR ("LITTLE PIG!", WALRIDER, SÚBITOS SATÂNICOS) ===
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

local subtitleLabel = Instance.new("TextLabel")
subtitleLabel.Size = UDim2.new(0.65, 0, 0, 42)
subtitleLabel.Position = UDim2.new(0.175, 0, 1, -118)
subtitleLabel.BackgroundColor3 = Color3.fromRGB(10, 6, 6)
subtitleLabel.BackgroundTransparency = 1
subtitleLabel.Font = Enum.Font.GothamBold
subtitleLabel.TextSize = 18
subtitleLabel.TextColor3 = Color3.fromRGB(245, 95, 95)
subtitleLabel.TextStrokeTransparency = 0.2
subtitleLabel.TextTransparency = 1
subtitleLabel.Text = ""
subtitleLabel.Parent = fxGui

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

local subtitleExpireAt = 0
local inChaseMusic = false

local LITTLE_PIG_LINES = {
    'Gordão: "Little pig... little pig..."',
    'Gordão: "Vem cá, leitãozinho... LITTLE PIG!"',
    'Gordão: "Eu estou ouvindo você, little pig..."',
    'Gordão: "Não tem onde se esconder, LITTLE PIGGY!"',
}

local OCCULT_TEXTS = {
    "⛧  ELE ESTÁ ATRÁS DE VOCÊ  ⛧",
    "✝  NÃO HÁ SAÍDA  ✝",
    "WALRIDER OBSERVA",
    "⛧  LITTLE PIG  ⛧",
}

local function showHorrorSubtitle(text: string, duration: number, color: Color3?)
    subtitleLabel.Text = text
    subtitleLabel.TextColor3 = color or Color3.fromRGB(245, 95, 95)
    subtitleLabel.TextTransparency = 0
    subtitleLabel.BackgroundTransparency = 0.45
    subtitleExpireAt = os.clock() + duration
end

net.StalkerEventFx.OnClientEvent:Connect(function(kind: string)
    if kind == "ChaseStart" then
        inChaseMusic = true
    elseif kind == "ChaseEnd" then
        if workspace:GetAttribute("WalriderActive") ~= true then
            inChaseMusic = false
        end
    elseif kind == "LittlePig" then
        local line = LITTLE_PIG_LINES[math.random(1, #LITTLE_PIG_LINES)]
        showHorrorSubtitle(line, 3.6, Color3.fromRGB(255, 88, 88))
        pcall(function()
            voiceStinger:Play()
        end)
    elseif kind == "WalriderPossession" then
        inChaseMusic = true
        showHorrorSubtitle(
            "O WALRIDER POSSUIU O GORDÃO! LEVANTE A CÂMERA [V] PARA ENXERGÁ-LO E FUJA!",
            6.5,
            Color3.fromRGB(140, 230, 255)
        )
        pcall(function()
            thunderSound:Play()
        end)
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
    NextFlickerAt: number,
}

local lamps: { LampEntry } = {}

local function registerLamp(inst: Instance)
    if not inst:IsA("BasePart") then
        return
    end
    local light = inst:FindFirstChildWhichIsA("Light")
    if not light then
        return
    end
    table.insert(lamps, {
        Part = inst,
        Light = light,
        BaseBrightness = light.Brightness,
        BaseColor = inst.Color,
        NextFlickerAt = os.clock() + math.random(2, 7),
    })
end

for _, inst in CollectionService:GetTagged(Config.TAGS.FlickerLamp) do
    registerLamp(inst)
end
CollectionService:GetInstanceAddedSignal(Config.TAGS.FlickerLamp):Connect(registerLamp)

-- === LOOP DE MÚSICA DINÂMICA, CHUVA EXTERNA/INTERNA E LEGENDAS ===
RunService.RenderStepped:Connect(function(dt: number)
    local alpha = 1 - (1 - 0.08) ^ (dt * 60)
    local targetChaseVol = if inChaseMusic then 0.52 else 0
    local targetAmbVol = if inChaseMusic then 0.08 else 0.24
    chaseMusic.Volume += (targetChaseVol - chaseMusic.Volume) * alpha
    ambDrone.Volume += (targetAmbVol - ambDrone.Volume) * alpha

    -- Chuva mais alta do lado de fora, abafada dentro do manicômio
    local char = localPlayer.Character
    local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
    local outdoors = root and root:IsA("BasePart") and root.Position.X < -112
    local targetRain = if outdoors then 0.42 else 0.14
    rainSound.Volume += (targetRain - rainSound.Volume) * alpha

    if subtitleExpireAt > 0 and os.clock() > subtitleExpireAt then
        subtitleLabel.TextTransparency = 1
        subtitleLabel.BackgroundTransparency = 1
        subtitleExpireAt = 0
    end
end)

-- === RELÂMPAGOS NA CHUVA NOTURNA + APARIÇÕES SATÂNICAS / ALUCINAÇÕES POR BAIXA SANIDADE ===
task.spawn(function()
    local nextLightning = os.clock() + math.random(12, 22)
    local nextOccultEvent = os.clock() + math.random(16, 28)

    while true do
        task.wait(0.1)
        local now = os.clock()

        -- Piscar lâmpadas fluorescentes
        for i = #lamps, 1, -1 do
            local entry = lamps[i]
            if not entry.Part.Parent or not entry.Light.Parent then
                table.remove(lamps, i)
                continue
            end
            if now >= entry.NextFlickerAt then
                local bursts = math.random(2, 5)
                task.spawn(function()
                    for _ = 1, bursts do
                        if not entry.Part.Parent or not entry.Light.Parent then
                            return
                        end
                        entry.Light.Brightness = entry.BaseBrightness * 0.12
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
                entry.NextFlickerAt = now + math.random(5, 14)
            end
        end

        -- Relâmpago iluminando as janelas e a floresta lá fora
        if now >= nextLightning then
            nextLightning = now + math.random(16, 32)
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
                task.delay(0.45, function()
                    pcall(function()
                        thunderSound:Play()
                    end)
                end)
            end)
        end

        -- Eventos satânicos / alucinações sobrenaturais (mais frequentes com sanidade baixa!)
        if now >= nextOccultEvent then
            local sanity = (localPlayer:GetAttribute("Sanity") :: number?) or 100
            local cooldown = if sanity < 50 then math.random(10, 18) else math.random(22, 36)
            nextOccultEvent = now + cooldown

            -- Faz símbolos satânicos nas paredes brilharem vermelho sangue por um instante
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

            -- Flash subliminar assustador quando dentro do manicômio
            local char = localPlayer.Character
            local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
            if root and root:IsA("BasePart") and root.Position.X > -110 and sanity < 82 then
                task.spawn(function()
                    occultFlash.Text = OCCULT_TEXTS[math.random(1, #OCCULT_TEXTS)]
                    occultFlash.TextTransparency = 0.25
                    occultFlash.BackgroundTransparency = 0.72
                    pcall(function()
                        occultWhisper:Play()
                    end)
                    task.wait(0.28)
                    occultFlash.TextTransparency = 1
                    occultFlash.BackgroundTransparency = 1
                end)
            end
        end
    end
end)
