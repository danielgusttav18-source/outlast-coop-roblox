--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local AssetCatalog = require(ReplicatedStorage.Shared.AssetCatalog)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local localPlayer = Players.LocalPlayer
local net = Remotes.Get()

-- Pasta dedicada para instancias de audio locais no cliente
local audioRoot = SoundService:FindFirstChild("OutlastClientAudio")
if audioRoot then
    audioRoot:Destroy()
end
local rootFolder = Instance.new("Folder")
rootFolder.Name = "OutlastClientAudio"
rootFolder.Parent = SoundService

-- Saida fisica 2D (trilha, batimento cardiaco, chiado da filmadora, efeitos UI)
local output2D = Instance.new("AudioDeviceOutput")
output2D.Name = "Outlast2DOutput"
output2D.Parent = rootFolder

-- Saida fisica para o AudioListener 3D local (criada apenas se a camera ainda nao tiver listener)
local listenerOutput3D = Instance.new("AudioDeviceOutput")
listenerOutput3D.Name = "Outlast3DListenerOutput"
listenerOutput3D.Parent = rootFolder

local localListener: AudioListener? = nil
local localListenerWire: Wire? = nil

local function ensureCameraAudioListener()
    local cam = workspace.CurrentCamera
    if not cam then
        return
    end

    local existing = cam:FindFirstChildOfClass("AudioListener")
    if existing then
        pcall(function()
            (existing :: any).AcousticSimulationEnabled = true
        end)
        return
    end

    if localListener then
        localListener:Destroy()
    end
    if localListenerWire then
        localListenerWire:Destroy()
    end

    local listener = Instance.new("AudioListener")
    listener.Name = "OutlastCameraListener"
    pcall(function()
        (listener :: any).AcousticSimulationEnabled = true
    end)
    listener.Parent = cam

    local wire = Instance.new("Wire")
    wire.Name = "ListenerToOutputWire"
    wire.SourceInstance = listener
    wire.TargetInstance = listenerOutput3D
    wire.Parent = listener

    localListener = listener
    localListenerWire = wire
end

workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    task.defer(ensureCameraAudioListener)
end)
ensureCameraAudioListener()

local function wireInstances(source: Instance, target: Instance, parent: Instance): Wire
    local w = Instance.new("Wire")
    w.SourceInstance = source
    w.TargetInstance = target
    w.Parent = parent
    return w
end

local function createLoop2D(name: string, rawAssetId: string, initialVolume: number): AudioPlayer?
    local assetId = AssetCatalog.NormalizeId(rawAssetId)
    if assetId == "" then
        return nil
    end

    local player = Instance.new("AudioPlayer")
    player.Name = name
    player.Asset = assetId
    player.Looping = true
    player.Volume = initialVolume
    player.Parent = rootFolder

    wireInstances(player, output2D, player)
    player:Play()
    return player
end

local function playOneShot2D(rawAssetId: string, volume: number, playbackSpeed: number?)
    local assetId = AssetCatalog.NormalizeId(rawAssetId)
    if assetId == "" then
        return
    end

    local player = Instance.new("AudioPlayer")
    player.Name = "SFX2D"
    player.Asset = assetId
    player.Looping = false
    player.Volume = volume
    player.PlaybackSpeed = playbackSpeed or 1
    player.Parent = rootFolder

    wireInstances(player, output2D, player)

    local cleaned = false
    local function cleanup()
        if cleaned then
            return
        end
        cleaned = true
        if player.Parent then
            player:Destroy()
        end
    end

    player.Ended:Once(cleanup)
    task.delay(14, cleanup)
    player:Play()
end

local function configureEmitter3D(emitter: AudioEmitter, maxDistance: number)
    local emitterAny: any = emitter
    pcall(function()
        emitterAny.AcousticSimulationEnabled = true
    end)
    pcall(function()
        emitterAny.DistanceAttenuationMode = Enum.DistanceAttenuationMode.Custom
        local mid = math.floor(maxDistance * 0.45)
        local near = math.floor(maxDistance * 0.16)
        emitterAny:SetDistanceAttenuation({
            [0] = 1,
            [near] = 0.88,
            [mid] = 0.36,
            [maxDistance] = 0,
        })
    end)
end

local function playOneShot3D(
    rawAssetId: string,
    position: Vector3,
    volume: number,
    maxDistance: number,
    useReverb: boolean,
    playbackSpeed: number?
)
    local assetId = AssetCatalog.NormalizeId(rawAssetId)
    if assetId == "" then
        return
    end

    local anchor = Instance.new("Part")
    anchor.Name = "AudioCue3DAnchor"
    anchor.Size = Vector3.new(0.4, 0.4, 0.4)
    anchor.CFrame = CFrame.new(position)
    anchor.Anchored = true
    anchor.CanCollide = false
    anchor.CanQuery = false
    anchor.CanTouch = false
    anchor.Transparency = 1
    anchor.Parent = workspace

    local emitter = Instance.new("AudioEmitter")
    emitter.Name = "CueEmitter"
    configureEmitter3D(emitter, maxDistance)
    emitter.Parent = anchor

    local player = Instance.new("AudioPlayer")
    player.Name = "CuePlayer"
    player.Asset = assetId
    player.Looping = false
    player.Volume = volume
    player.PlaybackSpeed = playbackSpeed or 1
    player.Parent = anchor

    if useReverb then
        local reverb = Instance.new("AudioReverb")
        reverb.DecayTime = 2.4
        reverb.DryLevel = -2
        reverb.WetLevel = -10
        reverb.Parent = anchor
        wireInstances(player, reverb, anchor)
        wireInstances(reverb, emitter, anchor)
    else
        wireInstances(player, emitter, anchor)
    end

    local cleaned = false
    local function cleanup()
        if cleaned then
            return
        end
        cleaned = true
        if anchor.Parent then
            anchor:Destroy()
        end
    end

    player.Ended:Once(cleanup)
    task.delay(16, cleanup)
    player:Play()
end

-- === TRILHAS 2D EM LOOP (CROSSFADE SUAVE) ===
local ambientLoop =
    createLoop2D("AmbientDrone", AssetCatalog.Audio.Music.AmbientDrone, AssetCatalog.Volumes.AmbientDrone)
local tensionLoop = createLoop2D("InvestigateTension", AssetCatalog.Audio.Music.InvestigateTension, 0)
local chaseLoop = createLoop2D("ChaseTheme", AssetCatalog.Audio.Music.ChaseTheme, 0)
local heartbeatLoop = createLoop2D("HeartbeatLoop", AssetCatalog.Audio.Music.HeartbeatLoop, 0)
local nvHumLoop = createLoop2D("NightVisionHum", AssetCatalog.Audio.Player.NightVisionHumLoop, 0)
local staticLoop = createLoop2D("CamcorderStatic", AssetCatalog.Audio.Player.CamcorderStaticLoop, 0)

-- === PIPELINE 3D ACOPLADO AO STALKER (CORRENTES + RESPIRACAO + PASSOS + VOZ) ===
type StalkerAudioRig = {
    Model: Model,
    Root: BasePart,
    Emitter: AudioEmitter,
    Reverb: AudioReverb,
    ChainsPlayer: AudioPlayer?,
    BreathingPlayer: AudioPlayer?,
    LastPosition: Vector3,
    StepDistanceAccum: number,
    SmoothedSpeed: number,
    LastVoiceAt: number,
}

local stalkerRig: StalkerAudioRig? = nil
local stalkerProximity = 0
local nightVisionOn = false
local lastStingerAt = -99

local function cleanupStalkerRig()
    if not stalkerRig then
        return
    end
    if stalkerRig.ChainsPlayer and stalkerRig.ChainsPlayer.Parent then
        stalkerRig.ChainsPlayer:Destroy()
    end
    if stalkerRig.BreathingPlayer and stalkerRig.BreathingPlayer.Parent then
        stalkerRig.BreathingPlayer:Destroy()
    end
    if stalkerRig.Reverb.Parent then
        stalkerRig.Reverb:Destroy()
    end
    stalkerRig = nil
end

local function bindStalkerAudio(model: Model)
    if stalkerRig and stalkerRig.Model == model then
        return
    end
    cleanupStalkerRig()

    local root = model:FindFirstChild("HumanoidRootPart")
    if not root or not root:IsA("BasePart") then
        return
    end

    local emitterParent: BasePart = root
    local upperTorso = model:FindFirstChild("UpperTorso")
    if upperTorso and upperTorso:IsA("BasePart") then
        emitterParent = upperTorso
    end

    local emitterInst = model:FindFirstChild("StalkerAudioEmitter", true)
    local emitter: AudioEmitter
    if emitterInst and emitterInst:IsA("AudioEmitter") then
        emitter = emitterInst
    else
        emitter = Instance.new("AudioEmitter")
        emitter.Name = "StalkerAudioEmitter"
        emitter.Parent = emitterParent
    end
    configureEmitter3D(emitter, 76)

    local reverb = Instance.new("AudioReverb")
    reverb.Name = "StalkerHallReverb"
    reverb.DecayTime = 2.6
    reverb.DryLevel = -1
    reverb.WetLevel = -11
    reverb.Parent = emitterParent
    wireInstances(reverb, emitter, reverb)

    local chainsPlayer: AudioPlayer? = nil
    local chainsId = AssetCatalog.NormalizeId(AssetCatalog.Audio.Stalker.ChainsLoop)
    if chainsId ~= "" then
        local cp = Instance.new("AudioPlayer")
        cp.Name = "StalkerChainsLoop"
        cp.Asset = chainsId
        cp.Looping = true
        cp.Volume = 0.15
        cp.Parent = emitterParent
        wireInstances(cp, reverb, cp)
        cp:Play()
        chainsPlayer = cp
    end

    local breathingPlayer: AudioPlayer? = nil
    local breathId = AssetCatalog.NormalizeId(AssetCatalog.Audio.Stalker.BreathingLoop)
    if breathId ~= "" then
        local bp = Instance.new("AudioPlayer")
        bp.Name = "StalkerBreathingLoop"
        bp.Asset = breathId
        bp.Looping = true
        bp.Volume = 0.35
        bp.Parent = emitterParent
        wireInstances(bp, emitter, bp)
        bp:Play()
        breathingPlayer = bp
    end

    stalkerRig = {
        Model = model,
        Root = root,
        Emitter = emitter,
        Reverb = reverb,
        ChainsPlayer = chainsPlayer,
        BreathingPlayer = breathingPlayer,
        LastPosition = root.Position,
        StepDistanceAccum = 0,
        SmoothedSpeed = 0,
        LastVoiceAt = -99,
    }
end

local function tryLocateStalker()
    if stalkerRig and stalkerRig.Model.Parent and stalkerRig.Root.Parent then
        return
    end
    local found = workspace:FindFirstChild("Stalker", true)
    if found and found:IsA("Model") then
        bindStalkerAudio(found)
    end
end

local function playStalkerEmitterOneShot(
    rawAssetId: string,
    volume: number,
    playbackSpeed: number?,
    withReverb: boolean
)
    if not stalkerRig or not stalkerRig.Emitter.Parent then
        return
    end
    local assetId = AssetCatalog.NormalizeId(rawAssetId)
    if assetId == "" then
        return
    end

    local parentInst = stalkerRig.Emitter.Parent
    local player = Instance.new("AudioPlayer")
    player.Name = "StalkerOneShot"
    player.Asset = assetId
    player.Looping = false
    player.Volume = volume
    player.PlaybackSpeed = playbackSpeed or 1
    player.Parent = parentInst

    local targetNode: Instance = if withReverb and stalkerRig.Reverb.Parent
        then stalkerRig.Reverb
        else stalkerRig.Emitter
    wireInstances(player, targetNode, player)

    local cleaned = false
    local function cleanup()
        if cleaned then
            return
        end
        cleaned = true
        if player.Parent then
            player:Destroy()
        end
    end

    player.Ended:Once(cleanup)
    task.delay(14, cleanup)
    player:Play()
end

local function playStalkerVoiceLine(customLineIndex: number?)
    if not stalkerRig or not stalkerRig.Emitter.Parent then
        return
    end
    local now = os.clock()
    if (now - stalkerRig.LastVoiceAt) < 4.5 then
        return
    end
    stalkerRig.LastVoiceAt = now

    local validLines = AssetCatalog.GetValidVoiceLines()
    if #validLines > 0 then
        local idx = if customLineIndex and validLines[customLineIndex]
            then customLineIndex
            else math.random(1, #validLines)
        playStalkerEmitterOneShot(validLines[idx], AssetCatalog.Volumes.VoiceLine, 1, true)
        return
    end

    -- Fallback TTS 3D enquanto o usuario ainda nao subiu .mp3/.ogg reais
    local ttsCfg = AssetCatalog.Audio.Stalker.TextToSpeechFallback
    if not ttsCfg.Enabled or #ttsCfg.Lines == 0 then
        return
    end

    pcall(function()
        if not stalkerRig or not stalkerRig.Emitter.Parent then
            return
        end
        local lineIdx = if customLineIndex and ttsCfg.Lines[customLineIndex]
            then customLineIndex
            else math.random(1, #ttsCfg.Lines)

        local tts: any = Instance.new("AudioTextToSpeech")
        tts.Name = "StalkerTTSVoice"
        tts.Text = ttsCfg.Lines[lineIdx]
        tts.VoiceId = ttsCfg.VoiceId
        tts.Pitch = ttsCfg.Pitch
        tts.Speed = ttsCfg.Speed
        tts.Volume = ttsCfg.Volume
        tts.AutoLocalize = ttsCfg.AutoLocalize
        tts.Parent = stalkerRig.Emitter.Parent

        local targetNode: Instance = if stalkerRig.Reverb.Parent
            then stalkerRig.Reverb
            else stalkerRig.Emitter
        wireInstances(tts, targetNode, tts)

        local cleaned = false
        local function cleanup()
            if cleaned then
                return
            end
            cleaned = true
            if tts.Parent then
                tts:Destroy()
            end
        end

        tts.Ended:Once(cleanup)
        task.delay(10, cleanup)
        tts:Play()
    end)
end

-- === SINCRONIZACAO COM EVENTOS DO JOGO ===
localPlayer:GetAttributeChangedSignal("NightVision"):Connect(function()
    local nextNv = localPlayer:GetAttribute("NightVision") == true
    if nextNv == nightVisionOn then
        return
    end
    nightVisionOn = nextNv
    if nextNv then
        playOneShot2D(AssetCatalog.Audio.Player.NightVisionOn, AssetCatalog.Volumes.PlayerSfx)
    else
        playOneShot2D(AssetCatalog.Audio.Player.NightVisionOff, AssetCatalog.Volumes.PlayerSfx)
    end
end)

net.StalkerProximity.OnClientEvent:Connect(function(intensity: number)
    stalkerProximity = math.clamp(intensity, 0, 1)
end)

net.AudioCue.OnClientEvent:Connect(function(cueName: unknown, worldPos: unknown, extra: unknown)
    if typeof(cueName) ~= "string" then
        return
    end
    local pos = if typeof(worldPos) == "Vector3" then worldPos else nil

    if cueName == "StalkerSpotted" then
        local now = os.clock()
        if (now - lastStingerAt) >= 8 then
            lastStingerAt = now
            playOneShot2D(AssetCatalog.Audio.Music.ChaseStinger, 0.9)
        end
        if AssetCatalog.NormalizeId(AssetCatalog.Audio.Stalker.SpotScream) ~= "" then
            playStalkerEmitterOneShot(
                AssetCatalog.Audio.Stalker.SpotScream,
                AssetCatalog.Volumes.VoiceLine,
                1,
                true
            )
        else
            playStalkerVoiceLine(1)
        end
    elseif cueName == "StalkerVoiceLine" then
        local lineIdx = if typeof(extra) == "number" then extra else nil
        playStalkerVoiceLine(lineIdx)
    elseif cueName == "StalkerLockerCheck" then
        playStalkerVoiceLine(1) -- Prioriza linha #1 ("Little pig!")
    elseif cueName == "StalkerAttack" then
        playStalkerEmitterOneShot(AssetCatalog.Audio.Stalker.AttackHit, 1.35, 1, false)
    elseif cueName == "LockerPull" then
        if pos then
            playOneShot3D(AssetCatalog.Audio.Stalker.LockerRip, pos, 1.4, 60, true)
        else
            playOneShot2D(AssetCatalog.Audio.Stalker.LockerRip, 1.0)
        end
    elseif cueName == "DoorToggle" and pos then
        playOneShot3D(AssetCatalog.Audio.World.DoorCreak, pos, AssetCatalog.Volumes.WorldSfx, 45, true)
    elseif cueName == "DoorBash" and pos then
        playOneShot3D(AssetCatalog.Audio.World.DoorBash, pos, 1.45, 72, true)
    elseif cueName == "LockerEnter" and pos then
        playOneShot3D(AssetCatalog.Audio.World.LockerEnter, pos, AssetCatalog.Volumes.WorldSfx, 35, true)
    elseif cueName == "LockerExit" and pos then
        playOneShot3D(AssetCatalog.Audio.World.LockerExit, pos, AssetCatalog.Volumes.WorldSfx, 35, true)
    elseif cueName == "GeneratorInstall" and pos then
        playOneShot3D(AssetCatalog.Audio.World.GeneratorInstall, pos, 1.25, 65, true)
    elseif cueName == "ExitUnlocked" and pos then
        playOneShot3D(AssetCatalog.Audio.World.ExitGateAlarm, pos, 1.35, 95, true)
        playOneShot3D(AssetCatalog.Audio.World.GeneratorHumLoop, pos, 0.85, 70, false)
    elseif cueName == "FusePickup" then
        playOneShot2D(AssetCatalog.Audio.World.FusePickup, AssetCatalog.Volumes.PlayerSfx)
    elseif cueName == "BatteryPickup" then
        playOneShot2D(AssetCatalog.Audio.World.BatteryPickup, AssetCatalog.Volumes.PlayerSfx)
    elseif cueName == "BatteryReload" then
        playOneShot2D(AssetCatalog.Audio.Player.BatteryReload, AssetCatalog.Volumes.PlayerSfx)
    elseif cueName == "DistractionWhistle" and pos then
        playOneShot3D(AssetCatalog.Audio.Player.DistractionWhistle, pos, 1.15, 55, true)
    elseif cueName == "PlayerDowned" then
        playOneShot2D(AssetCatalog.Audio.Player.DownedImpact, 0.95)
    elseif cueName == "PlayerRevived" then
        playOneShot2D(AssetCatalog.Audio.Player.RevivedCue, 0.85)
    elseif cueName == "WalriderScare" then
        playOneShot2D(AssetCatalog.Audio.Music.ChaseStinger, 0.65, 1.15)
        if pos then
            playOneShot3D(AssetCatalog.Audio.Stalker.SpotScream, pos, 0.75, 48, true, 0.72)
        end
    end
end)

workspace.DescendantAdded:Connect(function(desc: Instance)
    if desc.Name == "Stalker" and desc:IsA("Model") then
        task.defer(function()
            bindStalkerAudio(desc)
        end)
    end
end)

tryLocateStalker()

-- === LOOP DE MIXAGEM DINAMICA (CROSSFADE + CORRENTES + PASSOS 3D) ===
RunService.RenderStepped:Connect(function(dt: number)
    local clampedDt = math.min(dt, 0.05)
    local mixAlpha = 1 - (1 - 0.06) ^ (clampedDt * 60)

    if not stalkerRig or not stalkerRig.Model.Parent or not stalkerRig.Root.Parent then
        tryLocateStalker()
    end

    local aiState = "Patrol"
    if stalkerRig and stalkerRig.Model.Parent then
        local rawState = stalkerRig.Model:GetAttribute("AIState")
        if typeof(rawState) == "string" then
            aiState = rawState
        end

        -- Mede velocidade real do Stalker para dirigir correntes arrastando e passos pesados
        local pos = stalkerRig.Root.Position
        local stepDelta =
            Vector3.new(pos.X - stalkerRig.LastPosition.X, 0, pos.Z - stalkerRig.LastPosition.Z).Magnitude
        stalkerRig.LastPosition = pos

        local vel = stalkerRig.Root.AssemblyLinearVelocity
        local velFlat = Vector3.new(vel.X, 0, vel.Z).Magnitude
        local speed = math.max(velFlat, stepDelta / math.max(clampedDt, 1 / 120))
        stalkerRig.SmoothedSpeed += (speed - stalkerRig.SmoothedSpeed) * math.min(1, clampedDt * 10)

        local speedNorm = math.clamp(stalkerRig.SmoothedSpeed / 16, 0, 1.1)

        if stalkerRig.ChainsPlayer then
            local targetChainVol = (0.10 + 0.90 * speedNorm) * AssetCatalog.Volumes.ChainsMax
            stalkerRig.ChainsPlayer.Volume += (targetChainVol - stalkerRig.ChainsPlayer.Volume) * mixAlpha
            stalkerRig.ChainsPlayer.PlaybackSpeed = 0.80 + (0.55 * speedNorm)
        end

        if stalkerRig.BreathingPlayer then
            local targetBreath = if (aiState == "Chase" or aiState == "CheckLocker")
                then AssetCatalog.Volumes.BreathingMax
                else AssetCatalog.Volumes.BreathingMax * 0.45
            stalkerRig.BreathingPlayer.Volume += (targetBreath - stalkerRig.BreathingPlayer.Volume) * mixAlpha
        end

        if stalkerRig.SmoothedSpeed > 1.8 then
            stalkerRig.StepDistanceAccum += stepDelta
            local strideLength = if aiState == "Chase" or aiState == "CheckLocker" then 5.2 else 4.2
            if stalkerRig.StepDistanceAccum >= strideLength then
                stalkerRig.StepDistanceAccum = 0
                local pitch = 0.88 + math.random() * 0.24
                playStalkerEmitterOneShot(
                    AssetCatalog.Audio.Stalker.FootstepHeavy,
                    AssetCatalog.Volumes.FootstepHeavy,
                    pitch,
                    true
                )
            end
        end
    end

    local status = localPlayer:GetAttribute("Status")
    local isDowned = status == "Downed"
    local walriderActive = workspace:GetAttribute("WalriderActive") == true
    local isChaseActive = (aiState == "Chase" or aiState == "CheckLocker" or walriderActive)
        and stalkerProximity > 0.04
    local isInvestigateNear = (aiState == "Investigate" or stalkerProximity > 0.30) and not isChaseActive

    local targetChase = if isChaseActive then AssetCatalog.Volumes.ChaseTheme else 0
    local targetTension = if isInvestigateNear
        then AssetCatalog.Volumes.InvestigateTension * math.max(0.45, stalkerProximity)
        else 0
    local targetAmbient = if isChaseActive
        then AssetCatalog.Volumes.AmbientDrone * 0.25
        else AssetCatalog.Volumes.AmbientDrone
    local targetHeartbeat = if isDowned
        then AssetCatalog.Volumes.HeartbeatMax
        elseif stalkerProximity > 0.25 then AssetCatalog.Volumes.HeartbeatMax * stalkerProximity
        else 0
    local targetNvHum = if nightVisionOn then AssetCatalog.Volumes.NightVisionHum else 0
    local targetStatic = if stalkerProximity > 0.20
        then AssetCatalog.Volumes.CamcorderStaticMax * stalkerProximity
        else 0

    if chaseLoop then
        chaseLoop.Volume += (targetChase - chaseLoop.Volume) * mixAlpha
    end
    if tensionLoop then
        tensionLoop.Volume += (targetTension - tensionLoop.Volume) * mixAlpha
    end
    if ambientLoop then
        ambientLoop.Volume += (targetAmbient - ambientLoop.Volume) * mixAlpha
    end
    if heartbeatLoop then
        heartbeatLoop.Volume += (targetHeartbeat - heartbeatLoop.Volume) * mixAlpha
        heartbeatLoop.PlaybackSpeed = 1.0 + (if isDowned then 0.45 else stalkerProximity * 0.35)
    end
    if nvHumLoop then
        nvHumLoop.Volume += (targetNvHum - nvHumLoop.Volume) * mixAlpha
    end
    if staticLoop then
        staticLoop.Volume += (targetStatic - staticLoop.Volume) * mixAlpha
    end
end)
