--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local localPlayer = Players.LocalPlayer
local net = Remotes.Get()

local analyzer: AudioAnalyzer? = nil
local wire: Wire? = nil

local function attachVoiceAnalyzer(audioIn: AudioDeviceInput)
    if analyzer then
        analyzer:Destroy()
    end
    if wire then
        wire:Destroy()
    end

    local newAnalyzer = Instance.new("AudioAnalyzer")
    newAnalyzer.Name = "LocalVoiceNoiseAnalyzer"
    newAnalyzer.SpectrumEnabled = false
    newAnalyzer.Parent = audioIn

    local newWire = Instance.new("Wire")
    newWire.Name = "MicToAnalyzerWire"
    newWire.SourceInstance = audioIn
    newWire.TargetInstance = newAnalyzer
    newWire.Parent = newAnalyzer

    analyzer = newAnalyzer
    wire = newWire
end

local existingInput = localPlayer:FindFirstChildOfClass("AudioDeviceInput")
if existingInput then
    attachVoiceAnalyzer(existingInput)
end

localPlayer.ChildAdded:Connect(function(child: Instance)
    if child:IsA("AudioDeviceInput") then
        attachVoiceAnalyzer(child)
    end
end)

task.spawn(function()
    while true do
        task.wait(Config.VOICE_SEND_INTERVAL)
        if not analyzer then
            continue
        end
        if localPlayer:GetAttribute("Status") ~= "Alive" then
            continue
        end

        local rms = analyzer.RmsLevel
        local peak = analyzer.PeakLevel
        local level = math.max(rms, peak * 0.75)

        if level >= Config.VOICE_RMS_THRESHOLD then
            local normalized =
                math.clamp((level - Config.VOICE_RMS_THRESHOLD) / (0.65 - Config.VOICE_RMS_THRESHOLD), 0.1, 1)
            net.NoiseTelemetry:FireServer("Voice", normalized)
        end
    end
end)
