--!strict

local CollectionService = game:GetService("CollectionService")
local SoundService = game:GetService("SoundService")

-- Efeito de lâmpadas fluorescentes falhando e atmosfera de suspense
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

for _, inst in CollectionService:GetTagged("FlickerLamp") do
    registerLamp(inst)
end
CollectionService:GetInstanceAddedSignal("FlickerLamp"):Connect(registerLamp)

-- Zumbido ambiente sombrio de manicômio (toca suavemente sem travar se asset não carregar)
local ambFolder = SoundService:FindFirstChild("OutlastLocalAudio") or SoundService
local ambDrone = Instance.new("Sound")
ambDrone.Name = "AsylumAmbientDrone"
ambDrone.SoundId = "rbxassetid://9112854440"
ambDrone.Volume = 0.22
ambDrone.Looped = true
ambDrone.Parent = ambFolder
pcall(function()
    ambDrone:Play()
end)

task.spawn(function()
    while true do
        task.wait(0.08)
        local now = os.clock()
        for i = #lamps, 1, -1 do
            local entry = lamps[i]
            if not entry.Part.Parent or not entry.Light.Parent then
                table.remove(lamps, i)
                continue
            end
            if now >= entry.NextFlickerAt then
                -- Rajada curta de piscadas realistas de lâmpada fluorescente queimando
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
    end
end)
